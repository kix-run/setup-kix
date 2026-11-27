# setup-kix

Installs the [Kix](https://kix.run) CLI in a GitHub Actions (or Forgejo
Actions) job and puts `kix` on `PATH`.

```yaml
- uses: actions/checkout@v4
- uses: kix-run/setup-kix@v1
- run: kix build my-cluster
```

With no inputs it installs the Kix that `kix.toml` names in its `kix`
setting. The [install script](https://kix.run/install) downloads the release
and checks it against the release's signed `SHA256SUMS` before it installs
anything.

## Inputs

| Input      | Default    | Meaning |
| ---------- | ---------- | ------- |
| `version`  | empty      | The Kix to install: an exact version (`0.8.3`, `0.9.0-rc.1`) or a minor (`0.8`) for its newest release. Empty means the `kix` setting in `kix-toml`. |
| `kix-toml` | `kix.toml` | The `kix.toml` to read when `version` is empty. |

A minor never matches a prerelease, as in Kix itself. Name a prerelease in
full.

## Outputs

| Output    | Meaning |
| --------- | ------- |
| `version` | The exact version installed. |

## What it sets

- `kix` on `PATH`, installed under `$RUNNER_TEMP/kix`. Nothing goes in the
  home directory, so it is safe on self-hosted runners that keep their home.
- `KIX_AUTO_INSTALL=0`, so the job runs the Kix it set up and never
  downloads another one halfway through. A step that needs a different Kix
  fails with an error that names it.

Runs on `x86_64-linux`, `aarch64-linux` and `aarch64-darwin`.

## License

Apache License 2.0. See [LICENSE](LICENSE).
