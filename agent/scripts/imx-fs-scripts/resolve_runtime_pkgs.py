"""
Usage:
    python resolve_runtime_pkgs.py -m imx8mpevk -s foundation ara2 graphics

Output: all required runtime package names (deduplicated and sorted)
"""

import argparse
import importlib

# ── Machine -> config module mapping ─────────────────────────────────────────
MACHINE_TO_CONFIG: dict[str, str] = {
    "imx8mpevk":           "imx8mp",
    "imx8mpfrdm":          "imx8mp",
    "imx8mmevk":           "imx8mm",
    "imx8qmmek":           "imx8qm",
    "imx91evk":            "imx91",
    "imx91frdm":           "imx91",
    "imx91sfrdm":          "imx91",
    "imx93evk":            "imx93",
    "imx93frdm":           "imx93",
    "imx95-15x15-evk":     "imx95",
    "imx95-15x15-frdm":    "imx95",
    "imx95-19x19-evk":     "imx95",
    "imx95-19x19-frdm-pro":"imx95",
}

VALID_MACHINES: list[str] = sorted(MACHINE_TO_CONFIG.keys())

# ── Scenario names (valid for all boards; values come from machine config) ───
VALID_SCENARIOS: list[str] = [
    "foundation",
    "ara2",
    "graphics",
    "multimedia_audio_dsp",
    "video_vpu",
    "camera_isp",
    "ml_inference",
    "ml_demos",
    "security",
    "networking",
    "platform_test",
    "all_gopoint_demos",
]

# ── Kernel module packages (valid for all boards; names do not vary by machine) ─
KERNEL_MODULE_PKGS: set[str] = {
    "cryptodev-linux-imx",
    "cryptodev-linux-ls",
    "isp-vvcam-module",
    "nxp-wlan-bt",
    "mdio-proxy-module",
    "uiodma-module",
    "kernel-modules-imx",
    "kernel-modules-ls",
}

# ── LIB_CLASSES (valid for all boards; official Debian package names are stable) ─
LIB_CLASSES: dict[str, list[str]] = {
    "base_libs_tools": [
        "init", "systemd", "coreutils", "procps", "util-linux-extra",
        "grep", "sed", "initramfs-tools", "kmod", "dpkg",
        "perl", "perl-modules-5.40"
    ],
    "gpu_gl_vulkan_libs": [
        "libepoxy0", "libevdev2", "libglib2.0-0t64", "libharfbuzz0b",
        "libinput10", "libjpeg62-turbo", "libpng16-16t64",
        "libqt6core6t64", "libqt6gui6", "libqt6opengl6", "libvulkan1",
        "libx11-6", "libx11-xcb1", "libxcb-cursor0",
        "libxkbcommon-x11-0", "libxkbcommon0", "xkb-data",
    ],
    "display_x11_cairo_libs": [
        "libcairo-gobject2", "libcairo2", "libglib2.0-0t64",
        "libharfbuzz0b", "libpango-1.0-0", "libpangocairo-1.0-0",
        "libpciaccess0", "libpixman-1-0", "libpng16-16t64",
        "libx11-6", "libx11-xcb1", "libxcb-composite0", "libxcb-cursor0",
        "libxcb-dri3-0", "libxcb-present0", "libxcursor1", "libxcvt0",
        "libxdamage1", "libxkbcommon-x11-0", "libxkbcommon0",
        "libxshmfence1", "libxv1", "xkb-data",
    ],
    "display_x11_cairo_tools": ["wayland-utils", "fbset"],
    "gtk_libs": [
        "libcairo-gobject2", "libcairo2", "libepoxy0",
        "libgdk-pixbuf-2.0-0", "libglib2.0-0t64", "libgtk-3-0t64",
        "libharfbuzz0b", "libjpeg62-turbo", "libpango-1.0-0",
        "libpangocairo-1.0-0", "libpixman-1-0", "libpng16-16t64",
        "librsvg2-2", "librsvg2-common", "libx11-6",
        "libxcursor1", "libxdamage1", "libxkbcommon0", "xkb-data",
    ],
    "qt6_wayland_qml_libs": [
        "libevdev2", "libglib2.0-0t64", "libharfbuzz0b", "libinput10",
        "libjpeg62-turbo", "libpng16-16t64", "libqt6core6t64",
        "libqt6gui6", "libqt6opengl6", "libqt6qml6", "libqt6qmlmodels6",
        "libqt6quick6", "libqt6waylandclient6", "libqt6widgets6",
        "libx11-6", "libx11-xcb1", "libxcb-cursor0",
        "libxkbcommon-x11-0", "libxkbcommon0",
        "qml6-module-qt5compat-graphicaleffects", "qml6-module-qtcore",
        "qml6-module-qtquick", "qml6-module-qtquick-controls",
        "qml6-module-qtquick-dialogs", "qml6-module-qtquick-layouts",
        "qml6-module-qtquick-templates", "qml6-module-qtquick-window",
        "qt6-svg-plugins", "qt6-wayland", "qtwayland5", "xkb-data",
    ],
    "opencv_libs": [
        "libglib2.0-0t64", "libjpeg62-turbo", "libopencv-core410",
        "libopencv-highgui410", "libopencv-imgcodecs410",
        "libopencv-imgproc410", "libopencv-video410",
        "libopencv-videoio410", "libpng16-16t64", "libwebp7",
    ],
    "python_libs": [
        "gir1.2-gst-plugins-base-1.0", "gir1.2-gstreamer-1.0",
        "gir1.2-gtk-3.0", "libcairo-gobject2", "libcairo2", "libepoxy0",
        "libexpat1", "libgdk-pixbuf-2.0-0", "libglib2.0-0t64",
        "libgtk-3-0t64", "libharfbuzz0b", "libjpeg62-turbo",
        "libncursesw6", "libopencv-core410", "libopencv-highgui410",
        "libopencv-imgcodecs410", "libopencv-imgproc410",
        "libopencv-video410", "libopencv-videoio410",
        "libpango-1.0-0", "libpangocairo-1.0-0", "libpixman-1-0",
        "libpng16-16t64", "libpython3.13", "libpython3.13-minimal",
        "libpython3.13-stdlib", "libpython3-stdlib", "libreadline8t64",
        "libwebp7", "libx11-6", "libxcursor1", "libxdamage1",
        "libxkbcommon0", "python3-flatbuffers", "python3-gi",
        "python3-gi-cairo", "python3-numpy", "python3-opencv",
        "python3-pil", "xkb-data",
    ],
    "python_tools": [
        "python3", "python3-minimal", "python3.13", "python3.13-minimal",
    ],
    "audio_bt_libs": [
        "libasound2t64", "libbluetooth3", "libcairo2", "libdbus-1-3",
        "libflac14", "libglib2.0-0t64", "libmp3lame0", "libmpg123-0t64",
        "libogg0", "libpipewire-0.3-0t64", "libpixman-1-0",
        "libpng16-16t64", "libpulse0", "libsbc1", "libsndfile1",
        "libspa-0.2-bluetooth", "libspeex1", "libtheora0",
        "libusb-1.0-0", "libvorbis0a", "libx11-6", "libx11-xcb1",
    ],
    "audio_bt_tools": [
        "alsa-utils", "alsa-ucm-conf", "alsa-topology-conf",
        "bluez", "pipewire", "pipewire-audio", "pipewire-alsa",
        "pipewire-pulse", "wireplumber",
    ],
    "multimedia_net_libs": [
        "libcom-err2", "libcurl4t64", "libdbus-1-3", "libglib2.0-0t64",
        "libgssapi-krb5-2", "libgudev-1.0-0", "libidn2-0",
        "libjpeg62-turbo", "libk5crypto3", "libkeyutils1", "libkrb5-3",
        "libkrb5support0", "libnghttp2-14", "libnl-3-200",
        "libnl-genl-3-200", "liborc-0.4-0t64", "libpcap0.8t64",
        "libpsl5t64", "libsoup-3.0-0", "libtag2", "libunistring5",
        "libv4l-0t64", "libwebp7",
    ],
    "multimedia_net_tools": ["v4l-utils", "linuxptp"],
    "libcamera_libs": [
        "libevent-2.1-7t64", "libusb-1.0-0", "libyaml-0-2",
    ],
    "libcamera_tools": ["v4l-utils", "i2c-tools"],
    "demo3d_libs": [
        "libassimp5", "libdevil1c2", "libfmt10",
        "libjpeg62-turbo", "libpng16-16t64", "libx11-6",
    ],
    "input_libs": ["libevdev2", "libinput10", "xkb-data"],
    "weston_seat_libs": [
        "libpam-systemd", "libseat1", "libp11-kit0",
    ],
    "weston_seat_tools": ["seatd"],
    "xml_json_config_libs": [
        "libcjson1", "libjsoncpp26", "libprotobuf32t64", "libtinyxml2-11",
    ],
    "glib_libs": [
        "libglib2.0-0t64", "libapparmor1",
    ],
    "glib_tools": ["dbus", "dbus-daemon"],
    "perf_libs": [
        "libdbus-1-3", "libdw1t64", "libelf1t64", "libgdbm-compat4t64",
        "libgdbm6t64", "libncursesw6", "libperl5.40", "libtraceevent1",
        "libtracefs1", "libunwind8", "libkmod2", "liblsof0", "libpci3",
        "libproc2-0", "libtirpc-common", "libtirpc3t64",
    ],
    "perf_tools": [
        "lm-sensors", "rt-tests", "pciutils", "pci.ids", "usbutils", "lsof",
    ],
    "ncurses_libs": ["libncurses6"],
    "unclassified_libs": [
        "libc-l10n", "libcap2-bin",
        "libcbor0.10", "libedit2", "libext2fs2t64", "libfdisk1",
        "libfido2-1", "libhugetlbfs0",
        "libjansson4", "libjemalloc2", "libjson-c5",
        "liblmdb0", "liblocale-gettext-perl", "liblockfile-bin",
        "libmagic-mgc", "libmagic1t64",
        "libnewt0.52", "libnss-systemd",
        "libpam-wtmpdb", "libpipeline1", "libpopt0", "libprotobuf-c1",
        "libslang2", "libss2", "libsystemd-shared", "libtasn1-6",
        "libtext-charwidth-perl", "libtext-iconv-perl",
        "libtext-wrapi18n-perl", "libuchardet0", "liburcu8t64",
        "libuv1t64", "libwtmpdb0",
    ],
    "network_tool_libs": [
        "systemd-timesyncd",
        "iputils-ping", "isc-dhcp-client", "iproute2", "ethtool",
        "wget", "curl", "net-tools", "iptables", "bridge-utils",
        "wpasupplicant", "iw", "traceroute", "netbase", "netcat-traditional",
        "nftables", "libnftables1", "libnftnl11", "libxtables12",
        "openssh-server", "openssh-client",
        "ca-certificates", "openssl",
        "libbpf1", "libfstrm0", "libgnutls30t64", "libmaxminddb0",
        "python3-certifi", "python3-chardet", "python3-charset-normalizer",
        "python3-idna", "python3-requests", "python3-urllib3",
        "bind9-dnsutils", "bind9-host",
        "dhcpcd-base", "inetutils-telnet",
    ],
    "unclassified_tools": [
        "systemd-sysv",
        "udev", "lshw", "file", "zstd",
        "parted", "fdisk", "dosfstools",
        "sudo", "keyutils", "gpg",
        "vim", "vim-common", "vim-tiny", "nano", "htop", "xterm",
        "patchelf",
        "mtd-utils", "mmc-utils", "hdparm", "kexec-tools",
        "psmisc", "lsb-release", "locales", "dmidecode",
        "e2fsprogs", "hdparm",
        "python3-apt", "python3-debconf", "python3-debian",
        "python3-debianbts", "python3-reportbug", "python-apt-common",
        "dbus-bin", "dbus-session-bus-common", "dbus-system-bus-common",
        "bzip2", "xz-utils", "cpio",
        "cron", "cron-daemon-common",
        "logrotate", "logsave", "wtmpdb",
        "man-db", "manpages", "groff-base", "debian-faq", "doc-debian",
        "wamerican",
        "debconf-i18n", "krb5-locales", "gettext-base", "media-types",
        "distro-info-data",
        "readline-common", "ncurses-term", "less", "whiptail", "libslang2",
        "adduser", "apt-listchanges", "apt-utils", "bash-completion",
        "bsdextrautils",
        "linux-sysctl-defaults", "reportbug", "sensible-utils", "ucf",
        "chromium",
    ],
}


def _load_machine_config(machine: str):
    """Load the machine config module for MACHINE."""
    if machine not in MACHINE_TO_CONFIG:
        valid = ", ".join(VALID_MACHINES)
        raise ValueError(
            f"Unknown machine: '{machine}'\n"
            f"Valid machines: {valid}"
        )
    config_name = MACHINE_TO_CONFIG[machine]
    try:
        module = importlib.import_module(f"machines.{config_name}")
    except ModuleNotFoundError as e:
        raise RuntimeError(
            f"Machine config module 'machines.{config_name}' not found: {e}"
        ) from e
    # Validate required exports
    for attr in ("SCENARIOS", "PKG_TO_LIB_CLASSES", "SCENARIO_TO_LIB_CLASSES"):
        if not hasattr(module, attr):
            raise RuntimeError(
                f"machines.{config_name} is missing required attribute: {attr}"
            )
    return module


def resolve(
    machine: str,
    scenario_names: list[str],
) -> tuple[list[str], list[str], list[str]]:
    """
    Returns (kernel_module_pkgs, nxp_app_pkgs, runtime_pkgs)
    """
    cfg = _load_machine_config(machine)

    # 1. Validate scenario names
    invalid = [s for s in scenario_names if s not in VALID_SCENARIOS]
    if invalid:
        raise ValueError(f"Invalid scenario(s): {', '.join(invalid)}")

    # 2. Union packages from selected scenarios
    selected_pkgs: set[str] = set()
    for name in scenario_names:
        selected_pkgs.update(cfg.SCENARIOS.get(name, []))

    if not selected_pkgs:
        raise ValueError(
            f"No package configuration for machine '{machine}' with scenario(s): "
            f"{', '.join(scenario_names)}. This board is not package-classified; "
            "use make board-rfs + make merge-apps instead."
        )

    # 3. Split kernel module packages and NXP app packages
    kernel_module_pkgs = sorted(selected_pkgs & KERNEL_MODULE_PKGS)
    nxp_app_pkgs      = sorted(selected_pkgs - KERNEL_MODULE_PKGS)

    # 4. Look up required lib classes via PKG_TO_LIB_CLASSES (top-level package -> class)
    needed_classes: set[str] = set()
    for pkg in selected_pkgs:
        needed_classes.update(cfg.PKG_TO_LIB_CLASSES.get(pkg, []))

    # 5. Add classes not traceable via top-level packages using SCENARIO_TO_LIB_CLASSES (scenario -> class)
    for name in scenario_names:
        needed_classes.update(cfg.SCENARIO_TO_LIB_CLASSES.get(name, []))

    # 6. Expand lib classes to concrete package names
    runtime_pkgs: set[str] = set()
    for cls in needed_classes:
        if cls not in LIB_CLASSES:
            raise RuntimeError(
                f"Unknown lib class '{cls}' referenced by machine '{machine}'. "
                f"Please add it to LIB_CLASSES in resolve_runtime_pkgs.py."
            )
        runtime_pkgs.update(LIB_CLASSES[cls])

    return kernel_module_pkgs, nxp_app_pkgs, sorted(runtime_pkgs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        formatter_class=argparse.RawTextHelpFormatter,
    )
    parser.add_argument(
        "-m", "--machine",
        required=True,
        metavar="MACHINE",
        help=(
            "target machine name, one of:\n"
            f"  {', '.join(VALID_MACHINES)}"
        ),
    )
    parser.add_argument(
        "-s", nargs="*",
        metavar="SCENARIO",
        help=(
            'select multiple SCENARIOs (must include "foundation"):\n'
            f'  {", ".join(VALID_SCENARIOS)}'
        ),
    )
    parser.add_argument(
        "--format", "-f",
        choices=["human", "shell"],
        default="human",
        help=(
            "output format:\n"
            "  human  - human-readable (default)\n"
            "  shell  - shell eval-able variable assignments\n"
            "           (KERNEL_MODULE_DEBS, NXP_APP_DEBS, RUNTIME_DEBS)"
        ),
    )
    args = parser.parse_args()

    if not args.s:
        parser.error('"-s" is required.')

    if args.machine not in MACHINE_TO_CONFIG:
        parser.error(
            f"invalid machine: '{args.machine}'\n"
            f"valid machines: {', '.join(VALID_MACHINES)}"
        )

    invalid_s = [s for s in args.s if s not in VALID_SCENARIOS]
    if invalid_s:
        parser.error(f"invalid scenario(s): {', '.join(invalid_s)}")

    kernel_module_pkgs, nxp_app_pkgs, runtime_pkgs = resolve(args.machine, args.s)

    if args.format == "shell":
        print(f'KERNEL_MODULE_DEBS="{" ".join(kernel_module_pkgs)}"')
        print(f'NXP_APP_DEBS="{" ".join(nxp_app_pkgs)}"')
        print(f'RUNTIME_DEBS="{" ".join(runtime_pkgs)}"')
    else:
        print(f"\nMachine : {args.machine}  "
              f"(config: machines/{MACHINE_TO_CONFIG[args.machine]}.py)")
        print(f"Scenarios: {', '.join(args.s)}\n")

        print(f"\n{len(kernel_module_pkgs)} kernel module deb packages:\n")
        for pkg in kernel_module_pkgs:
            print(f"  {pkg}")

        print(f"\n{len(nxp_app_pkgs)} NXP source-built app deb packages:\n")
        for pkg in nxp_app_pkgs:
            print(f"  {pkg}")

        print(f"\n{len(runtime_pkgs)} runtime packages from the official Debian repository:\n")
        for pkg in runtime_pkgs:
            print(f"  {pkg}")
