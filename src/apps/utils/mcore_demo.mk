# Copyright 2021-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# i.MX M4/M7/M33 core Demo images
#
# mcore_demo - prebuilt firmware payload. No compilation; installed only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

# Derive each per-SoC installer name automatically from the download URLs
# defined in configs/sdk.yml, so bumping a demo version only needs a single
# change in the YAML.
#

imx8mm_mdemo_INSTALLER := $(notdir $(subst ",,$(repo_imx8mm_mdemo_url)))
imx8mp_mdemo_INSTALLER := $(notdir $(subst ",,$(repo_imx8mp_mdemo_url)))
imx8qm_mdemo_INSTALLER := $(notdir $(subst ",,$(repo_imx8qm_mdemo_url)))
imx93_mdemo_INSTALLER  := $(notdir $(subst ",,$(repo_imx93_mdemo_url)))
imx95_mdemo_INSTALLER  := $(notdir $(subst ",,$(repo_imx95_mdemo_url)))

$(eval $(call pkg_dirs,mcore_demo,apps/utils))

mcore_demo:
	@echo -e "\nInstalling mcore demos for $(MACHINE)"
	mkdir -p $(UTILSDIR)/mcore_demo
	cd $(UTILSDIR)/mcore_demo
	if [ "$(CONFIG_SOC_IMX8MMEVK)" = "y" ]; then
		$(call dl_by_wget,imx8mm_mdemo,$(imx8mm_mdemo_INSTALLER))
		_SOC=imx8mm; _NAME=imx8mm-m4-demo; _INSTALLER=$(imx8mm_mdemo_INSTALLER)
	elif [ "$(CONFIG_SOC_IMX8MP)" = "y" ]; then
		$(call dl_by_wget,imx8mp_mdemo,$(imx8mp_mdemo_INSTALLER))
		_SOC=imx8mp; _NAME=imx8mp-m7-demo; _INSTALLER=$(imx8mp_mdemo_INSTALLER)
	elif [ "$(CONFIG_SOC_IMX8QMMEK)" = "y" ]; then
		$(call dl_by_wget,imx8qm_mdemo,$(imx8qm_mdemo_INSTALLER))
		_SOC=imx8qm; _NAME=imx8qm-m4-demo; _INSTALLER=$(imx8qm_mdemo_INSTALLER)
	elif [ "$(CONFIG_SOC_IMX93)" = "y" ]; then
		$(call dl_by_wget,imx93_mdemo,$(imx93_mdemo_INSTALLER))
		_SOC=imx93; _NAME=imx93-m33-demo; _INSTALLER=$(imx93_mdemo_INSTALLER)
	elif [ "$(CONFIG_SOC_IMX95)" = "y" ]; then
		$(call dl_by_wget,imx95_mdemo,$(imx95_mdemo_INSTALLER))
		_SOC=imx95; _NAME=imx95-m7-demo; _INSTALLER=$(imx95_mdemo_INSTALLER)
	else
		exit 0
	fi
	$(call pkg_prepare_build,mcore_demo)
	if [ ! -d $${_NAME} ]; then
		chmod +x $(FBDIR)/dl/$${_INSTALLER}
		$(FBDIR)/dl/$${_INSTALLER} --auto-accept --force $(LOG_MUTE)
		mv "$${_INSTALLER%.bin}" $${_NAME}
	fi

	mkdir -p $(mcore_demo_PKGROOT)/lib/firmware
	cp -af ./$${_NAME}/$${_SOC}* $(mcore_demo_PKGROOT)/lib/firmware

	$(call fbprint_d,"mcore_demo")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/utils/mcore_demo/debian. Requires 'make mcore_demo' to have
# populated the recipe pkgroot first.
mcore_demo_deb: mcore_demo
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/mcore_demo
