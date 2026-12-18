# Build log – Ignition SCADA with CI/CD

How the pipeline was built, what failed, and how it was fixed. Gateway: Ignition 8.3.11 Standard (trial), dev only.

## 1. Flow
```mermaid
flowchart TD
    A([Ignition 8.3.11 installed]) --> B[Commission and harden gateway<br/>audit, backups, security settings]
    B --> C[Create API key ci-deploy]
    C --> D[Push project + pipeline to GitHub]

    D --> E{CI run 1–2:<br/>smoke test}
    E -- unhealthy, no logs --> F[Save logs on failure]
    F --> G[Cause: projects folder<br/>not writable in container]
    G --> H[Mount whole folder writable]
    H --> I[Smoke test passes ✅]

    D --> J[Deploy through a self-hosted<br/>runner instead of SSH]
    J --> K[Install runner: hash check,<br/>Windows service, label ignition-dev]
    K --> L[Runner gets write access<br/>to projects folder only]
    L --> M[GitHub environment dev: main only<br/>+ secret GATEWAY_API_TOKEN]

    I --> N{CI run 3: deploy}
    M --> N
    N -- cannot connect to 8043 --> O[HTTPS not enabled]
    O --> P[Self-signed cert rejected<br/>by Ignition]
    P --> Q[Private dev root CA<br/>signs localhost cert]
    Q --> R[HTTPS 8043 live ✅]

    R --> S{Deploy re-run}
    S -- 401 --> T[Secret did not match any key:<br/>recreate key, update secret]
    T --> U{Deploy re-run}
    U -- 403 --> V[Key accepted but writes<br/>need Administrator]
    V --> W[Custom Deployer security level<br/>on the key]
    W --> X([✅ Green end to end, least privilege])
    X --> Y([⏳ Workstreams: tags → alarms → historian → screens])
```

## 2. CI run history
| Run | Result | What was learned or changed |
|---|---|---|
| #1 | ❌ smoke test | Container "unhealthy" and no logs saved |
| #2 | ❌ smoke test | Logs now saved: access denied on `projects/.resources` |
| #3 | ❌ deploy | Smoke test passes and the runner is online, but nothing listens on 8043 |
| #4 | ❌ deploy | Still no HTTPS (certificate work in progress) |
| #5 | ❌ deploy | HTTPS live; gateway answers **401** (secret is not a valid key) |
| #6 | ✅ | Attempts went 401 → 403 → green after the key and permission fixes |
| #7–#10 | ✅ | Docs changes; full pipeline green each time |
| #11 | ✅ | First pull request: validate + smoke test on Node 24 actions; deploy skipped (PRs never deploy) |
| #12 | ✅ | Merge deployed to dev with the least-privilege `Deployer` setup |

## 3. What was done
### Gateway setup and hardening
| Task | Why |
|---|---|
| Commissioned gateway `dryer-dev` (Standard edition) with gateway notes | Clear identity per environment |
| Disabled multicast and thread dumps | Smaller attack surface, less data leakage |
| Daily gateway backups, 7 kept | Fast recovery |
| Audit profile (90 days) set as the gateway audit profile | IEC 62443 traceability |
| Re-authentication on, 10-minute session timeout | Session control |
| Gateway ports closed to the internet | The gateway is never exposed |

### GitHub Actions smoke test
| Task | Why |
|---|---|
| The pipeline always saves the gateway log and health status | Evidence before fixing |
| Found that the container user could not write to `projects` | Containers run as non-root |
| Made the mounted `projects` folder writable → smoke test passes in about 1–1.5 min | Every change is tested on a throwaway gateway |

### Deploy through a self-hosted runner
| Task | Why |
|---|---|
| Replaced an SSH/rsync deploy with a runner next to the gateway | The runner connects **out** to GitHub; no inbound ports |
| Verified the runner download's SHA-256 hash | Supply-chain check |
| Runner as a Windows service under a low-privilege account, label `ignition-dev` | Survives reboots; least privilege |
| Runner may modify the Ignition projects folder only | Least privilege |
| GitHub environment `dev`: deployments from `main` only | Unreviewed branches cannot deploy |
| Deploy order: lock scan → mirror files → rescan (releases the lock) | No half-loaded projects |

### HTTPS on the gateway
| Task | Why |
|---|---|
| Ignition's SSL/TLS wizard rejected a self-signed certificate | Ignition requires a chain of trust |
| `ci/new-dev-cert.ps1` creates a private root CA (key never written to disk) that signs a `localhost` certificate, using .NET only | Works like an organisation's internal CA; no extra software |
| Certificate folder readable by Administrators and SYSTEM only | The private key stays protected |

### API key and least privilege
| Task | Why |
|---|---|
| **401**: the secret did not match any key, so the key was recreated and the secret updated | 401 = key not recognised |
| **403**: key accepted, but gateway writes needed Administrator | 403 = recognised but not allowed |
| Created the custom security level `Deployer` and added it to the key | API keys always have Authenticated, but can carry extra custom levels |
| Gateway write permission set to Administrator + Deployer only | Only admins and the CI key can change the gateway |

### Workflow and branches
| Task | Why |
|---|---|
| Updated actions to the Node 24 versions through the first pull request | Practise branch → PR → green checks → merge |
| One branch and scope document per workstream; merge order tags → alarms → historian → screens | Every other workstream depends on the tag model |
| Found that tags, devices, historian and journal are gateway settings, not project files | The deploy needs an extension to import them |

## 4. Open items
- Trust the dev root CA on the runner host and drop `curl -k`
- Build the workstreams in order: tags → alarms → historian → screens
- Extend the pipeline to import tags and gateway resources through the REST API
- Read-only MCP server for AI-assisted development, with its own key
- Later: test and prod environments, each with its own runner and key; prod with required reviewers

## 5. Lessons learned
1. **Save logs even when a step fails.** "Unhealthy" on its own tells you nothing.
2. **Containers run as non-root.** Mounted folders must be writable by that user.
3. **Pull beats push.** A self-hosted runner needs no inbound firewall rule.
4. **Ignition 8.3 needs a CA-signed certificate.** Use a private CA in dev and the company CA in production.
5. **API keys are shown once.** Store them in a password manager and the CI secret straight away.
6. **Read the error code:** cannot connect → no HTTPS; 400 → malformed token; 401 → wrong token; 403 → right token, not enough permission.
7. **When a key is recreated, update every place that uses it.**
8. **Give API keys a custom security level** and grant only that level write access.
9. **Free GitHub plans don't enforce branch rules on private repos.** Organisations use Team or Enterprise plans; here a pull-request habit plus the main-only `dev` environment limits the risk.
