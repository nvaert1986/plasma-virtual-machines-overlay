# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# The tests need a user session of systemd and a QEMU that may run; they are for the source tree.
ECM_TEST="false"
KFMIN=6.11.0
QTMIN=6.8.0
inherit ecm optfeature xdg

DESCRIPTION="Virtual machines for one computer, directly on QEMU and KVM"
HOMEPAGE="https://github.com/nvaert1986/plasma-virtual-machines"
# The project writes a beta as 1.0.0-beta1.
MY_P="${PN}-${PV/_/-}"
SRC_URI="${MY_P}.tar.gz"
S="${WORKDIR}/${MY_P}"

LICENSE="GPL-2+ CC0-1.0"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+osinfo"

# The repository is private, so Portage cannot download from it.
RESTRICT="fetch"

# From the direct DT_NEEDED entries of the installed programs. libudev follows USB devices, PipeWire
# mutes a virtual machine (QEMU itself plays the sound), Wayland takes the keyboard and the mouse, and
# libxcrypt makes the hash of a password for a new guest.
# libxkbcommon knows which keys type a text.
# The Wayland code uses private headers of Qt, hence the := of qtbase.
COMMON_DEPEND="
	>=dev-libs/wayland-1.22
	>=dev-qt/qtbase-${QTMIN}:6=[dbus,gui,network,wayland,widgets]
	>=kde-frameworks/karchive-${KFMIN}:6
	>=kde-frameworks/kconfig-${KFMIN}:6
	>=kde-frameworks/kconfigwidgets-${KFMIN}:6
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/kcrash-${KFMIN}:6
	>=kde-frameworks/kdbusaddons-${KFMIN}:6
	>=kde-frameworks/kguiaddons-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kio-${KFMIN}:6
	>=kde-frameworks/knotifications-${KFMIN}:6
	>=kde-frameworks/kparts-${KFMIN}:6
	>=kde-frameworks/kstatusnotifieritem-${KFMIN}:6
	>=kde-frameworks/kwidgetsaddons-${KFMIN}:6
	>=kde-frameworks/kwindowsystem-${KFMIN}:6
	>=kde-frameworks/kxmlgui-${KFMIN}:6
	media-libs/libglvnd
	>=media-video/pipewire-1.0:=
	virtual/libudev:=
	>=sys-libs/libxcrypt-4.4:=
	>=x11-libs/libxkbcommon-1.5:=
	osinfo? (
		dev-libs/glib:2
		sys-libs/libosinfo
	)
"
DEPEND="${COMMON_DEPEND}
	>=dev-libs/wayland-protocols-1.32
	>=kde-frameworks/kcompletion-${KFMIN}:6
"
# Programs that are started. Every virtual machine runs with -sandbox on, which needs seccomp, in a
# unit of the systemd of the user. polkit asks for the password when a bridge is allowed.
RDEPEND="${COMMON_DEPEND}
	>=app-emulation/qemu-10.0[qemu_softmmu_targets_x86_64(-),seccomp]
	net-misc/passt
	sys-apps/systemd
	sys-auth/polkit
"
BDEPEND="
	dev-util/wayland-scanner
	sys-devel/gettext
	virtual/pkgconfig
"

pkg_nofetch() {
	einfo "The source is in a private repository. In a copy of it, run"
	einfo "    make dist VERSION=${PV/_/-}"
	einfo "and put build/dist/${MY_P}.tar.gz in your DISTDIR."
}

src_configure() {
	local mycmakeargs=(
		# Without ECM_TEST the eclass leaves this at its default, which is on.
		-DBUILD_TESTING=OFF
		-DPVM_WITH_LIBOSINFO=$(usex osinfo)
		# A package of its own: plasma-virtual-machines-dolphin-integrations.
		-DPVM_BUILD_DOLPHIN_INTEGRATIONS=OFF
	)
	ecm_src_configure
}

pkg_postinst() {
	xdg_pkg_postinst

	if [[ -z ${REPLACING_VERSIONS} ]]; then
		elog "Your user has to be in the group kvm:  gpasswd -a <user> kvm"
		elog "Then \"plasma-vm doctor\" says whether anything else is missing."
	fi

	optfeature "UEFI and Secure Boot, which Microsoft Windows 11 needs" sys-firmware/edk2-bin sys-firmware/edk2
	optfeature "a TPM 2.0, which Microsoft Windows 11 needs" app-crypt/swtpm
	optfeature "shared folders" app-emulation/virtiofsd
	optfeature "shared folders in older guests" "app-emulation/qemu[virtfs]"
	optfeature "sound of the guests" "app-emulation/qemu[pipewire]"
	optfeature "encrypted disks" "app-emulation/qemu[gnutls]"
	optfeature "remembering the password of encrypted disks" kde-frameworks/kwallet-runtime
	optfeature "the display adapter QXL, for Microsoft Windows XP and 7" "app-emulation/qemu[spice]"
	optfeature "the screen in another viewer" app-emulation/virt-viewer
	optfeature "a smartcard reader for the guest" "app-emulation/qemu[smartcard]"
	optfeature "USB devices of this computer in a guest" "app-emulation/qemu[usb]"
	optfeature "whole physical disks in a guest" sys-fs/udisks
	optfeature "the files on the disk of a guest" "sys-fs/udisks sys-fs/fuse:3"
	optfeature "3D acceleration for Linux guests" "app-emulation/qemu[opengl,virgl]"
	optfeature "the names of the cards of this computer" sys-apps/hwdata
	optfeature "an interface of this computer in an internal network" net-misc/networkmanager
	optfeature "menus and properties in Dolphin" app-emulation/plasma-virtual-machines-dolphin-integrations
}
