# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. DEPENDS: secure_obj (and openssl via OPENSSL_PATH source
# tree). Builds against a PRIVATE recipe-sysroot = base sysroot + dependency
# pkgroots and installs only into its own pkgroot (Yocto ${D}). The base
# sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,libpkcs11,apps/security))

#libpkcs11:
libpkcs11: secure_obj
	@$(call download_repo,libpkcs11,apps/security)
	 $(call patch_apply,libpkcs11,apps/security)
	 $(call fbprint_b,"libpkcs11")
	 $(call pkg_make_sysroot,libpkcs11,secure_obj openssl)
	 $(call pkg_prepare_build,libpkcs11)
	 cd $(libpkcs11_S)
	 sed -e 's/^CC/#CC/' -e 's/^LD/#LD/' -e 's/s -Werror/s/' -i flags.mk
	 sed -i 's/-g -Iinclude/-g -fcommon -Iinclude/' Makefile
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(libpkcs11_SYSROOT)"
	 export LDFLAGS="-L$(libpkcs11_SYSROOT)/usr/lib -L$(libpkcs11_SYSROOT)/usr/lib/aarch64-linux-gnu"
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) all OPENSSL_PATH=$(openssl_S) -j1 \
	 EXPORT_DIR=$(libpkcs11_PKGROOT)/usr/local CURDIR=$(libpkcs11_S) \
	 SECURE_OBJ_PATH=$(secure_obj_S)/securekey_lib $(LOG_MUTE)
	 mkdir -p $(libpkcs11_PKGROOT)/usr/local/bin
	 mv $(libpkcs11_PKGROOT)/usr/local/app/pkcs11_app $(libpkcs11_PKGROOT)/usr/local/bin
	 cp -f images/thread_test $(libpkcs11_PKGROOT)/usr/local/bin
	 $(call fbprint_d,"libpkcs11")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/libpkcs11/debian. Requires 'make libpkcs11' to have
# populated the recipe pkgroot first.
libpkcs11_deb: libpkcs11
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/libpkcs11
