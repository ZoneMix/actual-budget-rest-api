# Actual Budget REST API Agent Guide

`actual-rest-api` v2.4.1: an Express 5.3 REST API wrapping `@actual-app/api` (Node.js 22+, ESM, Zod 4, Postgres/SQLite auth DB, optional Redis rate limits, OpenAPI at `/docs`).

## Context Pointers

Load only the reference matching your task:

- **Testing, SDK mocks, coverage ratchet, and drift guards**: read `docs/agents/testing-and-guards.md`.
- **Docker releases and CI workflow**: read `docs/agents/release.md`.
- **Human docs and pre-commit guide**: `README.md`, `ARCHITECTURE.md`, `docs/README.md`, `docs/PRE_COMMIT.md`.
- **Issue tracking**: `docs/agents/issue-tracker.md`.

## Hard Invariants

- **SDK and server version lockstep**: `@actual-app/api` in `package.json` and `actualbudget/actual-server` in `docker-compose.dev.yml` must match exactly (currently `26.11.0`). Mismatches fail during sync rather than startup; always upgrade both together.
- **Public repo hygiene**: Keep private infrastructure details, internal hostnames, IPs, and real secrets out of source, docs, and fixtures (`.env`, `.env.local`, `.env.keys` stay gitignored).
- **Validated inputs only**: Route handlers read `req.validatedBody`, `req.validatedParams`, and `req.validatedQuery` from Zod middleware rather than raw `req.body`.
- **Explicit errors**: Throw typed errors from `src/errors/` and let `asyncHandler` + `errorHandler` render them.
- **Immutable transforms**: Schema helpers (`withOffbudgetAlias`, `withDateAlias`) return new objects without mutating inputs.
- **Read-only audit endpoint**: `GET /v1/audit/changes` authenticates solely via static `LEDGER_AUDIT_TOKEN` (refusing JWTs) and reads `messages_crdt` over a read-only SQLite connection. Keep it strictly read-only.
- **Submodule**: `n8n-nodes-actual-budget-rest-api/` is a separate git submodule (excluded from Jest); avoid modifying it from this repo unless intentionally updating the submodule pointer.

## Verification

```bash
npm run lint               # eslint src --max-warnings 0
npm run validate:openapi   # dereference and validate src/docs/openapi.yml
npm test                   # Jest suites (--experimental-vm-modules)
npm run test:coverage      # enforces jest.config.js coverageThreshold ratchet
```
