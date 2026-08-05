# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

EBIKE_DIR = ${GPNT_APPS_FOLDER}/scripts/multimedia/ebike-vit

$(eval $(call pkg_dirs,imx_ebike_vit,apps/gopoint))

imx_ebike_vit:
	@$(call download_repo,imx_ebike_vit,apps/gopoint,git)
	 $(call pkg_make_sysroot,imx_ebike_vit)
	 $(call pkg_prepare_build,imx_ebike_vit)
	 $(call fbprint_b,"imx_ebike_vit")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_ebike_vit_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_ebike_vit_SYSROOT)"
	 cd $(imx_ebike_vit_S)
	 if [ -d $(FBDIR)/patch/imx_ebike_vit ] && [ ! -f .patchdone ]; then
		 git am $(FBDIR)/patch/imx_ebike_vit/*.patch && touch .patchdone
	 fi
	 if [ ! -f lvgl/.codedone ]; then
		git submodule update --init --recursive && touch lvgl/.codedone
		mkdir -p lv_drivers/wayland
		cp -af wayland-client/* lv_drivers/wayland/
	 fi
	 $(MAKE) clean $(LOG_MUTE) && $(MAKE) $(LOG_MUTE)
	 install -d -m 755 $(imx_ebike_vit_PKGROOT)$(EBIKE_DIR)
	 cp -af ebike-vit-deploy/* $(imx_ebike_vit_PKGROOT)$(EBIKE_DIR)/
	 $(call fbprint_d,"imx_ebike_vit")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_ebike_vit/debian. Requires 'make imx_ebike_vit' to have
# populated the recipe pkgroot first.
imx_ebike_vit_deb: imx_ebike_vit
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_ebike_vit
