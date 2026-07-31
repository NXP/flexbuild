# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# neutron NPU firmware on imx95
#
# Yocto-like build. No package dependencies; installs only into its own
# pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,neutron,apps/ml))

neutron:
	@$(call download_repo,neutron,apps/ml)
	$(call patch_apply,neutron,apps/ml)
	$(call fbprint_b,"neutron")
	$(call pkg_make_sysroot,neutron)
	$(call pkg_prepare_build,neutron)
	cd $(neutron_S)
	# Install firmware under usr/lib/firmware to match the merged-usr layout
	# used by the base sysroot (where /lib is a symlink to usr/lib). Installing
	# into a real lib/ dir would collide with that symlink when this pkgroot is
	# overlaid into a dependent recipe-sysroot.
	install -d $(neutron_PKGROOT)/usr/lib/firmware
	install -m 0644 imx95/firmware/* $(neutron_PKGROOT)/usr/lib/firmware
	install -d $(neutron_PKGROOT)/usr/include/neutron
	mkdir -p $(neutron_PKGROOT)/usr/lib
	cp -af imx95/include/* $(neutron_PKGROOT)/usr/include/neutron
	cp --no-preserve=ownership -af imx95/library/* $(neutron_PKGROOT)/usr/lib/
	$(call fbprint_d,"neutron")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/neutron/debian. Requires 'make neutron' to have
# populated the recipe pkgroot first.
neutron_deb: neutron
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/neutron
