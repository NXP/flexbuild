# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# perf is built from the kernel source tree (tools/perf), not a package source.
#
# Yocto-like model: build against the read-only base sysroot and install only
# into this recipe's own pkgroot (Yocto ${D}). The base sysroot is never
# modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,perf,apps/utils))

# IMPORTANT: the target sysroot flags (--sysroot, -I, -L for aarch64) must NOT
# be passed via a global EXTRA_CFLAGS/LDFLAGS make override. perf builds a host
# bootstrap of libbpf/bpftool with the native compiler (HOSTCC). A global
# override would leak --sysroot into that host build, forcing the x86_64 host
# gcc to use aarch64 headers, which fails (e.g. "invalid use of undefined type
# 'struct pt_regs'" in usdt.c). Instead we bake the sysroot into the TARGET
# cross compiler (CC/CXX/LD) only, leaving HOSTCC untouched.
#
# DWARF support (unwinding / source line resolution) is enabled by making sure
# libdw (elfutils) and libunwind from the sysroot are detected. NO_LIBDW/NO_DWARF
# are left unset so perf's feature detection turns DWARF on automatically.
perf:
	@$(call fbprint_b,"kernel tools/perf")
	 $(call pkg_make_sysroot,perf)
	 $(call pkg_prepare_build,perf)
	 cd $(PKGDIR)/linux
	 $(MAKE) tools/perf -C $(KERNEL_PATH) O=$(KOUTDIR) CROSS_COMPILE=$(CROSS_COMPILE) \
		CC="$(CROSS_COMPILE)gcc --sysroot=$(perf_SYSROOT)" \
		CXX="$(CROSS_COMPILE)g++ --sysroot=$(perf_SYSROOT)" \
		LD="$(CROSS_COMPILE)ld --sysroot=$(perf_SYSROOT)" \
		EXTRA_CFLAGS="-I$(perf_SYSROOT)/usr/include/aarch64-linux-gnu" \
		LDFLAGS="-L$(perf_SYSROOT)/usr/lib \
		-L$(perf_SYSROOT)/lib/aarch64-linux-gnu \
		-L$(perf_SYSROOT)/usr/lib/aarch64-linux-gnu" \
		NO_DWARF=0 NO_LIBDW=0 NO_LIBUNWIND=0 NO_LIBELF=0 $(LOG_MUTE)
	 mkdir -p $(perf_PKGROOT)/usr/bin/
	 cp -f $(KOUTDIR)/tools/perf/perf $(perf_PKGROOT)/usr/bin/
	 $(call fbprint_d,"kernel tools/perf")


# Package the built runtime into a Debian .deb using the control dir under
# src/apps/utils/perf/debian. Requires 'make perf' to have
# populated the recipe pkgroot first.
perf_deb: perf
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/perf
