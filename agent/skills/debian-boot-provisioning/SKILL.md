---
name: debian-boot-provisioning
description: Turn a user's natural-language requirements into Debian "effective at boot" configuration (build-time scripts + first-boot scripts). Use this skill when the user wants to customize a Debian system on an i.MX / Layerscape platform and have it configured out of the box at power-on (IP/hostname/services/timezone/protocol stacks, etc.). This skill provides no command list; it provides a decision framework: use your (the AI's) Linux/Debian knowledge to decide which operations are needed, classify each one as "can run at build time / is safe / must run at first boot / is impossible", and use executable behavioral assertions to guarantee deterministic results.
---

# Debian Boot Provisioning Skill

## Prerequisites and Mindset

You are an engineer with complete Linux/Debian/embedded BSP knowledge.
**This skill gives you no command list and maintains no "capability library"** — Linux commands and scenarios are endless; any list becomes obsolete and can never be exhaustive.

### Scope (split responsibilities first)

This skill handles only **general-purpose user-space configuration** — boot-time configuration that belongs to generic Linux/Debian knowledge and is chip-independent. Typical: IP address / hostname / timezone / service enable / generic config files / read-only root layout.

**NXP platform-specific capabilities (TSN / PTP / Wi-Fi / DPAA / ENETC / Secure Boot / VPU / NPU, etc.) are not handled by this skill**; they are handled by the corresponding playbook under `playbooks/` (playbook exists = supported; no playbook = not supported). Upstream (`steps/02-capability.md`) already splits requirements into "NXP-specific vs general" before handing them to this skill; only judge the **general subset assigned to this skill** and do not duplicate a requirement in both this skill and a playbook.
Your job: **use your own knowledge to decide which operations to perform**, then use the **decision framework** below to place each operation in the correct execution stage and make it safe and verifiable.

Your task: turn the user's natural-language request "I want a Debian system that can do X, configured at boot" into a set of artifacts (see "Final Artifacts"). There are two core execution stages:

- **Build time**: inside the flexbuild build environment, modify the target rootfs directory (install packages / write config / enable services). Artifact = `build_provision.sh`.
- **First boot**: run once on the real board after flashing (actions that depend on real hardware/kernel/running systemd). Artifact = `firstboot.sh`.

**Core principle: flexibility upstream (how you understand and decide operations is fully open), determinism downstream (the effect of each operation is verified by assertions). Judge by runtime results, not by command strings.**

### Where Build-Time Execution Happens (align on the environment first)

The user has already started the flexbuild container manually with `make docker`. You (the Agent) operate **inside this container** via `docker exec` and chroot into the target arm64 rootfs to make changes.

Key fact: **qemu user-mode emulation (qemu-user-static + binfmt_misc) is already registered by flexbuild**; you do not need to install it. Therefore:

- Target-architecture (arm64) binaries and apt postinst scripts run normally in the chroot; **package installation works**, with no `Exec format error`.
- Remember: qemu only emulates **user-space instructions**. The container **still has no real board kernel, no PID1/systemd runtime, and no real hardware or network**.
- The boundary for "can run at build time" below is therefore unchanged by qemu: actions that depend on runtime state/real hardware still belong to first boot.

By the way: this container is also where you run **build-time assertions** (see "Verification and Assertions").

---

## Three Core Decision Questions

For **each operation** you decide to perform, ask these three questions in order. This is the skeleton of the skill:

1. **Can this operation run at build time?** (see "Criterion 1")
2. **If it can, is it safe and idempotent?** (see "Criterion 3")
3. **If it cannot, is it "first boot" or "impossible"?** (see "Criterion 2")

After classification, every operation falls into exactly one of three buckets:

- **Build time (BUILD)** → `build_provision.sh`
- **First boot (FIRSTBOOT)** → `firstboot.sh`
- **Impossible (IMPOSSIBLE)** → generate no command; report it and give an alternative

---

## Criterion 1 · Can It Run at Build Time

Build time means: inside the flexbuild container, chroot into the target rootfs and modify the **filesystem**.
Although qemu can run target binaries, there is **no board hardware, no running target kernel, no PID1/systemd runtime, and no real network**.

### Allowed at Build Time (filesystem only + qemu for target binaries; no runtime/hardware dependency)

If an operation is essentially "write/change files in the rootfs / install packages / create symlinks", it can run at build time. Typical:

- Installing apt packages: **this skill does not install packages in this project**. All user-space packages are installed by `steps/08b-rootfs-packages.md` through chroot `apt-get install`. If a general requirement needs extra packages, **do not write `apt-get install` in `build_provision.sh`**; report the package names **to the upstream Agent in the conversation** (installed by `steps/08b-rootfs-packages.md`). At build time you only write the corresponding **config files + enable services**.
- Writing any config file (`/etc/hostname`, `/etc/systemd/network/*.network`, `sshd_config`, `weston.ini`, `/etc/environment`, ...).
- `systemctl enable <unit>` — note this **only creates symlinks** and does not start the service, so it works in a chroot.
- Setting the timezone = create `/etc/localtime` symlink + write `/etc/timezone` (file operations).
- Setting the hostname = write `/etc/hostname` + `/etc/hosts` (file operations).
- **Injecting first-boot payload**: copy `firstboot.sh` + `firstboot.service` into the rootfs (e.g. `/usr/local/sbin/` and `/etc/systemd/system/`) and `systemctl enable firstboot.service` (create symlink). This is pure filesystem + enable, a BUILD operation handled by `build_provision.sh`; `verify_build.sh` must assert the files are in place and the enable symlink exists.

### Not Allowed at Build Time (runtime / real hardware / board identity dependency)

If an operation depends on **any** of the following, it cannot run at build time and must move to first boot:

- **Running systemd**: `systemctl start/restart`, `timedatectl`, `hostnamectl`, `loginctl` — there is no PID1 or D-Bus in the chroot.
- **Real network**: obtaining a DHCP lease, probing the Internet, reading real interface state with `ip addr`.
- **Real kernel/hardware**: `ip link` on a real NIC, `tc qdisc` for TSN, probing cameras/VPU/NPU, reading a real MAC, accessing real device nodes under `/sys` and `/dev`. (qemu user-mode emulation does not provide the board's real kernel or devices.)
- **Machine-unique identity**: generating SSH host keys or machine-id — if generated at build time, every production device copies them; they must be regenerated per device at first boot (see "Criterion 3").

---

## Criterion 2 · First Boot or Impossible

When an operation cannot run at build time, the distinction is simple:

- **First boot (FIRSTBOOT)**: the operation is feasible but "must run on the real device after the system is actually up".
  Examples: regenerate SSH host keys, bind NIC names by real MAC, configure TSN on a real NIC with `tc`, actually `start` and verify a service is active, first NTP sync when there is no RTC.
  → Put these actions in `firstboot.sh`.

- **Impossible (IMPOSSIBLE)**: cannot be done under the current delivery path. Common causes:
  - **Package not in apt sources**: e.g. OPC UA (open62541), Profinet stack (p-net), Node-RED — cannot apt install; use source build / npm / containers / commercial SDK.
  - **Yocto recipe names mistaken for apt packages**: e.g. `imx-gpu-viv`, `imx-vpu-hantro` — these are Yocto recipes, not Debian packages; the capability is delivered by NXP BSP user-space libraries.
  - **Runtime not available through open-source distribution channels**: NPU NNRT/eIQ ships with the NXP BSP/eIQ and cannot be apt installed.
  - **Missing hardware/licensing/keys**: e.g. Secure Boot without the peripheral or signing private key.

For "impossible" items: **never hard-code a command pretending it works**. Report the item, explain why honestly, and give a feasible alternative (source build / npm / containerization / BSP library / ask the user for keys, etc.).

> "Honestly impossible + alternative" is far more valuable than "hallucinating a command that cannot run".

---

## Criterion 3 · Safety at Build Time

Even if an operation can run at build time, it must pass safety and robustness checks:

- **Idempotence**: scripts may be rerun; running the same operation twice must produce the same result.
  - For config files, "delete old lines then write" or "skip if present"; never blindly append (duplicate lines). `build_provision.sh` performs only filesystem operations + enable, not package installation (see "Criterion 1").

- **Never bake unique identity**: SSH host keys, machine-id, etc. **must be unique per device**. At build time either do not generate them or clear them (empty `/etc/machine-id`, delete `ssh_host_*`) and regenerate in `firstboot.sh`. Otherwise all production devices share the same fingerprint, a serious security incident.

- **Script robustness**: both `build_provision.sh` and `firstboot.sh` must start with `set -euo pipefail`; failures in critical steps must be visible, not silently swallowed.

- **First boot runs once**: `firstboot.sh` must use `ConditionFirstBoot=yes` or maintain its own done flag, set after success, to avoid repeated execution on every boot.

- **Read-only root filesystem write conflicts**: if the user wants a read-only root (dm-verity/OverlayFS), any "runtime write" action (logs, databases, machine-id) must go to a writable partition/overlay/tmpfs. Plan this layout at build time; otherwise first boot writes fail and crash.

### High-Risk Containment Principle

Changing the partition table, Secure Boot signing, dm-verity, `tc` TSN configuration, read-only root switching — these can brick the device or prevent boot. They require stricter handling: build-time assertions from "Verification and Assertions" and **explicit customer confirmation** (per AGENTS.md §5 High/Critical rules) before baking; runtime verification is deferred to Step 10 on real hardware. This project does not waive confirmation because full-system QEMU is unavailable. Low-risk operations (hostname, timezone, generic config) are handled loosely and efficiently.

> Principle: **loose for low risk, strict for high risk.** Flexibility and determinism need not conflict at the same point.

### chroot Operation Rules (all chroot scripts must follow)

Wherever `build_provision.sh` or `verify_build.sh` needs chroot (including `systemctl enable`, `dpkg -l` queries, any target-architecture binary invocation), **mount the virtual filesystems first and use `trap` to guarantee umount on exit**. A bare chroot without proc/sys/dev causes apt postinst, dpkg, and systemd tools to misbehave or fail.

**Standard chroot skeleton (wrap every chroot block in this)**:

```bash
# ── chroot framework start ──────────────────────────────────────
# 0. Ensure the rootfs exists
[ -d "$RFS" ] || { echo "ERROR: $RFS does not exist"; exit 1; }

# 1. Idempotent mounts (skip if already mounted)
mountpoint -q "$RFS/proc"    || mount -t proc  proc     "$RFS/proc"
mountpoint -q "$RFS/sys"     || mount -t sysfs sysfs    "$RFS/sys"
mountpoint -q "$RFS/dev"     || mount --bind   /dev     "$RFS/dev"
mountpoint -q "$RFS/dev/pts" || mount --bind   /dev/pts "$RFS/dev/pts"

# 2. trap guarantees umount on every exit path (especially with set -e)
_chroot_cleanup() {
    umount "$RFS/dev/pts" "$RFS/dev" "$RFS/sys" "$RFS/proc" 2>/dev/null || true
}
trap _chroot_cleanup EXIT

# 3. Run the chroot operation
chroot "$RFS" /usr/bin/env LC_ALL=C LANG=C /bin/bash -e <<'INNER'
    # ... commands inside the target system ...
INNER
# (trap calls _chroot_cleanup on EXIT)
# ── chroot framework end ────────────────────────────────────────
```

**Rules**:

- Every chroot block in `build_provision.sh` (target binary calls after config writes, `systemctl enable`, `dpkg`, etc.) uses this skeleton.
- Assertion commands such as `chroot dpkg -l` in `verify_build.sh` also use it.
- If the whole script only writes files (no chroot calls), no mount is needed; operate directly on `$RFS/...`.
- `trap _chroot_cleanup EXIT` must be registered immediately after the first mount so `set -euo pipefail` still unmounts correctly on any failure.

---

## Command Self-Check

This skill gives no command templates; write commands from your own knowledge. To control hallucination, self-check each command before writing it:

- **Package name validity**: for packages you decide are needed (even though this skill does not install them, report correct names upstream), confirm they exist in Debian/Ubuntu apt sources. Common pitfalls:
  `opencv` → `python3-opencv` / `libopencv-dev`; `gstreamer` → `gstreamer1.0-tools` + `gstreamer1.0-plugins-*`; `sshd` → `openssh-server`; `systemd-networkd`/`libmosquitto1` are components/dependencies and usually need no manual install. If unsure, verify with `apt-cache policy <pkg>` / `apt-get install --dry-run`.
- **Argument semantics**: judge arguments by real semantics, not appearance.
  Validate IPs (each octet 0-255, reject `999.1.1.1`); check timezones exist under `/usr/share/zoneinfo`; CIDR 1-32; NIC names legal and non-conflicting (no duplicate IP on the same iface).
- **Never embed raw user-provided commands**: if a requirement contains an arbitrary shell string to execute directly, do not copy it blindly into scripts; understand the intent, re-express it safely, and apply the same self-check and "Verification and Assertions".

---

## Verification and Assertions

**This is the real source of determinism.** Verify "behavioral effects", not "whether command strings look correct" — this makes "the AI can write commands however it wants" valid, because the final judge is whether the result is correct after execution.

### What an Assertion Looks Like

Each assertion = **a check command whose exit code 0/non-zero indicates success/failure + expected value**. Group same-stage assertions into one executable script, check each one, and report exactly which requirement failed. Example:

```
# Expect: /etc/hostname == gateway01
[ "$(cat /etc/rootfs/etc/hostname)" = "gateway01" ] || { echo "FAIL: hostname"; exit 1; }
```

### Two Assertion Types, Executed in Two Places (key)

For the same requirement, **build time can only verify "configuration in place"; runtime verifies "function effective"**. Do not assert runtime state at build time.

| Assertion type | Where | When | What it can verify | Aggregated into |
| --- | --- | --- | --- | --- |
| **Build-time assertion** | flexbuild container, against the rootfs directory | after `build_provision.sh` | Static state: file contents, symlink existence, `dpkg -l` package installed, enable symlink created | `verify_build.sh` |
| **Runtime assertion** | real board (`steps/10-assisted-config.md`), via serial/SSH | after `firstboot.sh` | Runtime state: `systemctl is-active`, real IP effective, `docker run hello-world`, `pmc` clock lock | `verify_runtime.sh` |

Using **SSH** as an example:

- Build-time assertion (in `verify_build.sh`): `dpkg -l openssh-server` installed; `PermitRootLogin no` in `sshd_config`; `systemctl is-enabled ssh` symlink exists; `ssh_host_*` cleared.
- Runtime assertion (in `verify_runtime.sh`): `systemctl is-active ssh` == active; port 22 listening; host keys regenerated per device.

More examples:

| Requirement | Build-time assertion (rootfs in container) | Runtime assertion (real board/QEMU) |
| --- | --- | --- |
| Hostname gateway01 | `/etc/hostname` content == gateway01 | `hostnamectl` shows gateway01 |
| eth1 = 192.168.100.1/24 | `20-eth1.network` contains Address=192.168.100.1/24 | `ip addr show eth1` contains 192.168.100.1/24 |
| Install Docker | `dpkg -l docker.io` installed; enable symlink present | `docker run hello-world` succeeds |
| PTP sync | `linuxptp` installed; ptp4l unit enabled | `pmc GET TIME_STATUS_NP` shows clock locked |

### Verification Pipeline (loose to strict)

1. **Static**: `shellcheck` + `bash -n` for syntax and common shell pitfalls.
2. **Build-time verification**: after running `build_provision.sh` in the flexbuild container, run `verify_build.sh` to assert files/config/symlinks/packages are in place.
3. **Runtime verification (deferred to real hardware)**: this project has **no full-system QEMU environment** and does not run runtime assertions before packing. `verify_runtime.sh` is **shipped in the rootfs image** and executed on real hardware in `steps/10-assisted-config.md` (or by the customer); the Agent summarizes results in the conversation. If no hardware is available, mark NEED_HARDWARE.
4. If any build-time assertion fails → return to "Three Core Decision Questions", re-classify/fix, and verify again (**self-healing loop**). If a runtime assertion fails, record FAIL in Step 10 and diagnose.

**Correct understanding of the determinism contract**: determinism comes from "every requirement has an exit-code assertion", **not from "runtime assertions must pass on the spot before delivery"**. In this project: build-time assertions (`verify_build.sh`) passing before packing is the gate; runtime assertions (`verify_runtime.sh`) are delivered as artifacts and executed in Step 10 on real hardware.

High-risk operations (see "High-Risk Containment Principle") follow AGENTS.md §5: bake only after **explicit customer confirmation**; runtime verification is likewise deferred to Step 10. The lack of full-system QEMU does not waive confirmation. Low-risk operations pass as soon as build-time assertions pass.

---

## Workflow

```
User natural language
   │  Step A: Understand and decompose requirements (open; use your knowledge to split a large request into concrete operations, each with intent + success assertion)
   ▼
A list of operations
   │  Step B: Apply the "Three Core Decision Questions" to each operation → BUILD / FIRSTBOOT / IMPOSSIBLE
   ▼
   │  Step C: For BUILD/FIRSTBOOT operations, write the commands and run the "Command Self-Check" (package names/arguments/no raw commands)
   ▼
   │  Step D: Render → BUILD into build_provision.sh, FIRSTBOOT into firstboot.sh (+ firstboot.service)
   │          Write build-time/runtime assertions for each requirement into verify_build.sh / verify_runtime.sh
   ▼
   │  Step E: Verify and assert: static checks → build-time verification in container (gate before packing) → runtime assertions delivered as artifacts, executed on real hardware by `steps/10-assisted-config.md`
   ▼
Write all artifacts (see "Final Artifacts")
```

IMPOSSIBLE and verification-failed operations **never enter scripts**; explain the reason and alternative in the conversation.

---

## Final Artifacts

Every task must produce:

1. `build_provision.sh` — build-time script (`set -euo pipefail`, idempotent; pure filesystem operations + enable in the flexbuild container).
2. `firstboot.sh` — one-time first-boot script (`ConditionFirstBoot` or done flag; only runs once; actions depending on real hardware/kernel/running systemd).
3. `firstboot.service` — systemd oneshot unit that runs `firstboot.sh`.
4. `verify_build.sh` — build-time assertion script (runs in the container; verifies static rootfs state).
5. `verify_runtime.sh` — runtime assertion script (runs on real board/QEMU; verifies runtime functionality).

> **Artifact path**: write the files above to `output/<task-id>/provisioning/` (per AGENTS.md §6). `build_provision.sh` / `firstboot.sh` / `firstboot.service` / `verify_runtime.sh` are also injected into the rootfs by `steps/08b-rootfs-packages.md`. State decisions, additional packages, and IMPOSSIBLE alternatives directly in the conversation; do not generate report files.

---

## Decision Quick Reference

Condense the criteria above into one table for new requirements:

| Operation nature | Bucket | Basis |
| --- | --- | --- |
| Package that must exist in apt sources | Report (do not install) | Installation belongs to `steps/08b-rootfs-packages.md` chroot apt-get install; this skill only reports names + writes config |
| Write/modify any /etc config file | BUILD | Pure filesystem write |
| `systemctl enable` (create symlink) | BUILD | Symlink only; no runtime needed |
| Set hostname/timezone (write files + symlink) | BUILD | File operations |
| `systemctl start` / verify service is active | FIRSTBOOT | Needs running systemd |
| Obtain DHCP / access Internet / read real IP | FIRSTBOOT | Needs real network |
| `tc` TSN on real NIC / `ip link` on real NIC | FIRSTBOOT | Needs real kernel/hardware |
| Bind NIC name by real MAC (.link) | FIRSTBOOT | MAC known only on real hardware |
| Regenerate SSH host key / machine-id | FIRSTBOOT (clear at build time) | Must be unique per device; cannot bake |
| Probe camera/VPU/NPU operation | FIRSTBOOT | Needs real hardware |
| First time sync without RTC | FIRSTBOOT | Needs real clock/network |
| Install software absent from apt (OPC UA/Profinet/Node-RED) | IMPOSSIBLE | No apt package → source/npm/container |
| Yocto recipe name as apt package (imx-gpu-viv, etc.) | IMPOSSIBLE | Not an apt package → BSP userspace library |
| NPU runtime (NNRT/eIQ) | IMPOSSIBLE | Ships with NXP BSP/eIQ |
| Feature missing hardware/signing key | IMPOSSIBLE | Prerequisites missing |

> This table contains **examples of the criteria, not an exhaustive list**. For operations not in the table, return to the "Three Core Decision Questions" — that is the fundamental difference from a "capability library": **you judge with knowledge, not by lookup.**