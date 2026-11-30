# Testing and Drift Guards (Agent Reference)

## Test Harness Rules

- `jest.config.js` maps `@actual-app/api` to `tests/mocks/actual-api.js`. Every SDK method in `methods.d.ts` gets a `jest.fn()`; call `__reset()` in `beforeEach`. When a test needs an unmocked SDK method, add it to `METHOD_NAMES` rather than stubbing locally.
- `tests/setup.js` populates required environment variables checked at import time (`src/config/env.js`). Add any new required env variable to `tests/setup.js` or all suites fail on import.
- Because the package uses ESM (`"type": "module"`), avoid top-level `jest.mock`; patch modules before dynamic `await import()` inside `beforeAll` (see `tests/docs/openapi-routes.test.js`).
- `coverageThreshold` in `jest.config.js` is a ratchet: raise it as coverage improves; never lower it to pass a run.
- `tests/data/` is gitignored runtime state created by `tests/setup.js`.

## Automated Drift Guards

When one of these fails, fix the underlying mismatch rather than weakening the guard:

| Check | What It Verifies |
| --- | --- |
| `tests/docs/openapi-routes.test.js` | Every `/v1` and `/v2` route is documented in `src/docs/openapi.yml`, every documented path exists, and create-endpoint request bodies match Zod schemas |
| `tests/validation/constants.test.js` | Rule field and operator enums match the installed `@actual-app/api` SDK source |
| `npm run validate:openapi` | OpenAPI spec parses, dereferences, and validates cleanly |
