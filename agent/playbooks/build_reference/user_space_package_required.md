# NXP Board User-Space Package Reference

> Lists the packages to install in Debian user space for each technology, by board.
> - **Only packages directly installable with `apt install` from the Debian trixie main repository are listed.**
> - "None" means no package is specified here; the technology may be unsupported on that board or its packages may be installed in another step.
> - Only generic **user-space** packages are listed; kernel drivers, board firmware, and closed-source NXP SDK components (e.g. GenAVB binaries, eIQ, CST, CAAM drivers) are out of scope and must be deployed with the respective BSP.
> - `Kernel dependencies` lists the CONFIG_* options required by the feature.


---

## Real-Time System (PREEMPT_RT / Real-time Kernel / Jailhouse / BareMetal / FreeRTOS / Zephyr / RPMSG)
- **i.MX 8M Plus / i.MX 93**: `stress-ng, u-boot-tools` *(rt-tests is included in the base system)*
- **i.MX 943 / i.MX 95**: `stress-ng, u-boot-tools`
- **i.MX 91**: `stress-ng, u-boot-tools`
- **LS1028A / LS1043A**: `stress-ng, u-boot-tools`
- **LS1046A / LX2160A**: `stress-ng, u-boot-tools`

Kernel dependencies:

```text
CONFIG_EXPERT=y
CONFIG_PREEMPT_RT=y
```



## Industrial Protocol - EtherCAT (IGH / SOEM / CODESYS)
- **All boards**: None *(EtherCAT MainDevice is provided by ethercat-igh, and SOEM/CODESYS likewise; none are apt packages and require separate deployment; ethtool is included in the Debian base system)*

---

## Industrial Protocol - OPC UA (open62541)
- **All boards**: `libopen62541-1.4` *(libmbedcrypto16 / libmbedx509-7 are dependencies; apt install pulls them automatically)*

---

## Industrial Protocol - OPC UA PubSub over TSN
- **i.MX 8M Plus / i.MX 93 / i.MX 95**: `build-essential, cmake, libmbedtls-dev` *(PubSub + UADP must be built from source; only build dependencies are listed here)*
- **LS1028A**: `build-essential, cmake, libmbedtls-dev` *(PubSub + UADP must be built from source; only build dependencies are listed here)*
- **other boards**: None

---

## Industrial Protocol - Profinet (p-net)
- **All boards**: build-essential cmake libcap-dev *(Profinet Device Stack is provided by p-net and built from source, not an apt package; ethtool / iproute2 are included in the base system)*

---

## Industrial Protocol - Modbus (RTU / TCP)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95**: `mbpoll` *(supports RTU + TCP)*
- **LS1043A / LS1046A / LX2160A**: `mbpoll` *(Modbus-TCP only)*
- **LS1028A / i.MX 91**: None

---

## Industrial Protocol - CAN / CANopen / FlexCAN
- **i.MX 943**: `can-utils, libsocketcan2` *(CANopen stacks such as canopennode/lely-canopen must be built from source; no standard apt package)*
- **other boards**: None

---

## Industrial Protocol - MQTT (Broker / TLS / EMQX)
- **All boards (i.MX 8M Plus / 93 / 943 / 95 / 91 / LS1028A / LS1043A / LS1046A / LX2160A)**: `mosquitto, mosquitto-clients` *(openssl / ca-certificates are included in the base system)*

---

## Industrial Protocol - Node-RED
- **All boards**: `nodejs, npm` *(node-red and node-red-contrib-* have no Debian packages; install nodejs/npm first, then install globally with npm, not apt)*

---

## Digital Encoder (BiSS / EnDat 2.2 / EnDat 3.0 / HIPERFACE DSL / Nikon / Tamagawa)
- **i.MX 943 / i.MX 95**: `spi-tools` *(encoder drivers and userspace demos are provided by the NXP BSP, not apt; i2c-tools is included in the base system)*
- **other boards**: None

---

## Multicore Framework (RPMSG / VirtIO / SOEM on A-Core RTOS)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95**: `u-boot-tools` *(loads M-Core firmware; rpmsg-lite userspace and VirtIO modules are provided by the BSP, no apt package)*
- **other boards**: None

---

## Multi-SoC Framework - NETC Switch (DSA / Bridge / PTP / TSN on Switch / HSR)
- **i.MX 93 / i.MX 95 / i.MX 91**: None *(iproute2 / bridge-utils / ethtool / linuxptp are packages are provided by NXP BSP)*
- **other boards**: None

---

## Networking - VLAN / QinQ
- **All boards**: None *(iproute2 / vlan / bridge-utils are included in the base system)*

---

## Networking - CEETM
- **LS1043A / LS1046A / LX2160A**: None *(vlan is included in the base system)*
- **other boards**: None

---

## Networking - Security (iptables / nftables / firewalld)
- **All boards**: `firewalld` *(iptables / nftables are included in the base system)*

---

## Networking - VPN (IPSec / OpenVPN / WireGuard)
- **All boards**: `wireguard-tools` for WireGuard. No package in other scenarios.

Kernel dependencies:

```text
CONFIG_WIREGUARD=y
CONFIG_XFRM_USER=y
CONFIG_INET_ESP=y
```

---

## Networking - Wi-Fi (STA / AP / WPA/WPA2/WPA3)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95 / i.MX 91**: `iw, wireless-tools, wpasupplicant, hostapd, dnsmasq, rfkill`
- **LS1028A / LS1043A / LS1046A / LX2160A**: None

---

## Networking - Bluetooth (BLE / GATT / Mesh)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95 / i.MX 91**: `bluez-tools`
- **LS1028A / LS1043A / LS1046A / LX2160A**: None

---

## IEEE 1588 / PTP (Boundary / Transparent / Ordinary Clock)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95**: None
- **LS1028A / LS1043A / LS1046A / LX2160A**: None
- **i.MX 91**: None

---

## Security - Secure Boot / Signing
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95 / i.MX 91**: `u-boot-tools` *(HABv4/AHAB; openssl is included in the base system; CST is a closed-source NXP tool that must be deployed separately, not via apt)*
- **LS1028A / LS1043A / LS1046A / LX2160A**: `u-boot-tools` *(Chain of Trust; openssl is included in the base system)*

---

## Security - TrustZone / OP-TEE
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95 / i.MX 91**: `tee-supplicant` *(optee-client, optee-test are preinstalled in the rootfs)*
- **LS1028A / LS1043A / LS1046A / LX2160A**: None

---

## Security - Crypto / Key Management / TLS
- **All boards**: `libmbedtls21, libmbedcrypto16, libmbedx509-7, p11-kit, softhsm2, opensc, tpm2-tools` *(openssl is included in the base system)*

---

## Security - Audit / Logging
- **All boards**: `auditd, audispd-plugins, rsyslog` *(logrotate is included in the base system)*

---

## System Architecture - OTA (RAUC / SWUpdate / Mender / A/B)
- **All boards**: `rauc`

---

## System Architecture - Filesystem (OverlayFS / Read-only rootfs)
- **All boards**: `overlayroot` *(systemd / overlayfs are included in the base system)*

---

## System Architecture - Boot / Power / Thermal / Watchdog
- **All boards**: `powertop, fancontrol, watchdog` *(systemd, including systemd-analyze, and lm-sensors are included in the base system)*

---

## Container - Docker or Podman

- **All boards**: `docker.io` for Docker. `podman` for Podman.

Kernel dependencies:

```text
CONFIG_NF_NAT=y
CONFIG_NETFILTER_XTABLES_LEGACY=y
CONFIG_IP_NF_IPTABLES_LEGACY=y
CONFIG_IP_NF_FILTER=y
CONFIG_IP_NF_MANGLE=y
CONFIG_IP_NF_NAT=y
CONFIG_IP_NF_TARGET_MASQUERADE=y
CONFIG_IP6_NF_IPTABLES=y
CONFIG_IP6_NF_IPTABLES_LEGACY=y
CONFIG_IP6_NF_FILTER=y
CONFIG_IP6_NF_MANGLE=y
CONFIG_IP6_NF_NAT=y
CONFIG_IP6_NF_TARGET_MASQUERADE=y
CONFIG_NFT_FIB_IPV4=y
CONFIG_NFT_FIB_IPV6=y
CONFIG_NFT_FIB=y
CONFIG_NFT_FIB_INET=y
CONFIG_NF_REJECT=y
CONFIG_NFT_REJECT=y
CONFIG_NFT_REJECT_INET=y
CONFIG_NFT_REJECT_IPV4=y
CONFIG_NFT_REJECT_IPV6=y
CONFIG_NET=y
CONFIG_FIB_RULES=y
```

---

## Container - LXC / LXD
- **LS1028A / LS1043A / LS1046A / LX2160A**: `libvirt-daemon-system, liblxc-common, lxc`

---

## Virtualization - Hypervisor (KVM / QEMU)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95 / LS1028A / LS1043A / LS1046A / LX2160A**: `qemu-system-arm`
- **i.MX 91**: None

---

## AI / Multimedia - Camera (V4L2 / MIPI-CSI / ISP / USB / GStreamer)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95 / i.MX 91**: None *(libcamera-imx* and the NXP GStreamer base/good/bad packages are provided by NXP BSP; deploy separately, not via apt)*
- **LS series**: None

---

## AI / Multimedia - Display (DRM / KMS / Weston / Wayland)
- **i.MX 8M Plus / i.MX 93 / i.MX 943 / i.MX 95 / i.MX 91**: None *(The relevant packages have been provided by NXP BSP)*
- **LS series**: None

---

## AI / Multimedia - Video Codec (H.264 / H.265 VPU)
- **i.MX 8M Plus / i.MX 95**: `gstreamer1.0-libav` *(gst-plugins-bad, imx-vpu-hantro, and gstreamer1.0-imx are NXP BSP components; deploy separately, not via apt)*
- **other boards**: None

---
