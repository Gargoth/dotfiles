---
name: nitro
description: Offload heavy workloads (Workshop lxd-vm runs, large builds, long benchmarks) to the user's personal homeserver `nitro` over SSH. Use when running heavy builds/VMs/benchmarks or when the user mentions `nitro`.
---

# Homeserver (`nitro`)

- **Specs & purpose:** 16 CPUs, 30 GiB RAM, `/dev/kvm`, `lxc`. Offload heavy workloads (Workshop `lxd-vm` runs, large builds, long benchmarks) to keep the laptop free. Working repos under `~/repos/` on `nitro` are authorized for offloaded tasks; do not modify host system config or install host packages.
- **Access & shell:** `ssh -o BatchMode=yes nitro`. Default login shell is **fish**, so wrap POSIX/bash commands in `bash -lc '...'`.
- **Tooling & GitHub:** Host has `workshop`, `lxc`, `docker`, `git`, `uv`, `rsync`, `gh`, and `hermes` (`~/.local/bin/hermes`). Tools like `terraform` run inside Workshop VMs. `gh` uses **HTTPS** auth; prefer `gh repo clone` or HTTPS remotes over `git@github.com:`.
- **No VPN:** `nitro` cannot reach VPN-gated remotes. When a task needs one, `rsync` a bare `.git` mirror from the laptop once and point the workload at that local mirror.
- **Backups & saved state:** Store reusable host-side backups and snapshots under `~/backups/<name>/` with a `README.md` explaining contents and restore steps.
- **Notifications & output:** `hermes send --to <target> "<message>"` sends notifications without an LLM loop (treat as a remote write requiring explicit approval). Filter or aggregate logs on `nitro` (`tail`, `uniq -c`, summary commands) before returning output over SSH.
- **Keep out of shared text:** `nitro` is personal setup; never reference it in PR writeups, commit messages, or documentation.
