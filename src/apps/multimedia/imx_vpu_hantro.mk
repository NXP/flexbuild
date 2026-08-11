# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX HANTRO VPU library for IMX8MM, IMX8MP, IMX8MQ

# RDEPEND: imx_vpu_hantro_daemon

# The Hantro VPU library builds a different binary variant per SoC. The upstream
# Yocto recipe (imx-vpu-hantro_1.40.0.bb) selects this with a per-machine
# PLATFORM value: PLATFORM:mx8mm-nxp-bsp=IMX8MM, PLATFORM:mx8mq-nxp-bsp=IMX8MQ,
# PLATFORM:mx8mp-nxp-bsp=IMX8MP. Mirror that here instead of hardcoding IMX8MM,
# otherwise an IMX8MP (or IMX8MQ) build would produce the wrong VPU variant.
ifeq ($(CONFIG_SOC_IMX8MP),y)
imx_vpu_hantro_SOCPLAT := IMX8MP
else ifeq ($(CONFIG_SOC_IMX8MM),y)
imx_vpu_hantro_SOCPLAT := IMX8MM
else ifeq ($(CONFIG_SOC_IMX8MQ),y)
imx_vpu_hantro_SOCPLAT := IMX8MQ
endif


# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_vpu_hantro_bin_url), so bumping the version only needs a
# single change in the YAML. Strip any double quotes that parse_yaml.py wraps
# around the URL before $(notdir), otherwise the trailing quote leaks into the
# installer name and the single-quoted flock string in dl_by_wget.
imx_vpu_hantro_URL       := $(subst ",,$(repo_vpu_hantro_bin_url))
imx_vpu_hantro_INSTALLER := $(notdir $(imx_vpu_hantro_URL))

$(eval $(call pkg_dirs,imx_vpu_hantro,apps/multimedia))

imx_vpu_hantro: $(KHEADER_FILE)
	@$(call dl_by_wget,vpu_hantro_bin,$(imx_vpu_hantro_INSTALLER))
	$(call pkg_make_sysroot,imx_vpu_hantro)
	$(call pkg_prepare_build,imx_vpu_hantro)
	cd $(MMDIR)
	if [ ! -d "$(imx_vpu_hantro_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_vpu_hantro_INSTALLER)
		$(FBDIR)/dl/$(imx_vpu_hantro_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_vpu_hantro_INSTALLER)) imx_vpu_hantro
	fi
	$(call fbprint_b,"imx_vpu_hantro")
	cd $(imx_vpu_hantro_S)
	sed -i 's/\/imx//' Makefile_G1G2 Makefile_H1
	sed -i 's/dma-buf.h/dma-buf-imx.h/' decoder_sw/software/linux/dwl/dwl_linux.c \
	     h1_encoder/software/linux_reference/ewl/ewl_x280_common.c
	# pkg_prepare_build empties PKGROOT, so create the linux include dir and
	# stage the NXP kernel uapi linux headers (which provide dma-buf.h) before
	# creating the dma-buf-imx.h -> dma-buf.h relative symlink.
	mkdir -p $(imx_vpu_hantro_PKGROOT)/usr/include/linux
	cp -af --remove-destination $(PKG_PKGROOT_DIR)/kheader/usr/include/linux/. \
	     $(imx_vpu_hantro_PKGROOT)/usr/include/linux/ 2>/dev/null || true
	ln -sf dma-buf.h $(imx_vpu_hantro_PKGROOT)/usr/include/linux/dma-buf-imx.h
	mkdir -p $(imx_vpu_hantro_SYSROOT)/usr/include
	cp -af $(imx_vpu_hantro_PKGROOT)/usr/include/linux $(imx_vpu_hantro_SYSROOT)/usr/include/
	DEST_DIR=$(imx_vpu_hantro_PKGROOT) CROSS_COMPILE=aarch64-linux-gnu- \
	PLATFORM=$(imx_vpu_hantro_SOCPLAT) ARCH="-march=armv8-a+crc+crypto" SDKTARGETSYSROOT=$(imx_vpu_hantro_SYSROOT) \
	$(MAKE) all -j1 $(LOG_MUTE)
	$(MAKE) install PLATFORM=$(imx_vpu_hantro_SOCPLAT) DEST_DIR=$(imx_vpu_hantro_PKGROOT) libdir=/usr/lib $(LOG_MUTE)

	$(call fbprint_d,"imx_vpu_hantro")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_vpu_hantro/debian. Requires 'make imx_vpu_hantro'
# to have populated the recipe pkgroot first.
imx_vpu_hantro_deb: imx_vpu_hantro
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_vpu_hantro
