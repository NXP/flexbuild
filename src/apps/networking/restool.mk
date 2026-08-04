# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# DPAA2 Resource Manager Tool
#
# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,restool,apps/networking))

restool:
	@$(call download_repo,restool,apps/networking)
	 $(call patch_apply,restool,apps/networking)
	 $(call fbprint_b,"restool")
	 $(call pkg_make_sysroot,restool)
	 $(call pkg_prepare_build,restool)
	 cd $(restool_S)
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(restool_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"restool")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/restool/debian. Requires 'make restool' to have
# populated the recipe pkgroot first.
restool_deb: restool
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/restool
