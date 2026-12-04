# Step 7: Optional Source-Level Customization

> Current step file. Do not read ahead until complete; pause for the source-cleanup interaction in 7a when required.
> Read the note once for `uboot_changes`.

**Customer interaction: when 7a finds an existing source directory, offer a menu to delete, back up, or back up manually.**

**When to run this step**: only when Step 2 recorded a non-`none` `uboot_changes` value. Kernel extra-config is handled in Step 6 via `change_config` and does not require this step.

> **Note**: Currently, this playbook supports only U-Boot patch application. Support for RCW updates, kernel configuration patches, and other source-level modifications will be added in future playbook releases.

## 7a. U-Boot env patch injection (DPDK / upstream kernel)

Pre-built patch files are stored in `<PROJECT_ROOT>/playbooks/build_reference/uboot_patches/` and are **not** part of the flexbuild repo. All project patches use the `*-agent.patch` suffix so Step 3 can remove them with one glob. Copy the relevant patch into `<FLEXBUILD_ROOT>/patch/uboot/`, then pass the source gate below before running `make dl-uboot`; `patch_apply` then picks it up automatically.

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

## Step 7a - Existing U-Boot Source Directory

### Inspect

Run now and whenever Inspect is referenced below. `ABSENT` means the directory does not exist; `EXISTS` alone means it is empty; entries after `EXISTS` mean it is non-empty (including hidden entries). On nonzero exit, stop and report the error.

```bash
docker exec <CONTAINER_ID> bash -c 'src=<FLEXBUILD_ROOT>/components_<RELEASE>/bsp/uboot; if [ -L $src ]; then exit 1; elif [ ! -e $src ]; then echo ABSENT; else test -d $src && echo EXISTS && ls -A -- $src; fi'
```

### Trigger

If the U-Boot source directory exists:

```text
<FLEXBUILD_ROOT>/components_<RELEASE>/bsp/uboot
```

stop the workflow and present the customer menu below.

If it does not exist, proceed directly to 7c.

---

### Customer Menu

Use the customer's language. Replace <PATH> with the U-Boot source directory path and show only the following text:

> The U-Boot source directory already exists:
> `<PATH>`
> The selected U-Boot patch can only be applied to freshly extracted sources.

Choices:

- Delete directly(if unmodified)
- Back up to `uboot-backup`
- Back up manually

Do not show any other explanation.

### Agent Only

- Use a single-select menu.
- Do not preselect an option.
- The selected option authorizes the action.
- Cancellation stops this step.

---

### Agent Actions

#### Delete directly

Run:

```bash
docker exec <CONTAINER_ID> bash -c 'cd <FLEXBUILD_ROOT>/components_<RELEASE>/bsp && test -d uboot && test ! -L uboot && rm -rf --one-file-system -- uboot'
```

#### Back up to `uboot-backup`

Run:

```bash
docker exec <CONTAINER_ID> bash -c 'cd <FLEXBUILD_ROOT>/components_<RELEASE>/bsp && test -d uboot && test ! -L uboot && rm -rf --one-file-system -- uboot-backup && mv -T -- uboot uboot-backup'
```

#### Back up manually

Do not perform any filesystem changes, Wait for the customer to report completion.

---

### Recheck

After:

- a successful deletion,
- a successful backup,
- or the customer's manual-cleanup completion reply,

run Inspect again.

For manual handling only:

If Inspect returns:

```text
EXISTS
```

meaning the directory exists but is empty, remove it:

```bash
docker exec <CONTAINER_ID> rmdir <FLEXBUILD_ROOT>/components_<RELEASE>/bsp/uboot
```

Then run Inspect again.

---

### Completion Criteria

Proceed to Step 7c only when Inspect returns:

```text
ABSENT
```
---

### Failure Handling

If Inspect still finds remaining entries:

- Keep the build blocked.
- Present the customer menu again.
- Do not repeat backup or deletion without a new menu selection.

If any command fails:

- Stop this step immediately.
- Report the error.
- Do not broaden the operation.

## 7c. Download U-Boot sources

```bash
docker exec <CONTAINER_ID> bash -c "cd <FLEXBUILD_ROOT> && make dl-uboot"   # output includes: [INFO] u-boot source:<uboot-src-dir>
```

## 7d. U-Boot config (IMX defaults to Secure Boot; Layerscape not supported yet — skip)

- IMX: U-Boot config defaults to Secure Boot; no change required.
- Layerscape: Secure Boot automation is not supported yet. Skip this section for now, but keep the procedure for future support.

1. Read `configs/board/<board>.conf` to find the value of `UBOOT_CONFIG`.
2. Enter `<uboot-src-dir>/configs/` and locate the file named by `UBOOT_CONFIG`.
3. Edit that file to apply the changes identified in `ls_uboot_kernel_change.md`.

Next: steps/08a-build.md — do not stop here; read and execute this file now.
