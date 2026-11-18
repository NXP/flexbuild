# Step 3: Prepare Host, flexbuild, and Docker

> Current step file. Read only this file until it is complete.

**Customer interaction: none — continue automatically.**

## Actions

1. Derive `<FLEXBUILD_ROOT>` as the parent directory of `<PROJECT_ROOT>` and announce it:

```bash
cd <PROJECT_ROOT> && cd .. && pwd
```

2. Start the flexbuild container from the host. The first run builds the Docker image (about 20 minutes), then `make docker` stays attached to the interactive container and does not return. Do not ask the customer to run `make docker`:

```bash
rm -f /tmp/poll_docker_$(id -u).start
cd <FLEXBUILD_ROOT> && nohup setsid -f script -qec 'cd <FLEXBUILD_ROOT> && make docker' /tmp/make_docker_$(id -u).typescript > /tmp/make_docker_$(id -u).log 2>&1 &
```

3. Wait for `make docker` and identify the container. The script itself has a built-in delay of about 2 minutes:

```bash
bash <PROJECT_ROOT>/scripts/poll_docker.sh <FLEXBUILD_ROOT>
```

- `DOCKER_READY=<ID> <name>` → record `<ID>` as `<CONTAINER_ID>` and continue.
- `DOCKER_POLL=RUNNING elapsed=<N>min` → run the same command again; do nothing else.
- `DOCKER_MAKE_GONE` or `DOCKER_TIMEOUT` → stop and wait for the customer; report the script output and remind them to run `make docker` manually in `<FLEXBUILD_ROOT>`.
- `DOCKER_AMBIGUOUS=<IDs>` → stop and ask the customer which container to use.

Never treat the `make docker` process exit as success.

4. Clean stale log/exit files inside the container, then copy the poll and askpass helpers:

```bash
docker exec <CONTAINER_ID> bash -c 'rm -f /tmp/*.log /tmp/*.exit'
docker cp <PROJECT_ROOT>/scripts/poll_exit.sh <CONTAINER_ID>:/tmp/poll_exit.sh
docker cp <PROJECT_ROOT>/scripts/git-askpass-empty.sh <CONTAINER_ID>:/tmp/git-askpass-empty.sh
docker exec <CONTAINER_ID> bash -c 'chmod 700 /tmp/git-askpass-empty.sh'
```

5. Read the note once for `board`. Announce that build artifacts from the previous task are being cleaned, then run the cleanup. No confirmation is required:

```bash
docker exec <CONTAINER_ID> bash -c 'rm -f <FLEXBUILD_ROOT>/patch/uboot/*agent.patch'
docker exec <CONTAINER_ID> bash -c 'rm -rf <FLEXBUILD_ROOT>/components_<RELEASE>/bsp/uboot'
docker exec <CONTAINER_ID> bash -c 'rm -rf <FLEXBUILD_ROOT>/build_<RELEASE>/bsp/u-boot'
docker exec <CONTAINER_ID> bash -c 'cd <FLEXBUILD_ROOT> && make clean-apps && echo clean_apps_ok'
docker exec <CONTAINER_ID> bash -c 'rm -rf <FLEXBUILD_ROOT>/build_<RELEASE>/pkgroot/kmod/lib/modules'
```

- Any command returning non-zero, or missing `clean_apps_ok`, → stop and report.
- Remove the shared runtime rootfs for the board family; `make board-rfs` rebuilds it when needed.
- If `board` starts with `imx`:

```bash
docker exec <CONTAINER_ID> bash -c 'rm -rf <FLEXBUILD_ROOT>/build_<RELEASE>/rfs/rootfs_<RELEASE>_debian_imx_runtime'
```

- Otherwise:

```bash
docker exec <CONTAINER_ID> bash -c 'rm -rf <FLEXBUILD_ROOT>/build_<RELEASE>/rfs/rootfs_<RELEASE>_debian_ls_runtime'
```

6. Write `flexbuild_root` and `container_id` to the note.

Next: steps/06-generate-config.md — do not stop here; read and execute this file now.
