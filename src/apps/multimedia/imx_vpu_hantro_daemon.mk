# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX VPU HANTRO V4L2 Daemon for IMX8MM, IMX8MP, IMX8MQ

# /usr/bin/vsidaemon
# for 8mm (845): -lhantro -lg1 -lhantro_h1
# for 8mq (850): -lhantro -lg1
# for 8mp (865): -lhantro -lg1 -lhantro_vc8000e

# Build a single SoC platform per invocation, selected from the active
# CONFIG_SOC_* Kconfig option, instead of building the whole SOCLIST at once.
# This avoids the two-platform-in-one-pass build and the vsidaemon-<soc>
# rename dance that was previously needed to keep the outputs from colliding.
# The imx_vpu_hantro_vc (VC8000E encoder) library only exists on the IMX8MP
# platform, so it is added as a conditional dependency only for that SoC.
ifeq ($(CONFIG_SOC_IMX8MP),y)
imx_vpu_hantro_daemon_SOCPLAT := IMX8MP
imx_vpu_hantro_daemon_LIBDEPS := imx_vpu_hantro imx_vpu_hantro_vc
else ifeq ($(CONFIG_SOC_IMX8MM),y)
imx_vpu_hantro_daemon_SOCPLAT := IMX8MM
imx_vpu_hantro_daemon_LIBDEPS := imx_vpu_hantro
endif


# Derive the tarball name automatically from the download URL defined in
# configs/sdk.yml (repo_vpu_hantro_daemon_tar_url), so bumping the version only
# needs a single change in the YAML. Strip any double quotes that parse_yaml.py
# wraps around the URL before $(notdir), otherwise the trailing quote leaks into
# the tarball name and the single-quoted flock string in dl_by_wget.
imx_vpu_hantro_daemon_URL     := $(subst ",,$(repo_vpu_hantro_daemon_tar_url))
imx_vpu_hantro_daemon_TARBALL := $(notdir $(imx_vpu_hantro_daemon_URL))

# The SoC-selected dependency list is kept in imx_vpu_hantro_daemon_LIBDEPS (a
# private name, not the pkg_dirs-managed _DEPS) and passed directly to
# pkg_make_sysroot. Leaving the pkg_dirs 3rd argument empty keeps this recipe
# consistent with every other src/apps recipe, which declare dependencies at
# the pkg_make_sysroot call. The hantro_dec/hantro_VC8000E_enc headers (e.g.
# dwl.h) land in the recipe-sysroot via that overlay.
$(eval $(call pkg_dirs,imx_vpu_hantro_daemon,apps/multimedia))


imx_vpu_hantro_daemon: $(imx_vpu_hantro_daemon_LIBDEPS)
	@$(call dl_by_wget,vpu_hantro_daemon_tar,$(imx_vpu_hantro_daemon_TARBALL))
	$(call pkg_make_sysroot,imx_vpu_hantro_daemon,$(imx_vpu_hantro_daemon_LIBDEPS))
	$(call pkg_prepare_build,imx_vpu_hantro_daemon)
	cd $(MMDIR)
	if [ ! -d "$(imx_vpu_hantro_daemon_S)" ]; then
		mkdir -p "$(imx_vpu_hantro_daemon_S)"
		tar xf $(FBDIR)/dl/$(imx_vpu_hantro_daemon_TARBALL) --strip-components=1 --wildcards -C $(imx_vpu_hantro_daemon_S)
	fi
	$(call fbprint_b,"imx_vpu_hantro_daemon")
	cd $(imx_vpu_hantro_daemon_S)
	sed -e 's|HANTRO_VC8000E_LIB_DIR =.*|HANTRO_VC8000E_LIB_DIR = $(imx_vpu_hantro_daemon_SYSROOT)/usr/lib|' \
	     -e 's|HANTRO_G1G2_LIB_DIR =.*|HANTRO_G1G2_LIB_DIR = $(imx_vpu_hantro_daemon_SYSROOT)/usr/lib|' \
	     -e 's|HANTRO_H1_LIB_DIR =.*|HANTRO_H1_LIB_DIR = $(imx_vpu_hantro_daemon_SYSROOT)/usr/lib|' \
	     -e 's|CTRLSW_HDRPATH =.*|CTRLSW_HDRPATH = $(imx_vpu_hantro_daemon_SYSROOT)/usr/include|' -i Makefile
	$(MAKE) clean $(LOG_MUTE)
	$(MAKE) SDKTARGETSYSROOT=$(imx_vpu_hantro_daemon_SYSROOT) DEST_DIR=$(imx_vpu_hantro_daemon_PKGROOT) PLATFORM=$(imx_vpu_hantro_daemon_SOCPLAT) $(LOG_MUTE)
	$(MAKE) SDKTARGETSYSROOT=$(imx_vpu_hantro_daemon_SYSROOT) DEST_DIR=$(imx_vpu_hantro_daemon_PKGROOT) PLATFORM=$(imx_vpu_hantro_daemon_SOCPLAT) install $(LOG_MUTE)
# 	mv $(imx_vpu_hantro_daemon_PKGROOT)/usr/bin/vsidaemon $(imx_vpu_hantro_daemon_PKGROOT)/usr/bin/vsidaemon-$(imx_vpu_hantro_daemon_SOCPLAT)
	$(call fbprint_d,"imx_vpu_hantro_daemon")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/imx_vpu_hantro_daemon/debian. Requires 'make imx_vpu_hantro_daemon' to have
# populated the recipe pkgroot first.
imx_vpu_hantro_daemon_deb: imx_vpu_hantro_daemon
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/imx_vpu_hantro_daemon
