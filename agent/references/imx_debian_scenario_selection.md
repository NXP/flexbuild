# NXP Debian Scenario Selection Reference

## Purpose

Map user requirements to the minimum required scenario arrays. Select array names only.

## Selection Rules

1. Always include `foundation`.
2. Select the smallest combination that satisfies the user's requested functions.
3. Add a scenario only when the user explicitly needs its capability.
4. Do not assume that Camera, ML, Graphics, Multimedia, or VPU automatically require one another.
5. If a requirement is unclear and would change the result, ask a short targeted question.
6. Do not select `all_gopoint_demos` for normal filesystem customization.

## Scenario Mapping

- `foundation`
  - Mandatory for every image.
  - Basic NXP platform support required by all other scenarios.

- `ara2`
  - Select for explicit ARA2 hardware, acceleration, applications, or demos.
  - Generic AI or ML requests should use `ml_inference` instead.

- `graphics`
  - Select for Weston, Wayland, GUI, local display, GPU rendering, G2D, or graphics diagnostics.

- `multimedia_audio_dsp`
  - Select for GStreamer multimedia pipelines, audio playback/capture, ALSA, DSP audio, or voice front end.

- `video_vpu`
  - Select for hardware video encoding/decoding, VPU, or hardware codec processing.
  - For a complete video pipeline, it is usually combined with `multimedia_audio_dsp`.

- `camera_isp`
  - Select for camera capture, image sensors, ISP, or vision input.
  - Add Graphics only for local preview, ML only for inference, and VPU only for hardware video codecs.

- `ml_inference`
  - Select for deployed AI/ML inference, such as classification, detection, or segmentation.
  - Use this for generic ML unless ARA2 is explicitly requested.

- `ml_demos`
  - Select for NXP ML demos, smart application demos, or ML pipeline demonstrations and profiling.
  - Do not select for a production inference runtime alone.

- `security`
  - Select for OP-TEE, trusted execution, secure storage, hardware-backed keys, cryptographic middleware, or security validation.

- `networking`
  - Select for NXP Wi-Fi/Bluetooth enablement, TSN, deterministic Ethernet, DPDK, or specialized packet processing.
  - Ordinary application networking alone does not require this scenario.

- `platform_test`
  - Select for board validation, diagnostics, functional tests, benchmarks, performance profiling, or manufacturing tests.
  - Includes NXP platform test tools and `perf` for analyzing system, application, and network-stack performance bottlenecks.
  - Avoid in trimmed production images unless testing, diagnostics, or profiling is required.
  
- `all_gopoint_demos`
  - Select only when the user explicitly requests a **full image**, **full Debian image**, or the complete **GoPoint** environment.
  - This scenario includes all scenarios and installs all NXP Debian packages and all runtime packages.
  - It is not suitable for normal filesystem trimming and should not be combined with other scenario arrays.

## Combination Logic

Start with:

```text
foundation
```

Then add arrays according to the requested data flow:

- Input: Camera -> `camera_isp`
- Processing: ML -> `ml_inference`
- Processing: ARA2 -> `ara2`
- Processing: Hardware video codec -> `video_vpu`
- Media framework or audio -> `multimedia_audio_dsp`
- Output: Local display or GUI -> `graphics`
- Connectivity: Specialized NXP networking -> `networking`
- Protection: Trusted or hardware-backed security -> `security`
- Validation: Test, benchmark, or diagnostics -> `platform_test`
- Demo content: ML demos -> `ml_demos`
- Full untrimmed image: -> `all_gopoint_demos` plus mandatory `foundation`

## Required Agent Output

Return only the selected array names, one per line. Always place `foundation` first.

> Step 2 uses this result directly, writes the selected array to the task note, and reports it in the conversation. A separate scenario confirmation is needed only when the selection is ambiguous.
