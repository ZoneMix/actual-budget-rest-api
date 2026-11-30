# Actual Budget REST API Documentation

Human documentation for installing, configuring, and operating `actual-rest-api`. For AI agent rules and internal test-harness notes, see [../AGENTS.md](../AGENTS.md) and [agents/testing-and-guards.md](agents/testing-and-guards.md).

## Human Guides

- [../README.md](../README.md): Quick start, endpoint catalog, scopes, environment variables, and Docker Compose examples.
- [../ARCHITECTURE.md](../ARCHITECTURE.md): High-level system architecture and request lifecycle.
- [PRE_COMMIT.md](PRE_COMMIT.md): Local ESLint, Husky, and secret-scanning pre-commit setup.
- [../SECURITY.md](../SECURITY.md): Security posture and vulnerability reporting.
- [../CHANGELOG.md](../CHANGELOG.md): Release history and breaking changes.

## Agent References

- [../AGENTS.md](../AGENTS.md): Root agent entry point and invariants.
- [agents/testing-and-guards.md](agents/testing-and-guards.md): Jest ESM notes, SDK mock rules, and OpenAPI/SDK drift guards.
- [agents/release.md](agents/release.md): Tag-to-Docker-Hub release pipeline.
- [agents/issue-tracker.md](agents/issue-tracker.md): Issue tracking workflow.
