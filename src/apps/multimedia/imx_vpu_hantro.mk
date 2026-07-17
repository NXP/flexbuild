# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX HANTRO VPU library for IMX8MM, IMX8MP, IMX8MQ

# RDEPEND: imx_vpu_hantro_daemon

$(eval $(call pkg_dirs,imx_vpu_hantro,apps/multimedia))

imx_vpu_hantro: $(KHEADER_FILE)
	@$(call dl_by_wget,vpu_hantro_bin,vpu_hantro.bin)
	$(call pkg_check_sysroot,imx_vpu_hantro)
	$(call pkg_prepare_build,imx_vpu_hantro)
	cd $(MMDIR)
	if [ ! -d "$(imx_vpu_hantro_S)" ]; then
		chmod +x $(FBDIR)/dl/vpu_hantro.bin
		$(FBDIR)/dl/vpu_hantro.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_vpu_hantro_bin_url))) imx_vpu_hantro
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
	PLATFORM=IMX8MM ARCH="-march=armv8-a+crc+crypto" SDKTARGETSYSROOT=$(imx_vpu_hantro_SYSROOT) \
	$(MAKE) all -j1 $(LOG_MUTE)
	$(MAKE) install PLATFORM=IMX8MM DEST_DIR=$(imx_vpu_hantro_PKGROOT) libdir=/usr/lib $(LOG_MUTE)
	$(call fbprint_d,"imx_vpu_hantro")
