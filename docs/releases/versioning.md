# Versioning and releases

Every push to `main` is a release, versioned `MAJOR.MINOR.PATCH`:

- `MAJOR.MINOR` is `VERSION_SERIES` in `.github/workflows/publish.yml`. Change it
  by hand, in a pull request, when a release deserves a new minor or major number.
- `PATCH` counts up by itself. The release takes the highest existing
  `vMAJOR.MINOR.PATCH` git tag and adds one, starting from 0 in a new series.

So the releases of series `1.0` are `1.0.0`, `1.0.1`, `1.0.2` and so on, and after
raising `VERSION_SERIES` to `1.1` the next push releases `1.1.0`. Git tags carry a
`v`; Docker tags and chart versions do not.

Pushes that change only `charts/` or `mobile/` are not releases. The chart and the
mobile apps also have their own release workflows (`chart-release.yml`,
`mobile-release.yml`) for shipping them on their own.

## What a release does

`publish.yml` runs, in order:

1. **Version.** The `prepare` job pushes the tag `vX.Y.Z` to the commit. Pushing
   the tag reserves the number: if another run took it first, the job reads the
   tags again and takes the next one. A commit that already has a version keeps
   it, so rerunning a release, or running the workflow by hand on a released
   commit, rebuilds that same version. Manual runs work only on `main`.
2. **Checks.** The full CI suite (`ci.yml`) runs against the commit.
3. **Image.** Both architectures build and merge into one multi-arch image on
   GHCR, tagged `X.Y.Z` and `sha-<commit>`. The newest release also moves `X.Y`,
   `X`, `latest` and `stable`; rerunning an older release never moves them back.
4. **Docker Hub.** When the `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` secrets are
   set (on the repository or its organization), the same tags are copied to Docker
   Hub. The repository defaults to the GitHub repository name in lowercase
   (`tritonnetlabs/tritonfinance`); set the `DOCKERHUB_IMAGE` Actions variable to
   use another. Without the secrets the job skips with a notice. A Docker Hub
   failure does not hold up the GitHub Release.
5. **Chart and apps.** The Helm chart (version and `appVersion` both `X.Y.Z`), the
   Android and iOS builds, and the universal macOS DMG all receive the version as
   an input. The chart is also added to the Helm repository on the `gh-pages`
   branch, which the first release creates. The TestFlight upload runs only when
   the Apple signing secrets are set.
6. **GitHub Release.** `vX.Y.Z`, with generated notes and the APK, iOS archive,
   Helm chart, DMG and compose files attached. The hosting docs download the
   compose files from `releases/latest/download/`, so they match `stable`. A
   desktop build that does not succeed, such as one GitHub cancels for want of a
   macOS runner, does not hold up the release: it is published without the DMG
   and a warning, and "Re-run failed jobs" adds it.

Releases run one at a time, in push order, and a running release is never
cancelled.

## The version inside builds

`.triton-finance-version` is generated build metadata, ignored by Git. The image
build writes it into the build context; Rails (`TritonFinance.version`), Sentry,
the backup tool and the version API endpoint read it inside the image. Source
checkouts without it report `0.0.0-dev.<commit_sha>` (or `0.0.0-dev.unknown`).
The desktop and mobile builds stamp the version they are given while building;
nothing is written back to the repository.

## Rolling back

Every release keeps its `X.Y.Z` image tag, and releases are never retagged or
deleted. Pin `TRITON_FINANCE_IMAGE_TAG` (Docker Compose) or `image.tag` (Helm) to
an earlier version; see "Backups, upgrades and rollbacks" in
[the Docker guide](../hosting/docker.md).

## Older versions

The project inherited dated versions (`2026.11.30-alpha`) and `0.7.x` tags from
its upstream. They are not among this repository's tags or images. The release
tag parser (`Calver`, a `Gem::Version` wrapper) reads both forms.
