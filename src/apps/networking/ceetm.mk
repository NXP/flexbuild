# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

IPROUTE2_PKG := $(basename $(basename $(notdir $(repo_iproute2_tar_url))))

$(eval $(call pkg_dirs,ceetm,apps/networking))

ceetm:
	@$(call download_repo,ceetm,apps/networking)
	 $(call patch_apply,ceetm,apps/networking)
	 $(call fbprint_b,"CEETM")
	 $(call pkg_make_sysroot,ceetm)
	 $(call pkg_prepare_build,ceetm)
	 cd $(ceetm_S)
	 if [ ! -d $(IPROUTE2_PKG) ]; then
	     $(call dl_by_wget,iproute2_tar,$(IPROUTE2_PKG).tar.gz)
	     tar xzf $(FBDIR)/dl/$(IPROUTE2_PKG).tar.gz
	 fi
	 export IPROUTE2_DIR=$(ceetm_S)/$(IPROUTE2_PKG)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(ceetm_SYSROOT)"
	 export DESTDIR=$(ceetm_PKGROOT)
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install $(LOG_MUTE)
	 install -d $(ceetm_PKGROOT)/usr/lib/aarch64-linux-gnu/tc
	 mv $(ceetm_PKGROOT)/usr/lib/tc/* $(ceetm_PKGROOT)/usr/lib/aarch64-linux-gnu/tc/
	 rm -rf $(ceetm_PKGROOT)/usr/lib/tc
	 $(call fbprint_d,"CEETM")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/ceetm/debian. Requires 'make ceetm' to have
# populated the recipe pkgroot first.
ceetm_deb: ceetm
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/ceetm
