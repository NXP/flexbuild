# Machine family: imx91
# Covers: imx91evk, imx91frdm, imx91sfrdm
# TODO: fill in imx91-specific package lists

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