# Step 8a: Build Rootfs, Kernel, Bootloader, and Apps

> Current step file. Read only this file until the step is complete.
> Read the note once for `ref_doc_family`.

**Customer interaction: only the 8-g manual retry after a failed `make apps`; otherwise none — announce each build, then continue only after its gate passes.**

**Hard completion gate**: every substep below is a background build. Launching it is not completion. Poll each substep with the full command shown in its gate (the script performs the wait; set bash tool `timeout=180000`) and continue only on `POLL_EXIT=0`; do not shorten or alter the command. If `.exit` is missing while the process is alive, run the same gate command again; if the process is gone, stop and report an anomaly. Logs, artifacts, and elapsed time are not completion evidence.

**Retry policy for Step 8 make steps (applies to every Step 8 `make` command below except 8-g `make apps` — stated once here, not repeated per step)**: Only a present, non-zero `.exit` triggers a retry. Delete that file, re-run the exact same make command (no `clean-*` or other pre-cleanup), and retry up to **3 times after the initial attempt (4 runs total)**. If it is still non-zero, **stop**: briefly summarize the likely cause from `/tmp/<LOG>.log`, tell the customer which command failed, and ask them to run `docker exec -it <CONTAINER_ID> /bin/bash` to enter the container and retry the failed command manually. Do not attempt any fix or workaround yourself (see AGENTS.md §1). This retry policy does **not** apply to `deploy_target_rfs.sh` in the scenario-trimmed IMX path of Step 8-i; that script follows the stop-on-failure rule in the Step 8-i section of `steps/08b-rootfs-packages.md`.

**8-g `make apps` exception:** Do not retry automatically. On the first non-zero `.exit`, stop and follow the customer-assisted manual retry in the 8-g failure branch below.

The chroot block (steps 8-j through 8-k) runs **inside the Docker container** via `docker exec`; it sits between the Step 8-i rootfs assembly (scenario-trimmed IMX: `deploy_target_rfs.sh`; unclassified IMX and Layerscape: `make board-rfs` + `make merge-apps`) and `make packrfs`.

> Announce the chroot block in one line, then execute it immediately. Do not wait for a reply.

## 8-a. Build rootfs base (~1 hour; announce the duration and start immediately)

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_rfs.exit; cd <FLEXBUILD_ROOT> && make rfs > /tmp/make_rfs.log 2>&1; echo $? > /tmp/make_rfs.exit'
```

**Gate 8-a:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_rfs 110` with bash tool `timeout=180000`; start 8-b only on `POLL_EXIT=0`.

## 8-b. Build kernel (~20–40 min)

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_linux.exit; cd <FLEXBUILD_ROOT> && make linux > /tmp/make_linux.log 2>&1; echo $? > /tmp/make_linux.exit'
```

**Gate 8-b:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_linux 110` with bash tool `timeout=180000`; start 8-c only on `POLL_EXIT=0`.

## 8-c. Build kernel headers (~5 min)

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_linux_headers.exit; cd <FLEXBUILD_ROOT> && make linux-headers > /tmp/make_linux_headers.log 2>&1; echo $? > /tmp/make_linux_headers.exit'
```

**Gate 8-c:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_linux_headers 110` with bash tool `timeout=180000`; start 8-d only on `POLL_EXIT=0`.

## 8-d. Build kernel modules Debian package (~5 min)

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_linux_modules_deb.exit; cd <FLEXBUILD_ROOT> && make linux-modules_deb > /tmp/make_linux_modules_deb.log 2>&1; echo $? > /tmp/make_linux_modules_deb.exit'
```

**Gate 8-d:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_linux_modules_deb 110` with bash tool `timeout=180000`; start 8-e only on `POLL_EXIT=0`.

## 8-e. Build bootloader image (~10 min)

Use the `ref_doc_family` recorded in the note, then choose **one** of the following:

```bash
# ref-doc family contains "i.MX-AI" or "i.MX 91" → i.MX boards:
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_flashbin.exit; cd <FLEXBUILD_ROOT> && make flash.bin > /tmp/make_flashbin.log 2>&1; echo $? > /tmp/make_flashbin.exit'

# ref-doc family contains "LS" or "LS1028A" → Layerscape boards:
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_bsp.exit; cd <FLEXBUILD_ROOT> && make bsp > /tmp/make_bsp.log 2>&1; echo $? > /tmp/make_bsp.exit'
```

**Gate 8-e:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh <LOG> 110` with bash tool `timeout=180000`, where `<LOG>` is `make_flashbin` or `make_bsp`; start 8-f only on `POLL_EXIT=0`.

## 8-f. Build boot partition artifacts (~5 min)

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_boot.exit; cd <FLEXBUILD_ROOT> && make boot > /tmp/make_boot.log 2>&1; echo $? > /tmp/make_boot.exit'
```

**Gate 8-f:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_boot 110` with bash tool `timeout=180000`; start 8-g only on `POLL_EXIT=0`.

## 8-g. Build NXP apps (~20–30 min)

```bash
docker exec -d -e GIT_ASKPASS=/tmp/git-askpass-empty.sh -e GIT_ASKPASS_REQUIRE=force -e GIT_TERMINAL_PROMPT=0 <CONTAINER_ID> bash -c 'rm -f /tmp/make_apps.exit; cd <FLEXBUILD_ROOT> && make LOG_LEVEL=1 apps > /tmp/make_apps.log 2>&1; echo $? > /tmp/make_apps.exit'
```

**Gate 8-g:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_apps 110` with bash tool `timeout=180000`; start 8-h only on `POLL_EXIT=0`.

**If 8-g fails (`POLL_EXIT` is non-zero):** stop immediately. Do not retry, do not inspect logs further, and do not run any other command before the customer notifies you. Tell the customer the failure may be a network issue (for example GitHub/proxy authentication or a transient download failure), and ask them to run the following manually in an interactive container shell:

```bash
docker exec -it <CONTAINER_ID> /bin/bash
rm -f /tmp/make_apps.exit
make apps; echo $? > /tmp/make_apps.exit
```

Ask the customer to tell you when the manual `make apps` run has finished. Do not poll or continue while waiting. Then verify the exit file directly:

```bash
docker exec <CONTAINER_ID> bash -c 'cat /tmp/make_apps.exit'
```

Continue to 8-h only if it prints exactly `0`. Do not use `/tmp/make_apps.log` or `poll_exit.sh` for this verification: the manual run does not update that log, so its last lines may be from the earlier failed run.

## 8-h. Pack NXP apps into a Debian package (~5 min)

```bash
docker exec -d <CONTAINER_ID> bash -c 'rm -f /tmp/make_packapps.exit; cd <FLEXBUILD_ROOT> && make packapps > /tmp/make_packapps.log 2>&1; echo $? > /tmp/make_packapps.exit'
```

**Gate 8-h:** run `docker exec <CONTAINER_ID> bash /tmp/poll_exit.sh make_packapps 110` with bash tool `timeout=180000`; enter Step 8b only on `POLL_EXIT=0`.

Next: steps/08b-rootfs-packages.md — do not stop here; continue now after the gate passes.
