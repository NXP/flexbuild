# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX vc8000e encoder library on imx8mp

$(eval $(call pkg_dirs,imx_vpu_hantro_vc,apps/multimedia))

imx_vpu_hantro_vc:
	@$(call dl_by_wget,vpu_hantro_vc_bin,vpu_hantro_vc.bin)
	$(call pkg_check_sysroot,imx_vpu_hantro_vc)
	$(call pkg_prepare_build,imx_vpu_hantro_vc)
	cd $(MMDIR)
	if [ ! -d "$(imx_vpu_hantro_vc_S)" ]; then
		chmod +x $(FBDIR)/dl/vpu_hantro_vc.bin
		$(FBDIR)/dl/vpu_hantro_vc.bin --auto-accept --force $(LOG_MUTE)
		mv $(basename $(notdir $(repo_vpu_hantro_vc_bin_url))) imx_vpu_hantro_vc
	fi
	$(call fbprint_b,"imx_vpu_hantro_vc")
	mkdir -p $(imx_vpu_hantro_vc_PKGROOT)
	cp -af $(imx_vpu_hantro_vc_S)/usr $(imx_vpu_hantro_vc_PKGROOT)/
	cp -af $(imx_vpu_hantro_vc_S)/unit_tests $(imx_vpu_hantro_vc_PKGROOT)/
	$(call fbprint_d,"imx_vpu_hantro_vc")
