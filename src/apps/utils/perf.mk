# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# perf is built from the kernel source tree (tools/perf), not a package source.
#
# Yocto-like model: build against the read-only base sysroot and install only
# into this recipe's own pkgroot (Yocto ${D}). The base sysroot is never
# modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,perf,apps/utils))

perf:
	@$(call fbprint_b,"kernel tools/perf")
	 $(call pkg_check_sysroot,perf)
	 $(call pkg_prepare_build,perf)
	 cd $(PKGDIR)/linux
	 $(MAKE) tools/perf -C $(KERNEL_PATH) O=$(KOUTDIR) \
		CROSS_COMPILE=$(CROSS_COMPILE) \
		EXTRA_CFLAGS="--sysroot=$(perf_SYSROOT) -I$(perf_SYSROOT)/usr/include" \
		LDFLAGS="--sysroot=$(perf_SYSROOT) -L$(perf_SYSROOT)/usr/lib -L$(perf_SYSROOT)/lib/aarch64-linux-gnu \
		-L$(perf_SYSROOT)/usr/lib/aarch64-linux-gnu" \
		$(LOG_MUTE)
	 mkdir -p $(perf_PKGROOT)/usr/bin/
	 cp -f $(KOUTDIR)/tools/perf/perf $(perf_PKGROOT)/usr/bin/
	 $(call fbprint_d,"kernel tools/perf")
