# AGENTS.md

Coding-agent guide for this three-host Nix flake. Read before editing.

## Repo

Single flake, three hosts:
- `nightfury` — macOS (nix-darwin, `aarch64-darwin`), the daily driver.
- `halo` — **AI-only host**: NixOS (`x86_64-linux`), Framework Desktop, AMD AI Max 300 (Strix Halo). Runs all local LLM inference.
- `ajwa` — NixOS (`x86_64-linux`), Intel, GNOME, LAN `192.168.100.171`. Never sleeps (`hosts/ajwa/power.nix`).

User `mani`, checkout `~/dotfiles`, remote `https://github.com/tismani/dotfiles.git`.

## Layout

- `flake.nix` — the only place hosts are wired; three outputs: `darwinConfigurations.nightfury`, `nixosConfigurations.halo`, `nixosConfigurations.ajwa`.
- `hosts/nightfury/default.nix` — macOS host config.
- `hosts/halo/configuration.nix` — NixOS host entry; imports the halo modules below.
- `hosts/halo/llm.nix` — llama-swap + Lemonade/NPU stack (see AI stack).
- `hosts/halo/openwebui.nix` — Open WebUI + SearXNG; `hosts/halo/openwebui/` holds Open WebUI Tools.
- `hosts/halo/chat-models.nix` — chat model list (`qwen4`, `qwen36`, `chatModels`) shared by Open WebUI, opencode and claude-halo.
- `hosts/halo/caddy.nix` — Caddy (cloudflare DNS plugin) serving `<name>.halo.tismani.com` from one wildcard cert; token from sops `cloudflare/api_token` (`secrets/halo.yaml`). Add `<name> = <port>;` to `proxied` (paths to hide per name: `blockedPaths` — llama-swap's `/ui` is blocked there; mani uses :9292 directly); needs a Cloudflare `*.halo.tismani.com` record (DNS only) → halo's Tailscale IP `100.76.51.89` (tailnet + shared users only; shared users limited to `halo:443` in the Tailscale policy). The plugin `hash` must be refreshed (fakeHash + build on halo) when its version changes.
- `hosts/halo/monitoring.nix` — Prometheus (loopback :9090, 90d) + node_exporter (loopback :9100, `drm` for amdgpu) + Grafana (loopback :3000 → `grafana.halo.tismani.com`; admin password/secret key from sops `grafana/*`). Per-model llama.cpp metrics are scraped via `/upstream/<model>/metrics`; `upstream.ignorePaths` in `llm.nix` stops scrapes from loading models. Dashboards are provisioned read-only from `hosts/halo/grafana/llm.json` + pinned grafana.com 1860.
- `hosts/halo/desktop.nix`, `hosts/halo/flatpak.nix`, `hosts/halo/power.nix` — host extras.
- `hosts/halo/hardware-configuration.nix` — generated per-machine; do not hand-edit.
- `hosts/ajwa/configuration.nix` — NixOS host entry; imports `hosts/ajwa/power.nix` (no-sleep, own copy of halo's), `hosts/ajwa/media.nix` (nixflix: Prowlarr/Sonarr/Radarr/Jellyfin, qBittorrent/SABnzbd behind a WireGuard namespace, Recyclarr, Seerr, Maintainerr, plus nixpkgs Plex; see ajwa media stack), Tailscale (`sudo tailscale up` once), `hosts/ajwa/n8n.nix` (n8n in Docker on `:latest` — nixpkgs is too old for its DB; `docker-pull-latest` pulls and restarts updated containers on every switch; data in `/data/.state/n8n`; plus Stirling PDF on :8090, which n8n calls via the host port `http://192.168.100.171:8090` — container-to-container calls got 404s) and its generated `hardware-configuration.nix` (do not hand-edit).
- `modules/common/default.nix` — nix settings, GC, system packages (all hosts).
- `modules/common/stylix.nix` — Rosé Pine theming.
- `modules/common/sops.nix` — sops-nix defaults (all hosts); `.sops.yaml` + `secrets/<host>.yaml` hold recipients and encrypted secrets. See `docs/secrets.md`.
- `modules/programs/fish.nix` — fish shell + aliases (all hosts).
- `home/mani/default.nix` — home-manager entry; imports the programs below.
- `home/mani/programs/` — per-program user config (omp, opencode, claude-halo, ssh, sops (SSH keys from `secrets/ssh.yaml`), kitty, helix, herdr, lazy (lazydocker + lazygit), starship, superfile, yt-dlp).
- `home/mani/desktop/` — niri + noctalia, Linux-only, imported per-host.
- `docs/` — per-host bootstrap plus `docs/halo-llm.md`, `docs/halo-dual-model-memory.md`, `docs/openwebui.md`, `docs/herdr-quickstart.md`, `docs/secrets.md`.

## Halo AI stack

- **llama-swap = primary LLM runner.** NixOS systemd service `llama-swap`, listens `0.0.0.0:9292`, on-demand model swap. Model definitions live in `llamaSwapConfig` in `hosts/halo/llm.nix`.
- **Lemonade / lemond = NPU + TTS backend**, Nix-managed via `hardware.amd-npu` in `hosts/halo/llm.nix`, reachable `:13305`.
- **Open WebUI** — NixOS service in `hosts/halo/openwebui.nix`, `0.0.0.0:8080`, talks to llama-swap directly on loopback (chat, Qwen-Image, Qwen3 embeddings, gufo ASR/TTS) plus a loopback SearXNG on `:8888`. `ENABLE_PERSISTENT_CONFIG=False`: Nix env wins over the Admin UI. MiniMax H3 video is an Open WebUI Tool (`hosts/halo/openwebui/minimax_video.py`) imported by hand. Secrets are generated on halo under `/var/lib/open-webui-secrets`. See `docs/openwebui.md`.
- **OMP** (`home/mani/programs/omp.nix`, macOS-only) connects to **llama-swap directly** at `https://llm.halo.tismani.com/v1` (Caddy over Tailscale).
- **opencode** (`home/mani/programs/opencode.nix`) — `halo` provider pointing at llama-swap; enabled only on nightfury (`https://llm.halo.tismani.com/v1`) and halo (loopback `:9292`) via `home-manager.users.mani.programs.opencode.enable` in each host, off on ajwa. Models come from `hosts/halo/chat-models.nix` (opencode can't discover them). Theme is set in `cli.json` because stylix's opencode target still writes the ignored `tui.json`. `cli.json` is `force`-managed: opencode 2's TUI rewrites the file on every settings change, and the one-shot `.backup` (`backupFileExtension` in `flake.nix`) would collide with itself on the second drift and abort the rebuild. TUI-side prefs don't survive a rebuild — declarative ones belong in `programs.opencode.cli`.
- **claude-halo** (`home/mani/programs/claude-halo.nix`) — `claude-halo` wrapper that runs Claude Code against llama-swap's Anthropic `/v1/messages` route (gufo and llama-server both speak it); same per-host enable pattern as opencode, off on ajwa. `ANTHROPIC_BASE_URL` carries no `/v1` (Claude Code appends `/v1/messages` itself), and every model tier (haiku/sonnet/opus) is pinned to the qwen4 agent model so background calls can't evict the session's model. Claude Code doesn't recognize halo model IDs, so the wrapper declares the x3 route's real window via `CLAUDE_CODE_MAX_CONTEXT_TOKENS` — otherwise it assumes 1M and mis-sizes auto-compaction.
- Host GPU/ROCm tooling: `amdgpu_top`, `vulkan-tools`, `lmstudio`. Podman stays enabled in `hosts/halo/configuration.nix` (rootless, subuid/subgid for `mani`), but no model uses it since Halogen and the libstrix vLLM route were removed; a podman-run model under llama-swap would need `path = [ "/run/wrappers" ];` on the unit (setuid `newuidmap`) and `--group-add keep-groups` instead of `--device-cgroup-rule` (rejected rootless).

## Add / remove a model

1. Edit `hosts/halo/llm.nix`: the `models` attrset (a `let` binding; Prometheus scrapes every llama-server `--metrics` / gufo `llm` model in it automatically) AND the `routing.router.settings.matrix` `vars`/`sets` (residency). Chat models also go in `chatModels` in `hosts/halo/chat-models.nix` (feeds Open WebUI and opencode).
2. Rebuild halo (reloads llama-swap).

## ajwa media stack

nixflix in `hosts/ajwa/media.nix`; every credential is a sops secret (see `docs/secrets.md`).
- **VPN:** only qBittorrent/SABnzbd run in the WireGuard namespace (kill switch). nixflix requires Prowlarr/Sonarr/Radarr all in or all out; they're out by choice.
- **qBittorrent login:** nixpkgs rewrites `qBittorrent.conf` on every start, so the WebUI hash is spliced in from sops `qbittorrent/password_hash` by an `ExecStartPre`. A password set in the WebUI won't survive a restart.
- **Seerr:** defining `seerr.radarr.<name>` / `seerr.sonarr.<name>` replaces nixflix's generated instance (option default, not merged) — restate `apiKey` and `isDefault`.
- **Maintainerr rules:** `nixflix.maintainerr.rules` is the source of truth. Groups are matched by `name`; unlisted groups are deleted and UI edits overwritten on each sync. Draft in the UI, export with `curl localhost:6246/api/rules`, port to Nix. Always set `arrAction` (option default is `DO_NOTHING`).
- **Reverse proxy:** own Caddy on :80 (not `nixflix.caddy`, which binds most services to 127.0.0.1 and breaks IP:port access). Add `<name> = <port>;` to `proxied` in `media.nix` for `<name>.home.lan`; each name also needs a router DNS entry (no wildcard). VPN-confined services need upstream `192.168.15.1`, not 127.0.0.1.
- **Stay on unstable:** nixflix only targets nixos-unstable, and Jellyfin/Seerr state in `/data/.state` can't be downgraded to 26.05's older versions.

## Build / verify / activate

- Verify WITHOUT activating:
  - nightfury: `nix build --no-link .#darwinConfigurations.nightfury.system`
  - halo / ajwa: CANNOT be built on nightfury — they are `x86_64-linux`, and
    derivations missing from cache.nixos.org (halo's AI stack: gufo, ROCm/XRT,
    lemonade; vendored Rust crates) fail with "platform mismatch" on
    aarch64-darwin. To check them, build on the host itself: `ssh ts-halo` /
    `ssh ts-ajwa`, then `nix build --no-link .#nixosConfigurations.<host>.config.system.build.toplevel`.
  - Shared-module edits (`modules/`, `home/`) → build nightfury locally;
    check halo/ajwa on their own hosts.
- NEVER run activation (`darwin-rebuild switch`, `nixos-rebuild switch`, or the fish `rebuild`/`rebuild-halo`/`rebuild-ajwa` aliases) unless explicitly asked — it mutates the live machine.
- Human workflow: fish `rebuild` (per-host switch, defined in `modules/programs/fish.nix`); `rebuild-halo` / `rebuild-ajwa` (macOS: `rebuild-remote <host>` rsyncs `~/dotfiles` there, then `modules/programs/rebuild-remote.sh` runs `git add -A` — rsync skips `.git` and flakes ignore untracked files — and starts the switch in a herdr pane on that host so it survives the SSH session; reattach with `ssh -t ts-<host> herdr`).
- `nix flake update` is NOT routine — keep the checked-in `flake.lock`.

## Conventions / landmines

- Do NOT change `system.stateVersion` (halo `"25.11"`, ajwa `"26.05"`, home `"24.11"`) or overwrite `hosts/halo/hardware-configuration.nix` (see `docs/halo-bootstrap.md`).
- Platform-conditional code uses `pkgs.stdenv.hostPlatform.isDarwin` (see `home/mani/programs/omp.nix`, `home/mani/programs/ssh.nix`, `modules/programs/fish.nix`); guard new OS-specific config the same way.
- Hard-coded LAN IP `10.1.3.246` appears in `home/mani/programs/ssh.nix` (halo Host) and `hosts/halo/llm.nix` (Lemonade `allowedOrigins`) — update together if halo's address changes.
- SSH private keys live only sops-encrypted in `secrets/ssh.yaml`, decrypted to `~/.ssh/<name>.key` by `home/mani/programs/sops.nix` (`.pub` halves are in `home/mani/programs/ssh.nix`). Never add a plaintext private key/token/secret.
- Secrets go only in sops (`secrets/<host>.yaml`), referenced via `config.sops.secrets.<name>.path` (nixflix: `{ _secret = …; }`) — never as plaintext in `.nix`, which lands in the world-readable store.
- Stylix themes everything Rosé Pine; `home/mani/programs/herdr.nix` hand-matches it (no stylix herdr target) — keep in sync.
- `home/mani/default.nix` sets `home.homeDirectory` via `lib.mkDefault "/home/mani"`; nightfury overrides with `lib.mkForce "/Users/mani"`.
- Comments here explain WHY (workarounds / upstream quirks) — preserve that style.
- `flake.nix` intentionally pins `nix-amd-ai` outside nixpkgs `follows` (re-hash/rebuild reason in its comment) — don't "clean up".
- Never create `results/`, output, report, or scratch folders — or `result` symlinks — in this checkout. Generated artifacts go to the session's tmp directory (`$TMPDIR` / `/tmp`); build with `nix build --no-link` (or `-o` into tmp) so no `result` symlink appears in the repo.
- Never `git commit` or `git push` unless explicitly asked — no auto-commits "for convenience" after edits. Stage only when a workflow needs it (e.g. the remote rebuild script's own `git add -A`).

## Where changes go

- New CLI tool for all hosts → `modules/common/default.nix` (system) or `home/mani/default.nix` (user).
- New shell program → new file in `home/mani/programs/` + add to `home/mani/programs/default.nix` imports.
- Host-specific → that host's `hosts/<name>/` module.
