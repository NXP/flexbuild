# Layerscape Linux Kernel Config Files

This document describes the Layerscape kernel configuration files (`.config` fragments) used in Flexbuild, including their target platforms, purpose, and usage notes.

## arm64-dpaa1-caam-qi.config

**Platform:** LS1043, LS1046

A kernel enhancement config targeting the Layerscape DPAA1/CAAM-QI crypto path. It enables the CAAM Job Ring, the CAAM Queue Interface Crypto API, hash/PKC/RNG, SM3/GCM, and the crypto selftest/benchmark/test modules, making it convenient to validate and use CAAM-QI based hardware crypto acceleration.

## arm64-dpaa1-custom.config

**Platform:** LS1043, LS1046

A comprehensive kernel enhancement config for Layerscape DPAA1/QorIQ platforms. It enables DPAA1 jumbo frame and 1588/PTP, QDMA/eDMA/CAAM acceleration, UBI/UBIFS/JFFS2, bonding/LXC, PCIe NICs/NVMe, kexec/kdump, GPIO/RTC/audio/ENETC, QorIQ cpuidle/cpufreq/thermal, as well as tracing/debug/performance-test capabilities, making it convenient for platform bring-up, functional validation, and network/system debugging.

**Notes:** A comprehensive DPAA1 Ethernet enhancement config. Typical use case: new board bring-up / BSP functional validation, turning on a large set of commonly used peripherals and debug capabilities at once. Intended for a development-stage kernel.

## arm64-dpaa1-module.config

**Platform:** LS1043, LS1046

A modular networking and acceleration config for the Layerscape DPAA1 platform. It builds the DPAA1 SDK Ethernet driver as a module, enables offline/advanced DPAA driver support, disables DPAA1 PTP/1588, and turns on CAAM crypto, crypto selftest/benchmark, QDMA/eDMA, and DMA test capabilities, making it convenient for modular loading, crypto/DMA validation, and DPAA1 functional debugging.

**Notes:** Modular DPAA1 SDK driver + CAAM/DMA. Compared with `arm64-dpaa1-upstream-module.config`, this config file uses the drivers maintained by NXP.

## arm64-dpaa1-upstream-module.config

**Platform:** LS1043, LS1046

Used to build the upstream DPAA1 Ethernet driver (`CONFIG_FSL_DPAA_ETH`) as a loadable module.

**Notes:** Must be layered on top of `arm64-dpaa1-upstream-module.config` and built as a module. It only switches the upstream DPAA1 Ethernet driver to a module, but does not enable the underlying base dependencies.

## arm64-dpaa1-upstream.config

**Platform:** LS1043, LS1046

Disables the SDK DPAA1/FMan/DPA, enables the upstream DPAA/FMan/DPAA Ethernet, and turns on XDP/BPF, bonding, jumbo, PTP, bridge/VLAN, and SMMU.

**Notes:** DPAA1 upstream Ethernet (merged into the mainline Linux tree).

## arm64-dpaa2-caam-qi.config

**Platform:** LX2160

Used to enable crypto selftest/test/benchmark, the CAAM base driver, and `CONFIG_CRYPTO_DEV_FSL_DPAA2_CAAM`, while disabling the legacy CAAM Job Ring path (`CONFIG_CRYPTO_DEV_FSL_CAAM_JR=n`), making it convenient to validate DPAA2 queue-interface hardware crypto capabilities.

## arm64-dpaa2-custom.config

**Platform:** LX2160

A kernel enhancement config for the Layerscape DPAA2 platform. It centrally enables DPAA2 Ethernet/CEETM QoS, PTP/1588, QDMA, CAAM, security acceleration, PCIe NICs, CAN/FlexCAN, storage file systems, and debug and performance-test capabilities, making it convenient for platform bring-up, functional validation, and network performance tuning.

**Notes:** A comprehensive DPAA2 Ethernet enhancement config. Typical use case: new board bring-up / BSP functional validation, turning on a large set of commonly used peripherals and debug capabilities at once. Intended for a development-stage kernel.

## arm64-dpaa2-mqprio.config

**Platform:** LX2160

A kernel config fragment for Layerscape DPAA2 network QoS / multi-queue priority scheduling. It enables the Linux traffic control `mqprio`, `tbf`, ingress, U32/cgroup classifier, skbedit, and FIFO, plus cgroup net classid support, but does not enable DPAA/DPAA2 CEETM. Suitable for validating software/generic-tc based multi-queue priority mapping, rate limiting, and cgroup traffic classification capabilities.

**Notes:** It does not enable the DPAA2 Ethernet base driver and should be layered on top of a DPAA2 base or `arm64-dpaa2-custom.config`.

## arm64-enect-tsn.config

**Platform:** LS1028 (LX1028)

A kernel enhancement config for the ENETC/Felix switch TSN platform. It enables the Linux traffic control scheduling/classification/action, CBS/Qbv taprio, the TSN framework, ENETC PTP/hardware timestamping/TSN, Felix/Ocelot switch TSN/PTP, bonding, pktgen, and USB NIC support, making it convenient to validate ENETC-based TSN, PTP, layer-2 switching, and network scheduling capabilities.

## arm64-enetc-custom.config

**Platform:** LS1028A (LX1028)

A comprehensive kernel enhancement config for the Layerscape/LS1028A ENETC platform. It enables ENETC/ENETC VF/MDIO, Ocelot switch, PTP/1588, bonding, USB/PCIe NICs, FlexCAN, QDMA/eDMA/CAAM, UBI/UBIFS/JFFS2, audio, QorIQ cpuidle/cpufreq/thermal, kexec/kdump, LXC, tracing/debug, and network debugging capabilities, making it convenient for ENETC platform bring-up, functional validation, peripheral testing, and network performance tuning.

**Notes:** A comprehensive LS1028A ENETC platform enhancement config. Typical use case: new board bring-up / BSP functional validation, turning on a large set of commonly used peripherals and debug capabilities at once. Intended for a development-stage kernel.

## arm64-enetc-vf-module.config

**Platform:** LS1028A (LX1028)

A comprehensive enhancement config for the Layerscape/LS1028A ENETC platform. It enables ENETC PF/MDIO and builds the ENETC VF as a module, while turning on QorIQ power/thermal, UBI/UBIFS/JFFS2, bonding, PCIe/USB NICs, NVMe, CAAM/QDMA/eDMA, audio, kexec/kdump, tracing/debug, and other capabilities, making it convenient to validate ENETC virtual-function modular loading, platform bring-up, peripheral testing, and network debugging.

## arm64_dpaa1_ceetm.config

**Platform:** LS1043, LS1046

A CEETM (Customer Edge Egress Traffic Management) / QoS config fragment for the Layerscape DPAA1 platform. It enables DPAA1/QMan egress hierarchical scheduling and traffic shaping, and turns on Linux traffic control ingress, classifier/action, U32/ematch/skbedit support, making it convenient to validate and configure port QoS, queue scheduling, rate limiting/shaping, and congestion control.

**Notes:** It does not fully enable the DPAA1/FMan/Ethernet base and should be layered on top of a DPAA1 base or `arm64-dpaa1-custom.config`.

## arm64_dpaa2_ceetm.config

**Platform:** LX2160

A CEETM (Customer Edge Egress Traffic Management) / QoS config fragment for the Layerscape DPAA2 platform. It enables DPAA2 Ethernet hardware egress traffic management, and turns on Linux traffic control egress/ingress, U32 classifier, ematch, skbedit, and FIFO qdisc support, making it convenient to configure and validate DPAA2 port queue scheduling, priority mapping, traffic shaping, and congestion/egress QoS capabilities.

**Notes:** It does not include the full DPAA2 platform/network base and should be layered on top of a DPAA2 base or `arm64-dpaa2-custom.config`.

## arm64_enetc_performance.config

**Platform:** LS1028A (LX1028)

A network performance optimization config fragment for the Layerscape ENETC platform. It switches the kernel to `PREEMPT_NONE` and inline lock operations, and disables netfilter, CPUFreq, NET_INGRESS, and ENETC/Felix PTP clock and other features that may affect throughput/latency stability, while keeping CAAM Job Ring crypto capability, so as to conduct near-peak throughput and low-overhead data-plane performance testing.

**Notes:** For LS1028A ENETC platform port performance testing. It does not enable base functions such as `CONFIG_FSL_ENETC`, so it must be layered on top of an existing ENETC base, e.g. `arm64-enetc-custom.config`.

## arm64_performance-dpaa1-caam-qi.config

**Platform:** LS1043, LS1046

A CAAM-QI performance-test config fragment for the Layerscape DPAA1 platform. It disables netfilter and CPUFreq to reduce network/frequency-scaling overhead, and enables the CAAM Job Ring, CAAM Queue Interface Crypto API, hash/PKC/RNG, and GCM support, making it convenient to evaluate the performance of the DPAA1 CAAM-QI hardware crypto path.

**Notes:** DPAA1 CAAM-QI crypto performance testing.

## arm64_performance-dpaa2-caam-qi.config

**Platform:** LX2160

A CAAM/DPSECI crypto performance-test config fragment for the Layerscape DPAA2 platform. It disables netfilter and CPUFreq to reduce performance interference, disables the CAAM Job Ring, and enables the DPAA2 CAAM queue-interface path, making it convenient to evaluate the throughput and performance of the DPAA2 hardware crypto data plane.

**Notes:** DPAA2 CAAM/DPSECI crypto performance testing.

## arm64_performance.config

**Platform:** Generic ARM64

A streamlined config fragment for ARM64 network performance testing. It disables netfilter and CPUFreq to reduce protocol-stack and frequency-scaling interference, while enabling PCIe NIC drivers such as Intel 82599/X710 and NVMe support, making it convenient to evaluate throughput performance with external high-speed NICs and storage scenarios.

**Notes:** Generic ARM64 + external Intel PCIe NIC / NVMe performance testing.

## arm64_performance_sec_jr.config

**Platform:** Generic ARM64 / Layerscape

A CAAM Job Ring crypto and high-speed I/O config fragment for ARM64/Layerscape performance testing. It disables netfilter, CPUFreq, and QorIQ thermal to reduce DPDK/throughput-test interference, while enabling Intel 82599/X710 PCIe NICs, NVMe, and the CAAM Job Ring Crypto API/Hash/PKC/RNG/user-space crypto interface, making it convenient to evaluate high-speed network and SEC JR hardware crypto path performance.

**Notes:** Suitable for DPDK/throughput testing combined with SEC JR crypto validation.
