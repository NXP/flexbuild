# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Shell Script Automated Tester (unit testing executable files)
#
# Yocto-like build. No package dependencies; installs only into its own
# pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,ssat,apps/ml))

ssat:
	@$(call download_repo,ssat,apps/ml)
	 $(call patch_apply,ssat,apps/ml)
	 $(call fbprint_b,"ssat")
	 $(call pkg_make_sysroot,ssat)
	 $(call pkg_prepare_build,ssat)
	 cd $(ssat_S)
	 mkdir -p $(ssat_PKGROOT)/usr/bin
	 install -p -m 0755 ssat.sh $(ssat_PKGROOT)/usr/bin/
	 install -p -m 0644 ssat-api.sh $(ssat_PKGROOT)/usr/bin/
	 ln -sf ssat.sh $(ssat_PKGROOT)/usr/bin/ssat
	 $(call fbprint_d,"ssat")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/ssat/debian. Requires 'make ssat' to have
# populated the recipe pkgroot first.
ssat_deb: ssat
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/ssat
