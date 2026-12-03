# Step 0: Host Environment Check

> Current step file. Read only this file until it is complete.

**Customer interaction: none — continue automatically.**

## Permission Notice

Before any checks, show this notice once per session:

This workflow uses shell commands, Docker, downloads, and build-file writes.

If the Agent lacks permissions required to execute the workflow without repeated approval prompts, advise the user to adjust the Agent's shell and task execution permissions before continuing. After displaying the notice, pause the workflow so the user has an opportunity to review or adjust Agent permissions.

Do not ask confirmation questions. Wait until the user explicitly resumes the workflow.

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

Next: steps/01-requirements.md — do not stop here; read and execute this file now.
