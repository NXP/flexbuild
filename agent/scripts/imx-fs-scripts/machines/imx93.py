# Machine family: imx93
# Covers: imx93evk, imx93frdm
# TODO: fill in imx93-specific package lists

SCENARIOS: dict[str, list[str]] = {
    "foundation": [],
    "multimedia": [],
    # ML is under validation and temporarily unsupported as a standalone scenario.
    "ml": [],
    "security": [],
    "networking": [],
    "platform_test": [],
    "all_gopoint_demos": [],
}

PKG_TO_LIB_CLASSES: dict[str, list[str]] = {}

SCENARIO_TO_LIB_CLASSES: dict[str, list[str]] = {}