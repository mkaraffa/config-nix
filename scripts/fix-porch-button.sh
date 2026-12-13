#!/usr/bin/env bash
# Point "Toggle Front Porch Lights" at the physical SNZB-01P press and at
# the porch plug's main switch only, then restart HA so it reloads.
set -euo pipefail
cd "$(dirname "$0")"
H=/var/lib/hass
PY=$(nix build --no-link --print-out-paths --impure --expr \
  '(import (builtins.getFlake "nixpkgs") {}).python3.withPackages (p: [ p.pyyaml ])')/bin/python3
export AID=1797046584884
export EV=event.front_door_front_door_switch_button
export SW=switch.xmas_tree_plug
ARGS=("$H/automations.yaml" "$H/.storage/core.restore_state" "$H/.storage/core.entity_registry")

DRY=1 sudo --preserve-env=AID,EV,SW,DRY "$PY" fix-porch-button.py "${ARGS[@]}"
read -rp "Apply this and restart Home Assistant? [y/N] " a
[ "$a" = y ] || exit 1

sudo cp -a "$H/automations.yaml" "$H/automations.yaml.bak-$(date +%F-%H%M)"
sudo --preserve-env=AID,EV,SW "$PY" fix-porch-button.py "${ARGS[@]}"
sudo systemctl restart podman-homeassistant
echo "HA restarting; give it a minute, then press the button."
