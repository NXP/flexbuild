# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Gstreamer iMX lib 

$(eval $(call pkg_dirs,imx_lib,apps/multimedia))
imx_lib_KUAPIINC := $(PKG_WORK_DIR)/imx_lib/include-kuapi

imx_lib: $(KHEADER_FILE)
	@$(call download_repo,imx_lib,apps/multimedia)
	 $(call patch_apply,imx_lib,apps/multimedia)
	 $(call pkg_make_sysroot,imx_lib)
	 $(call pkg_prepare_build,imx_lib)
	 # pxp_lib.c uses NXP dma-buf extensions (DMA_BUF_IOCTL_PHYS, struct
	 # dma_buf_phys) that exist only in the NXP kernel uapi linux/dma-buf.h.
	 # The base sysroot ships the older Debian copy, so stage the NXP kernel
	 # headers into a non-standard include dir and add a plain -I (searched
	 # before the sysroot usr/include).
	 rm -rf $(imx_lib_KUAPIINC)
	 mkdir -p $(imx_lib_KUAPIINC)/linux
	 cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux/. \
	     $(imx_lib_KUAPIINC)/linux/ 2>/dev/null || true
	 $(call fbprint_b,"imx_lib")
	 cd $(imx_lib_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_lib_SYSROOT)"
	 export AR="$(CROSS_COMPILE)ar"
	 export CFLAGS="-O2 -I$(imx_lib_KUAPIINC) -I$(imx_lib_PKGROOT)/usr/include"
	 $(MAKE) clean $(LOG_MUTE)
	 # to enable PXP, IMX8ULP must be assigned
	 PLATFORM=IMX8ULP $(MAKE) all $(LOG_MUTE)
	 $(MAKE) install DEST_DIR=$(imx_lib_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"imx_lib")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_lib/debian. Requires 'make imx_lib' to have
# populated the recipe pkgroot first.
imx_lib_deb: imx_lib
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_lib
