# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# section: iMX gopoint
# description: NXP nxp_demo_experience_assets
# 
# depends on: alsa-lib nxp-afe imx-voiceui
#

$(eval $(call pkg_dirs,nxp_demo_experience_assets,apps/gopoint))

nxp_demo_experience_assets:
	@$(call fbprint_b,"nxp_demo_experience_assets")
	 $(call download_repo,nxp_demo_experience_assets,apps/gopoint)
	 $(call patch_apply,nxp_demo_experience_assets,apps/gopoint)
	 $(call pkg_check_sysroot,nxp_demo_experience_assets)
	 $(call pkg_prepare_build,nxp_demo_experience_assets)
	 $(call fbprint_d,"nxp_demo_experience_assets")
