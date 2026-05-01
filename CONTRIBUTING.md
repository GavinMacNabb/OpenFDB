# Contributing

## Change Tracking

Every repository change must update `CHANGELOG.md` in the same commit or working change set. This includes code, database schema, Docker Compose, Grafana dashboards, scripts, and documentation.

Use `VERSION` as the source of truth for the current project version. OpenFDB uses semantic versioning:

- Patch version for fixes and small operational/documentation updates.
- Minor version for backward-compatible features.
- Major version for breaking changes to data shape, service contracts, or operator workflows.

For unreleased work, either add an `Unreleased` section to `CHANGELOG.md` or update the current version section when preparing a versioned release.
