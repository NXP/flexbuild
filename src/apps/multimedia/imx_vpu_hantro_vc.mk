# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX vc8000e encoder library on imx8mp

# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_vpu_hantro_vc_bin_url), so bumping the version only
# needs a single change in the YAML. Strip any double quotes that parse_yaml.py
# wraps around the URL before $(notdir), otherwise the trailing quote leaks into
# the installer name and the single-quoted flock string in dl_by_wget.
imx_vpu_hantro_vc_URL       := $(subst ",,$(repo_vpu_hantro_vc_bin_url))
imx_vpu_hantro_vc_INSTALLER := $(notdir $(imx_vpu_hantro_vc_URL))

$(eval $(call pkg_dirs,imx_vpu_hantro_vc,apps/multimedia))

imx_vpu_hantro_vc:
	@$(call dl_by_wget,vpu_hantro_vc_bin,$(imx_vpu_hantro_vc_INSTALLER))
	$(call pkg_make_sysroot,imx_vpu_hantro_vc)
	$(call pkg_prepare_build,imx_vpu_hantro_vc)
	cd $(MMDIR)
	if [ ! -d "$(imx_vpu_hantro_vc_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_vpu_hantro_vc_INSTALLER)
		$(FBDIR)/dl/$(imx_vpu_hantro_vc_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_vpu_hantro_vc_INSTALLER)) imx_vpu_hantro_vc
	fi
	$(call fbprint_b,"imx_vpu_hantro_vc")
	mkdir -p $(imx_vpu_hantro_vc_PKGROOT)
	cp -af $(imx_vpu_hantro_vc_S)/usr $(imx_vpu_hantro_vc_PKGROOT)/
	cp -af $(imx_vpu_hantro_vc_S)/unit_tests $(imx_vpu_hantro_vc_PKGROOT)/
	$(call fbprint_d,"imx_vpu_hantro_vc")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_vpu_hantro_vc/debian. Requires 'make imx_vpu_hantro_vc' to have
# populated the recipe pkgroot first.
imx_vpu_hantro_vc_deb: imx_vpu_hantro_vc
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_vpu_hantro_vc
