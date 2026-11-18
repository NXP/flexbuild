# Step 8c: Pack Rootfs (and Optional WIC)

> Current step file. Read only this file until the step is complete.

**Customer interaction: none — continue automatically when each gate passes.**

**Poll gates:** every gate below uses the full command `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh <LOG> 110` with bash tool `timeout=180000`, substituting the gate's log name for `<LOG>`; the script performs the wait, so do not add a host `sleep` or shorten the command.

## 8-l. Pack the rootfs into a distributable archive (~5 min)

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_packrfs.exit; cd <FLEXBUILD_ROOT> && make packrfs > /tmp/make_packrfs.log 2>&1; echo $? > /tmp/make_packrfs.exit'
```

**Gate 8-l:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_packrfs 110` with bash tool `timeout=180000`; start 8-m only on `POLL_EXIT=0`.

## 8-m. Generate a WIC image (optional, ~1 min)

Run this only when the customer wants dd-based flashing. The default `flex-installer` flow in Step 9-a does not require it.

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_wic.exit; cd <FLEXBUILD_ROOT> && make wic > /tmp/make_wic.log 2>&1; echo $? > /tmp/make_wic.exit'
```

**Gate 8-m:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_wic 110` with bash tool `timeout=180000`; continue to Step 9a only on `POLL_EXIT=0`.

Next: steps/09a-flash.md — do not stop here; continue now after the gate passes.
