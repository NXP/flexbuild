# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# section: iMX multimedia
# description: NXP RetuneDSP Voice Seeker Libraries
# 
# depends on: alsa-lib nxp-afe
#

IMX_VOICE_PLAYER_DIR = $(GPNT_APPS_FOLDER)/scripts/multimedia/imx-voiceplayer

$(eval $(call pkg_dirs,imx_voiceui,apps/gopoint))

ifeq ($(CONFIG_SOC_IMX8),y)
	VOICEUI_ARCH = CortexA53
else
	VOICEUI_ARCH = CortexA55
endif

imx_voiceui:
#imx_voiceui: nxp_afe nxp_demo_experience_assets
	@$(call download_repo,imx_voiceui,apps/gopoint)
	 $(call patch_apply,imx_voiceui,apps/gopoint)
	 $(call fbprint_b,"imx_voiceui")
	 $(call pkg_check_sysroot,imx_voiceui)
	 $(call pkg_prepare_build,imx_voiceui)
	 cd $(imx_voiceui_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_voiceui_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_voiceui_SYSROOT)"
	 install -d $(imx_voiceui_PKGROOT)/usr/lib/nxp-afe
	 install -d $(imx_voiceui_PKGROOT)/unit_tests/nxp-afe
	 $(MAKE) clean
	 exit 1
	 $(MAKE) all enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
		BUILD_ARCH=$(VOICEUI_ARCH) $(LOG_MUTE)
	 install -m 0644 release/libvoiceseekerlight.so.2.0 $(imx_voiceui_PKGROOT)/usr/lib/nxp-afe/
	 install -m 0755 release/voice_ui_app    $(imx_voiceui_PKGROOT)/unit_tests/nxp-afe/
	 install -m 0644 release/Config.ini    $(imx_voiceui_PKGROOT)/unit_tests/nxp-afe
# The following is for imx-voice-example
	 if [ "$(VOICEUI_ARCH)" = "CortexA53" ]; then
	 	cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-voice-demo/VIT_Model_en.h \
			vit/platforms/iMX8M_CortexA53/lib/VIT_Model_en.h
	 else
	 	cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-voice-demo/VIT_Model_en.h \
			vit/platforms/iMX9_CortexA55/lib/VIT_Model_en.h; \
	 fi
	 $(MAKE) clean
	 $(MAKE) VOICE_UI_APP enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
		BUILD_ARCH=$(VOICEUI_ARCH) $(LOG_MUTE)
	 install -d $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/bin
	 install -m 0755 release/voice_ui_app $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/bin/
	 exit 1
# The following is for smart-kitchen &&\
	 cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-smart-kitchen/VIT_Model_en.h \
		vit/platforms/iMX8M_CortexA53/lib/VIT_Model_en.h
	 cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-smart-kitchen/VIT_Model_en.h \
		vit/platforms/iMX9_CortexA55/lib/VIT_Model_en.h
	 $(MAKE) clean
	 $(MAKE) VOICE_UI_APP enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
		BUILD_ARCH=CortexA53 $(LOG_MUTE)
	 install -d $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/smart-kitchen
	 install -m 0755 release/voice_ui_app $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/smart-kitchen/voice_ui_app.a53
	 $(MAKE) clean
	 $(MAKE) VOICE_UI_APP enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
		BUILD_ARCH=CortexA55 $(LOG_MUTE)
	 install -m 0755 release/voice_ui_app $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/smart-kitchen/voice_ui_app.a55
# The following is for demo-experience-ebike-vit &&\
	 cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-ebike-vit/VIT_Model_en.h \
		vit/platforms/iMX8M_CortexA53/lib/VIT_Model_en.h
	 cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-ebike-vit/VIT_Model_en.h \
		vit/platforms/iMX9_CortexA55/lib/VIT_Model_en.h
	 $(MAKE) clean
	 $(MAKE) VOICE_UI_APP enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
		BUILD_ARCH=CortexA53 $(LOG_MUTE)
	 install -d $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/ebike-vit
	 install -m 0755 release/voice_ui_app $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/ebike-vit/voice_ui_app.a53
	 $(MAKE) clean
	 $(MAKE) VOICE_UI_APP enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
		BUILD_ARCH=CortexA55 $(LOG_MUTE)
	 install -m 0755 release/voice_ui_app $(imx_voiceui_PKGROOT)/$(GPNT_APPS_FOLDER)/scripts/multimedia/ebike-vit/voice_ui_app.a55
# The following is for demo-experience-voice-player &&\
	 cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-voice-player/VIT_Model_en.h \
		vit/platforms/iMX8M_CortexA53/lib/VIT_Model_en.h
	 cp -f $(GPDIR)/nxp_demo_experience_assets/build/demo-experience-voice-player/VIT_Model_en.h \
		vit/platforms/iMX9_CortexA55/lib/VIT_Model_en.h
	 $(MAKE) clean
	 $(MAKE) all enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
		BUILD_ARCH=CortexA53 $(LOG_MUTE)
	 install -d $(imx_voiceui_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)
	 install -d $(imx_voiceui_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)/i.MX8M_A53
	 install -d $(imx_voiceui_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)/i.MX9X_A55
	 install -m 0755 release/voice_ui_app $(imx_voiceui_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)/i.MX8M_A53
	 install -m 0755 release/libvoiceseekerlight.so.2.0 $(imx_voiceui_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)/i.MX8M_A53
	 $(MAKE) clean
	 $(MAKE) all enable-armv8=1 bindir=$(imx_voiceui_PKGROOT)/unit_tests/ libdir=$(imx_voiceui_PKGROOT)/usr/lib \
	 	BUILD_ARCH=CortexA55 $(LOG_MUTE)
	 install -m 0755 release/voice_ui_app $(imx_voiceui_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)/i.MX9X_A55
	 install -m 0755 release/libvoiceseekerlight.so.2.0 $(imx_voiceui_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)/i.MX9X_A55
	 $(call fbprint_d,"imx_voiceui")
