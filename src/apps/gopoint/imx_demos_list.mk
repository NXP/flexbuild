# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# RDEPENDS: python3-packaging python3-paramiko iproute2 iproute2-tc python3-matplotlib

$(eval $(call pkg_dirs,imx_demos_list,apps/gopoint))

imx_demos_list:
	@$(call download_repo,imx_demos_list,apps/gopoint)
	 $(call patch_apply,imx_demos_list,apps/gopoint)
	 $(call pkg_make_sysroot,imx_demos_list)
	 $(call pkg_prepare_build,imx_demos_list)
	 $(call fbprint_b,"imx_demos_list")
	 cd $(imx_demos_list_S)
	 install -d -m 777 $(imx_demos_list_PKGROOT)/$(GPNT_APPS_FOLDER)
	 cp -af * $(imx_demos_list_PKGROOT)/$(GPNT_APPS_FOLDER)/
	 $(call fbprint_d,"imx_demos_list")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/gopoint/imx_demos_list/debian. Requires 'make imx_demos_list' to have
# populated the recipe pkgroot first.
imx_demos_list_deb: imx_demos_list
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/gopoint/imx_demos_list
