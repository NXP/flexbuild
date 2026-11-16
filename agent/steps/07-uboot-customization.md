# Step 7: Optional Source-Level Customization

> Current step file. Read only this file until the step is complete.
> Read the note once for `uboot_changes`.

**Customer interaction: none — continue automatically.**

**When to run this step**: only when Step 2 recorded a non-`none` `uboot_changes` value. Kernel extra-config is handled in Step 6 via `change_config` and does not require this step.

> **Note**: This step covers U-Boot env patch injection (7a) and U-Boot defconfig modification (7c). Support for RCW, standalone kernel config patches, and other source-level changes will be added in future playbook updates.

## 7a. U-Boot env patch injection (DPDK / upstream kernel)

Pre-built patch files are stored in `<PROJECT_ROOT>/playbooks/build_reference/uboot_patches/` and are **not** part of the flexbuild repo. All project patches use the `*-agent.patch` suffix so Step 3 can remove them with one glob. Copy the relevant patch into `<FLEXBUILD_ROOT>/patch/uboot/` before running `make dl-uboot`; `patch_apply` then picks it up automatically.

**Patch selection table** — look up the board name and scenario, copy the listed file:

| Scenario | Board | Patch file to copy |
|---|---|---|
| DPDK | ls1043ardb | `uboot_patches/dpdk/0400-ls1043ardb-agent.patch` |
| DPDK | ls1046ardb | `uboot_patches/dpdk/0401-ls1046ardb-agent.patch` |
| DPDK | ls1028ardb | `uboot_patches/dpdk/0402-ls1028ardb-agent.patch` |
| DPDK | lx2160ardb | `uboot_patches/dpdk/0403-lx2160ardb-agent.patch` |
| Upstream kernel | ls1043ardb | `uboot_patches/upstream-kernel/0400-ls1043ardb-agent.patch` |
| Upstream kernel | ls1046ardb | `uboot_patches/upstream-kernel/0401-ls1046ardb-agent.patch` |
| Upstream kernel | ls1028ardb | No patch needed (default fdtfile is already the standard upstream name) |
| Upstream kernel | lx2160ardb | No patch needed (default fdtfile is already the standard upstream name) |
| IMX (any scenario) | All IMX boards | No patch needed |

**Copy command** (replace `<PATCH_FILE>` with the filename from the table above):

```bash
# Run on HOST — patch files live in PROJECT_ROOT and must be copied into FLEXBUILD_ROOT
cp <PROJECT_ROOT>/playbooks/build_reference/<PATCH_FILE> <FLEXBUILD_ROOT>/patch/uboot/
```

## 7b. Download sources

```bash
docker exec <CONTAINER_ID> bash -c "cd <FLEXBUILD_ROOT> && make dl-uboot"   # output includes: [INFO] u-boot source:<uboot-src-dir>
```

Capture the source directory path from the `[INFO] ... source:<dir>` output line; it is needed in step 7c. If that line is absent, stop and ask the customer.

## 7c. U-Boot config (IMX defaults to Secure Boot; Layerscape not supported yet — skip)

- IMX: U-Boot config defaults to Secure Boot; no change required.
- Layerscape: Secure Boot automation is not supported yet. Skip this section for now, but keep the procedure for future support.

1. Read `configs/board/<board>.conf` to find the value of `UBOOT_CONFIG`.
2. Enter `<uboot-src-dir>/configs/` and locate the file named by `UBOOT_CONFIG`.
3. Edit that file to apply the changes identified in `ls_uboot_kernel_change.md`.

Next: steps/08a-build.md — do not stop here; read and execute this file now.
