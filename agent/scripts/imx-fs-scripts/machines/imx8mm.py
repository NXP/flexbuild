# Machine family: imx8mm
# Covers: imx8mmevk
# TODO: fill in imx8mm-specific package lists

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
