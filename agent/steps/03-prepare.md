# Step 3: Prepare Host, flexbuild, and Docker

> Current step file. Read only this file until it is complete.

**Customer interaction: none — continue automatically.**

## Actions

1. Run the environment checks (Low, read-only):

```bash
cat /etc/os-release | grep VERSION_ID
docker --version && echo docker_cli_ok
docker ps >/dev/null && echo docker_ok
command -v script >/dev/null && echo script_ok
command -v pgrep >/dev/null && echo pgrep_ok
df -Pk "$HOME" | awk 'NR==2 {g=int($4/1048576); print g "GB_free"; if (g < 50) print "space_low"}'
```

Handle the results as follows:

- `VERSION_ID` below `22.04` → stop and warn: Host Ubuntu is too old; its bundled qemu-user is below 5.1, and the binfmt-registered qemu lacks OFD lock support, causing later failures. Please switch to a host running Ubuntu 22.04 or later.
- No `docker_cli_ok` → stop and ask the customer to install Docker Engine.
- No `docker_ok` → stop and ask the customer to start the Docker daemon or grant Docker socket access, then re-login.
- No `script_ok` → stop and ask the customer to install `util-linux`.
- No `pgrep_ok` → stop and ask the customer to install `procps`.
- `space_low` → stop and ask the customer to free space or expand the filesystem to at least 50 GB.

Do not write the results to the note.

2. Derive `<FLEXBUILD_ROOT>` as the parent directory of `<PROJECT_ROOT>` and announce it:

```bash
cd <PROJECT_ROOT> && cd .. && pwd
```

3. Start the flexbuild container from the host. The first run builds the Docker image (about 20 minutes), then `make docker` stays attached to the interactive container and does not return. Do not ask the customer to run `make docker`:

```bash
rm -f /tmp/poll_docker_$(id -u).start
cd <FLEXBUILD_ROOT> && nohup setsid -f script -qec 'cd <FLEXBUILD_ROOT> && make docker' /tmp/make_docker_$(id -u).typescript > /tmp/make_docker_$(id -u).log 2>&1 &
```

4. Wait for `make docker` and identify the container. Run this with `timeout=180000`; each call waits 120 seconds:

```bash
bash <PROJECT_ROOT>/scripts/poll_docker.sh <FLEXBUILD_ROOT>
```

- `DOCKER_READY=<ID> <name>` → record `<ID>` as `<CONTAINER_ID>` and continue.
- `DOCKER_POLL=RUNNING elapsed=<N>min` → run the same command again; do nothing else.
- `DOCKER_MAKE_GONE` or `DOCKER_TIMEOUT` → stop and wait for the customer; report the script output and remind them to run `make docker` manually in `<FLEXBUILD_ROOT>`.
- `DOCKER_AMBIGUOUS=<IDs>` → stop and ask the customer which container to use.

Never treat the `make docker` process exit as success.

5. Clean stale log/exit files inside the container, then copy the poll helper:

```bash
docker exec <CONTAINER_ID> bash -c 'rm -f /tmp/*.log /tmp/*.exit'
docker cp <PROJECT_ROOT>/scripts/poll_exit.sh <CONTAINER_ID>:/tmp/poll_exit.sh
```

6. Read the note once for `board`. Announce that build artifacts from the previous task are being cleaned, then run the cleanup. No confirmation is required:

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

7. Write `flexbuild_root` and `container_id` to the note.

Next: steps/06-generate-config.md — do not stop here; read and execute this file now.
