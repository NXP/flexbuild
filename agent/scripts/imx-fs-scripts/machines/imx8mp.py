# Machine family: imx8mp
# Covers: imx8mpevk, imx8mpfrdm

# ── Scenario package sets ─────────────────────────────────────────────────────
SCENARIOS: dict[str, list[str]] = {
    "foundation": [
        "kernel-modules-imx", "firmware-imx", "imx-firmware",
        "firmwared", "mcore-demo-imx8mp", "openssl", 
        # ── graphics ──────────────────────────────────────────────────
        "weston-imx8m", "wayland-protocols", "libdrm", "gpu-viv-imx8",
        "imx-gpu-g2d-imx8m", "imx-g2d-samples-imx8m", "vulkan-headers",
        "libgpuperfcnt-imx8", "gputop-imx8",
        # ── gstreamer ──────────────────────────────────────────────────
        "imx-nnstreamer-examples", "nnstreamer", "nnstreamer-edge", "gstreamer",
        "gst-plugins-good", "gst-plugins-bad", "gst-python",
        "gst-plugins-base-imx8m", "imx-gst-plugin-imx8mp",
        "alsa-lib", "alsa-state", "imx-codec", "imx-parser",
    ],
    "multimedia": [
        # ── camera ──────────────────────────────────────────────────
        "imx-isp-imx8mp", "isp-vvcam-module",
        "imx-camera-rotation-imx8m", "libdrm",
        "imx-gpu-g2d-imx8m", "gpu-viv-imx8","alsa-lib",
        # ── multimedia_audio ──────────────────────────────────────────────────
        "gstreamer", "gst-plugins-base-imx8m", "gst-plugins-good",
        "gst-plugins-bad", "gst-python", "alsa-lib", "alsa-state",
        "imx-alsa-plugin", "imx-sw-pdm", "nxp-afe", "imx-dspc-asrc",
        "imx-dsp-imx8mp", "imx-dsp-codec-ext-imx8mp", "sof-zephyr-imx8",
        "libdrm", "wayland-protocols", "imx-gpu-g2d-imx8m", "gpu-viv-imx8",
        # ── video_vpu ──────────────────────────────────────────────────
        "imx-gst-plugin-imx8mp", "imx-codec", "imx-parser",
        "imx-vpuwrap-imx8mp", "imx-vpu-hantro-imx8mp", "alsa-lib",
        "imx-vpu-hantro-vc-imx8mp", "imx-vpu-hantro-daemon-imx8mp",
        "gstreamer", "gst-plugins-base-imx8m", "gst-plugins-bad",
        "libdrm", "imx-gpu-g2d-imx8m", "gpu-viv-imx8", "wayland-protocols",
    ],
    # ML is under validation and temporarily unsupported as a standalone scenario.
    "ml": [
        "tflite", "flatbuffers", "tim-vx-imx8", "tflite-vx-delegate-imx8",
        "nnstreamer", "nnstreamer-edge", "gstreamer", "alsa-lib",
        "gst-plugins-base-imx8m", "libdrm", "imx-gpu-g2d-imx8m", "gpu-viv-imx8",
        # ── ml_demos ──────────────────────────────────────────────────
        "imx-nnstreamer-examples", "imx-smart-fitness", "imx-smart-kitchen", "alsa-lib",
        "nnshark-imx8mp", "nnstreamer", "nnstreamer-edge", "tflite", "flatbuffers",
        "gstreamer", "gst-plugins-base-imx8m", "gst-plugins-good", "gst-plugins-bad",
        "libdrm", "wayland-protocols", "imx-gpu-g2d-imx8m", "gpu-viv-imx8",
        "libgpuperfcnt-imx8",
    ],
    "security": [
        "optee-os-imx8mp", "optee-client", "optee-test", "secure-obj",
        "imx-smw-imx8mp", "keyctl-caam", "openssl", "openssl-provider-se05x",
        "cryptodev-linux-imx", "mbedtls", "ecc-example",
    ],
    "networking": [
        "dpdk", "tsntool", "nxp-wlan-bt", "wireless-regdb",
    ],
    "platform_test": [
        "imx-test", "perf", "ssat",
    ],
    "all_gopoint_demos": [
        # ── nxp_imx_common ──────────────────────────────────────────────────
        "alsa-lib", "alsa-state", "dpdk", "ecc-example",
        "firmwared", "firmware-imx", "flatbuffers",
        "gst-plugins-bad", "gst-plugins-good", "gst-python", "gstreamer",
        "imx-alsa-plugin", "imx-codec", "imx-dspc-asrc", "imx-firmware",
        "imx-nnstreamer-examples", "imx-parser", "imx-sw-pdm", "imx-test",
        "libdrm", "mbedtls", "nnstreamer", "nnstreamer-edge", "nxp-afe",
        "openssl", "openssl-provider-se05x", "optee-client", "optee-test",
        "perf", "secure-obj", "ssat", "tflite", "tsntool", "uv",
        "vulkan-headers", "wayland-protocols", "wireless-regdb",
        "kernel-modules-imx", "cryptodev-linux-imx", "nxp-wlan-bt",
        # ── nxp_imx_ara2 ────────────────────────────────────────────────────
        "uiodma-module", "ara2-vision-examples", "eiq-aaf-connector",
        "gstreamer-plugins-ara240", "imx-nxp-ara2", "llm-edge-studio",
        "optimum-ara", "vlm-edge-studio",
        # ── nxp_imx_imx8mp ──────────────────────────────────────────────────
        "gputop-imx8", "gpu-viv-imx8", "gst-plugins-base-imx8m",
        "gtec-demo-framework-imx8m", "imx-camera-rotation-imx8m",
        "imx-demo-experience", "imx-demos-list",
        "imx-dsp-codec-ext-imx8mp", "imx-dsp-imx8mp", "imx-ebike-vit",
        "imx-g2d-samples-imx8m", "imx-gpu-g2d-imx8m",
        "imx-gst-plugin-imx8mp", "imx-isp-imx8mp",
        "imx-smart-fitness", "imx-smart-kitchen", "imx-smw-imx8mp",
        "imx-vpu-hantro-daemon-imx8mp", "imx-vpu-hantro-imx8mp",
        "imx-vpu-hantro-vc-imx8mp", "imx-vpuwrap-imx8mp",
        "keyctl-caam", "libgpuperfcnt-imx8", "mcore-demo-imx8mp",
        "nnshark-imx8mp", "optee-os-imx8mp", "sof-zephyr-imx8",
        "tflite-vx-delegate-imx8", "tim-vx-imx8", "weston-imx8m",
        "isp-vvcam-module",
    ],
}

# ── Package name -> required lib class sets ───────────────────────────────────
PKG_TO_LIB_CLASSES: dict[str, list[str]] = {
    "gst-plugins-base-imx8m": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "audio_bt_libs",
        "audio_bt_tools",
        "multimedia_net_libs",
        "multimedia_net_tools",
    ],
    "imx-camera-rotation-imx8m": [
        "qt6_wayland_qml_libs",
        "opencv_libs",
    ],
    "imx-demo-experience": [
        "qt6_wayland_qml_libs",
        "ncurses_libs",
        "python_libs",
        "python_tools",
    ],
    "imx-g2d-samples-imx8m": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
    ],
    "imx-gst-plugin-imx8mp": [
        "multimedia_net_libs",
        "multimedia_net_tools",
        "input_libs",
    ],
    "imx-isp-imx8mp": [
        "xml_json_config_libs",
    ],
    "imx-smart-fitness": [
        "glib_libs",
        "glib_tools",
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
    ],
    "imx-smw-imx8mp": [
        "unclassified_libs",
        "network_tool_libs",
    ],
    "nnshark-imx8mp": [
        "multimedia_net_libs",
        "multimedia_net_tools",
    ],
    "tflite-vx-delegate-imx8": [
        "python_libs",
        "python_tools",
    ],
    "weston-imx8m": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "input_libs",
        "weston_seat_libs",
        "weston_seat_tools",
    ],
    "dpdk": [
        "multimedia_net_libs",
        "multimedia_net_tools",
        "perf_tools",
    ],
    "firmwared": [
        "glib_libs",
        "glib_tools",
        "base_libs_tools",
    ],
    "gst-plugins-bad": [
        "multimedia_net_libs",
        "multimedia_net_tools",
        "audio_bt_libs",
        "audio_bt_tools",
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "gtk_libs",
    ],
    "gst-plugins-good": [
        "multimedia_net_libs",
        "multimedia_net_tools",
        "audio_bt_libs",
        "audio_bt_tools",
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "gtk_libs",
    ],
    "gst-python": [
        "python_libs",
        "python_tools",
    ],
    "gstreamer": [
        "glib_libs",
        "glib_tools",
    ],
    "imx-alsa-plugin": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "imx-nnstreamer-examples": [
        "glib_libs",
        "glib_tools",
    ],
    "imx-test": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "libdrm": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
    ],
    "nnstreamer": [
        "glib_libs",
        "glib_tools",
        "xml_json_config_libs",
        "python_libs",
        "python_tools",
    ],
    "nxp-afe": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "perf": [
        "perf_libs",
        "perf_tools",
        "python_libs",
        "python_tools",
        "unclassified_libs",
        "network_tool_libs",
    ],
    "tflite": [
        "python_libs",
        "python_tools",
    ],
    "ara2-vision-examples": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "gtk_libs",
    ],
    "llm-edge-studio": [
        "qt6_wayland_qml_libs",
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
    ],
    "vlm-edge-studio": [
        "qt6_wayland_qml_libs",
    ],
    "imx-ebike-vit": [],      # xkb-data already in display_x11_cairo_libs
    "imx-smart-kitchen": [],  # same
    # The following packages need no extra runtime libraries
    "gputop-imx8": [],
    "gpu-viv-imx8": [],
    "gtec-demo-framework-imx8m": [],
    "imx-demos-list": [],
    "imx-dsp-codec-ext-imx8mp": [],
    "imx-dsp-imx8mp": [],
    "imx-gpu-g2d-imx8m": [],
    "imx-vpu-hantro-daemon-imx8mp": [],
    "imx-vpu-hantro-imx8mp": [],
    "imx-vpu-hantro-vc-imx8mp": [],
    "imx-vpuwrap-imx8mp": [],
    "keyctl-caam": [],
    "libgpuperfcnt-imx8": [],
    "mcore-demo-imx8mp": [],
    "optee-os-imx8mp": [],
    "sof-zephyr-imx8": [],
    "tim-vx-imx8": [],
    "isp-vvcam-module": [],
    "alsa-lib": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "alsa-state": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "ecc-example": [],
    "firmware-imx": [],
    "flatbuffers": [],
    "imx-codec": [],
    "imx-dspc-asrc": [],
    "imx-firmware": [],
    "imx-parser": [],
    "imx-sw-pdm": [],
    "mbedtls": [],
    "nnstreamer-edge": [],
    "openssl": [],
    "openssl-provider-se05x": [],
    "optee-client": [],
    "optee-test": [],
    "secure-obj": [],
    "ssat": [],
    "tsntool": [],
    "uv": [],
    "vulkan-headers": [],
    "wayland-protocols": [],
    "wireless-regdb": [],
    "kernel-modules-imx": [],
    "cryptodev-linux-imx": [],
    "nxp-wlan-bt": [],
    "uiodma-module": [],
    "eiq-aaf-connector": [],
    "gstreamer-plugins-ara240": [],
    "imx-nxp-ara2": [],
    "optimum-ara": [],
}

# ── Scenario -> lib class direct mapping (classes not traceable via top-level packages) ──
SCENARIO_TO_LIB_CLASSES: dict[str, list[str]] = {
    "foundation": [
        "base_libs_tools",
        "gpu_gl_vulkan_libs",
        "demo3d_libs",
    ],
    "multimedia": [
        "libcamera_libs",
        "libcamera_tools",
    ],
    "ml": [
        "gpu_gl_vulkan_libs",
    ],
    "networking": [
        "unclassified_libs",
        "network_tool_libs",
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "all_gopoint_demos": [
        "gpu_gl_vulkan_libs",
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "gtk_libs",
        "qt6_wayland_qml_libs",
        "opencv_libs",
        "python_libs",
        "python_tools",
        "audio_bt_libs",
        "audio_bt_tools",
        "multimedia_net_libs",
        "multimedia_net_tools",
        "libcamera_libs",
        "libcamera_tools",
        "demo3d_libs",
        "input_libs",
        "weston_seat_libs",
        "weston_seat_tools",
        "xml_json_config_libs",
        "glib_libs",
        "glib_tools",
        "perf_libs",
        "perf_tools",
        "ncurses_libs",
        "unclassified_libs",
        "network_tool_libs",
        "unclassified_tools",
    ],
}
