# Ignition SCADA with CI/CD – dryer lab project

[![Ignition CI/CD](https://github.com/SandipSuryawanshi-CSS-web/ignition-scada-cicd/actions/workflows/ci-cd.yml/badge.svg)](https://github.com/SandipSuryawanshi-CSS-web/ignition-scada-cicd/actions/workflows/ci-cd.yml)

A **personal lab project**: an Inductive Automation **Ignition 8.3** SCADA project for an industrial dryer, developed the way software teams work, with version control, automated tests and a secure, repeatable deploy through **GitHub Actions**.

> Not a customer or plant project. The pipeline, gateway hardening and deploy are done and run green. Tags, alarms, historian and HMI screens are **planned** (see [Roadmap](#roadmap)).

## What it shows
- **CI/CD for SCADA:** every pull request is validated and smoke-tested on a throwaway Ignition gateway in Docker. A merge to `main` deploys to the dev gateway.
- **Safe deploy via the Ignition 8.3 REST API:** lock the project scan → mirror the files → rescan. A project is never loaded half-copied.
- **No inbound ports:** deploys run on a self-hosted runner next to the gateway. It connects *out* to GitHub, so the gateway is never exposed to the internet.
- **OT security (IEC 62443 principles):**
  - least-privilege API key with a custom `Deployer` security level
  - HTTPS-only key use
  - a certificate signed by a private dev CA
  - environment-scoped secrets, deploys from `main` only
  - gateway audit logging
- **Evidence-based debugging:** the pipeline always keeps the gateway logs and health status, even when a step fails. See the [build log](docs/build-log.md).

## How the pipeline works
```
pull request ──► validate ──► smoke test (throwaway gateway in Docker)
push to main ──► validate ──► smoke test ──► deploy-dev (self-hosted runner)
```

| Job | Runs on | What it does |
|---|---|---|
| `validate` | GitHub-hosted | `ci/validate.py`: every JSON file parses, every `code.py` compiles, every `resource.json` lists files that exist |
| `gateway-smoke-test` | GitHub-hosted | Starts Ignition 8.3.11 in Docker with the project mounted, waits for `RUNNING`, fails on project load errors, uploads the logs |
| `deploy-dev` | Self-hosted runner on the gateway host | REST API scan lock → `robocopy /MIR` → rescan → scan status |

In this public copy `deploy-dev` is off by default. It runs only when the repository variable `DEPLOY_ENABLED` is `true` and a runner labelled `ignition-dev` is registered.

## Layout
| Path | Purpose |
|---|---|
| `projects/dryer/` | Ignition project source (scripts, views, named queries…) |
| `.github/workflows/ci-cd.yml` | The pipeline |
| `ci/validate.py` | Static checks |
| `ci/new-dev-cert.ps1` | Creates a private dev root CA and a `localhost` certificate that Ignition's SSL/TLS wizard accepts (Ignition rejects self-signed server certificates) |
| `docker-compose.yml` | Throwaway gateway for the smoke test; also runs in Codespaces |
| `.devcontainer/` | Optional Codespaces setup |
| `docs/build-log.md` | How it was built: CI run history, problems and fixes, lessons learned |
| `docs/workstreams/` | Scope documents for the next workstreams |

## Run it yourself
- **Codespaces:** open the repo in a Codespace. The gateway starts on port 8088.
- **Local Docker:**
  ```
  docker compose up -d
  ```
  The gateway is then at http://localhost:8088. The default admin login applies to this throwaway container only.

## Security setup on the dev gateway
| Control | How |
|---|---|
| Deploy identity | API key `ci-deploy`, HTTPS only, levels Authenticated + custom `Deployer` |
| Write permission | Gateway writes allowed for Administrator + Deployer only |
| Transport | HTTPS on 8043 with a certificate from a private dev CA |
| Secrets | `GATEWAY_API_TOKEN` stored in the GitHub environment `dev`; deployments from `main` only |
| Traceability | Gateway audit profile (90 days), daily gateway backups |
| Attack surface | Multicast and thread dumps off; gateway ports closed to the internet |

## Roadmap
Each workstream has its own branch and scope document. They are merged in this order:
1. **OPC UA tags and UDTs:** [docs/workstreams/opc-tags.md](docs/workstreams/opc-tags.md)
2. **Alarming, ISA-18.2 style:** [docs/workstreams/alarming.md](docs/workstreams/alarming.md)
3. **Historian:** [docs/workstreams/historian.md](docs/workstreams/historian.md)
4. **Perspective HMI screens, high-performance style:** [docs/workstreams/hmi-screens.md](docs/workstreams/hmi-screens.md)

After that, the pipeline will also import tags and other gateway resources.

## Tech
Ignition 8.3 · Perspective · Jython · GitHub Actions · self-hosted runners · Docker / Docker Compose · PowerShell · Python · REST API · TLS/PKI · IEC 62443 principles

---
Author: Sandip K Suryawanshi, industrial automation engineer (15+ years PLC/SCADA). Ignition 8.1 Credential.
