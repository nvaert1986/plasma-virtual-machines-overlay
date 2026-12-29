# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# The tests belong to the source tree, and test the application too.
ECM_TEST="false"
KFMIN=6.11.0
QTMIN=6.8.0
inherit ecm xdg

# The project writes a beta as 1.0.0-beta1.
MY_P="plasma-virtual-machines-${PV/_/-}"
DESCRIPTION="Virtual machines in the menus and properties of Dolphin"
HOMEPAGE="https://github.com/nvaert1986/plasma-virtual-machines"
# The same source as the application.
SRC_URI="${MY_P}.tar.gz"
S="${WORKDIR}/${MY_P}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="~amd64"

# The repository is private, so Portage cannot download from it.
RESTRICT="fetch"

# From the direct DT_NEEDED entries of the plugins. They are plugins of KIO, so Dolphin is not needed to
# build them.
DEPEND="
	>=dev-qt/qtbase-${QTMIN}:6[gui,widgets]
	>=kde-frameworks/kcoreaddons-${KFMIN}:6
	>=kde-frameworks/ki18n-${KFMIN}:6
	>=kde-frameworks/kio-${KFMIN}:6
	>=kde-frameworks/kwidgetsaddons-${KFMIN}:6
"
# They ask plasma-vm, whose answers belong to the version.
RDEPEND="${DEPEND}
	~app-emulation/plasma-virtual-machines-${PV}
"

pkg_nofetch() {
	einfo "The source is in a private repository. In a copy of it, run"
	einfo "    make dist VERSION=${PV/_/-}"
	einfo "and put build/dist/${MY_P}.tar.gz in your DISTDIR."
}

src_configure() {
	local mycmakeargs=(
		-DBUILD_TESTING=OFF
		-DPVM_ONLY_DOLPHIN_INTEGRATIONS=ON
	)
	ecm_src_configure
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "Close all windows of Dolphin and open it again to see the menus and marks."
}
