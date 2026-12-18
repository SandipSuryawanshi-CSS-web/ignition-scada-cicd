# Workstream: Alarm server

Branch: `feature/alarming` · Merge order: **2nd** (after `feature/opc-tags`)

## Goal
Operators get clear, prioritised dryer alarms that are journaled for review, with notifications for critical ones, and no alarm floods.

## Scope
| Item | Where it lives in Ignition 8.3 | How it gets into Git |
|---|---|---|
| Alarm definitions | On the tags (alarm config per tag / in UDTs) | Part of `tags/dryer-tags.json` |
| Alarm journal `dryer-journal` | Gateway config | Documented here; resource API later |
| Notification pipeline `Dryer-Critical` | Project resource (Designer → Alarm Notification Pipelines) | Saved under `projects/dryer/` |
| Alarm status / journal tables | Perspective views | Built in `feature/hmi-screens` |

## Alarm list (proposal)
| Alarm | Source tag | Condition | Priority | Notes |
|---|---|---|---|---|
| Outlet temp high | `Temp/OutletC` | > high limit | High | 5 s delay, 2 °C deadband |
| Outlet temp high-high | `Temp/OutletC` | > high-high limit | Critical | Trips burner in PLC; notify |
| Flame failure | `Burner/Fault` | = true | Critical | Notify |
| Fan trip | `Fan/Trip` | = true | Critical | Notify |
| Drum trip | `Drum/Trip` | = true | High | |
| Moisture out of spec | `Product/MoisturePct` | outside lo/hi | Medium | 30 s delay |

Rules: every alarm has a priority, a display path ("Dryer / Burner / Flame failure") and an operator action in its notes. Use delays and deadbands to stop alarm chatter (ISA-18.2 style).

## Tasks
- [ ] Add alarm config to the `AnalogIn` and `Motor` UDTs (limits as UDT parameters)
- [ ] Create the alarm journal `dryer-journal`
- [ ] Create the `Dryer-Critical` pipeline (email/SMS profile later; log only in dev)
- [ ] Test each alarm with the Simulator and record the results

## Done when
- Every alarm in the table fires and clears correctly in dev
- Events show in the journal with acknowledge user and time
- Pipeline and tag exports are committed and deploy through CI
