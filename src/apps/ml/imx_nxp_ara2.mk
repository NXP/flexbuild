# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# NXP RT-SDK Ara-2 - prebuilt SDK for the Kinara Ara-2 PCIe NPU add-in card,
# used on i.MX 8M Plus and i.MX 95. Provides usr/include/sdk_ara/dvapi.h and the
# Ara-2 client/inference libraries. No compilation; the downloaded payload is
# installed only into its own pkgroot (Yocto ${D}). The base sysroot is never
# modified; downstream recipes (e.g. nnstreamer's ara2 tensor_filter) compose
# their private recipe-sysroot from base sysroot + this pkgroot. See
# include/pkgbuild.mk.

# Derive the installer name automatically from the download URL defined in
# configs/sdk.yml (repo_imx_nxp_ara2_bin_url), so bumping the version only needs
# a single change in the YAML. Strip any double quotes that parse_yaml.py wraps
# around the URL before $(notdir), otherwise the trailing quote leaks into the
# installer name and the single-quoted flock string in dl_by_wget.
imx_nxp_ara2_URL       := $(subst ",,$(repo_imx_nxp_ara2_bin_url))
imx_nxp_ara2_INSTALLER := $(notdir $(imx_nxp_ara2_URL))

$(eval $(call pkg_dirs,imx_nxp_ara2,apps/ml))

imx_nxp_ara2:
	@$(call dl_by_wget,imx_nxp_ara2_bin,$(imx_nxp_ara2_INSTALLER))
	cd $(MLDIR)
	if [ ! -d "$(imx_nxp_ara2_S)" ]; then
		chmod +x $(FBDIR)/dl/$(imx_nxp_ara2_INSTALLER)
		$(FBDIR)/dl/$(imx_nxp_ara2_INSTALLER) --auto-accept --force $(LOG_MUTE)
		mv $(basename $(imx_nxp_ara2_INSTALLER)) imx_nxp_ara2
	fi
	$(call fbprint_b,"imx_nxp_ara2")
	$(call pkg_prepare_build,imx_nxp_ara2)
	cd $(imx_nxp_ara2_S)
	# Patch the payload install.sh UIODMA step. In flexbuild the uiodma kernel
	# module is built and packaged separately by the uiodma-module .deb and
	# installed under /lib/modules/<kernel>/extra; the payload's own
	# driver/uiodma.ko is not shipped. The stock install.sh reads
	# /usr/share/rt-sdk-ara240/driver/uiodma.ko for its vermagic check, gets an
	# empty value, and can exit 1 (Mismatch) before writing .postinstall-done,
	# which leaves the RT-SDK Ara-2 service unstarted. The patch keeps the
	# uiodma.ko location unchanged and instead confirms the driver via modinfo.
	$(call patch_apply,imx_nxp_ara2,apps/ml)
	# Preserve symlinks with cp -a: the payload ships a versioned tree
	# usr/share/rt-sdk-ara240_<ver> plus a usr/share/rt-sdk-ara240 -> versioned
	# dir symlink, which the udev handler path in 99-ara2.rules
	# (/usr/share/rt-sdk-ara240/scripts/ara2_udev_handler.sh) depends on.
	cp -af usr $(imx_nxp_ara2_PKGROOT)/
	cp -af etc $(imx_nxp_ara2_PKGROOT)/
	$(call fbprint_d,"imx_nxp_ara2")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/imx_nxp_ara2/debian. Requires 'make imx_nxp_ara2' to have
# populated the recipe pkgroot first.
imx_nxp_ara2_deb: imx_nxp_ara2
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/imx_nxp_ara2
