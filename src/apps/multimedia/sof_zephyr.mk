# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Sound Open Firmware with Zephy
# https://www.sofproject.org"
# LICENSE: Apache-2.0 & BSD-3-Clause

$(eval $(call pkg_dirs,sof_zephyr,apps/multimedia))

sof_zephyr:
	@$(call dl_by_wget,sof_zephyr_tar,sof_zephyr.tar.gz)
	$(call pkg_check_sysroot,sof_zephyr)
	$(call pkg_prepare_build,sof_zephyr)
	$(call fbprint_b,"sof_zephyr")
	if [ ! -d "$(sof_zephyr_S)" ]; then
		mkdir -p $(sof_zephyr_PKGROOT)/lib/firmware/imx "$(sof_zephyr_S)"
		tar xf $(FBDIR)/dl/sof_zephyr.tar.gz --strip-components=1 --wildcards -C $(sof_zephyr_S)
	fi
	cd $(sof_zephyr_S)
	mkdir -p $(sof_zephyr_PKGROOT)/lib/firmware/imx
	cp -af sof* $(sof_zephyr_PKGROOT)/lib/firmware/imx
	if [ "$(CONFIG_SOC_IMX95)" = "y" ]; then
		rm -f $(sof_zephyr_PKGROOT)/lib/firmware/imx/sof
		ln -sf sof-zephyr-gcc $(sof_zephyr_PKGROOT)/lib/firmware/imx/sof
	fi
	$(call fbprint_d,"sof_zephyr")
