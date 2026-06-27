# model-link

Points one stable cache path at whichever model directory you are using right
now. The link is checked before it is swapped, so a half-downloaded folder
never becomes `current`.

## Quick start

```sh
git clone https://github.com/wwnastkawww/model-link
cd model-link
bin/model-link link ~/models/llama-7b
bin/model-link check ~/models/llama-7b
```

`link` prints the cache path it wrote; `check` exits non-zero when the link or
the marker file is off.

## Commands and flags

| Flag | Argument | Default | Meaning |
| --- | --- | --- | --- |
| `-c`, `--config` | file | `config/model-link.toml` | settings file to read |
| `-n`, `--dry-run` | - | off | print the plan, touch nothing |
| `-v`, `--verbose` | - | off | log each step to stderr |
| `-h`, `--help` | - | - | usage text |

Commands:

- `link <dir>` - create or refresh the symlink at `cache_root/link_name`
- `check <dir>` - verify the symlink, the marker file, and the target type
- `show` - print the resolved config and the final target path

Exit codes: `0` success, `1` failed check, `2` bad usage or bad config.

## Config file

```toml
cache_root = "~/.cache/model-link"
link_name = "current"
require_marker = ".complete"
ignore = [".tmp", ".partial"]
checksum_file = "SHA256SUMS"
```

Values are read as `key = value` lines. Quotes are stripped, `~/` expands to
`$HOME`, and arrays are comma separated.

## Sample session

```console
$ bin/model-link link ~/models/mistral-7b
/home/you/.cache/model-link/current
$ bin/model-link check ~/models/mistral-7b
check: /home/you/.cache/model-link/current -> /home/you/models/mistral-7b
$ bin/model-link -n link ~/models/broken
model-link: missing marker .complete under /home/you/models/broken
```

## Tests

```sh
bash tests/test_model_link.sh
```

The suite builds throwaway model dirs under a temp path, so nothing outside
`$TMPDIR` is touched.
