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
	$(call pkg_check_sysroot,neutron)
	$(call pkg_prepare_build,neutron)
	cd $(neutron_S)
	install -d $(neutron_PKGROOT)/lib/firmware
	install -m 0644 imx95/firmware/* $(neutron_PKGROOT)/lib/firmware
	install -d $(neutron_PKGROOT)/usr/include/neutron
	mkdir -p $(neutron_PKGROOT)/usr/lib
	cp -af imx95/include/* $(neutron_PKGROOT)/usr/include/neutron
	cp --no-preserve=ownership -af imx95/library/* $(neutron_PKGROOT)/usr/lib/
	$(call fbprint_d,"neutron")
