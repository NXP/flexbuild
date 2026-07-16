# Copyright 2025-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
# Description: i.MX Video to Texture application
# 
# depends on: glib-2.0 gstreamer1.0 gstreamer1.0-plugins-good packagegroup-qt6-imx qtbase qtdeclarative qtdeclarative-native
#
IMX_VOICE_PLAYER_DIR = $(GPNT_APPS_FOLDER)/scripts/multimedia/imx-voiceplayer

$(eval $(call pkg_dirs,imx_voiceplayer,apps/gopoint))
imx_voiceplayer_SYSROOT := $(PKG_WORK_DIR)/imx_voiceplayer/recipe-sysroot

imx_voiceplayer: imx_voiceui
	@$(call download_repo,imx_voiceplayer,apps/gopoint)
	 $(call patch_apply,imx_voiceplayer,apps/gopoint)
	 $(call fbprint_b,"imx_voiceplayer")
	 $(call pkg_make_sysroot,imx_voiceplayer,imx_voiceui)
	 $(call pkg_prepare_build,imx_voiceplayer)
	 cd $(imx_voiceplayer_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_voiceplayer_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(imx_voiceplayer_SYSROOT)"
	 export CFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -I$(imx_voiceplayer_SYSROOT)/usr/lib/aarch64-linux-gnu/glib-2.0/include"
	 export CXXFLAGS="-O2 -pipe -g -fPIC -feliminate-unused-debug-types -I$(imx_voiceplayer_SYSROOT)/usr/lib/aarch64-linux-gnu/glib-2.0/include"
	 #### BUILD APP GUI ####
	 rm -rf app/build && mkdir -p app/build && cd app/build
	 qmake6 ../VoicePlayer.pro
	 make $(LOG_MUTE)
	 install -d -m 755 $(imx_voiceplayer_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)
	 install $(imx_voiceplayer_S)/app/build/VoicePlayer $(imx_voiceplayer_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)/
	 cp -af $(imx_voiceplayer_S)/scripts/* $(imx_voiceplayer_PKGROOT)/${IMX_VOICE_PLAYER_DIR}/
	 ####  BUILD APP COMPONENTS####
	 cd $(imx_voiceplayer_S)
	 rm -rf msgq/build && mkdir -p msgq/build && cd msgq/build
	 cmake .. && make $(LOG_MUTE)
	 install MsgQ $(imx_voiceplayer_PKGROOT)/$(IMX_VOICE_PLAYER_DIR)
	 #### VOICE_UI was built in imx_voiceui ####
	 #### BUILD VOICE ACTION COMPONENTS ####
	 cd $(imx_voiceplayer_S)/voiceAction
	 rm -rf build && make $(LOG_MUTE)
	 install -m 0755 build/btp $(imx_voiceplayer_PKGROOT)/${IMX_VOICE_PLAYER_DIR}
	 cp -af bridgeVoiceUI/* $(imx_voiceplayer_PKGROOT)/${IMX_VOICE_PLAYER_DIR}
	 $(call fbprint_d,"imx_voiceplayer")
