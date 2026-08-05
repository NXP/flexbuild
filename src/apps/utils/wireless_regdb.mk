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

# Derive the tarball name automatically from the download URL defined in
# configs/sdk.yml (repo_wireless_regdb_tar_url), so bumping the version only
# needs a single change in the YAML. Strip any double quotes that parse_yaml.py
# wraps around the URL before $(notdir), otherwise the trailing quote leaks into
# the tarball name and the single-quoted flock string in dl_by_wget.
wireless_regdb_URL     := $(subst ",,$(repo_wireless_regdb_tar_url))
wireless_regdb_TARBALL := $(notdir $(wireless_regdb_URL))

$(eval $(call pkg_dirs,wireless_regdb,apps/utils))

wireless_regdb:
	@$(call dl_by_wget,wireless_regdb_tar,$(wireless_regdb_TARBALL))
	echo "Extracting wireless_regdb"
	if [ ! -d "$(UTILSDIR)"/wireless_regdb ]; then
		mkdir -p "$(UTILSDIR)"/wireless_regdb
		tar -xf $(FBDIR)/dl/$(wireless_regdb_TARBALL) --strip-components=1 --wildcards -C $(UTILSDIR)/wireless_regdb
	fi
	$(call pkg_prepare_build,wireless_regdb)
	mkdir -p $(wireless_regdb_PKGROOT)/lib/firmware
	cd "$(UTILSDIR)"/wireless_regdb
	cp -af regulatory.* $(wireless_regdb_PKGROOT)/lib/firmware
	$(call fbprint_d,"wireless_regdb")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/utils/wireless_regdb/debian. Requires 'make wireless_regdb' to have
# populated the recipe pkgroot first.
wireless_regdb_deb: wireless_regdb
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/wireless_regdb
