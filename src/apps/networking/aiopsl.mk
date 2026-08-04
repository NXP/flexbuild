# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
# only used on: lx216, ls1088 and ls2088

# Prebuilt AIOP images; no compilation. Installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,aiopsl,apps/networking))

aiopsl:
	@$(call download_repo,aiopsl,apps/networking)
	 $(call patch_apply,aiopsl,apps/networking)
	 $(call fbprint_b,"aiopsl")
	 $(call pkg_prepare_build,aiopsl)
	 cd $(aiopsl_S)
	 mkdir -p $(aiopsl_PKGROOT)/usr/local/aiop/bin
	 cp -af misc/setup/scripts $(aiopsl_PKGROOT)/usr/local/aiop
	 cp -af misc/setup/traffic_files $(aiopsl_PKGROOT)/usr/local/aiop
	 cp -af demos/images/* $(aiopsl_PKGROOT)/usr/local/aiop/bin
	 $(call fbprint_d,"aiopsl")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/aiopsl/debian. Requires 'make aiopsl' to have
# populated the recipe pkgroot first.
aiopsl_deb: aiopsl
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/aiopsl
