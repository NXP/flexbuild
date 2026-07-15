# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# iMX multimedia VPU wrapper

$(eval $(call pkg_dirs,imx_vpuwrap,apps/multimedia))
imx_vpuwrap_SYSROOT := $(PKG_WORK_DIR)/imx_vpuwrap/recipe-sysroot

imx_vpuwrap: imx_vpu_hantro imx_vpu_hantro_vc
	@$(call download_repo,imx_vpuwrap,apps/multimedia)
	 $(call patch_apply,imx_vpuwrap,apps/multimedia)
	 $(call pkg_make_sysroot,imx_vpuwrap,imx_vpu_hantro imx_vpu_hantro_vc)
	 $(call pkg_prepare_build,imx_vpuwrap)
	 $(call fbprint_b,"imx_vpuwrap")
	 cd $(imx_vpuwrap_S)
	 export CFLAGS="-I$(imx_vpuwrap_SYSROOT)/usr/include -I$(imx_vpuwrap_SYSROOT)/usr/include/hantro_dec -I$(imx_vpuwrap_SYSROOT)/usr/include/hantro_enc"
	 export LDFLAGS="-L$(imx_vpuwrap_SYSROOT)/usr/lib -Wl,-O2"
	 if [ ! -f /usr/bin/libtool ]; then ln -s libtoolize /usr/bin/libtool; fi
	 ./autogen.sh --prefix=/usr --host=aarch64-linux-gnu --with-sysroot=$(imx_vpuwrap_SYSROOT) $(LOG_MUTE)
	 sed -e 's/^am__append_3/#am__append_3/' -e 's/^am__append_5/#am__append_5/' \
	     -e 's/^am__append_8/#am__append_8/' -e 's/^am__objects_3/#am__objects_3/' \
	     -e 's/^am__DEPENDENCIES_2/#am__DEPENDENCIES_2/' -e 's/^am__append_5/#am__append_5/' \
	     -e 's/^include /#include /' -i Makefile
	 $(MAKE) DEST_DIR=$(imx_vpuwrap_PKGROOT) SDKTARGETSYSROOT=$(imx_vpuwrap_SYSROOT) CC=aarch64-linux-gnu-gcc $(LOG_MUTE)
	 $(MAKE) DEST_DIR=$(imx_vpuwrap_PKGROOT) SDKTARGETSYSROOT=$(imx_vpuwrap_SYSROOT) install $(LOG_MUTE)
	 #echo installed examples in $(imx_vpuwrap_PKGROOT)/usr/share/imx-mm/video-codec/examples
	 $(call fbprint_d,"imx_vpuwrap")
