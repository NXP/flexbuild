# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# iMX multimedia parser libs


$(eval $(call pkg_dirs,imx_parser,apps/multimedia))

imx_parser:
	@$(call dl_by_wget,imx_parser_bin,imx_parser.bin)
	$(call pkg_check_sysroot,imx_parser)
	$(call pkg_prepare_build,imx_parser)
	cd $(MMDIR)
	if [ ! -d "$(imx_parser_S)" ]; then
		chmod +x $(FBDIR)/dl/imx_parser.bin
		$(FBDIR)/dl/imx_parser.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_imx_parser_bin_url))) imx_parser
	fi
	$(call fbprint_b,"imx_parser")
	cd $(imx_parser_S)
	./configure CC=aarch64-linux-gnu-gcc \
	   --enable-armv8 \
	   --disable-static \
	   --prefix=/usr $(LOG_MUTE)
	$(MAKE) $(LOG_MUTE)
	$(MAKE) install DESTDIR=$(imx_parser_PKGROOT) $(LOG_MUTE)
	$(call fbprint_d,"imx_parser")
