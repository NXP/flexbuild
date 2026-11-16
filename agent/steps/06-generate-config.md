# Step 6: Generate `.config`

> Current step file. Read only this file until it is complete.
> Read the note once for `config_soc`, `kernel_extra_configs`, and `kconfig_patch`.

**Customer interaction: none — announce the generated config and continue.**

## Actions

1. If `kconfig_patch: yes`, require `output/<task-id>/kconfig_patch.config` to exist; if it is missing, stop and return to Step 2. Copy it into the container:

```bash
docker cp <PROJECT_ROOT>/output/<task-id>/kconfig_patch.config <CONTAINER_ID>:/tmp/kconfig_patch.config
docker exec <CONTAINER_ID> bash -c "mkdir -p <FLEXBUILD_ROOT>/configs/linux && cp /tmp/kconfig_patch.config <FLEXBUILD_ROOT>/configs/linux/kconfig_patch.config"
```

If `kconfig_patch: no`, remove any stale file:

```bash
docker exec <CONTAINER_ID> bash -c "rm -f <FLEXBUILD_ROOT>/configs/linux/kconfig_patch.config"
```

2. Create `<FLEXBUILD_ROOT>/change_config` with:
   - Line 1: `<config_soc>=y`.
   - Line 2, only when `kernel_extra_configs` is not `none` or `kconfig_patch: yes`:
     `CONFIG_LINUX_EXTRA_CONFIG="<kernel_extra_configs> kconfig_patch.config"`
     Omit `none`; put `kconfig_patch.config` last.

Example:

```text
CONFIG_SOC_LS1046ARDB=y
CONFIG_LINUX_EXTRA_CONFIG="arm64-dpaa1-custom.config kconfig_patch.config"
```

3. Display the full `change_config` contents and continue immediately.

4. Generate the full `.config` from scratch:

```bash
docker exec <CONTAINER_ID> bash -c "cd <FLEXBUILD_ROOT> && rm -f .config && make config CONFIG=change_config && test -s .config && echo config_ok"
```

When `kconfig_patch: yes`, verify that the generated config still references the patch:

```bash
docker exec <CONTAINER_ID> bash -c "cd <FLEXBUILD_ROOT> && grep -q kconfig_patch.config .config && echo config_patch_ok"
```

The first command must print `config_ok`. When `kconfig_patch: yes`, the second must print `config_patch_ok`. If either expected token is missing, stop and report to the customer.

Next: `steps/07-uboot-customization.md` only when `uboot_changes` is not `none`; otherwise `steps/08a-build.md` — do not stop here; continue now once the branch is selected.