# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,spc,apps/networking))

spc:
	@$(call download_repo,spc,apps/networking)
	 $(call patch_apply,spc,apps/networking)
	 $(call fbprint_b,"spc")
	 $(call pkg_make_sysroot,spc)
	 $(call pkg_prepare_build,spc)
	 xmlhdr=$(spc_SYSROOT)/usr/include/libxml2
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(spc_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(spc_SYSROOT)"
	 export CFLAGS="-fpermissive -I$(spc_SYSROOT)/usr/include/aarch64-linux-gnu"
	 export LDFLAGS="-L$(spc_SYSROOT)/usr/lib -L$(spc_SYSROOT)/usr/lib/aarch64-linux-gnu"
	 $(MAKE) -C $(spc_S)/source \
		 LIBXML2_HEADER_PATH=$$xmlhdr \
		 TCLAP_HEADER_PATH=$(spc_SYSROOT)/usr/include \
		 NET_USPACE_HEADER_PATH=$(spc_S)/source/include/net $(LOG_MUTE)
	 mkdir -p $(spc_PKGROOT)/usr/local/bin
	 cp -af $(spc_S)/source/spc $(spc_PKGROOT)/usr/local/bin
	 cp -af $(spc_S)/etc $(spc_PKGROOT)/
	 $(call fbprint_d,"spc")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/spc/debian. Requires 'make spc' to have
# populated the recipe pkgroot first.
spc_deb: spc
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/spc
