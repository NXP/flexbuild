# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. DEPENDS: openssl, mbedtls (consumed from their source trees
# via OPENSSL_PATH/MBEDTLS_PATH). Builds against a PRIVATE recipe-sysroot =
# base sysroot + dependency pkgroots and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,imx_secure_enclave,apps/security))

imx_secure_enclave: openssl mbedtls
	@$(call download_repo,imx_secure_enclave,apps/security,git)
	$(call patch_apply,imx_secure_enclave,apps/security)
	$(call fbprint_b,"imx_secure_enclave")
	$(call pkg_make_sysroot,imx_secure_enclave,openssl mbedtls)
	$(call pkg_prepare_build,imx_secure_enclave)
	cd $(imx_secure_enclave_S)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_secure_enclave_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_secure_enclave_SYSROOT)"
	export AR="$(CROSS_COMPILE)ar"
	export RANLIB="${CROSS_COMPILE}ranlib"
	export CFLAGS="-O2 -I$(imx_secure_enclave_SYSROOT)/usr/include $(EXTRA_CFLAGS)"
	export LDFLAGS="-L$(imx_secure_enclave_SYSROOT)/usr/lib $(EXTRA_LDFLAGS)"
	$(MAKE) PLAT=ele clean $(LOG_MUTE); make clean $(LOG_MUTE)
	install -d -m 755 $(imx_secure_enclave_PKGROOT)/etc
	if [ "$(CONFIG_SOC_IMX95)" = "y" ]; then
		$(MAKE) \
			SYSTEMD_DIR=/usr/lib/systemd/system \
			OPENSSL_PATH=$(openssl_S) \
			MBEDTLS_PATH=$(mbedtls_S) \
			LDFLAGS="-L$(imx_secure_enclave_SYSROOT)/usr/lib" \
			DESTDIR=$(imx_secure_enclave_PKGROOT) \
			install_tests $(LOG_MUTE)
	fi
	make clean $(LOG_MUTE)
	$(MAKE) PLAT=ele \
		SYSTEMD_DIR=/usr/lib/systemd/system \
		OPENSSL_PATH=$(openssl_S) \
		MBEDTLS_PATH=$(mbedtls_S) \
		LDFLAGS="-L$(imx_secure_enclave_SYSROOT)/usr/lib" \
		DESTDIR=$(imx_secure_enclave_PKGROOT) \
		install_tests $(LOG_MUTE)
	$(call fbprint_d,"imx_secure_enclave")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/imx_secure_enclave/debian. Requires 'make imx_secure_enclave' to have
# populated the recipe pkgroot first.
imx_secure_enclave_deb: imx_secure_enclave
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/imx_secure_enclave
