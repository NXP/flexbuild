# Step 8b: Assemble Rootfs, Install Packages, and Inject Provisioning

> Current step file. Read only this file until the step is complete.
> Read the note once; use its values.

**Customer interaction: none — continue automatically when each gate passes.**

## 8-i. Assemble target rootfs (path-specific)

Select the assembly path from `board` in the note. Do not infer it from the `imx*` prefix: only the boards listed for the scenario-trimmed path have package classification implemented for this release.

| Board(s) | Path |
|---|---|
| `imx8mpevk`, `imx8mpfrdm`, `imx95-15x15-evk`, `imx95-15x15-frdm`, `imx95-19x19-evk`, `imx95-19x19-frdm-pro` | Scenario-trimmed IMX |
| `imx8mmevk`, `imx8qmmek`, `imx91evk`, `imx91frdm`, `imx91sfrdm`, `imx93evk`, `imx93frdm` | Full-package fallback |
| all `ls*` boards | Full-package fallback |

Use `scenarios` from the note only for the scenario-trimmed path. For that path it must be non-empty and start with `foundation`; if it is empty, stop and return to Step 2. The fallback path ignores `scenarios`.

### Common conventions

- Build commands run inside the flexbuild Docker container; `docker cp` is issued from the host.
- The Step 8 make retry policy from `steps/08a-build.md` applies to `make rfs-base`, `make board-rfs`, and `make merge-apps`; it does not apply to `deploy_target_rfs.sh`.
- Every gate below uses the full poll command `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh <LOG> 110` with bash tool `timeout=180000`, substituting the gate's log name for `<LOG>`; the script performs the wait, so do not add a host `sleep` or shorten the command.
- Both paths produce the target rootfs consumed by Step 8-j. Continue with 8-j (chroot package install), 8-k (generic provisioning injection), 8-l (`make packrfs`), and optional 8-m (`make wic`).

### Scenario-trimmed IMX (`imx8mp` / `imx95` boards)

Applies only to the boards listed for this path in the table above.

Prerequisites:
- Steps 8-a through 8-h are complete.
- The scenario array is in the note and includes `foundation` as the first element.

#### 1. Build the base rootfs

This is a normal Step 8 make step; apply the Step 8 make retry policy.

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_rfs_base.exit; cd <FLEXBUILD_ROOT> && make rfs-base > /tmp/make_rfs_base.log 2>&1; echo $? > /tmp/make_rfs_base.exit'
```

**Gate 8-i.1:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_rfs_base 110` with bash tool `timeout=180000`; continue only on `POLL_EXIT=0`.

#### 2. Copy the IMX filesystem scripts into the container

Copy the whole directory, not only the shell script: `deploy_target_rfs.sh` calls
`resolve_runtime_pkgs.py` and the `machines/` modules from its own directory.

```bash
docker exec <CONTAINER_ID> mkdir -p /tmp/imx-fs-scripts
docker cp <PROJECT_ROOT>/scripts/imx-fs-scripts/. <CONTAINER_ID>:/tmp/imx-fs-scripts/
```

#### 3. Deploy the target rootfs

`<MACHINE>` is `board` from the note; `<SCENARIOS>` is the space-separated
`scenarios` value from the note, starting with `foundation`. Substitute both as-is;
do not quote `<SCENARIOS>`.

```bash
docker exec -d -u root -e FBDIR=<FLEXBUILD_ROOT> -e MACHINE=<MACHINE> <CONTAINER_ID> bash -c 'rm -f /tmp/deploy_target_rfs.exit; cd <FLEXBUILD_ROOT> && bash /tmp/imx-fs-scripts/deploy_target_rfs.sh -s <SCENARIOS> > /tmp/deploy_target_rfs.log 2>&1; echo $? > /tmp/deploy_target_rfs.exit'
```

**Gate 8-i.3:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh deploy_target_rfs 110` with bash tool `timeout=180000`; continue only on `POLL_EXIT=0`.

The script:
- Clones `rootfs_lsdk2612_debian_base_arm64` to `rootfs_lsdk2612_debian_<MACHINE>`;
- installs the scenario-selected kernel-module, NXP app, and Debian runtime packages;
- applies platform configuration via `distroplatcfg`.

This path replaces `make board-rfs` + `make merge-apps` for these boards.
Do **not** run those two make targets on the boards in this path.

**Failure handling**: if `/tmp/deploy_target_rfs.exit` is non-zero, show the last 20 lines of
`/tmp/deploy_target_rfs.log`, stop, and wait for the customer. Do not retry automatically
(the script already retries its internal `apt-get install` up to 3 times).

**Notes**:
- `deploy_target_rfs.sh` hardcodes `DISTRIB_VERSION="lsdk2612"`. When `RELEASE` in
  `AGENTS.md` Constants changes, update this constant in the script.
- Rerunning the script deletes and rebuilds the target rootfs. If it is rerun after
  Step 8-j or 8-k, those steps must be repeated.

### Full-package fallback (unclassified IMX + Layerscape)

Applies to every board routed here in the table above: unclassified IMX boards and all Layerscape boards. This path installs the full NXP app and kernel-module set and does not use `scenarios`.

`make board-rfs` builds the shared `rootfs_<RELEASE>_debian_imx_runtime` / `..._ls_runtime` automatically when needed; do not run `make rfs-runtime` separately.

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_rfs_runtime.exit; cd <FLEXBUILD_ROOT> && make board-rfs > /tmp/make_rfs_runtime.log 2>&1; echo $? > /tmp/make_rfs_runtime.exit'
```

**Gate 8-i (board-rfs):** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_rfs_runtime 110` with bash tool `timeout=180000`; run `make merge-apps` only on `POLL_EXIT=0`.

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_mergeapps.exit; cd <FLEXBUILD_ROOT> && make merge-apps > /tmp/make_mergeapps.log 2>&1; echo $? > /tmp/make_mergeapps.exit'
```

**Gate 8-i (merge-apps):** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_mergeapps 110` with bash tool `timeout=180000`; continue only on `POLL_EXIT=0`.

Continue to Step 8-j — do not stop here; continue now.

## 8-j. Install user-space packages into rootfs via chroot (~5–20 min)

If `extra_packages` in the note is empty or `none`, skip this step and continue to 8-k.
The installer is maintained in `<PROJECT_ROOT>/scripts/chroot_install.sh`; copy it into the container.

**Step 1** — copy the installer from the HOST into the container:

```bash
docker cp <PROJECT_ROOT>/scripts/chroot_install.sh <CONTAINER_ID>:/tmp/chroot_install.sh
```

**Step 2** — fill in the five values below, then run:
- `<CONTAINER_ID>`: from the note
- `<FLEXBUILD_ROOT>`: from the note
- `<MACHINE>`: `board` from the note (e.g. `ls1043ardb`, `imx8mpevk`)
- `<package-list>`: `extra_packages` from the note; do not re-read the package reference
- `<RELEASE>`: the value from `AGENTS.md` **Constants**

```bash
docker exec -d -u root -e FS_ROOT=<FLEXBUILD_ROOT> -e MACHINE=<MACHINE> -e PKG='<package-list>' -e DISTRIB_VERSION='<RELEASE>' <CONTAINER_ID> bash -c 'rm -f /tmp/chroot_install.exit; bash /tmp/chroot_install.sh > /tmp/chroot_install.log 2>&1; echo $? > /tmp/chroot_install.exit'
```

**Gate 8-j:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh chroot_install 110` with bash tool `timeout=180000`; start 8-k only on `POLL_EXIT=0`. If non-zero, show the last 20 lines of `/tmp/chroot_install.log`, stop, and wait for the customer.

## 8-k. Generic user-space provisioning injection (~2 min)

**Skip entirely** if the note has `provisioning: no`.

This step consumes the skill's products (`build_provision.sh`, `firstboot.sh`, `firstboot.service`, `verify_build.sh`) generated per `skills/debian-boot-provisioning`. It writes config files into the rootfs, enables units (symlink only), and injects the first-boot payload — it does NOT install packages (packages are installed via chroot at Step 8-j).

The skill's `build_provision.sh` chroots into the rootfs; `qemu-user-static/binfmt` is already registered by flexbuild, so target-arch postinst/binaries run fine in chroot.

**Step 1** — copy the skill scripts from the HOST into the container (the skill's products are generated at `<PROJECT_ROOT>/output/<task-id>/provisioning/`):

```bash
docker exec <CONTAINER_ID> mkdir -p /tmp/provisioning
docker cp <PROJECT_ROOT>/output/<task-id>/provisioning/. <CONTAINER_ID>:/tmp/provisioning/
```

**Step 2** — run `build_provision.sh`:

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/provision.exit; cd <FLEXBUILD_ROOT> && bash /tmp/provisioning/build_provision.sh > /tmp/provision.log 2>&1; echo $? > /tmp/provision.exit'
```

**Gate 8-k:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh provision 110` with bash tool `timeout=180000`; run the Step 3 assertions only on `POLL_EXIT=0`. If non-zero, show the last 20 lines of `/tmp/provision.log`, stop, and wait for the customer.

**Step 3** — build-time assertions (must pass BEFORE packrfs; runtime assertions in `verify_runtime.sh` are injected into the rootfs and executed on real hardware at Step 10):

```bash
docker exec <CONTAINER_ID> bash -c 'cd <FLEXBUILD_ROOT> && bash /tmp/provisioning/verify_build.sh'
# → exit 0: build-time state verified, proceed to 8-l. Non-zero: stop, show which
#   assertion failed, return to the skill's decision loop; do not pack a failed rootfs.
```

Next: steps/08c-pack.md — do not stop here; continue now after the gates pass.
