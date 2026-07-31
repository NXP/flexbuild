# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# The firmware of Cortex(R)-M33 for Arm(R) Ethos(TM)-U NPU

# COMPATIBLE_MACHINE: imx93
#
# Yocto-like build. No package dependencies; installs only into its own
# pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,ethosu_firmware,apps/ml))

ethosu_firmware:
	@$(call download_repo,ethosu_firmware,apps/ml)
	 $(call patch_apply,ethosu_firmware,apps/ml)
	 $(call fbprint_b,"ethosu_firmware")
	 $(call pkg_make_sysroot,ethosu_firmware)
	 $(call pkg_prepare_build,ethosu_firmware)
	 cd $(ethosu_firmware_S)
	 mkdir -p $(ethosu_firmware_PKGROOT)/lib/firmware
	 cp -f ethosu_firmware $(ethosu_firmware_PKGROOT)/lib/firmware
	 $(call fbprint_d,"ethosu_firmware")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/ethosu_firmware/debian. Requires 'make ethosu_firmware' to have
# populated the recipe pkgroot first.
ethosu_firmware_deb: ethosu_firmware
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/ethosu_firmware
