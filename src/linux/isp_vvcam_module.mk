# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# isp_vvcam_module - Yocto-like out-of-tree kernel module build.
#
# Kernel loadable module verisilicon ISP vvcam v4l2
# (isp_vvcam_module/vvcam/readme_v4l2.txt)
#
# See include/pkgbuild.mk for the full description of the S/B/pkgroot/sysroot
# model. This kernel module has NO package dependencies, so it builds directly
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}).

$(eval $(call pkg_dirs,isp_vvcam_module,linux))

isp_vvcam_module: $(KERNEL_IMAGE)
	@$(call download_repo,isp_vvcam_module,linux)
	 $(call patch_apply,isp_vvcam_module,linux)
	 $(call fbprint_b,"isp_vvcam_module")
	 $(call pkg_make_sysroot,isp_vvcam_module)
	 $(call pkg_prepare_build,isp_vvcam_module)
	 export INSTALL_MOD_PATH=$(isp_vvcam_module_PKGROOT)
	 $(MAKE) KERNEL_SRC=$(KERNEL_PATH) O=$(KOUTDIR) ENABLE_IRQ=yes \
		-C $(isp_vvcam_module_S)/vvcam/v4l2 $(LOG_MUTE)
	 $(MAKE) KERNEL_SRC=$(KERNEL_PATH) O=$(KOUTDIR) ENABLE_IRQ=yes modules_install \
		-C $(isp_vvcam_module_S)/vvcam/v4l2 $(LOG_MUTE)
	 $(call fbprint_d,"isp_vvcam_module")

# Package the built kernel modules into a Debian .deb using the control dir under
# src/linux/isp_vvcam_module/debian. Requires 'make isp_vvcam_module' to have
# populated the recipe pkgroot first.
isp_vvcam_module_deb: isp_vvcam_module
	@DEBDIR="$(LINUX_MODULES_DEBDIR)" bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/linux/isp_vvcam_module
