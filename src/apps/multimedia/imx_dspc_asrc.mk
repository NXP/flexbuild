# Copyright 2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# NXP Asynchronous Sample Rate Converter


$(eval $(call pkg_dirs,imx_dspc_asrc,apps/multimedia))

imx_dspc_asrc:
	@$(call dl_by_wget,imx_dspc_asrc_bin,imx_dspc_asrc.bin)
	$(call pkg_check_sysroot,imx_dspc_asrc)
	$(call pkg_prepare_build,imx_dspc_asrc)
	cd $(MMDIR)
	if [ ! -d "$(imx_dspc_asrc_S)" ]; then
		chmod +x $(FBDIR)/dl/imx_dspc_asrc.bin
		$(FBDIR)/dl/imx_dspc_asrc.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_imx_dspc_asrc_bin_url))) imx_dspc_asrc
	fi
	$(call fbprint_b,"imx_dspc_asrc")
	cd $(imx_dspc_asrc_S)
	./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_dspc_asrc_SYSROOT)" \
	   --enable-armv8 \
	   --libdir=/usr/lib \
	   --bindir=/unit_tests \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_dspc_asrc_PKGROOT) $(LOG_MUTE)
	$(call fbprint_d,"imx_dspc_asrc")
