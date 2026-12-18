# Workstream: HMI screens (Perspective)

Branch: `feature/hmi-screens` · Merge order: **4th**. It needs the tags, and the alarm/trend screens need alarming and historian.

## Goal
Clear operator screens for the dryer: see the state at a glance, act safely, and investigate with alarms and trends.

## Scope
| Item | Where it lives in Ignition 8.3 | How it gets into Git |
|---|---|---|
| Perspective views | Project resource | `projects/dryer/com.inductiveautomation.perspective/views/Dryer/...` |
| Page config, session props | Project resource | Same folder tree |
| Shared styles | Project resource (Style Classes) | Same folder tree |
| Logic | Project library `dryer.*` | `projects/dryer/ignition/script-python/` (linted by CI) |

## Screen list (proposal)
| View | Purpose | Main content |
|---|---|---|
| `Dryer/Overview` | Home page | Process graphic: burner → drum → fan, key values, running states, active alarm count |
| `Dryer/Burner` | Burner detail | Flame status, gas valve %, outlet setpoint (write needs operator role) |
| `Dryer/Motors` | Fan and drum | Motor UDT template: state, speed, trip, reset |
| `Dryer/Trends` | Analysis | Temperatures, moisture and setpoint vs time (from historian) |
| `Dryer/Alarms` | Alarm handling | Alarm status table + journal table, filtered to `Dryer` |
| Templates | Reuse | `Motor` and `AnalogIn` embedded views bound to the UDTs |

Design rules: high-performance HMI style (grey background, colour only for abnormal states), consistent units, no hard-coded tag paths (pass the UDT path as a view parameter), and every write checks role and asks for confirmation.

## Tasks
- [ ] Create `Motor` and `AnalogIn` template views
- [ ] Build `Overview`, then `Burner` and `Motors`
- [ ] Add `Trends` once historian is merged and `Alarms` once alarming is merged
- [ ] Set security: view = Authenticated, setpoint writes = Operator role
- [ ] Test in a browser session on the dev gateway; screenshot each view for the PR

## Done when
- All views open without binding errors (Good quality) on dev
- Writes are blocked for users without the operator role
- Views are committed under `projects/dryer/` and deploy through CI
