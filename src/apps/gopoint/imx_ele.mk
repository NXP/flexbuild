# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

$(eval $(call pkg_dirs,imx_ele,apps/gopoint))

#imx_ele:
imx_ele: imx_secure_enclave
	@$(call download_repo,imx_ele,apps/gopoint,git)
	 $(call pkg_make_sysroot,imx_ele,imx_secure_enclave)
	 $(call pkg_prepare_build,imx_ele)
	 $(call fbprint_b,"imx_ele")
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_ele_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_ele_SYSROOT)"
	 export ELE_ROOT=$(PKGDIR)/apps/security/imx_secure_enclave
	 cd $(imx_ele_S)/lv_drivers
	 if [ -d $(FBDIR)/patch/imx_ele ] && [ ! -f .patchdone ]; then
		 git apply $(FBDIR)/patch/imx_ele/*.patch && touch .patchdone
	 fi
	 cd $(imx_ele_S)
	 cp -af protocols/ lv_drivers/wayland/
	 $(MAKE) clean && $(MAKE) $(LOG_MUTE)
	 install -d -m 755 $(imx_ele_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/security/ele
	 $(CROSS_COMPILE)strip $(imx_ele_S)/bin/eledemo
	 cp -af $(imx_ele_S)/bin/eledemo $(imx_ele_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/security/ele
	 cp -af $(imx_ele_S)/misc/script/run.sh $(imx_ele_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/security/ele
	 $(call fbprint_d,"imx_ele")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_ele/debian. Requires 'make imx_ele' to have
# populated the recipe pkgroot first.
imx_ele_deb: imx_ele
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_ele
