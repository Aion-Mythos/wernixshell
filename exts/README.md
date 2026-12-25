# exts

The extended theme sampler: takes a Material You palette from an image, a video or a hex colour. Wernix Shell uses it for
the Dynamic theme; it also works on its own.

```sh
exts wallpaper.jpg                    # show the palette
exts live.mp4 --json                  # print both modes as JSON
exts live.mp4 -c config.toml          # render templates, then run their hooks
exts '#8caaee' -s vibrant -m light    # start from a colour
```

| Flag | Meaning | Default |
|------|---------|---------|
| `-s`, `--scheme` | `tonal-spot`, `vibrant`, `expressive`, `fidelity`, `content`, `fruit-salad`, `rainbow`, `neutral`, `monochrome` | `tonal-spot` |
| `-m`, `--mode` | `dark` or `light` | `dark` |
| `-c`, `--config` | TOML file listing the templates to render | none |
| `-j`, `--json` | print both modes as JSON | off |
| `--contrast` | from -1 to 1 | `0` |
| `--pick` | which source colour to use, 0 is the best | `0` |
| `--frames` | how many frames to sample from a video | `16` |

Images and videos are read with `ffmpeg` and `ffprobe`, which must be installed.

## Templates

`-c` reads `[templates.<name>]` tables, each with `input_path`, `output_path` and an optional `post_hook` shell command.
Relative paths start from the config file. Every template is rendered before any is written. See [config.toml](config.toml).

Templates use matugen's tags, such as `{{colors.primary.default.hex}}`. The mode is `default`, `dark` or `light`; the format is
`hex`, `hex_stripped`, `rgb`, `rgba`, `red`, `green` or `blue`. `{{image}}` and `{{mode}}` work too.

## Build and test

```sh
cargo build --release --locked
cargo test
```
