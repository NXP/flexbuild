# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# iMX multimedia VPU wrapper

$(eval $(call pkg_dirs,imx_vpuwrap,apps/multimedia))

# The vc8000e encoder library (imx_vpu_hantro_vc) is only available on imx8mp.
imx_vpuwrap_VC_DEP := $(if $(filter y,$(CONFIG_SOC_IMX8MP)),imx_vpu_hantro_vc)

imx_vpuwrap: imx_vpu_hantro $(imx_vpuwrap_VC_DEP)
	@$(call download_repo,imx_vpuwrap,apps/multimedia)
	 $(call patch_apply,imx_vpuwrap,apps/multimedia)
	 $(call pkg_make_sysroot,imx_vpuwrap,imx_vpu_hantro $(imx_vpuwrap_VC_DEP))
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
	 # The component source dir persists across builds. Objects compiled by an
	 # earlier run may predate the current CFLAGS (e.g. -DENABLE_HANTRO_ENC),
	 # and automake dependency tracking does not detect CFLAGS changes. A stale
	 # vpu_wrapper_hantro.o built without -DENABLE_HANTRO_ENC still exports the
	 # VPU_Enc* stub symbols, colliding with vpu_wrapper_hantro_VCencoder.o at
	 # link time (multiple definition of VPU_EncLoad, ...). Remove any stale
	 # object/libtool artifacts so every run recompiles from scratch.
	 rm -f *.o *.lo .libs/*.o .libs/*.lo libfslvpuwrap.la 2>/dev/null || true
	 $(MAKE) DEST_DIR=$(imx_vpuwrap_PKGROOT) SDKTARGETSYSROOT=$(imx_vpuwrap_SYSROOT) CC=aarch64-linux-gnu-gcc $(LOG_MUTE)
	 # Autotools/automake honors the standard DESTDIR variable (not DEST_DIR) to
	 # stage 'make install' output under the recipe pkgroot. Passing DEST_DIR
	 # here is silently ignored, so install lands in the real --prefix=/usr and
	 # the pkgroot stays empty. Use DESTDIR for the install stage.
	 $(MAKE) DESTDIR=$(imx_vpuwrap_PKGROOT) DEST_DIR=$(imx_vpuwrap_PKGROOT) SDKTARGETSYSROOT=$(imx_vpuwrap_SYSROOT) install $(LOG_MUTE)
	 #echo installed examples in $(imx_vpuwrap_PKGROOT)/usr/share/imx-mm/video-codec/examples
	 $(call fbprint_d,"imx_vpuwrap")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_vpuwrap/debian. Requires 'make imx_vpuwrap' to have
# populated the recipe pkgroot first.
imx_vpuwrap_deb: imx_vpuwrap
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_vpuwrap
