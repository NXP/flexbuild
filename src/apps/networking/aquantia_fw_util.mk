# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# a utility to program Aquantia PHY firmware
#
# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,aquantia_fw_util,apps/networking))

aquantia_fw_util:
	@$(call download_repo,aquantia_fw_util,apps/networking)
	 $(call patch_apply,aquantia_fw_util,apps/networking)
	 $(call fbprint_b,"aquantia_fw_util")
	 $(call pkg_make_sysroot,aquantia_fw_util)
	 $(call pkg_prepare_build,aquantia_fw_util)
	 cd $(aquantia_fw_util_S)
	 $(MAKE) $(LOG_MUTE)
	 mkdir -p $(aquantia_fw_util_PKGROOT)/usr/local/bin
	 cp -f aq-firmware-tool $(aquantia_fw_util_PKGROOT)/usr/local/bin
	 $(call fbprint_d,"aquantia_fw_util")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/aquantia_fw_util/debian. Requires 'make aquantia_fw_util' to have
# populated the recipe pkgroot first.
aquantia_fw_util_deb: aquantia_fw_util
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/aquantia_fw_util
