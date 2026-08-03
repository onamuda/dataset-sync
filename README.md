# dataset-sync

A small bash tool that copies a dataset directory to a remote location with rsync and then writes a sha256 manifest, so you can tell later whether the copy is really identical. Every file is short and commented, which makes it a reasonable first read if you are learning shell.

## Quick start

```sh
git clone https://github.com/onamuda/dataset-sync.git
cd dataset-sync
bin/data-sync --dry-run
```

The dry run prints the transfers rsync would make and writes nothing:

```
syncing data/raw -> /srv/datasets
<f.st...... 4.21M data/raw/shard-0001.jsonl
<f.st...... 4.19M data/raw/shard-0002.jsonl
sources synced: 1
dry run: manifest skipped
```

Drop `--dry-run` to move the files and record the manifest, then check it later:

```sh
bin/data-sync
bin/data-sync --verify-only
```

```
manifest written: /repo/.sync-manifest.sha256 (2 entries)
manifest ok: /repo/.sync-manifest.sha256
```

## How it works

1. `lib/config.sh` reads the flat YAML in `config/sync.yml`.
2. `bin/data-sync` loops over `sources` and runs `rsync --checksum` for each one.
3. `lib/checksums.sh` writes `sha256sum` output for the tree into the manifest file.
4. `--verify-only` re-runs `sha256sum --check` against that manifest and exits non-zero on any drift.

## Configuration

`config/sync.yml` is deliberately flat; only `key: value` lines and `- item` lists are understood.

| Key | Default | Meaning |
| --- | --- | --- |
| `remote` | none | destination directory or `host:/path` |
| `algorithm` | `sha256` | checksum tool prefix, so `sha512` also works |
| `manifest` | `.sync-manifest.sha256` | manifest path, relative to the repo root |
| `sources` | none | list of directories to sync |
| `exclude` | none | rsync-style patterns, kept for reference |

## Exit codes

`0` success, `1` checksum mismatch, `2` usage or config error, `3` rsync is not installed.

## Project layout

```
bin/data-sync        entry point
lib/config.sh        YAML reader
lib/checksums.sh     manifest write and verify
config/sync.yml      sources and remote
tests/run-tests.sh   bash test runner
```

## Development and tests

```sh
bash -n bin/data-sync lib/*.sh tests/run-tests.sh
shellcheck -S error bin/data-sync lib/*.sh tests/run-tests.sh
tests/run-tests.sh
```

## Limitations

Needs rsync and GNU coreutils (`sort -z`, `xargs -r`), so it targets Linux. The YAML reader is not a full parser: no nesting, no anchors, no multi-line values. `exclude` is documentation only for now; add `--exclude` flags in `bin/data-sync` if you need them.

Licensed under MIT, see `LICENSE`.
