# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Plug & Trust ECC example for NXP EdgeLock SE050 secure element product family

# This example demonstrates Elliptic Curve Cryptography (ECC) sign and verify operation
# using NXP Plug & Trust middleware for EdgeLock SE050 secure element family.
#
# Yocto-like out-of-tree build. No package dependencies from this tree; builds
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,ecc_example,apps/security))

ecc_example:
	@$(call download_repo,ecc_example,apps/security)
	 $(call patch_apply,ecc_example,apps/security)
	 $(call fbprint_b,"ecc_example")
	 $(call pkg_make_sysroot,ecc_example)
	 $(call pkg_prepare_build,ecc_example)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(ecc_example_SYSROOT)"
	 mkdir -p $(ecc_example_PKGROOT)/usr/bin
	 cmake  -S $(ecc_example_S)/ecc_example \
		-B $(ecc_example_B) \
		-DCMAKE_BUILD_TYPE=release $(LOG_MUTE)
	 cmake --build $(ecc_example_B) --target all $(LOG_MUTE)
	 DESTDIR=$(ecc_example_PKGROOT) cmake --install $(ecc_example_B) --prefix /usr $(LOG_MUTE)
	 install -m 0755 $(ecc_example_B)/ex_ecc $(ecc_example_PKGROOT)/usr/bin/
	 $(call fbprint_d,"ecc_example")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/ecc_example/debian. Requires 'make ecc_example' to have
# populated the recipe pkgroot first.
ecc_example_deb: ecc_example
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/ecc_example
