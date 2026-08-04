# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# OP-TEE client (libteec, tee-supplicant).
#
# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D})
# so downstream recipes can compose a recipe-sysroot from it. The base sysroot
# is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,optee_client,apps/security))

optee_client:
	@$(call download_repo,optee_client,apps/security)
	 $(call patch_apply,optee_client,apps/security)
	 $(call pkg_make_sysroot,optee_client)
	 $(call pkg_prepare_build,optee_client)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(optee_client_SYSROOT)"
	 export LDFLAGS="-L$(optee_client_SYSROOT)/usr/lib -L$(optee_client_SYSROOT)/usr/lib/aarch64-linux-gnu"
	 export PKG_CONFIG=pkg-config
	 $(call fbprint_b,"optee_client")
	 cd $(optee_client_S)
	 $(MAKE) ARCH=arm64 CFLAGS="-I$(optee_client_SYSROOT)/usr/include/uuid" $(LOG_MUTE)
	 $(MAKE) ARCH=arm64 install DESTDIR=$(optee_client_PKGROOT) $(LOG_MUTE) || :
	 $(call fbprint_d,"optee_client")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/optee_client/debian. Requires 'make optee_client' to have
# populated the recipe pkgroot first.
optee_client_deb: optee_client
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/optee_client
