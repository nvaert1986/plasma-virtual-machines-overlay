# plasma-virtual-machines-overlay

A Portage overlay for [plasma-virtual-machines](https://github.com/nvaert1986/plasma-virtual-machines), a virtual machine
manager for KDE Plasma that works directly on QEMU and KVM.

| Package | Source | Installs | Notes |
|---|---|---|---|
| `app-emulation/plasma-virtual-machines` | Release tarball, built from source | The application, the command line tool `plasma-vm`, three helper programs, a polkit action | No system service. Needs QEMU 10 or newer and systemd |
| `app-emulation/plasma-virtual-machines-dolphin-integrations` | The same tarball | Plugins for Dolphin: menus, properties, marks, and the files on the disk of a virtual machine | Optional. Always the same version as the application |

## Layout

```
plasma-virtual-machines-overlay/
├── metadata/layout.conf
├── profiles/{repo_name,categories}
└── app-emulation/
    ├── plasma-virtual-machines/
    │   ├── plasma-virtual-machines-1.0.0_beta1.ebuild
    │   └── metadata.xml · Manifest
    └── plasma-virtual-machines-dolphin-integrations/
        ├── plasma-virtual-machines-dolphin-integrations-1.0.0_beta1.ebuild
        └── metadata.xml · Manifest
```

## Installing the overlay (as root)

Portage runs as `portage:portage`, so the overlay belongs in the standard
root-owned location, `/var/db/repos/plasma-virtual-machines-overlay`, not in a home directory.

```bash
cat > /etc/portage/repos.conf/plasma-virtual-machines-overlay.conf <<'CONF'
[plasma-virtual-machines-overlay]
location = /var/db/repos/plasma-virtual-machines-overlay
sync-type = git
sync-uri = https://github.com/nvaert1986/plasma-virtual-machines-overlay.git
auto-sync = yes
masters = gentoo
priority = 50
CONF

emaint sync -r plasma-virtual-machines-overlay
```

`emerge --sync` then keeps it current alongside `::gentoo`.

## Installing the packages

```bash
cat >> /etc/portage/package.accept_keywords/plasma-virtual-machines-overlay <<'CONF'
app-emulation/plasma-virtual-machines ~amd64
app-emulation/plasma-virtual-machines-dolphin-integrations ~amd64
CONF
emerge -av app-emulation/plasma-virtual-machines app-emulation/plasma-virtual-machines-dolphin-integrations
```

The source has no public download yet, so the ebuilds have `RESTRICT="fetch"`. Take `plasma-virtual-machines-1.0.0-beta1.tar.gz` from
the [release](https://github.com/nvaert1986/plasma-virtual-machines/releases) and put it in your `DISTDIR` first.

Then add your user to the group `kvm` with `gpasswd -a <user> kvm`, log in again, and run `plasma-vm doctor`. It says what is
still missing.

## USE flags

| Flag | Default | What it does |
|---|---|---|
| `osinfo` | on | Names and proposed hardware of operating systems, and recognising ISO files, with `sys-libs/libosinfo` |

`app-emulation/qemu` needs `QEMU_SOFTMMU_TARGETS="x86_64"` and `USE=seccomp`. Other flags of it switch functions on:

| Flag of QEMU | For |
|---|---|
| `pipewire` | Sound of the guests |
| `usb` | USB devices of this computer in a guest |
| `opengl virgl` | 3D acceleration for Linux guests (experimental) |
| `spice` | The display adapter QXL, and the screen in another viewer |
| `gnutls` | Encrypted disks |
| `virtfs` | Shared folders in older guests |
| `smartcard` | A smartcard reader for the guest |

## Runtime notes

* **Other programs** are only needed for what they do: `app-crypt/swtpm` and `sys-firmware/edk2-bin` for Microsoft Windows 11,
  `app-emulation/virtiofsd` for shared folders, `sys-fs/udisks` for physical disks. The ebuild lists them after the installation.
* **Kernel:** `CONFIG_KVM_INTEL` or `CONFIG_KVM_AMD`, and `CONFIG_TUN`. For PCI cards in a guest also `CONFIG_VFIO`,
  `CONFIG_VFIO_GROUP`, `CONFIG_VFIO_CONTAINER` and `CONFIG_VFIO_PCI`, and `CONFIG_PCI_IOV` for parts of a network card.
* **Qt:** the application uses one interface of Qt that is not public. The `:=` of `dev-qt/qtbase` builds it again after an update.
* **systemd** is required: each virtual machine runs in a unit of your own user.

## Upgrading

```bash
emaint sync -r plasma-virtual-machines-overlay
emerge -av app-emulation/plasma-virtual-machines
```

Virtual machines that run are not stopped. They keep the version of QEMU that they were started with until they are shut down.

## Bumping the version

Both packages have the same version and the same tarball.

```bash
for p in plasma-virtual-machines plasma-virtual-machines-dolphin-integrations; do
    git -C app-emulation/$p mv $p-<old>.ebuild $p-<new>.ebuild
    ebuild app-emulation/$p/$p-<new>.ebuild manifest
done
```

Check again on every bump: the least versions of Qt and KDE Frameworks in the `CMakeLists.txt` of the project (`QTMIN`, `KFMIN`), new
libraries (`pkg_check_modules` and `find_package` there), and new programs in the table *Requirements* of its README. A beta such as
`1.0.0-beta1` is `1.0.0_beta1` here.
