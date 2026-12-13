#!/usr/bin/env bash
# Runs ON the target host (halo/ajwa), invoked by the fish `rebuild-remote`
# function after it rsyncs ~/dotfiles there. The switch runs inside a pane of
# the host's own herdr server, so it survives the SSH connection dropping
# (e.g. nightfury's lid closing). Reattach with: ssh -t ts-<host> herdr
set -euo pipefail

host=$1
cd ~/dotfiles

# rsync skips .git, so the clone's index doesn't know new files and flakes
# ignore untracked files; `git add -A` makes them visible.
git add -A

# Start a headless server detached from this SSH session (setsid) if none is
# up; the TUI started by `exec herdr` below then only attaches to it.
if ! herdr status server | grep -q 'status: running'; then
  setsid -f herdr server >/dev/null 2>&1 </dev/null
  for _ in $(seq 50); do
    herdr status server | grep -q 'status: running' && break
    sleep 0.1
  done
fi

# Reuse a "rebuild" workspace if one exists. `tab create` fails with
# workspace_not_found on a server with no workspaces, so create it otherwise.
ws=$(herdr workspace list | jq -r '.result.workspaces[] | select(.label == "rebuild") | .workspace_id' | head -n1)
if [ -n "$ws" ]; then
  out=$(herdr tab create --workspace "$ws" --cwd ~/dotfiles --label "$host" --focus)
else
  out=$(herdr workspace create --cwd ~/dotfiles --label rebuild --focus)
fi
pane=$(jq -r .result.root_pane.pane_id <<<"$out")

# sudo prompts inside the pane; type the password once after attaching.
herdr pane run "$pane" "sudo nixos-rebuild switch --flake ~/dotfiles#$host"
exec herdr
