# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# open source version of Cisco's Vector Packet Processing (VPP)
# https://wiki.fd.io/view/VPP

# depends on libmnl-dev for libmnl/libmnl.h
# Need git information to compile, so must use git clone
#
# Yocto-like out-of-tree build. DEPENDS: dpdk. Builds against a PRIVATE
# recipe-sysroot = base sysroot + dependency pkgroots and installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,vpp,apps/networking))
vpp_SYSROOT := $(PKG_WORK_DIR)/vpp/recipe-sysroot

vpp: dpdk
	@$(call download_repo,vpp,apps/networking,git)
	 $(call patch_apply,vpp,apps/networking)
	 $(call fbprint_b,"vpp")
	 $(call pkg_make_sysroot,vpp,dpdk)
	 $(call pkg_prepare_build,vpp)
	 export CROSS_PREFIX=aarch64-linux-gnu
	 export CROSS_TOOLCHAIN=/usr
	 export CROSS_SYSROOT=$(vpp_SYSROOT)
	 export ARCH=arm64 && export OPENSSL_PATH=$(vpp_SYSROOT)/usr
	 export EXTRA_INC="$(dpdk_S)/lib/eal/include -I$(dpdk_S)/drivers/bus/vmbus \
		-I$(dpdk_S)/lib/cryptodev -I$(vpp_SYSROOT)/usr/include/aarch64-linux-gnu"
	 export EXTRA_LIBS=$(vpp_SYSROOT)/lib/aarch64-linux-gnu
	 export DPDK_PATH=$(vpp_SYSROOT)/usr
	 export PYTHONPATH=$(vpp_SYSROOT)/usr/lib/python3.13:$(PYTHONPATH)
	 export LD_LIBRARY_PATH=$(vpp_PKGROOT)/usr/local/lib:$(vpp_SYSROOT)/lib/aarch64-linux-gnu:$(vpp_SYSROOT)/lib
	 if [ -f $(vpp_SYSROOT)/usr/include/mbedtls/ssl.h ]; then
		mv $(vpp_SYSROOT)/usr/include/mbedtls/ssl.h $(vpp_SYSROOT)/usr/include/mbedtls/ssl.h.bak
	 fi
	 cd $(vpp_S)
	 $(MAKE) install-dep $(LOG_MUTE)
	 cd build-root
	 $(MAKE) distclean $(LOG_MUTE)
	 $(MAKE) V=0 PLATFORM=dpaa TAG=dpaa vpp-package-deb $(LOG_MUTE)
	 mkdir -p $(vpp_PKGROOT)/usr/local/vpp $(vpp_PKGROOT)/etc/vpp
	 cp -f *.deb $(vpp_PKGROOT)/usr/local/vpp
	 cp -f $(vpp_S)/src/vpp/conf/startup.conf $(vpp_PKGROOT)/etc/vpp/startup.conf
	 if [ -f $(vpp_SYSROOT)/usr/include/mbedtls/ssl.h.bak ]; then
		mv $(vpp_SYSROOT)/usr/include/mbedtls/ssl.h.bak $(vpp_SYSROOT)/usr/include/mbedtls/ssl.h
	 fi
	 $(call fbprint_d,"vpp")
