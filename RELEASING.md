# Releasing

Each crate has its own version, and a release contains only the crates whose version changed. Releases are performed from CI: the [Publish to crates.io workflow](.github/workflows/publish-crate.yml) is started by hand on `main` and publishes every crate whose version is not on crates.io yet, via crates.io Trusted Publishing. `cargo` resolves the publish order itself. Do not run `cargo publish` locally, except with `--dry-run`.

## Preconditions

- [ ] Choose a version for each changed crate, following the [stability policy](STABILITY.md). `release-plz update` proposes versions and updates the requirements between the crates; review them, because it does not raise a crate for a breaking change in a dependency whose types the crate exposes. `rd-ast` (feature `rds`) and `rd-helpdb` expose `rd-rds` types; `rd-source` and `rd-writer` expose `rd-ast` types. `rd-writer` also uses `rd-source`, but does not expose its types.
- [ ] If `rd_source::unstable_rlike` changed incompatibly, give `rd-source` a breaking version bump. Published `rd-writer` versions use it and accept any compatible `rd-source`.
- [ ] Update `CHANGELOG.md`: date the release entry and leave `Unreleased` empty. Use one entry per release and list only the crates with a new version in its heading, e.g. `## [rd-rds 0.6.0, rd-ast 0.6.0, rd-writer 0.5.1] - 2027-01-15`.
- [ ] When changing the release series of a crate, grep tracked Markdown for its previous series string and update every remaining prose reference.
- [ ] Confirm the Check workflow is green on the release commit.
- [ ] Confirm the most recent R Corpus run succeeded; that workflow is weekly/manual and is not a PR gate.

## Pre-publish verification

- [ ] Run `cargo deny check` and the repo-wide fixture scan (`.github/scripts/scan_fixture_text.sh`).
- [ ] Run `.github/scripts/unpublished_crates.sh` and confirm that it lists exactly the crates to release.
- [ ] Run `release-plz update` again on the release commit, with `changelog_update = false` in its configuration so that it leaves `CHANGELOG.md` alone, and discard its edits afterwards. A crate whose version it still edits has changes but no new version, and publishing skips it silently; confirm that each one was left out on purpose, e.g. because only its tests changed.
- [ ] Run `cargo publish --dry-run --locked -p <crate>...` on the clean release commit, with every crate to release in one command. It verifies them against the published versions of the other crates, which `cargo package --workspace` does not.
- [ ] Review `cargo package --list -p <crate>` for each crate to release: `LICENSE`, `README.md`, and every fixture its tests need are present, with no unexpected files; explain any file over 100 KiB. Published versions cannot be deleted.
- [ ] Record the compressed and unpacked sizes of each `.crate`.
- [ ] Never use `--allow-dirty` or `--no-verify`.

## Publish

- [ ] Merge the release commit, then run the publish workflow on `main` before merging anything else: `gh workflow run publish-crate.yml --ref main`.
- [ ] If it fails partway, rerun the same run with `gh run rerun <run-id>` (possible for 30 days) instead of starting a new one, so that the remaining crates are published from the same commit. Crates that are already published are skipped. Start a new run only when the code needs a fix, after merging it.
- [ ] After it succeeds, tag the commit it published once per released crate, as `<crate>-v<version>` (e.g. `rd-ast-v0.6.0`), and push the tags. Releases up to 0.5.0 used one `v<version>` tag for all crates.
- [ ] Verify the docs.rs builds and the crates.io README rendering afterwards; crate READMEs link the stability policy by absolute URL for this reason.
