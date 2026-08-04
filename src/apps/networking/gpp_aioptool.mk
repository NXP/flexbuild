# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
# only used on: lx2 and ls2088a

# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,gpp_aioptool,apps/networking))

gpp_aioptool:
	@$(call download_repo,gpp_aioptool,apps/networking)
	 $(call patch_apply,gpp_aioptool,apps/networking)
	 $(call fbprint_b,"gpp_aioptool")
	 $(call pkg_make_sysroot,gpp_aioptool)
	 $(call pkg_prepare_build,gpp_aioptool)
	 cd $(gpp_aioptool_S)
	 sed -i '/libio.h/d' flib/mc/fsl_mc_sys.h
	 sed -i 's/= -Wall/= -fcommon -Wall/' Makefile
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(gpp_aioptool_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"gpp_aioptool")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/gpp_aioptool/debian. Requires 'make gpp_aioptool' to have
# populated the recipe pkgroot first.
gpp_aioptool_deb: gpp_aioptool
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/gpp_aioptool
