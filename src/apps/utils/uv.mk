# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# uv - Astral's fast Python package/venv manager, installed as a standalone,
# prebuilt aarch64 binary extracted from the official PyPI wheel. No pip and no
# compilation are involved, so there is no PEP 668 externally-managed-environment
# warning on Debian 13. Independent of DEV_ARA2.
#
# The wheel is a zip; the self-contained uv/uvx binaries live under
# uv-<ver>.data/scripts/. This recipe simply unpacks them into the target
# /usr/bin (Yocto-style do_install). See include/pkgbuild.mk.

uv_URL   := $(subst ",,$(repo_uv_bin_url))
uv_WHEEL := $(notdir $(uv_URL))

$(eval $(call pkg_dirs,uv,apps/utils))

uv:
	@$(call dl_by_wget,uv_bin,$(uv_WHEEL))
	 $(call fbprint_b,"uv")
	 $(call pkg_prepare_build,uv)
	 cd $(uv_B)
	 # The wheel is a zip; extract the self-contained uv/uvx binaries.
	 unzip -o $(FBDIR)/dl/$(uv_WHEEL) -d $(uv_B)/wheel $(LOG_MUTE)
	 install -d $(uv_PKGROOT)/usr/bin
	 install -m 0755 $(uv_B)/wheel/uv-*.data/scripts/uv  $(uv_PKGROOT)/usr/bin/uv
	 install -m 0755 $(uv_B)/wheel/uv-*.data/scripts/uvx $(uv_PKGROOT)/usr/bin/uvx
	 $(call fbprint_d,"uv")

# Package the staged binaries into a Debian .deb using the control dir under
# src/apps/utils/uv/debian.
uv_deb: uv
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/uv
