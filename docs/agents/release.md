# Docker Release Pipeline (Agent Reference)

- Releases publish through GitHub Actions (`.github/workflows/docker-publish.yml`) when a `vX.Y.Z` tag is pushed.
- The workflow builds `linux/amd64` images and publishes `vX.Y.Z`, `X.Y.Z`, and `latest` using repository secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`.
- Production deployments should pin images by immutable `sha256` digest rather than floating tags.
- Before tagging a release, bump `version` in `package.json`, update `CHANGELOG.md`, and run `npm run lint`, `npm run validate:openapi`, and `npm run test:coverage`.
