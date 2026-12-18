# Workstream: Historian

Branch: `feature/historian` · Merge order: **3rd** (after `feature/opc-tags`)

## Goal
Store dryer process data for trends, batch review and troubleshooting. Save enough to be useful without filling the disk.

## Scope
| Item | Where it lives in Ignition 8.3 | How it gets into Git |
|---|---|---|
| Historian provider `dryer-hist` | Gateway config (Services → Historians) | Documented here; resource API later |
| History settings per tag | On the tags / UDTs | Part of `tags/dryer-tags.json` |
| Trend screens | Perspective views | Built in `feature/hmi-screens` |

**Provider choice for dev:** a built-in historian that needs no external database keeps the VM simple. In production you would normally use a SQL historian on a managed database, with backups and retention managed by the DBA. Confirm which historian types the 8.3 gateway offers before you choose.

## History settings (proposal)
| Tags | Sample mode | Deadband | Max time between samples |
|---|---|---|---|
| `Temp/*` | On change | 0.5 °C | 60 s |
| `Product/MoisturePct` | On change | 0.1 % | 60 s |
| `Fan/SpeedPct`, `Drum/SpeedRpm`, `Burner/GasValvePct` | On change | 1 % | 60 s |
| Running / Trip / Fault bools | On change | — | 1 h |
| `Control/OutletSetpointC` | On change | — | 1 h |

Retention: 90 days in dev, which matches the audit log. Size it for production with the expected tag count × change rate.

## Tasks
- [ ] Create historian provider `dryer-hist`
- [ ] Add history settings to the UDTs and tags as in the table
- [ ] Check data with the Simulator: trend in Designer, confirm deadband behaviour
- [ ] Estimate disk use per day and set retention

## Done when
- All listed tags log with the agreed settings
- Disk use per day is measured and documented
- Settings are in the tag export and deploy through CI
