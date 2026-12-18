# Workstream: OPC connection and tags

Branch: `feature/opc-tags` · Merge order: **1st**. Alarms, historian and screens all use these tags.

## Goal
Get dryer signals into Ignition through OPC UA and organise them in a standard tag structure, so every other workstream has one shared tag model.

## Scope
| Item | Where it lives in Ignition 8.3 | How it gets into Git |
|---|---|---|
| Device / OPC UA connection | Gateway config (Connections → Devices / OPC) | Documented here for now; deployed via the gateway resource API later |
| Tag provider `default`, folder `Dryer` | Gateway tag provider | Export from Designer Tag Browser → `tags/dryer-tags.json` |
| UDT `Motor`, `AnalogIn` | Same tag provider (Data Types) | Same export |

**Dev without a PLC:** use Ignition's built-in **Simulator** device. Point the tags at simulator addresses and swap to the real PLC driver later. Only the OPC item paths change.

## Tag model (proposal)
```
Dryer/
  Burner/   FlameOn (bool), GasValvePct (%), Fault (bool)
  Fan/      Running (bool), SpeedPct (%), Trip (bool)          ← UDT Motor
  Drum/     Running (bool), SpeedRpm (rpm), Trip (bool)          ← UDT Motor
  Temp/     InletC, OutletC, ProductC (°C)                       ← UDT AnalogIn (value, hi/lo limits)
  Product/  MoisturePct (%), FeedRateTph (t/h)
  Control/  OutletSetpointC (°C, writable), Mode (Auto/Manual)
```
Naming rules: PascalCase, unit suffix in the name (`C`, `Pct`, `Rpm`, `Tph`), no spaces. Writable tags only under `Control/`.

## Tasks
- [ ] Add Simulator device `dryer-sim` on the dev gateway
- [ ] Create UDTs `Motor` and `AnalogIn`
- [ ] Create the `Dryer` tag folder per the model above
- [ ] Export tags to `tags/dryer-tags.json` and commit
- [ ] Extend the pipeline to import tags on deploy (check the tags endpoints on `/openapi`)

## Done when
- All tags show Good quality on the dev gateway
- `tags/dryer-tags.json` is in Git and the pipeline imports it
- The tag model is agreed before the alarms, historian and screens work starts
