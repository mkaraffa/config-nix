#!/usr/bin/env bash
set -euo pipefail
J=$(nix build --no-link --print-out-paths nixpkgs#jq.bin)/bin/jq
S=/var/lib/hass/.storage
ENTRY=01M05Y4GVG7VMPKREVRH72GV3M

PICK='[.data.entities[].entity_id | select(test("^sensor[.].*_plug_(power|current|voltage|ac_frequency|power_factor|summation_delivered)$"))] + ["select.living_room_living_room_scene"] | unique'
EDIT='(.data.entries[] | select(.entry_id == $e) | .options.filter) |= (.exclude_entities = ((.exclude_entities + $ids) | unique) | .include_domains -= ["scene"])'
SHOW='.data.entries[] | select(.entry_id == $e) | .options.filter | {excluded: (.exclude_entities | length), scene_included: (.include_domains | index("scene") != null)}'

ids=$(sudo "$J" -c "$PICK" "$S/core.entity_registry")
echo "Will remove the scene domain and exclude $(echo "$ids" | "$J" length) entities."
read -rp "Proceed? [y/N] " a
[ "$a" = y ] || exit 1

sudo systemctl stop podman-homeassistant
trap 'sudo systemctl start podman-homeassistant; echo "HA started"' EXIT
sudo cp -a "$S/core.config_entries" "$S/core.config_entries.bak-$(date +%F-%H%M)"

sudo "$J" --arg e "$ENTRY" --argjson ids "$ids" "$EDIT" "$S/core.config_entries" | sudo tee "$S/core.config_entries.new" >/dev/null
sudo "$J" -e --arg e "$ENTRY" "$SHOW" "$S/core.config_entries.new"
sudo chown --reference="$S/core.config_entries" "$S/core.config_entries.new"
sudo chmod --reference="$S/core.config_entries" "$S/core.config_entries.new"
sudo mv "$S/core.config_entries.new" "$S/core.config_entries"
echo "Config updated."
