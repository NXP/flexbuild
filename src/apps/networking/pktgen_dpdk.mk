# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Yocto-like out-of-tree build. DEPENDS: dpdk. Builds against a PRIVATE
# recipe-sysroot = base sysroot + dependency pkgroots and installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,pktgen_dpdk,apps/networking))

pktgen_dpdk: dpdk
	@$(call download_repo,pktgen_dpdk,apps/networking)
	 $(call patch_apply,pktgen_dpdk,apps/networking)
	 $(call fbprint_b,"pktgen_dpdk")
	 $(call pkg_make_sysroot,pktgen_dpdk,dpdk)
	 $(call pkg_prepare_build,pktgen_dpdk)
	 cd $(pktgen_dpdk_S)
	 export RTE_TARGET=arm64-dpaa-linuxapp-gcc
	 export RTE_SDK=$(pktgen_dpdk_SYSROOT)/usr/share/dpdk
	 sed -i "/add_project_arguments('-march=native'/s/^/#&/" meson.build
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(pktgen_dpdk_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(pktgen_dpdk_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 sed -i 's/-march=armv8-a+crc+crypto/-march=armv8-a/g' meson.cross
	 build_dir=$(pktgen_dpdk_B)
	 meson setup $$build_dir \
		-Dc_args="-DRTE_FORCE_INTRINSICS -I$(pktgen_dpdk_SYSROOT)/usr/include -Wno-error=mismatched-dealloc \
			  -Wno-error=nonnull -Wno-error=implicit-function-declaration \
			  -Wno-error=unused-variable -Wno-error=format" \
		-Dc_link_args="-L$(pktgen_dpdk_SYSROOT)/usr/lib -L$(pktgen_dpdk_SYSROOT)/lib/aarch64-linux-gnu" \
		--prefix=$(pktgen_dpdk_PKGROOT)/usr --buildtype=release \
		--cross-file meson.cross $(LOG_MUTE)
	 DESTDIR=$(pktgen_dpdk_PKGROOT) ninja -C $$build_dir $(LOG_MUTE)
	 mkdir -p $(pktgen_dpdk_PKGROOT)/usr/bin
	 install -m 755 $$build_dir/app/pktgen Pktgen.lua $(pktgen_dpdk_PKGROOT)/usr/bin
	 $(call fbprint_d,"pktgen_dpdk")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/pktgen_dpdk/debian. Requires 'make pktgen_dpdk' to have
# populated the recipe pkgroot first.
pktgen_dpdk_deb: pktgen_dpdk
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/pktgen_dpdk
