# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Sound Open Firmware with Zephy
# https://www.sofproject.org"
# LICENSE: Apache-2.0 & BSD-3-Clause

# Derive the tarball name automatically from the download URL defined in
# configs/sdk.yml (repo_sof_zephyr_tar_url), so bumping the version only needs a
# single change in the YAML. Strip any double quotes that parse_yaml.py wraps
# around the URL before $(notdir), otherwise the trailing quote leaks into the
# tarball name and the single-quoted flock string in dl_by_wget.
sof_zephyr_URL     := $(subst ",,$(repo_sof_zephyr_tar_url))
sof_zephyr_TARBALL := $(notdir $(sof_zephyr_URL))

$(eval $(call pkg_dirs,sof_zephyr,apps/multimedia))

sof_zephyr:
	@$(call dl_by_wget,sof_zephyr_tar,$(sof_zephyr_TARBALL))
	$(call pkg_make_sysroot,sof_zephyr)
	$(call pkg_prepare_build,sof_zephyr)
	$(call fbprint_b,"sof_zephyr")
	if [ ! -d "$(sof_zephyr_S)" ]; then
		mkdir -p $(sof_zephyr_PKGROOT)/lib/firmware/imx "$(sof_zephyr_S)"
		tar xf $(FBDIR)/dl/$(sof_zephyr_TARBALL) --strip-components=1 --wildcards -C $(sof_zephyr_S)
	fi
	cd $(sof_zephyr_S)
	mkdir -p $(sof_zephyr_PKGROOT)/lib/firmware/imx
	cp -af sof* $(sof_zephyr_PKGROOT)/lib/firmware/imx
	if [ "$(CONFIG_SOC_IMX95)" = "y" ]; then
		rm -f $(sof_zephyr_PKGROOT)/lib/firmware/imx/sof
		ln -sf sof-zephyr-gcc $(sof_zephyr_PKGROOT)/lib/firmware/imx/sof
	fi
	$(call fbprint_d,"sof_zephyr")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/sof_zephyr/debian. Requires 'make sof_zephyr' to have
# populated the recipe pkgroot first.
sof_zephyr_deb: sof_zephyr
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/sof_zephyr $(if $(filter y,$(CONFIG_SOC_IMX95)),imx95,imx8)
