"""Rewrite one HA automation: Zigbee button event -> toggle one switch.

Args: automations.yaml restore_state.json entity_registry.json device_registry.json
Env:  AID (automation id), EV (event entity), DRY=1 to only print,
      SW (switch entity) or, if SW is empty, PLUG_NAME: the device whose one
      main switch (no entity_category, enabled) becomes the target.
"""
import json, os, sys, yaml

autos_path, restore_path, reg_path, dev_path = sys.argv[1:5]
aid, ev, sw = os.environ["AID"], os.environ["EV"], os.environ.get("SW", "")

reg = json.load(open(reg_path))["data"]["entities"]
if not sw:
    name = os.environ.get("PLUG_NAME", "Front Porch Plug").strip().lower()
    devs = {d["id"]: (d.get("name_by_user") or d.get("name") or "")
            for d in json.load(open(dev_path))["data"]["devices"]
            if (d.get("name_by_user") or d.get("name") or "").strip().lower() == name}
    cands = [e for e in reg if e.get("device_id") in devs
             and e["entity_id"].startswith("switch.")
             and e.get("entity_category") is None and e.get("disabled_by") is None]
    if len(cands) != 1:
        print(f"Expected one main switch on a device named {name!r}; found {len(cands)}:")
        for e in cands:
            print(f"  {e['entity_id']}  (device {e['device_id']})")
        sys.exit("Remove the stale device in HA, or rerun with SW=switch.<entity>")
    sw = cands[0]["entity_id"]
    print(f"Target switch: {sw}")
if not any(e["entity_id"] == sw for e in reg):
    sys.exit(f"{sw} is not in the entity registry; not changing anything")

types = []
for item in json.load(open(restore_path))["data"]:
    st = item.get("state", {})
    if st.get("entity_id") == ev:
        types = st.get("attributes", {}).get("event_types", [])
print(f"{ev} reports event types: {types}")
press = next((t for t in ("single", "single_press", "toggle", "press", "short_press") if t in types), None)
if not press:
    sys.exit("No single-press event type found; press the button once, wait a minute, and re-run")

autos = yaml.safe_load(open(autos_path)) or []
matches = [a for a in autos if str(a.get("id")) == aid]
if len(matches) != 1:
    sys.exit(f"Expected one automation with id {aid}, found {len(matches)}")
a = matches[0]
a["triggers"] = [{"trigger": "state", "entity_id": ev, "not_from": ["unavailable", "unknown"]}]
a["conditions"] = [{"condition": "state", "entity_id": ev, "attribute": "event_type", "state": press}]
a["actions"] = [{"action": "switch.toggle", "target": {"entity_id": sw}}]
a["mode"] = "single"

print(f"\nNew automation '{a.get('alias')}':")
print(yaml.safe_dump([a], sort_keys=False, allow_unicode=True))
if os.environ.get("DRY") == "1":
    sys.exit(0)
out = autos_path + ".new"
with open(out, "w") as f:
    yaml.safe_dump(autos, f, sort_keys=False, allow_unicode=True)
yaml.safe_load(open(out))  # must parse back
os.replace(out, autos_path)
print("automations.yaml updated")
