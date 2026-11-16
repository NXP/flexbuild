# Machine family: imx91
# Covers: imx91evk, imx91frdm, imx91sfrdm
# TODO: fill in imx91-specific package lists

SCENARIOS: dict[str, list[str]] = {
    "foundation": [],
    "ara2": [],
    "graphics": [],
    "multimedia_audio_dsp": [],
    "video_vpu": [],
    "camera_isp": [],
    "ml_inference": [],
    "ml_demos": [],
    "security": [],
    "networking": [],
    "platform_test": [],
    "all_gopoint_demos": [],
}

PKG_TO_LIB_CLASSES: dict[str, list[str]] = {}

SCENARIO_TO_LIB_CLASSES: dict[str, list[str]] = {}