# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like out-of-tree build. No package dependencies from this tree; builds
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,mbedtls,apps/security))

mbedtls:
	@$(call download_repo,mbedtls,apps/security,submod)
	$(call patch_apply,mbedtls,apps/security)
	$(call fbprint_b,"mbedtls")
	$(call pkg_make_sysroot,mbedtls)
	$(call pkg_prepare_build,mbedtls)
	cd $(mbedtls_S)
	export CC="$(CROSS_COMPILE)gcc --sysroot=$(mbedtls_SYSROOT)"
	export CXX="$(CROSS_COMPILE)g++ --sysroot=$(mbedtls_SYSROOT)"
	export AR="$(CROSS_COMPILE)ar"
	export CFLAGS="-O2 -I$(mbedtls_SYSROOT)/usr/include $(EXTRA_CFLAGS)"
	export LDFLAGS="-L$(mbedtls_SYSROOT)/usr/lib $(EXTRA_LDFLAGS)"
	cmake -S $(mbedtls_S) -B $(mbedtls_B) -Wno-dev \
		-DCMAKE_INSTALL_PREFIX=/usr \
		-DCMAKE_INSTALL_LIBDIR:PATH=lib \
		-DCMAKE_INSTALL_INCLUDEDIR:PATH=include \
		-DCMAKE_INSTALL_DATAROOTDIR:PATH=share \
		-DCMAKE_INSTALL_BINDIR:PATH=bin \
		-DCMAKE_INSTALL_SBINDIR:PATH=sbin \
		-DCMAKE_INSTALL_LIBEXECDIR:PATH=libexec \
		-DCMAKE_INSTALL_SYSCONFDIR:PATH=/etc \
		-DUSE_SHARED_MBEDTLS_LIBRARY=ON \
		-DMBEDTLS_FATAL_WARNINGS=OFF \
		-DENABLE_PROGRAMS=ON \
		-DENABLE_TESTING=ON $(LOG_MUTE)
	$(MAKE) -C $(mbedtls_B) $(LOG_MUTE)
	$(MAKE) -C $(mbedtls_B) install DESTDIR=$(mbedtls_PKGROOT) $(LOG_MUTE)
	cd $(mbedtls_S)
	sed -i 's+$(mbedtls_B)/++g' $(mbedtls_B)/tests/*.c 2>/dev/null || :
	install -d $(mbedtls_PKGROOT)/usr/lib/mbedtls/ptest/tests
	install -d $(mbedtls_PKGROOT)/usr/lib/mbedtls/ptest/framework
	cp -f $(mbedtls_B)/tests/test_suite_* $(mbedtls_PKGROOT)/usr/lib/mbedtls/ptest/tests/
	find $(mbedtls_PKGROOT)/usr/lib/mbedtls/ptest/tests/ -type f -name "*.c" -delete
	cp -af framework/data_files $(mbedtls_PKGROOT)/usr/lib/mbedtls/ptest/framework/
	$(call fbprint_d,"mbedtls")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/mbedtls/debian. Requires 'make mbedtls' to have
# populated the recipe pkgroot first.
mbedtls_deb: mbedtls
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/mbedtls
