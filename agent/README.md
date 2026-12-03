# Debian Platform Construction Assistant

## Start Here

If you just want to build an image, you do not need to read this whole document
first. The Agent reads the workflow docs for you.

1. Start your Agent CLI in this directory:

   ```
   cd <FLEXBUILD_ROOT>/agent # enter flexbuild/agent/ directory
   opencode                  # or: claude, codex, copilot; For the best experience, grant your AI Agent sufficient permissions to execute commands.
   ```

2. Describe your requirements in plain language. Examples:

   | Requirement | Example requirement |
   |-------------|---------------------|
   | Full Debian image | `Follow AGETNS.md, Build a full Debian image for imx8mpfrdm.` |
   | Display + Wi-Fi + RT-kernel | `Follow AGETNS.md, Build image for imx95-15x15 with weston display, Wi-Fi connectivity, need RT-kernel.` |
   | Docker in the target rootfs | `Follow AGETNS.md, Build image for imx8mpfrdm with Docker user-space package preinstalled.` |
   | Layerscape DPDK | `Follow AGETNS.md, Build image for ls1046ardb, DPDK is required.` |
   | Layerscape Upstream kernel | `Follow AGETNS.md, Build for ls1028ardb with Upstream kernel.` |
   | Layerscape TSN | `Follow AGETNS.md, Build for ls1028ardb, support TSN.` |

   Notes:
   - Some Agents automatically use AGENTS.md as a system prompt; for others, it's best to include "Follow AGENTS.md" in your request.
   - Describe your requirements in any language, the Agent will reply in the same language.

3. The Agent checks the host, confirms the requirements, starts Docker, builds
   the image, and guides SD-card flashing. Do not run the manual `make` commands
   unless the Agent asks you to.

This release builds and flashes the image; generic post-boot configuration
(IP, hostname, timezone, services) is not supported.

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

Use an Agent platform (OpenCode / Claude Code / Codex / Cline, etc.) running a model that can follow a constrained, tool-grounded workflow to help customers produce a **customized Debian platform image** on NXP officially supported development boards via flexbuild source build, then guide SD-card flashing and supported boot-time guidance.

- Environment check → Requirements clarification → Capability check → flexbuild source build → Custom rootfs → Flash → Boot-time guidance → Report results in the conversation — the full workflow is traceable.
- **Model requirement** — the model must reliably follow the current step, execute only the given commands, honor confirmation points, and stop when a gate fails. A chat-only or weakly instruction-following model is not sufficient.
- **Does not replace domain experts** — only automates known, repeatable NXP platform-specific operations.
- **Critical dangerous operations require explicit customer confirmation** (flashing, formatting, mount/chroot, etc.).

---

For directory structure, scope, build flow, design principles, dependencies, and
contribution guidance, see the [Project Guide](PROJECT_GUIDE.md).
