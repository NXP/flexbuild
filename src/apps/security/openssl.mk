# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# OpenSSL with NXP devcrypto engine support.
#
# Yocto-like build. The only prerequisite (cryptodev_linux) provides kernel
# headers from the linux source tree, not an apps pkgroot, so this recipe
# builds against the read-only base sysroot and installs only into its own
# pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,openssl,apps/security))

openssl: cryptodev_linux
	 @$(call download_repo,openssl,apps/security,submod)
	 $(call patch_apply,openssl,apps/security)
	 $(call fbprint_b,"OpenSSL")
	 $(call pkg_make_sysroot,openssl)
	 $(call pkg_prepare_build,openssl)
	 cd $(openssl_S)
	 ./Configure enable-devcryptoeng linux-aarch64 shared \
		     -I$(openssl_SYSROOT)/usr/include -I$(PKGDIR)/linux/cryptodev_linux \
		     --prefix=/usr \
		     --openssldir=lib/ssl $(LOG_MUTE)
	 $(MAKE) depend $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(openssl_PKGROOT) MANSUFFIX=ssl $(LOG_MUTE)
	 mkdir -p $(openssl_PKGROOT)/usr/local/bin
	 mv $(openssl_PKGROOT)/usr/bin/openssl $(openssl_PKGROOT)/usr/local/bin
	 rm -rf $(openssl_PKGROOT)/usr/lib/ssl/certs
	 rm -rf $(openssl_PKGROOT)/usr/lib/ssl/private
	 ln -sf engines-3/devcrypto.so $(openssl_PKGROOT)/usr/lib/libcryptodev.so
	 $(call fbprint_d,"OpenSSL")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/openssl/debian. Requires 'make openssl' to have
# populated the recipe pkgroot first.
openssl_deb: openssl
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/openssl
