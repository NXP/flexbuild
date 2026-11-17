# Debian Platform Construction Assistant

## Start Here

If you just want to build an image, you do not need to read this whole document
first. The Agent reads the workflow docs for you.

1. Start your Agent CLI in this directory:

   ```
   cd <FLEXBUILD_ROOT>/agent
   opencode   # or: claude, codex
   ```

2. Paste one of these prompts, or write your own in plain language:

   | I want... | Paste this |
   |---|---|
   | Minimal Debian image | `Build a Debian image for imx8mpfrdm.` |
   | Display + Wi-Fi + real-time | `Build a Debian image for imx8mpfrdm with local display output, Wi-Fi connectivity, and a real-time kernel (PREEMPT_RT).` |
   | Docker in the target rootfs | `Build a Debian image for imx8mpfrdm with Docker preinstalled.` |
   | Layerscape DPDK | `Build a Debian image for ls1046ardb with DPDK.` |

   For your own request:

   > Build a Debian image for `<board>` with `<feature 1>`, `<feature 2>`, and `<feature 3>`.

   You can write the request in English or Chinese; the Agent will reply in the
   same language.

3. The Agent checks the host, confirms the requirements, starts Docker, builds
   the image, and guides SD-card flashing. Do not run the manual `make` commands
   unless the Agent asks you to.

What happens next:

- It checks Ubuntu, Docker, and disk space, and tells you what is missing.
- The Agent confirms the board and features with you once.
- The first Docker image build takes about 20 minutes; a full build can take hours.
- Flashing an SD card always requires your explicit confirmation.

If you are not sure what to ask, use the minimal prompt. The Agent will ask
follow-up questions.

Supported board examples: `imx8mpfrdm`, `imx93evk`, `imx95-19x19-evk`,
`ls1046ardb`, `lx2160ardb`. See
[Supported platforms](../README.md#supported-platforms) for the full list.

If your Agent CLI does not read `AGENTS.md` automatically, first tell it:
`Read AGENTS.md and follow the workflow.`

---

Use an Agent platform (OpenCode / Claude Code / Codex / Cline, etc.) running a model that can follow a constrained, tool-grounded workflow to help customers produce a **customized Debian platform image** on NXP officially supported development boards via flexbuild source build, then guide SD-card flashing and post-boot configuration.

- Environment check → Requirements clarification → Capability check → flexbuild source build → Custom rootfs → Flash → Post-boot config → Verify in conversation — the full workflow is traceable.
- **Model requirement** — the model must reliably follow the current step, execute only the given commands, honor confirmation points, and stop when a gate fails. A chat-only or weakly instruction-following model is not sufficient.
- **Does not replace domain experts** — only automates known, repeatable NXP platform-specific operations.
- **Critical dangerous operations require explicit customer confirmation** (flashing, formatting, mount/chroot, etc.).

---

## Directory Structure

```
agent/
├── AGENTS.md                         # Entry point: constants / boundaries / workflow / safety / board mapping
├── steps/                            # Per-step workflow files (read only the current step)
│   ├── 00-environment.md
│   ├── 01-requirements.md
│   ├── 02-capability.md
│   ├── 03-prepare.md
│   ├── 06-generate-config.md
│   ├── 07-uboot-customization.md
│   ├── 08a-build.md
│   ├── 08b-rootfs-packages.md
│   ├── 08c-pack.md
│   ├── 09a-flash.md
│   ├── 09bc-postboot.md
│   └── 10-assisted-config.md
├── boards/                          # Board facts (single source of truth)
│   ├── imx8mpfrdm.yaml              # 17 boards total, all populated:
│   ├── imx93frdm.yaml               #   features / network_interfaces / board mapping fields
│   └── <board>.yaml                 #   (imx8mpfrdm & imx93frdm real-hardware verified)
├── playbooks/                       # Post-boot procedure docs (currently only build_reference)
│   ├── _schema.md                   # Playbook authoring guide
│   └── build_reference/             # Build-phase reference docs (single source of truth)
│       ├── ls_uboot_kernel_change.md # Layerscape kernel extra-configs / U-Boot changes
│       ├── user_space_package_required.md  # Which apt packages to chroot-install per capability × board
│       └── uboot_patches/           # U-Boot source patches applied before build
│           ├── dpdk/                #   DPDK env defaults (ls1043/ls1046/ls1028/lx2160)
│           └── upstream-kernel/     #   Upstream kernel fdtfile overrides (ls1043/ls1046)
├── templates/                       # Internal-state templates
│   └── build_process_note.md.tmpl   # Minimal task state (not a customer deliverable)
├── scripts/                         # Deterministic tooling
│   ├── chroot_install.sh            # Step 8-j chroot package installer (copied into container)
│   ├── poll_exit.sh                 # In-container .exit poller used by build gates
│   ├── poll_docker.sh               # Host-side Step 3 make docker readiness poller
│   └── imx-fs-scripts/              # Step 8-i i.MX rootfs assembly scripts
├── skills/                          # Agent skills invoked explicitly by AGENTS.md
│   └── debian-boot-provisioning/    # Generic user-space provisioning (BUILD/FIRSTBOOT/IMPOSSIBLE)
└── output/                          # Minimal task state (build_process_note.md per task-id)
```

---

## Scope

| Dimension | Current scope |
|---|---|
| Boards | 17 boards across i.MX and Layerscape families (see the board key list in `AGENTS.md` Constants) |
| Build path | Agent-driven full flexbuild source build inside Docker |
| Release | Declared by `RELEASE` in `AGENTS.md` Constants |
| Build capability | IMX scenario mapping + the two build-reference files |
| Post-boot procedure | Active playbooks under `playbooks/` when present; otherwise generic provisioning skill |

Capability support is layered: build coverage comes from the IMX scenario mapping and the build-reference files; post-boot coverage comes from an active playbook when one exists, or from the generic provisioning skill. A missing playbook or package row does not by itself mean a capability is unsupported. Only when no source covers a requirement does the Agent report it as **not covered by the current knowledge base** — no improvisation.

---

## How It Works

### Board data

Each `boards/<board>.yaml` is the single source for hardware facts and the build mapping fields `config_soc`, `ref_doc_family`, `build_profile`, and `flex_board_name`. Step 1 reads only the selected board YAML once and records `board`, `config_soc`, and `ref_doc_family` in the task note; `build_profile` and `flex_board_name` are derived from `board`.

### Build-reference files (drive the build)

The files under `playbooks/build_reference/` and the IMX scenario mapping are the **single source of truth** for customizing the build:

| File | Role |
|---|---|
| `ls_uboot_kernel_change.md` | Layerscape kernel extra-config filenames (and their order/dependencies); U-Boot changes (DPDK/upstream kernel); MAC address is manual guidance; Secure Boot automation is not supported yet |
| `user_space_package_required.md` | Which apt packages to install into the rootfs (via chroot `apt-get install` at Step 8) per capability × board family |
| `references/imx_debian_scenario_selection.md` | IMX rootfs scenario arrays, executed by `deploy_target_rfs.sh` at Step 8-i for package-classified IMX boards |

Family-specific Step 8-i rootfs assembly commands for scenario-trimmed IMX, fallback IMX, and Layerscape are in the Step 8-i section of `steps/08b-rootfs-packages.md`.

Kernel or U-Boot changes are applied only when explicitly listed in `ls_uboot_kernel_change.md` or a `Kernel dependencies` block in `user_space_package_required.md`. If neither file mentions a change, the active kernel is assumed to support it.

Where required, `playbooks/build_reference/uboot_patches/` provides ready-to-apply U-Boot patches (DPDK env defaults for Layerscape boards; upstream kernel `fdtfile` overrides for ls1043ardb/ls1046ardb).

Generic (non-NXP-specific) user-space provisioning — IP, hostname, timezone, service enablement, config files — is handled by the **`skills/debian-boot-provisioning`** skill, which buckets each operation into BUILD (rootfs config, injected before `make packrfs`) / FIRSTBOOT (runs once on the board) / IMPOSSIBLE (reported with an alternative). The skill does not install packages; any packages it needs are reported upstream and installed via chroot `apt-get install` at Step 8.

### Build flow (Agent-driven)

```
Host environment check (Ubuntu 22.04/24.04 + Docker)
  → Requirements analysis
  → Capability check + coverage resolution
      · build coverage: IMX scenario + build-reference files
      · post-boot coverage: active playbook or generic provisioning
  → Use the enclosing flexbuild checkout (the workflow is in agent/)
  → make docker  (Agent starts the container)
  → make config CONFIG=change_config  (CONFIG_SOC_<BOARD>=y)
  → [optional] make dl-uboot / dl-linux + edit kernel extra-config / U-Boot config
  → make rfs
  → make linux linux-headers linux-modules_deb
  → make flash.bin (i.MX) / make bsp (LS) → make boot → make apps → make packapps
  → rootfs assembly:
      · scenario-trimmed i.MX (imx8mp/imx95): make rfs-base → deploy_target_rfs.sh
      · fallback i.MX (imx8mm/imx8qm/imx91/imx93) + Layerscape: make board-rfs → make merge-apps
  → [chroot] apt-get install <packages from user_space_package_required.md>
  → [if skill used] run build_provision.sh (write rootfs config + enable + inject firstboot)
                    + verify_build.sh  (build-time assertions before packing)
  → make packrfs
  → Flash SD card (Critical: customer confirms)
  → First boot: firstboot.service runs once (generic runtime provisioning)
  → Post-boot config via active playbooks (when available) + verify_runtime.sh
  → Report results in the conversation
```

### Interaction and completion policy

- Default is to continue automatically. Customer replies are limited to Step 1 requirements confirmation, Step 2 exceptions (uncovered / IMPOSSIBLE / ambiguous scenario), Step 9a safety confirmations, and Step 9c Case B.
- Every background build is gated on its `.exit` file via `scripts/poll_exit.sh`. Launching a command is not completion; the next step starts only on `POLL_EXIT=0`. A missing `.exit` means the build is still running.
- Step 3 is the host-side exception: `make docker` has no `.exit` (flexbuild masks its exit code and keeps the process attached to the interactive container), so `scripts/poll_docker.sh` gates on `DOCKER_READY=` instead.
- Requirements analysis is restricted to the note, one board YAML, the board key list, and the customer message. Capability lookup is confined to the named build-reference files.

### Playbooks (post-boot procedures only)

When active playbooks exist under `playbooks/<domain>/`, they cover NXP-specific post-boot configuration steps (driver loading, service config, protocol setup). They do **not** define build capability and do **not** install packages — package installation is handled via chroot `apt-get install` at Step 8 of the build. Playbooks may only *check* that a package is present as a prerequisite. The multimedia and networking playbooks were removed pending completion; build capability in those areas is still governed by the build references and IMX scenario mapping.

---

## Contributing

### Domain contributor perspective (contributing a playbook)

> No active domain playbooks are present right now. This section applies when adding them back.

1. Claim a capability and create a new `.md` file under `playbooks/<domain>/`.
2. Fill in the frontmatter and fixed sections per `playbooks/_schema.md`.
3. In `## Build Phase Notes`, reference the relevant rows in `ls_uboot_kernel_change.md` and `user_space_package_required.md` — do not duplicate their content.
4. Verify the frontmatter and required sections manually against `playbooks/_schema.md`, then submit a PR.

### Board maintainer perspective (filling a board yaml)

1. Open `boards/<board>.yaml` (all 17 boards are already populated; edit to update or correct facts).
2. Fill in `board`, `name`, `soc`, `arch`, `config_soc`, `ref_doc_family`, `build_profile`, `flex_board_name`, `features`, `network_interfaces`, etc. following the pattern in `boards/imx8mpfrdm.yaml`.
3. The `board` value must exactly match one of the supported board keys in `AGENTS.md` Constants.

---

## Design Principles (summary)

1. **Single source of truth**: `ls_uboot_kernel_change.md`, `user_space_package_required.md`, and the IMX scenario mapping own all build-phase change decisions; active playbooks own NXP-specific post-boot procedure decisions when present.
2. **Capability support is layered**: build coverage comes from the IMX scenario mapping and build references; post-boot coverage comes from an active playbook or generic provisioning. A missing playbook or package row does not by itself mean a capability is unsupported. The Agent must not improvise.
3. **Kernel changes are explicit**: modify kernel or U-Boot only when the build references explicitly list the change; otherwise assume the active kernel already supports it.
4. **Generic Linux/Debian knowledge stays out of the playbooks** — but is applied in a controlled way through the `debian-boot-provisioning` skill (bucketed into BUILD/FIRSTBOOT/IMPOSSIBLE and gated by assertions).
5. **Package installation belongs in the build** — via chroot `apt-get install` at Step 8, not in playbooks and not in the skill (the skill only reports package names upstream).
6. **Workflow is the entry point** — the Agent starts from `AGENTS.md`, then follows only the current file under `steps/`.
7. **Minimal task state** — `build_process_note.md` carries only values reused by later steps; no progress log and no customer report files.
8. **Dangerous operations require explicit confirmation** — high-risk provisioning (partition table, Secure Boot, dm-verity, read-only rootfs) requires explicit customer confirmation; flashing is Critical.

---

## Dependencies

- Ubuntu 22.04 or 24.04 (host OS)
- A flexbuild checkout that includes the `agent/` workflow directory
- Docker (for the flexbuild container)
- An Agent CLI (OpenCode, Claude Code, Codex, etc.)
- Python 3.8+ (for `scripts/imx-fs-scripts/`)
