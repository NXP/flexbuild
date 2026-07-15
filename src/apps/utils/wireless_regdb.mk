# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


#
# Provide complete country/region band rules, enabling the system to correctly
# identify the legality of 5GHz channels under the US regulatory domain.
#
# wireless_regdb - prebuilt regulatory database. No compilation; installed only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,wireless_regdb,apps/utils))

wireless_regdb:
	@$(call dl_by_wget,wireless_regdb_tar,wireless_regdb.tar.xz)
	echo "Extracting wireless_regdb"
	if [ ! -d "$(UTILSDIR)"/wireless_regdb ]; then
		mkdir -p "$(UTILSDIR)"/wireless_regdb
		tar -xf $(FBDIR)/dl/wireless_regdb.tar.xz --strip-components=1 --wildcards -C $(UTILSDIR)/wireless_regdb
	fi
	$(call pkg_prepare_build,wireless_regdb)
	mkdir -p $(wireless_regdb_PKGROOT)/lib/firmware
	cd "$(UTILSDIR)"/wireless_regdb
	cp -af regulatory.* $(wireless_regdb_PKGROOT)/lib/firmware
	$(call fbprint_d,"wireless_regdb")
