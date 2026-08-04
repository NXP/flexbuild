# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. No package dependencies from this tree; installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,flib,apps/networking))

flib:
	@$(call download_repo,flib,apps/networking)
	 $(call patch_apply,flib,apps/networking)
	 $(call fbprint_b,"flib")
	 $(call pkg_make_sysroot,flib)
	 $(call pkg_prepare_build,flib)
	 $(MAKE) -C $(flib_S) install DESTDIR=$(flib_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"flib")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/flib/debian. Requires 'make flib' to have
# populated the recipe pkgroot first.
flib_deb: flib
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/flib
