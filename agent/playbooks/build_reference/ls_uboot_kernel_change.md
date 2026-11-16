# Layerscape U-Boot and Kernel Configuration Reference

> **Scope**: Applies to Layerscape (`ls*`) only. IMX boards use the default kernel/U-Boot configuration and are out of scope. Secure Boot automation is not supported in this release. MAC address setup is a manual U-Boot procedure, not a build-time change.

## U-Boot changes

### U-Boot DTB Override

> **Default (flexbuild SDK kernel, the standard path of this project's build flow)**:
> The SDK matches the DTB automatically. **Do not modify any U-Boot environment variable; skip this section.**
>
> **Trigger condition (exception)**: only when the customer explicitly requires an **upstream Linux kernel**
> (not the flexbuild default kernel, e.g. a self-built mainline/LTS kernel) must the DTB be overridden
> manually in U-Boot; otherwise the SDK-specific DTB is loaded and boot fails.

If triggered, run at the U-Boot prompt:

```
setenv fdtfile <dtb-filename>
saveenv
```

Select the `<dtb-filename>` for the board:

| Board      | fdtfile value               |
| ---------- | --------------------------- |
| ls1028ardb | `fsl-ls1028a-rdb.dtb`       |
| ls1043ardb | `fsl-ls1043a-rdb.dtb`       |
| ls1046ardb | `fsl-ls1046a-rdb.dtb`       |
| lx2160ardb | `fsl-lx2160a-rdb.dtb`       |

### DPDK

> **Trigger condition**: the customer explicitly requires the DPDK data plane.
> **Kernel config**: no changes needed — the LSDK defconfig for each platform is sufficient; only overlay the platform-specific `xxx-custom.config` (see kernel section): LS1028A → `arm64-enetc-custom.config`, LS1043/LS1046 → `arm64-dpaa1-custom.config`, LX2160A → `arm64-dpaa2-custom.config`.
> **Default**: when DPDK is not used, **none of the U-Boot env settings below are needed; skip this section.**

#### LS1028A

```
setenv othbootargs console=ttyS0,115200 earlycon=uart8250,mmio,0x21c0500 video=1920x1080-32@60 cma=256M ramdisk_size=10000000 isolcpus=1
setenv fdtfile fsl-ls1028a-rdb-dpdk.dtb
saveenv
```

- `cma=256M`: reserve contiguous memory for DPDK / video
- `isolcpus=1`: isolate CPU1 from the scheduler for exclusive use by the DPDK PMD
- `fdtfile`: DPDK requires a dedicated DTB (different from the default DTB)

#### LX2160A

```
setenv othbootargs console=ttyAMA0,115200 earlycon=pl011,mmio32,0x21c0000 ramdisk_size=0x20000000 pci=pcie_bus_perf default_hugepagesz=1024m hugepagesz=1024m hugepages=8 isolcpus=1-15 nmi_watchdog=0 rcupdate.rcu_cpu_stall_suppress=1
saveenv
```

- `default_hugepagesz=1024m hugepagesz=1024m hugepages=8`: reserve 8 × 1 GiB huge pages (8 GiB total) for the DPDK mempool
- `isolcpus=1-15`: CPU0 for the system; CPU1-15 isolated for DPDK workers
- `pci=pcie_bus_perf`: PCIe performance mode
- `nmi_watchdog=0 rcupdate.rcu_cpu_stall_suppress=1`: suppress warnings about long occupation of isolated CPUs and avoid RCU stall messages

#### LS1043A

```
setenv othbootargs console=ttyS0,115200 ramdisk_size=0x10000000 bportals=s0 qportals=s0 isolcpus=1-3 default_hugepagesz=2MB hugepagesz=2MB hugepages=448 nmi_watchdog=0 rcupdate.rcu_cpu_stall_suppress=1
setenv fdtfile fsl-ls1043a-rdb-usdpaa.dtb
saveenv
```

- `bportals=s0 qportals=s0`: assign DPAA1 BMan/QMan portals to shared for usdpaa user space
- `hugepages=448` (2 MiB × 448 ≈ 896 MiB): common huge page setup for DPAA1
- `isolcpus=1-3`: dedicate three cores to DPDK
- `fdtfile`: use `fsl-ls1043a-rdb-usdpaa.dtb`

#### LS1046A

```
setenv othbootargs console=ttyS0,115200 ramdisk_size=0x10000000 bportals=s0 qportals=s0 isolcpus=1-3 default_hugepagesz=2MB hugepagesz=2MB hugepages=448 nmi_watchdog=0 rcupdate.rcu_cpu_stall_suppress=1
setenv fdtfile fsl-ls1046a-rdb-usdpaa.dtb
saveenv
```

- `bportals=s0 qportals=s0`: assign DPAA1 BMan/QMan portals to shared for usdpaa user space
- `hugepages=448` (2 MiB × 448 ≈ 896 MiB): common huge page setup for DPAA1
- `isolcpus=1-3`: dedicate three cores to DPDK
- `fdtfile`: use `fsl-ls1046a-rdb-usdpaa.dtb`

### Secure Boot

Automated build configuration for Secure Boot is not supported in this release.


## Kernel extra configs

KVM options are enabled by default; no special overlay file is needed.

The configs below are overlaid on top of defconfig and lsdk.config. Select only the optional configs required by the target use case and respect the order. Rows marked "overlay on xxx" can be used together with their base config; all other configs are mutually exclusive — choose one at a time. When combining a base config with an overlay, list the base config first.

| Config file                            | Notes                                                        | Purpose                                                      |
| -------------------------------------- | ------------------------------------------------------------ | ------------------------------------------------------------ |
| arm64-dpaa1-caam-qi.config             |                                                              | LS1043, LS1046: kernel enhancements for the Layerscape DPAA1/CAAM-QI crypto path. Enables the CAAM Queue Interface (QI) Crypto API, hash/PKC/RNG, SM3/GCM, and crypto selftest/benchmark/test modules, and disables the CAAM Job Ring (`CAAM_JR=n`) to validate CAAM-QI hardware crypto acceleration. |
| arm64-dpaa1-custom.config              | Comprehensive DPAA1 Ethernet enhancement. Use cases: new-board bring-up, BSP validation, development kernels (enables many common peripherals and debug features); recommended base for DPDK data-plane scenarios. | LS1043, LS1046: comprehensive kernel enhancements for Layerscape DPAA1/QorIQ. Enables DPAA1 jumbo frames and 1588/PTP, QDMA/eDMA/CAAM Job Ring (JR) acceleration, UBI/UBIFS/JFFS2, bonding/LXC, PCIe NIC/NVMe, kexec/kdump, GPIO/RTC/audio/ENETC, QorIQ cpuidle/cpufreq/thermal, and tracing/debug/performance testing for bring-up, validation, and network/system debugging. |
| arm64-dpaa1-module.config              | Modular DPAA1 SDK drivers + CAAM/DMA. Unlike arm64-dpaa1-upstream-module.config, this uses NXP-maintained drivers. | LS1043, LS1046: modular networking/acceleration for DPAA1. Builds the DPAA1 SDK Ethernet driver as modules, enables offline/advanced DPAA driver support, disables DPAA1 PTP/1588, and enables CAAM Job Ring (JR) crypto, crypto selftest/benchmark, QDMA/eDMA, and DMA tests for modular loading, crypto/DMA validation, and DPAA1 debugging. |
| arm64-dpaa1-upstream-module.config     | Does not enable the DPAA1 Ethernet base dependencies, so overlay it on arm64-dpaa1-upstream-module.config. | LS1043, LS1046: builds the upstream DPAA1 Ethernet driver `CONFIG_FSL_DPAA_ETH` as a loadable module. |
| arm64-dpaa1-upstream.config            | DPAA1 upstream Ethernet (merged into the Linux mainline)     | LS1043, LS1046: disables SDK DPAA1/FMan/DPA, enables upstream DPAA/FMan/DPAA Ethernet, and enables XDP/BPF, bonding, jumbo, PTP, bridge/VLAN, SMMU |
| arm64-dpaa2-caam-qi.config             |                                                              | LX2160: enables crypto selftest/test/benchmark, the CAAM base driver, and `CONFIG_CRYPTO_DEV_FSL_DPAA2_CAAM`; disables the legacy CAAM Job Ring path (`CONFIG_CRYPTO_DEV_FSL_CAAM_JR=n`) to validate DPAA2 queue-interface hardware crypto. |
| arm64-dpaa2-custom.config              | Comprehensive DPAA2 Ethernet enhancement. Use cases: new-board bring-up, BSP validation, development kernels (enables many common peripherals and debug features); recommended base for DPDK data-plane scenarios. | LX2160: kernel enhancements for Layerscape DPAA2. Enables DPAA2 Ethernet/CEETM QoS, PTP/1588, QDMA, CAAM Job Ring (JR), security acceleration, PCIe NIC, CAN/FlexCAN, storage filesystems, and debug/performance testing for bring-up, validation, and network tuning. |
| arm64-dpaa2-mqprio.config              | Does not enable the DPAA2 Ethernet base driver; overlay on a DPAA2 base or `arm64-dpaa2-custom.config`. | LX2160: kernel config fragment for DPAA2 QoS/multi-queue priority scheduling. Enables Linux tc `mqprio`, `tbf`, ingress, U32/cgroup classifiers, skbedit, FIFO, and cgroup net classid, but not DPAA/DPAA2 CEETM; suitable for software/generic tc multi-queue priority mapping, rate limiting, and cgroup traffic classification. |
| arm64-enect-tsn.config                 |                                                              | LS1028A: kernel enhancements for ENETC/Felix switch TSN. Enables Linux tc scheduling/classification/actions, CBS/Qbv taprio, the TSN framework, ENETC PTP/hardware timestamping/TSN, Felix/Ocelot switch TSN/PTP, bonding, pktgen, and USB NIC support for ENETC-based TSN, PTP, L2 switching, and traffic scheduling validation. |
| arm64-enetc-custom.config              | Comprehensive LS1028A ENETC enhancement. Use cases: new-board bring-up, BSP validation, development kernels (enables many common peripherals and debug features). | LS1028A: comprehensive kernel enhancements for Layerscape/LS1028A ENETC. Enables ENETC/ENETC VF/MDIO, Ocelot switch, PTP/1588, bonding, USB/PCIe NIC, FlexCAN, QDMA/eDMA/CAAM JR, UBI/UBIFS/JFFS2, audio, QorIQ cpuidle/cpufreq/thermal, kexec/kdump, LXC, tracing/debug, and network debugging. |
| arm64-enetc-vf-module.config           |                                                              | LS1028A: comprehensive LS1028A ENETC config. Enables ENETC PF/MDIO and builds ENETC VF as a module; also enables QorIQ power/thermal, UBI/UBIFS/JFFS2, bonding, PCIe/USB NIC, NVMe, CAAM JR/QDMA/eDMA, audio, kexec/kdump, and tracing/debug for modular VF loading, bring-up, peripheral tests, and network debugging. |
| arm64_dpaa1_ceetm.config               | Does not fully enable the DPAA1/FMan/Ethernet base; overlay on a DPAA1 base or arm64-dpaa1-custom.config. | LS1043, LS1046: **CEETM (Customer Edge Egress Traffic Management)/QoS** fragment for DPAA1. Enables DPAA1/QMan egress hierarchical scheduling and shaping, plus Linux tc ingress, classifier/action, U32/ematch/skbedit for QoS, queue scheduling, rate limiting, and congestion control validation. |
| arm64_dpaa2_ceetm.config               | Does not include the full DPAA2 platform/network base; overlay on a DPAA2 base or arm64-dpaa2-custom.config. | LX2160: **CEETM (Customer Edge Egress Traffic Management)/QoS** fragment for DPAA2. Enables DPAA2 Ethernet hardware egress traffic management and Linux tc egress/ingress, U32 classifier, ematch, skbedit, and FIFO qdisc for queue scheduling, priority mapping, shaping, and egress QoS validation. |
| arm64_enetc_performance.config         | LS1028A ENETC network performance testing. Does not enable base features such as CONFIG_FSL_ENETC; overlay on an existing ENETC base, e.g. arm64-enetc-custom.config. | LS1028A: network performance tuning fragment for ENETC. Switches the kernel to `PREEMPT_NONE`, inlines locking, disables netfilter, CPUFreq, NET_INGRESS, and ENETC/Felix PTP clock (which can affect throughput/latency stability), and keeps CAAM Job Ring crypto for extreme-throughput, low-overhead data-plane tests. |
| arm64_performance-dpaa1-caam-qi.config | DPAA1 CAAM-QI crypto performance test                      | LS1043, LS1046: CAAM-QI performance fragment for DPAA1. Disables netfilter and CPUFreq to reduce overhead, enables CAAM QI Crypto API, hash/PKC/RNG, and GCM, and disables CAAM Job Ring (`CAAM_JR=n`) to evaluate DPAA1 CAAM-QI hardware crypto performance. |
| arm64_performance-dpaa2-caam-qi.config | DPAA2 CAAM/DPSECI crypto performance test                    | LX2160: CAAM/DPSECI performance fragment for DPAA2. Disables netfilter and CPUFreq to reduce interference, disables CAAM Job Ring (`CAAM_JR=n`), and enables the DPAA2 CAAM queue-interface path (`CONFIG_CRYPTO_DEV_FSL_DPAA2_CAAM`) to evaluate DPAA2 hardware crypto throughput/performance. |
| arm64_performance.config               | Generic ARM64 + external Intel PCIe NIC / NVMe performance test | Minimal ARM64 network performance fragment. Disables netfilter and CPUFreq to reduce stack/frequency-scaling interference, and enables Intel 82599/X710 PCIe NIC drivers and NVMe for throughput evaluation with external high-speed NICs and storage. |
| arm64_performance_sec_jr.config        | Throughput/performance test with SEC JR crypto validation; overlay on xxx-custom.config. | ARM64/Layerscape performance-test fragment for CAAM Job Ring crypto and high-speed I/O. Disables netfilter, CPUFreq, and QorIQ thermal to reduce DPDK/throughput-test interference, and enables Intel 82599/X710 PCIe NICs, NVMe, and CAAM JR Crypto API/Hash/PKC/RNG/user-space crypto interfaces to evaluate high-speed networking and SEC JR hardware crypto performance. |

## MAC Address (ls1028ardb / ls1043ardb / ls1046ardb)

> **Manual boot-time guidance only; not a build-time change.**

These boards do not ship with `ethaddr` pre-configured in U-Boot. Set the addresses
at the U-Boot prompt before first boot, then save:

```
=> setenv ethaddr  XX:XX:XX:XX:XX:00
=> setenv eth1addr XX:XX:XX:XX:XX:01
=> setenv eth2addr XX:XX:XX:XX:XX:02
=> setenv eth3addr XX:XX:XX:XX:XX:03
=> setenv eth4addr XX:XX:XX:XX:XX:04
=> setenv eth5addr XX:XX:XX:XX:XX:05
=> setenv eth6addr XX:XX:XX:XX:XX:06
=> setenv eth7addr XX:XX:XX:XX:XX:07
=> saveenv
```

Re-flashing the SD card erases the env partition; repeat after every re-flash.

