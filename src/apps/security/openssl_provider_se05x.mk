# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# OpenSSL Provider for NXP EdgeLock secure element SE05X (SE050_C, SE051_E)

# An OpenSSL provider for NXP EdgeLock SE05x secure element product family

# generates libsssProvider.so
#
# Yocto-like out-of-tree build. No package dependencies from this tree; builds
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.


SE05_APPLET         ?= "SE05X_C"
SE05_APPLET_VERSION ?= "07_02"
SE05_APPLET_AUTH    ?= "None"

$(eval $(call pkg_dirs,openssl_provider_se05x,apps/security))

openssl_provider_se05x:
	@$(call download_repo,openssl_provider_se05x,apps/security,submod)
	 $(call patch_apply,openssl_provider_se05x,apps/security)
	 $(call fbprint_b,"openssl_provider_se05x")
	 $(call pkg_make_sysroot,openssl_provider_se05x)
	 $(call pkg_prepare_build,openssl_provider_se05x)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(openssl_provider_se05x_SYSROOT)"
	 cmake  -S $(openssl_provider_se05x_S) \
		-B $(openssl_provider_se05x_B) \
		-DCMAKE_BUILD_TYPE=release \
		-DCMAKE_C_FLAGS="-I$(openssl_provider_se05x_SYSROOT)/usr/include" \
		-DPTMW_Applet=$(SE05_APPLET) \
		-DPTMW_SE05X_Ver=$(SE05_APPLET_VERSION) \
		-DPTMW_SE05X_Auth=$(SE05_APPLET_AUTH) \
		-DPTMW_HostCrypto=OPENSSL $(LOG_MUTE)
	 cmake --build $(openssl_provider_se05x_B) --target all $(LOG_MUTE)
	 DESTDIR=$(openssl_provider_se05x_PKGROOT) cmake --install $(openssl_provider_se05x_B) --prefix /usr $(LOG_MUTE)
	 $(call fbprint_d,"openssl_provider_se05x")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/openssl_provider_se05x/debian. Requires 'make openssl_provider_se05x' to have
# populated the recipe pkgroot first.
openssl_provider_se05x_deb: openssl_provider_se05x
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/openssl_provider_se05x
