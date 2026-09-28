# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# mdio_proxy_module - Yocto-like out-of-tree kernel module build.
#
# See include/pkgbuild.mk for the full description of the S/B/pkgroot/sysroot
# model. This kernel module has NO package dependencies, so it builds directly
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}).

$(eval $(call pkg_dirs,mdio_proxy_module,linux))

mdio_proxy_module: $(KERNEL_IMAGE)
	@$(call download_repo,mdio_proxy_module,linux)
	 $(call patch_apply,mdio_proxy_module,linux)
	 $(call fbprint_b,"mdio-proxy-module")
	 $(call pkg_make_sysroot,mdio_proxy_module)
	 $(call pkg_prepare_build,mdio_proxy_module)
	 cd $(mdio_proxy_module_S)
	 krelease=$$(cat "$(KOUTDIR)/include/config/kernel.release" 2>/dev/null)
	 $(MAKE) KBUILD_DIR=$(KERNEL_PATH) O=$(KOUTDIR) $(LOG_MUTE)
	 mkdir -p $(mdio_proxy_module_PKGROOT)/lib/modules/"$$krelease"/kernel/drivers/net/mdio
	 cp -f mdio-proxy.ko $(mdio_proxy_module_PKGROOT)/lib/modules/"$$krelease"/kernel/drivers/net/mdio/
	 $(call fbprint_d,"mdio_proxy_module")

# Package the built kernel module into a Debian .deb using the control dir under
# src/linux/mdio_proxy_module/debian. Requires 'make mdio_proxy_module' to have
# populated the recipe pkgroot first.
mdio_proxy_module_deb: mdio_proxy_module
	@DEBDIR="$(LINUX_MODULES_DEBDIR)" bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/linux/mdio_proxy_module
