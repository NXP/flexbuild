# Step 9a: Generate Image and Flash SD Card

> Current step file. Read only this file until the step is complete.
> Read the note once for `board`, `container_id`, and `flexbuild_root`.

**Customer interaction: safety confirmations only** — SD card insertion, device selection, partition command, and image-write command.

> Completion gates follow `AGENTS.md` §5.2. Every Step 9a poll uses `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh <LOG> 30` with bash tool `timeout=180000`; the script waits 30 seconds while `.exit` is absent; no other interval is allowed; do not shorten the command.

After `make packrfs`, the final image artifacts are available. Step 9a delivers flashing instructions; Step 9b delivers any boot-time configuration the customer needs.

> **Note**: `flex-installer` is run **inside the Docker container** using `docker exec -d`,
> following the same background+poll pattern as Step 8. The flexbuild container is started
> with `--privileged`, so the host's `/dev` is fully visible inside the container —
> `<SD_DEVICE>` resolves to the same path in both environments, and `lsblk` inside the
> container also sees the SD card. No `sudo` is needed (the container runs as root). This
> avoids the bash-tool timeout that a long-running host-side `flex-installer &` would hit
> (a tool timeout can kill the host shell and its background children, corrupting the card).

## Step 0 — Insert SD card and select device node

Ask the customer to insert the SD card (at least 16 GB) into the host machine.

**Stop-and-wait**: wait for the customer to confirm the SD card is inserted before proceeding.

Once confirmed, run `lsblk` directly and present the results as a numbered menu:

```bash
lsblk -d -o NAME,SIZE,TYPE,MOUNTPOINT | grep disk
```

Format the output as a numbered list, for example:
```
Select target SD card device:
1) /dev/sdb   14.9G  (not mounted)
2) /dev/sdc   59.6G  (mounted at /media/...)
Enter number:
```

**Stop-and-wait**: wait for the customer to reply with a number. Record the corresponding device path as `<SD_DEVICE>`. Do **not** assume the device node.

Then confirm the device is visible inside the container (it should be, since the container is `--privileged`):

```bash
docker exec <CONTAINER_ID> ls <SD_DEVICE>
```

If this fails, stop and tell the customer the container cannot access the device — do not proceed to partition/write.

## Step 1 — Identify build artifacts

Run the following command and match the three required files automatically:

```bash
ls <FLEXBUILD_ROOT>/build_lsdk*/images/
```

Match files by these patterns:

| Artifact | Filename pattern |
|---|---|
| Firmware | `<MACHINE>-sd-flash.bin`(i.MX boards) or `firmware_<MACHINE>_sdboot.img`(LayerScape boards) |
| Boot partition | `boot_IMX_arm64_lts_*.tar.zst`(i.MX boards) or `boot_LS_arm64_lts_*.tar.zst`(LayerScape boards) |
| Root filesystem | `rootfs_<RELEASE>_debian_<MACHINE>.tar.zst` |

Use the matched filenames in the commands below. Do not ask the customer to confirm at this point — the actual filenames will be shown in the partition and write commands for final verification.

## Step 2 — Partition and format SD card (**Critical** — destructive, not reversible)

Display the full command below with `<SD_DEVICE>` substituted and wait for explicit customer confirmation ("confirmed") before executing.

> **Warning**: This will erase **all data** on `<SD_DEVICE>` and cannot be undone.

```bash
# Launch (inside container — immune to bash tool timeout; container runs as root, no sudo needed)
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/flex_pf.exit; <FLEXBUILD_ROOT>/tools/flex-installer -i pf -d <SD_DEVICE> > /tmp/flex_pf.log 2>&1; echo $? > /tmp/flex_pf.exit'
```

**Gate 9a (partition):** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh flex_pf 30` with bash tool `timeout=180000`; continue only on `POLL_EXIT=0`. If non-zero, show the last 20 lines of `/tmp/flex_pf.log`, stop, and wait for the customer.

## Step 3 — Write all images (**Critical** — destructive, not reversible)

Display the full command below with all placeholders substituted with actual values and wait for explicit customer confirmation ("confirmed") before executing.

> **Warning**: This will erase **all data** on `<SD_DEVICE>` and cannot be undone.

Replace `<MACHINE>` with `board` from the note and `<RELEASE>` with the value from `AGENTS.md` **Constants**. The command below selects the matching boot archive automatically (`boot_LS_arm64_lts_*.tar.zst` for Layerscape, `boot_IMX_arm64_lts_*.tar.zst` for i.MX).

```bash
# Launch (inside container — immune to bash tool timeout; container runs as root, no sudo needed)
docker exec -d <CONTAINER_ID> bash -c '
    MACHINE=<MACHINE>
    ROOTDIR=<FLEXBUILD_ROOT>
    DEV=<SD_DEVICE>
    rm -f /tmp/flex_write.exit

    if [[ $MACHINE =~ ^(ls1028ardb|ls1043ardb|ls1046ardb|lx2160ardb)$ ]]; then
        IMAGE_FILE=(${ROOTDIR}/build_lsdk*/images/firmware_${MACHINE}_sdboot.img)
        BOOT_FILE=(${ROOTDIR}/build_lsdk*/images/boot_LS_arm64_lts_*.tar.zst)
    else
        IMAGE_FILE=(${ROOTDIR}/build_lsdk*/images/${MACHINE}-sd-flash.bin)
        BOOT_FILE=(${ROOTDIR}/build_lsdk*/images/boot_IMX_arm64_lts_*.tar.zst)
    fi

    ${ROOTDIR}/tools/flex-installer -m ${MACHINE} -f ${IMAGE_FILE} -b ${BOOT_FILE} -r ${ROOTDIR}/build_lsdk*/images/rootfs_<RELEASE>_debian_<MACHINE>.tar.zst -d ${DEV} > /tmp/flex_write.log 2>&1; echo $? > /tmp/flex_write.exit'
```

**Gate 9a (write):** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh flex_write 30` with bash tool `timeout=180000`; continue only on `POLL_EXIT=0`. If non-zero, show the last 20 lines of `/tmp/flex_write.log`, stop, and wait for the customer.

After flashing, remind the customer to insert the SD card into the board and power on.

Next: steps/09bc-postboot.md — do not stop here; after flashing, continue to Step 9b/9c and follow its Case B question.
