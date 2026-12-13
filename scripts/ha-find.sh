#!/usr/bin/env bash
# Read-only: search Home Assistant's devices, entities and automations
# for a case-insensitive regex. Changes nothing.
#   usage: scripts/ha-find.sh 'porch|button'
set -euo pipefail
PAT=${1:?usage: ha-find.sh REGEX}
J=$(nix build --no-link --print-out-paths nixpkgs#jq.bin)/bin/jq
H=/var/lib/hass
S=$H/.storage

DEV='.data.devices[] | select(([.name, .name_by_user, .model, .manufacturer] | map(. // "") | join(" ")) | test($p; "i")) | [.id, (.manufacturer // ""), (.model // ""), (.name_by_user // .name // "")] | @tsv'
ENT='.data.entities[] | select(([.entity_id, .original_name, .name] | map(. // "") | join(" ")) | test($p; "i")) | [.entity_id, .platform, (.device_id // "-"), (.disabled_by // "")] | @tsv'

echo "== Devices (id, manufacturer, model, name)"
sudo "$J" -r --arg p "$PAT" "$DEV" "$S/core.device_registry"
echo
echo "== Entities (entity_id, integration, device_id, disabled_by)"
sudo "$J" -r --arg p "$PAT" "$ENT" "$S/core.entity_registry"
echo
echo "== Automations matching in $H/automations.yaml"
sudo grep -n -i -E -B3 -A30 "$PAT" "$H/automations.yaml" || echo "(no match)"
