# Step 9b/9c: Boot-Time Guidance and Workflow Branching

> Current step file. Read only this file until the step is complete.
> Read the note once for `provisioning`.

**Customer interaction: none for 9-b; one conditional question for 9-c Case B.**

## 9-b. Boot-time configuration guidance (active playbooks and generic provisioning)

After the SD card is flashed and the customer is ready to power on the board, present the boot-time guidance from any active playbook and, when `provisioning: skill`, from the generic provisioning payload. This is the **first and only place** this information is shown to the customer. This may include:

- **U-Boot environment variables**: DPDK and upstream-kernel changes are handled at build time via Step 7 (patches where required). MAC address setup on Layerscape is different: it remains a manual U-Boot prompt step after flashing, not a build-time change.
- **First-boot filesystem configuration** (e.g. partition resize, overlay setup)
- Any other actions required before or immediately after Linux first boot

If no active playbook applies, state that there are no NXP-specific boot-time steps. If `provisioning: skill`, generic provisioning guidance still applies; otherwise stop there.

If `provisioning: skill`, note here that the **first-boot payload (`firstboot.sh` via `firstboot.service`) runs automatically on the board's first power-on** (it was injected into the rootfs at Step 8-k). The customer normally needs to do nothing for those items; any FIRSTBOOT actions that could not be fully automated are called out explicitly.

Present this guidance clearly so the customer can act on it without needing further assistance.

## 9-c. Workflow branching — simple vs. complex post-boot config

After delivering 9-a and 9-b, assess the post-boot configuration complexity based on any active playbook and the skill's runtime assertions (`provisioning: skill`).

**Case A — Simple** (the applicable active playbook's `## Board Config Steps` is short or empty, or no active playbook applies; all steps are straightforward one-liners with no interactive feedback loop, **and** the skill produced no runtime assertions or only trivial ones):

- Tell the customer the workflow is complete.
- **End the workflow here.**

**Case B — Complex** (an applicable active playbook's `## Board Config Steps` contains multiple config files to write, service orchestration, driver loading sequences, protocol configuration, or interactive validation loops; **or** the skill produced non-trivial runtime assertions that should be verified on real hardware):

- Ask the customer: *"The post-boot configuration for your requirements involves multiple steps (e.g. [brief summary]). Would you like me to assist interactively after the board boots? If yes, please provide the board's IP address once it is up."*
- Wait for the customer's answer:
  - **Customer declines**: tell the customer the workflow is complete and end.
  - **Customer accepts**: proceed to Step 10.

Next: steps/10-assisted-config.md only if the customer accepts Case B; otherwise end the workflow.
