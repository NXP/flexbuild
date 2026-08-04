# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# cross compile DPDK against Debian/Ubuntu userland

# depends on libssl-dev for libcrypto.so
#
# Yocto-like out-of-tree build. DEPENDS: openssl. Builds against a PRIVATE
# recipe-sysroot = base sysroot + dependency pkgroots and installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

# choose some extra examples to build
# DPDK_EXAMPLES = all
# DPDK_EXAMPLES = "l2fwd,l3fwd,ip_fragmentation,ip_reassembly,qdma_demo,ethtool,link_status_interrupt,multi_process/symmetric_mp,multi_process/simple_mp,ipsec-secgw,qos_sched,multi_process/client_server_mp/mp_server,multi_process/client_server_mp/mp_client,l3fwd-power,l2fwd-event,l2fwd-crypto,bond"

DPDK_EXAMPLES = "l2fwd,l3fwd,ipsec-secgw,l2fwd-crypto,l2fwd-event,ip_fragmentation,ip_reassembly,link_status_interrupt,qdma_demo,ethtool,pkt_split_app,multi_process/symmetric_mp,multi_process/simple_mp"
DPDK_APPS = pdump,proc-info,test,test-crypto-perf,test-pmd

$(eval $(call pkg_dirs,dpdk,apps/networking))

dpdk: openssl
	 @$(call download_repo,dpdk,apps/networking)
	 $(call patch_apply,dpdk,apps/networking)
	 $(call fbprint_b,"dpdk")
	 $(call pkg_make_sysroot,dpdk,openssl)
	 $(call pkg_prepare_build,dpdk)
	 export PKG_CONFIG_PATH=$(dpdk_SYSROOT)/usr/lib/pkgconfig:$(dpdk_SYSROOT)/usr/lib/pkgconfig:$(dpdk_SYSROOT)/usr/share/pkgconfig
	 export PKG_CONFIG_SYSROOT_DIR=$(dpdk_SYSROOT)
	 export PKG_CONFIG_LIBDIR=$(dpdk_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(dpdk_SYSROOT)/usr/lib/pkgconfig
	 export LIBRARY_PATH="$(dpdk_SYSROOT)/usr/lib/aarch64-linux-gnu:$(dpdk_SYSROOT)/usr/lib:$$LIBRARY_PATH"
	 export LD_LIBRARY_PATH="$(dpdk_SYSROOT)/usr/lib/aarch64-linux-gnu:$(dpdk_SYSROOT)/usr/lib:$$LD_LIBRARY_PATH"
	 cd $(dpdk_S)
	 build_dir=$(dpdk_B)
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(dpdk_SYSROOT)%g' \
		-e 's%@DESTDIR@%$(dpdk_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 sed -i 's/-march=armv8-a+crc+crypto/-march=armv8-a/g' meson.cross
	 sed -i "s/cpu = 'aarch64'/cpu = 'armv8-a'/g" meson.cross
	 sed -i "/pkg_config_sysroot/a\platform = 'dpaa'" meson.cross
	 meson setup $$build_dir \
		--prefix=/usr \
		--strip \
		-Dkernel_dir=$(KERNEL_OUTPUT_PATH)/$(KERNEL_BRANCH) \
		-Dexamples=$(DPDK_EXAMPLES) \
		-Dc_args="-Ofast -fPIC -ftls-model=local-dynamic -Wno-error=implicit-function-declaration -I$(dpdk_SYSROOT)/usr/include" \
		-Dc_link_args="-L$(dpdk_SYSROOT)/usr/lib/aarch64-linux-gnu -L$(dpdk_SYSROOT)/usr/lib -Wl,-rpath-link,$(dpdk_SYSROOT)/usr/lib/aarch64-linux-gnu -Wl,-rpath-link,$(dpdk_SYSROOT)/usr/lib" \
		-Doptimization=3 \
		-Denable_apps=$(DPDK_APPS) \
		-Denable_examples_source_install=false \
		-Denable_driver_sdk=true \
		-Ddrivers_install_subdir= \
		--cross-file=meson.cross $(LOG_MUTE)
	 DESTDIR=$(dpdk_PKGROOT) ninja -C $$build_dir install $(LOG_MUTE)
	 mkdir -p $(dpdk_PKGROOT)/usr/local/bin $(dpdk_PKGROOT)/usr/include
	 cd $$build_dir/examples && find . -perm -111 -a -type f | xargs -I {} cp -f {} $(dpdk_PKGROOT)/usr/local/bin
	 cd - $(LOG_MUTE) && mkdir -p $(dpdk_PKGROOT)/usr/local/dpdk
	 cp -af $(dpdk_S)/nxp/* $(dpdk_PKGROOT)/usr/local/dpdk
	 cp -f $(dpdk_S)/drivers/bus/pci/bus_pci_driver.h $(dpdk_PKGROOT)/usr/include
	 $(CROSS_COMPILE)strip $(dpdk_PKGROOT)/usr/local/bin/dpdk-*
	 ln -sf $$build_dir/rte_build_config.h rte_build_config.h
	 $(call fbprint_d,"dpdk")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/dpdk/debian. Requires 'make dpdk' to have
# populated the recipe pkgroot first.
dpdk_deb: dpdk
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/dpdk
