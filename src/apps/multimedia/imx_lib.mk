# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Gstreamer iMX lib 

$(eval $(call pkg_dirs,imx_lib,apps/multimedia))

imx_lib: $(KHEADER_FILE)
	@$(call download_repo,imx_lib,apps/multimedia)
	 $(call patch_apply,imx_lib,apps/multimedia)
	 $(call pkg_check_sysroot,imx_lib)
	 $(call pkg_prepare_build,imx_lib)
	 $(call fbprint_b,"imx_lib")
	 cd $(imx_lib_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_lib_SYSROOT)"
	 export AR="$(CROSS_COMPILE)ar"
	 export CFLAGS="-O2 -I$(imx_lib_PKGROOT)/usr/include"
	 $(MAKE) clean $(LOG_MUTE)
	 # to enable PXP, IMX8ULP must be assigned
	 PLATFORM=IMX8ULP $(MAKE) all $(LOG_MUTE)
	 $(MAKE) install DEST_DIR=$(imx_lib_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"imx_lib")
