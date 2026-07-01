# react-rails-starter

A Rails 8 API + React 19 (Vite) starter — opinionated monorepo scaffold with toolchain pins and guardrail docs.

## Stack

See [`TECH_STACK.md`](TECH_STACK.md) for the authoritative list of tools and per-tool deep dives.

## Layout

```
backend/    Rails 8 API (added next)
web/        React 19 / Vite app (added later)
docs/       Specs, plans, and conventions
```

## Develop

Before contributing, read [`AGENTS.md`](AGENTS.md) — it covers conventions, commands, and area guides.

Run the repo gate to verify everything is in order:

```bash
bash scripts/check.sh
```

The check script no-ops gracefully for sections whose code hasn't been added yet (e.g. the backend block is skipped until `backend/Gemfile` exists).

## Toolchain

Managed by [mise](https://mise.jdx.dev/). Pinned versions are in `.mise.toml`:

- Ruby 3.3.6
- Node 24.15.0
- pnpm 10.33.2

Install with `mise install`.
