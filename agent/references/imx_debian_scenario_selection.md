# NXP Debian Scenario Selection Reference

## Purpose

Map user requirements to the minimum required scenario arrays. Select array names only.

## Selection Rules

1. Include `foundation` in every selection except when choosing `all_gopoint_demos`, which is selected alone and includes the foundation package set.
2. Select the smallest combination that satisfies the user's requested functions.
3. Add a scenario only when the user explicitly needs its capability.
4. If a requirement is unclear and would change the result, ask a short targeted question.

## Scenario Mapping

- `foundation`
  - Baseline package; `all_gopoint_demos` includes it.
  - Provides basic NXP platform support, graphics support limited to Qt Base, and common GStreamer-related packages.

- `multimedia`
  - Combines the former camera/ISP, video/VPU, and multimedia audio/DSP package sets.
  - Select for camera capture, image sensors, ISP, hardware video encoding/decoding, VPU codecs, GStreamer multimedia pipelines, audio playback/capture, ALSA, DSP audio, or voice front end.

- `ml`
  - Combines the former ML inference and ML demo package sets.
  - Select for deployed AI/ML inference, such as classification, detection, or segmentation, and for NXP ML/smart-application demos, ML pipelines, or profiling.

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
  - Select when the user requests GoPoint demos or a full image of the complete demo environment, including ARA2 accelerator support, VLM/LLM demos, and a preinstalled Chrome browser.
  - Includes all scenario package sets, all NXP Debian packages, and all runtime packages. Selecting this option automatically includes all available scenarios.

## Combination Logic

For a normal customized image, start with:

```text
foundation
```

Then add arrays according to the requested capabilities:

- Camera, ISP, audio, or hardware video codec -> `multimedia`
- ML inference or ML demos -> `ml`
- Specialized NXP networking -> `networking`
- Trusted or hardware-backed security -> `security`
- Testing, benchmarks, diagnostics, or profiling -> `platform_test`
- GoPoint demos, including ARA2 acceleration or VLM/LLM demos -> `all_gopoint_demos` alone

## Required Agent Output

Return only the selected array names, one per line. Place `foundation` first for normal selections. If `all_gopoint_demos` is selected, return it alone because it includes the foundation package set.

> Step 2 uses this result directly, writes the selected array to the task note, and reports it in the conversation. A separate scenario confirmation is needed only when the selection is ambiguous.
