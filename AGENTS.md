# Agent Guide

A Rails 8 API + React 19 (Vite) starter. Read this before changing code, then the area guide:

- Backend: `backend/CLAUDE.md` (added with the backend)
- Frontend: `web/CLAUDE.md` (added with the frontend)
- Stack reference: `TECH_STACK.md`
- API conventions: `docs/api-conventions.md`
- Execution & review workflow: `docs/superpowers/execution-workflow.md`

## Stack
See `TECH_STACK.md` for the authoritative list and per-tool deep dives.

## Conventions
- **Plain REST JSON** responses; **RFC 9457** (`application/problem+json`) errors.
- **OpenAPI 3.1** (rswag-generated `backend/swagger/v1/swagger.yaml`) is the binding contract. Never let it drift; regenerate and commit.
- Devise **session cookies + CSRF**. No JWT.
- **Action Policy** authorizes every record-touching action.
- **New tech rule:** any change that introduces a new tool/library MUST amend `TECH_STACK.md` in the same change set (summary line + deep-dive section).
- **Secrets:** never commit secrets. Local dev uses git-ignored `.env` files (copy from `.env.example`); production secrets go through Rails encrypted credentials and Kamal — never plaintext in the repo.
- **Two `superpowers` dirs:** `docs/superpowers/` is committed (specs, plans, workflow); the repo-root `/.superpowers/` is git-ignored agent scratch (e.g. the progress ledger). Don't conflate them.

## Commands
- Repo gate: `bash scripts/check.sh`
- Backend: see `backend/CLAUDE.md`.
