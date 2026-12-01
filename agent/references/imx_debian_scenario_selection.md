# NXP Debian Scenario Selection Reference

## Purpose

Select the smallest set of scenarios that meets the user's needs while minimizing rootfs footprint.

The scenario package mappings in this reference are currently implemented only for i.MX 8MP and i.MX 95 boards. Do not assume these scenario selections or package sets apply to other i.MX families; treat them as unsupported by this reference unless their mappings are added.

The selection result is the scenario array names to pass to the rootfs build workflow.

## Selection Rules

1. Include `foundation` in every selection except when choosing `all_gopoint_demos`, which is selected alone and includes the foundation package set.
2. Select the smallest combination that satisfies the user's requested functions.
3. Add a scenario only when the user explicitly needs its capability.
4. If a requirement is unclear and would change the result, ask a short targeted question.

## Scenario Mapping

- `foundation`
  - Baseline package; `all_gopoint_demos` includes it.
  - Provides core NXP platform support and a baseline set of graphics/GStreamer packages. The current board mappings also include GPU/G2D tools or samples (such as `gputop` and `imx-g2d-samples`) and some NNStreamer examples. Do not select the full GoPoint suite just to request baseline GPU/G2D capability or tools.

- `multimedia`
  - Combines the former camera/ISP, video/VPU, and multimedia audio/DSP package sets.
  - Select for the underlying media capability: camera capture, image sensors, ISP, hardware video encoding/decoding, VPU codecs, GStreamer pipelines, audio playback/capture, ALSA, DSP audio, or voice front end.
  - This is a capability/runtime stack, not a way to select an individual GoPoint demo. It may include demo-adjacent packages (for example camera rotation), but should not be treated as the complete demo application set.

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
  - Select when the user explicitly requests GoPoint demo applications or a full image.
  - Covers demo-level experiences such as ML inference/demos, OpenCV-based camera examples, GStreamer demos, video test demos, camera/VPU demos, GPU/G2D showcases, ARA2 accelerator examples, and VLM/LLM demos, subject to the selected board's package mapping.
  - This is the only scenario to select when Chrome/Chromium browser support is required.
  - Includes all GoPoint demos, supporting packages, and all other scenarios.

## Combination Logic

For a normal customized image, start with:

```text
foundation
```

Then add arrays according to the requested capabilities:

- Need to use media hardware or build/run a media pipeline (camera/ISP, audio/DSP, VPU codec, or GStreamer capability), without asking for GoPoint demo applications -> `multimedia`
- Need a GoPoint demo application (ML/OpenCV/GStreamer/video-test/camera-using-VPU/GPU showcase) -> `all_gopoint_demos` alone. Do not add `multimedia`; the full GoPoint scenario already includes it.
- Need baseline GPU/G2D drivers, tools, or samples only -> `foundation`; the current foundation board mappings already include these baseline packages. Use `all_gopoint_demos` only when the user wants the complete GoPoint demo suite, not merely GPU support.
- Specialized NXP networking -> `networking`
- Trusted or hardware-backed security -> `security`
- Testing, benchmarks, diagnostics, or profiling -> `platform_test`
- ML demos, OpenCV/GStreamer demo apps, video test/camera-VPU demos, ARA2 examples, or VLM/LLM demos -> `all_gopoint_demos` alone

### Distinguishing GoPoint Demos from Multimedia

Classify by what the user wants to do, not by the technology named:

- **Multimedia = enable a hardware/media path.** Examples: capture from a camera, use ISP, encode/decode with the VPU, run a custom GStreamer pipeline, play/capture audio, or use DSP audio features.
- **GoPoint demos = run NXP's packaged showcase applications.** Examples: ML inference demos, OpenCV camera samples, GoPoint GStreamer/video-test demos, camera-using-VPU demos, and GPU/G2D visual demos.
- If the user asks for both the media capability and a named GoPoint demo, choose `all_gopoint_demos` alone; it includes the multimedia packages. If they only want to build their own pipeline or app using the capability, choose `foundation` plus `multimedia`.
- GPU/G2D support is already part of the current `foundation` package mappings. A request for GPU acceleration alone does not mean the user wants every GoPoint demo. Choose `all_gopoint_demos` only for the complete GoPoint showcase/demo environment.
- A Chrome/Chromium browser requirement always selects `all_gopoint_demos` alone;
- If the user says only “camera/video/GPU” and it is unclear whether they want a hardware capability or a packaged demo, ask whether they want to use that capability in their own workload or run NXP's demo application. If a specific demo is named, treat it as a GoPoint demo request.

## Required Agent Output

Return only the selected array names, one per line. Place `foundation` first for normal selections. If `all_gopoint_demos` is selected, return it alone because it includes the foundation package set.

> Step 2 uses this result directly, writes the selected array to the task note, and reports it in the conversation. A separate scenario confirmation is needed only when the selection is ambiguous.
