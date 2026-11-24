# Machine family: imx95
# Covers: imx95-15x15-evk, imx95-15x15-frdm,
#         imx95-19x19-evk, imx95-19x19-frdm-pro
#
# Package sets derived from nxp_imx_common + nxp_imx_imx95 (+ nxp_imx_ara2),
# peer dependencies from document_imx95_andy.md (columns 3/4), runtime
# dependencies from columns 5/7 completed with the imx8mp configuration.

# ── Scenario package sets ─────────────────────────────────────────────────────
SCENARIOS: dict[str, list[str]] = {
    "foundation": [
        "kernel-modules-imx", "firmware-imx", "imx-firmware",
        "firmwared", "mcore-demo-imx95",
        # ── graphics ──────────────────────────────────────────────────
        "weston-imx95", "wayland-protocols", "libdrm", "mali-imx-imx95",
        "imx-dpu-g2d-imx95", "imx-g2d-samples-imx95", "vulkan-headers",
        "libgpuperfcnt-imx95", "gputop-imx95",
    ],
    "ara2": [
        "uiodma-module", "ara2-vision-examples", "eiq-aaf-connector",
        "gstreamer-plugins-ara240", "imx-nxp-ara2", "llm-edge-studio",
        "optimum-ara", "vlm-edge-studio", "uv",
        "gstreamer", "gst-plugins-base-imx95", "gst-plugins-good",
        "gst-plugins-bad", "gst-python", "alsa-lib", "libdrm", "wayland-protocols",
        "imx-dpu-g2d-imx95", "mali-imx-imx95",
        "imx-gst-plugin-imx95", "imx-codec", "imx-parser",
        "weston-imx95", "imx-g2d-samples-imx95", "vulkan-headers",
        "libgpuperfcnt-imx95", "gputop-imx95",
        "nnstreamer", "nnstreamer-edge", "tflite", "flatbuffers",
    ],
    "graphics": [
        "weston-imx95", "wayland-protocols", "libdrm", "mali-imx-imx95",
        "imx-dpu-g2d-imx95", "imx-g2d-samples-imx95", "vulkan-headers",
        "libgpuperfcnt-imx95", "gputop-imx95",
    ],
    "multimedia_audio_dsp": [
        "gstreamer", "gst-plugins-base-imx95", "gst-plugins-good",
        "gst-plugins-bad", "gst-python", "alsa-lib", "alsa-state",
        "imx-alsa-plugin", "imx-sw-pdm", "nxp-afe", "imx-dspc-asrc",
        "sof-zephyr-imx95",
        "libdrm", "wayland-protocols", "imx-dpu-g2d-imx95", "mali-imx-imx95",
    ],
    "video_vpu": [
        "imx-gst-plugin-imx95", "imx-codec", "imx-parser",
        "gstreamer", "gst-plugins-base-imx95", "gst-plugins-bad", "alsa-lib",
        "libdrm", "wayland-protocols", "imx-dpu-g2d-imx95", "mali-imx-imx95",
    ],
    "camera_isp": [
        "libcamera-imx95", "neo-ipa-uguzzi", "imx-camera-rotation-imx95",
        "gstreamer", "gst-plugins-base-imx95", "alsa-lib", "wayland-protocols",
        "libdrm", "imx-dpu-g2d-imx95", "mali-imx-imx95",
    ],
    "ml_inference": [
        "tflite", "flatbuffers", "neutron-imx95", "tflite-neutron-delegate-imx95",
        "nnstreamer", "nnstreamer-edge", "gstreamer",
        "gst-plugins-base-imx95", "alsa-lib", "libdrm", "wayland-protocols",
        "imx-dpu-g2d-imx95", "mali-imx-imx95",
    ],
    "ml_demos": [
        "eiq-examples-imx95", "imx-nnstreamer-examples",
        "nnstreamer", "nnstreamer-edge", "tflite", "flatbuffers",
        "neutron-imx95", "tflite-neutron-delegate-imx95",
        "gstreamer", "gst-plugins-base-imx95", "gst-plugins-good",
        "gst-plugins-bad", "alsa-lib", "libdrm", "wayland-protocols",
        "imx-dpu-g2d-imx95", "mali-imx-imx95", "libgpuperfcnt-imx95",
    ],
    "security": [
        "optee-os-imx95", "optee-client", "optee-test", "secure-obj",
        "imx-smw-imx95", "imx-secure-enclave-imx95",
        "openssl", "openssl-provider-se05x",
        "cryptodev-linux-imx", "mbedtls", "ecc-example",
    ],
    "networking": [
        "dpdk", "openssl", "tsntool", "nxp-wlan-bt", "wireless-regdb",
    ],
    "platform_test": [
        "imx-test", "perf", "ssat", "libdrm", "alsa-lib",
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
        # ── nxp_imx_imx95 ───────────────────────────────────────────────────
        "eiq-examples-imx95", "gputop-imx95", "gst-plugins-base-imx95",
        "gtec-demo-framework-imx95", "imx-camera-rotation-imx95",
        "imx-demo-experience", "imx-demos-list", "imx-dpu-g2d-imx95",
        "imx-g2d-samples-imx95", "imx-gst-plugin-imx95",
        "imx-secure-enclave-imx95", "imx-smw-imx95", "libcamera-imx95",
        "libgpuperfcnt-imx95", "mali-imx-imx95", "mcore-demo-imx95",
        "neo-ipa-uguzzi", "neutron-imx95", "optee-os-imx95",
        "sof-zephyr-imx95", "tflite-neutron-delegate-imx95", "weston-imx95",
    ],
}

# ── Package name -> required lib class sets ───────────────────────────────────
PKG_TO_LIB_CLASSES: dict[str, list[str]] = {
    # ── imx95-specific packages ──────────────────────────────────────────────
    "eiq-examples-imx95": [],
    "gputop-imx95": [],
    "gst-plugins-base-imx95": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "audio_bt_libs",
        "audio_bt_tools",
        "multimedia_net_libs",
        "multimedia_net_tools",
    ],
    "gtec-demo-framework-imx95": [],
    "imx-camera-rotation-imx95": [
        "qt6_wayland_qml_libs",
        "opencv_libs",
    ],
    "imx-demo-experience": [
        "qt6_wayland_qml_libs",
        "ncurses_libs",
        "python_libs",
        "python_tools",
    ],
    "imx-demos-list": [],
    "imx-dpu-g2d-imx95": [],
    "imx-g2d-samples-imx95": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
    ],
    "imx-gst-plugin-imx95": [
        "multimedia_net_libs",
        "multimedia_net_tools",
        "input_libs",
    ],
    "imx-secure-enclave-imx95": [],
    "imx-smw-imx95": [
        "unclassified_libs",
    ],
    "libcamera-imx95": [
        "libcamera_libs",
    ],
    "libgpuperfcnt-imx95": [],
    "mali-imx-imx95": [],
    "mcore-demo-imx95": [],
    "neo-ipa-uguzzi": [],
    "neutron-imx95": [],
    "optee-os-imx95": [],
    "sof-zephyr-imx95": [],
    "tflite-neutron-delegate-imx95": [],
    "weston-imx95": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "input_libs",
        "weston_seat_libs",
        "weston_seat_tools",
    ],
    # ── nxp_imx_ara2 ────────────────────────────────────────────────────────
    "ara2-vision-examples": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
        "gtk_libs",
    ],
    "eiq-aaf-connector": [],
    "gstreamer-plugins-ara240": [],
    "imx-nxp-ara2": [],
    "llm-edge-studio": [
        "qt6_wayland_qml_libs",
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
    ],
    "optimum-ara": [],
    "uiodma-module": [],
    "vlm-edge-studio": [
        "qt6_wayland_qml_libs",
    ],
    # ── nxp_imx_common ──────────────────────────────────────────────────────
    "alsa-lib": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "alsa-state": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "dpdk": [
        "multimedia_net_libs",
        "multimedia_net_tools",
        "perf_tools",
    ],
    "ecc-example": [],
    "firmwared": [
        "glib_libs",
        "glib_tools",
        "base_libs_tools",
    ],
    "firmware-imx": [],
    "flatbuffers": [],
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
    "imx-codec": [],
    "imx-dspc-asrc": [],
    "imx-firmware": [],
    "imx-nnstreamer-examples": [
        "glib_libs",
        "glib_tools",
    ],
    "imx-parser": [],
    "imx-sw-pdm": [],
    "imx-test": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "libdrm": [
        "display_x11_cairo_libs",
        "display_x11_cairo_tools",
    ],
    "mbedtls": [],
    "nnstreamer": [
        "glib_libs",
        "glib_tools",
        "xml_json_config_libs",
        "python_libs",
        "python_tools",
    ],
    "nnstreamer-edge": [],
    "nxp-afe": [
        "audio_bt_libs",
        "audio_bt_tools",
    ],
    "openssl": [],
    "openssl-provider-se05x": [],
    "optee-client": [],
    "optee-test": [],
    "perf": [
        "perf_libs",
        "perf_tools",
        "python_libs",
        "python_tools",
        "unclassified_libs",
    ],
    "secure-obj": [],
    "ssat": [],
    "tflite": [
        "python_libs",
        "python_tools",
    ],
    "tsntool": [],
    "uv": [],
    "vulkan-headers": [],
    "wayland-protocols": [],
    "wireless-regdb": [],
    "kernel-modules-imx": [],
    "cryptodev-linux-imx": [],
    "nxp-wlan-bt": [],
}

# ── Scenario -> lib class direct mapping (classes not traceable via top-level packages) ──
SCENARIO_TO_LIB_CLASSES: dict[str, list[str]] = {
    "foundation": [
        "base_libs_tools",
    ],
    "graphics": [
        "gpu_gl_vulkan_libs",
        "demo3d_libs",
    ],
    "camera_isp": [
        "libcamera_libs",
        "libcamera_tools",
    ],
    "ml_demos": [
        "gpu_gl_vulkan_libs",
    ],
    "ara2": [
        "gpu_gl_vulkan_libs",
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
        "unclassified_tools",
    ],
}
