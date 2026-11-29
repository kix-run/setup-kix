# setup-kix

Installs the [Kix](https://kix.run) CLI in a GitHub Actions (or Forgejo
Actions) job and puts `kix` on `PATH`.

```yaml
- uses: actions/checkout@v4
- uses: kix-run/setup-kix@v1
- run: kix build my-cluster
```

With no inputs it installs the version of Kix that the project's
`flake.lock` pins: the release tag of the flake input `kix`, such as
`v0.10.0`. Kix reads the same tag to choose the version it runs. Reading
`flake.lock` needs `jq`, which GitHub's hosted runners include. The
[install script](https://kix.run/install) downloads the release
and checks it against the release's signed `SHA256SUMS` before it installs
anything.

## Inputs

| Input        | Default      | Meaning |
| ------------ | ------------ | ------- |
| `version`    | empty        | The Kix to install: an exact version (`0.8.3`, `0.9.0-rc.1`) or a minor (`0.8`) for its newest release. Empty means the release tag that `flake-lock` pins for the flake input `kix`. |
| `flake-lock` | `flake.lock` | The `flake.lock` to read when `version` is empty. |

A minor never matches a prerelease, as in Kix itself. Name a prerelease in
full. A project whose `kix` input points at a branch or a folder pins no
release, so pass `version` for it.

## Outputs

| Output    | Meaning |
| --------- | ------- |
| `version` | The exact version installed. |

## What it sets

- `kix` on `PATH`, installed under `$RUNNER_TEMP/kix`. Nothing goes in the
  home directory, so it is safe on self-hosted runners that keep their home.
- `XDG_DATA_HOME=$RUNNER_TEMP/kix/share`, so Kix finds the version installed
  there. Other tools in the job that follow the XDG directories also write
  their data there.
- `KIX_AUTO_INSTALL=0`, so the job runs the Kix it set up and never
  downloads another one halfway through. A step that needs a different Kix
  fails with an error that names it. In a project with a `[versions]` table
  in `kix.toml`, setup-kix installs only the version of the input `kix`. Add
  a step that runs `kix self install <version>` for each other input that a
  cluster in the job uses.

Runs on `x86_64-linux`, `aarch64-linux` and `aarch64-darwin`.

## License

Apache License 2.0. See [LICENSE](LICENSE).
