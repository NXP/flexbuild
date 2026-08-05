# Copyright 2024-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

SMART_KITCHEN_DIR = ${GPNT_APPS_FOLDER}/scripts/multimedia/smart-kitchen
#POSIX_IPC_PKG = http://semanchuk.com/philip/posix_ipc/releases/posix_ipc-1.1.1.tar.gz

$(eval $(call pkg_dirs,imx_smart_kitchen,apps/gopoint))

imx_smart_kitchen:
	@$(call download_repo,imx_smart_kitchen,apps/gopoint,git)
	 $(call pkg_make_sysroot,imx_smart_kitchen)
	 $(call pkg_prepare_build,imx_smart_kitchen)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_smart_kitchen_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_smart_kitchen_SYSROOT)"
	 $(call fbprint_b,"imx_smart_kitchen")
	 cd $(imx_smart_kitchen_S)
	 sed -i 's|/home/root/.nxp-demo-experience|/opt/gopoint-apps|g' \
	     main.cpp main.cpp misc/scripts/vit-notify/WWCommandNotify
	 # The lvgl custom_tick_get patch is shipped inside the upstream source at
	 # misc/patches/. Apply that bundled copy instead of a flexbuild-local patch.
	 if [ ! -f lvgl/.patchdone ]; then
	     cd lvgl
		 git am $(FBDIR)/patch/imx_smart_kitchen/0001-Added-custom_tick_get-function.patch $(LOG_MUTE)
		 touch .patchdone
	 fi
	 cd $(imx_smart_kitchen_S)
	 if [ ! -f .patchdone ]; then
		 git am $(FBDIR)/patch/imx_smart_kitchen/0001-Update-lv_anim_set_exec_cb-with-correct-function-typ.patch $(LOG_MUTE)
		 touch .patchdone
	 fi
	 cp -af wayland-client/* lv_drivers/wayland/
	 # ui.h includes "lvgl.h" but lvgl.h lives under lvgl/; add that include dir.
	 sed -i 's|-I$$(LVGL_DIR)/ |-I$$(LVGL_DIR)/ -I$$(LVGL_DIR)/lvgl/ |g' Makefile
	 # GCC 14 promotes implicit-function-declaration and incompatible-pointer-types
	 # to errors by default; the lvgl callback casts here are benign, keep as warnings.
	 sed -i 's|^CFLAGS = |CFLAGS = -Wno-error=implicit-function-declaration -Wno-error=incompatible-pointer-types |' Makefile

	 rm -rf smart-kitchen-deploy
	 $(MAKE) $(LOG_MUTE)
	 install -d -m 755 $(imx_smart_kitchen_PKGROOT)$(SMART_KITCHEN_DIR)
	 cp -af smart-kitchen-deploy/* $(imx_smart_kitchen_PKGROOT)$(SMART_KITCHEN_DIR)
	 $(call fbprint_d,"imx_smart_kitchen")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_smart_kitchen/debian. Requires 'make imx_smart_kitchen' to have
# populated the recipe pkgroot first.
imx_smart_kitchen_deb: imx_smart_kitchen
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_smart_kitchen
