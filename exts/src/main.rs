use std::{
    collections::HashSet,
    env,
    ffi::{OsStr, OsString},
    fmt::Write as _,
    fs,
    io::{self, ErrorKind, Write as _},
    path::{Path, PathBuf},
    process::{Command, ExitCode},
    thread,
};

use anyhow::{Context, Result, bail, ensure};
use clap::{Parser, ValueEnum};
use material_colors::{
    color::Rgb,
    dynamic_color::{DynamicScheme, MaterialDynamicColors, Platform, SpecVersion, Variant},
    quantize::{Quantizer, QuantizerCelebi},
    score::Score,
};
use serde_json::{Map, Value, json};

const SIZE: usize = 128;
const WORKERS: usize = 4;

/// exts, the extended theme sampler: extract a Material You palette from an image, a video or a hex color.
#[derive(Parser)]
#[command(
    version,
    after_help = "\
Examples:
  exts wallpaper.jpg                      show the palette
  exts live.mp4 --json                    print it as JSON
  exts live.mp4 -c config.toml            render templates, then run their hooks
  exts '#8caaee' -s vibrant -m light      start from a color

Templates use matugen's tags: {{colors.primary.default.hex}}
  mode:   default | dark | light
  format: hex | hex_stripped | rgb | rgba | red | green | blue
  also:   {{image}} {{mode}}"
)]
struct Args {
    /// Image, video or hex color
    source: PathBuf,
    #[arg(short, long, value_enum, default_value = "tonal-spot")]
    scheme: Scheme,
    #[arg(short, long, value_enum, default_value = "dark")]
    mode: Mode,
    /// TOML file listing the templates to render
    #[arg(short, long)]
    config: Option<PathBuf>,
    /// Print both modes as JSON
    #[arg(short, long)]
    json: bool,
    /// -1 to 1
    #[arg(long, default_value_t = 0.0, allow_negative_numbers = true)]
    contrast: f64,
    /// Which source color to use, 0 is the best
    #[arg(long, default_value_t = 0)]
    pick: usize,
    /// Frames to sample from a video
    #[arg(long, default_value_t = 16)]
    frames: usize,
}

#[derive(Clone, Copy, Debug, ValueEnum)]
enum Scheme {
    TonalSpot,
    Vibrant,
    Expressive,
    Fidelity,
    Content,
    FruitSalad,
    Rainbow,
    Neutral,
    Monochrome,
}

impl From<Scheme> for Variant {
    fn from(scheme: Scheme) -> Self {
        match scheme {
            Scheme::TonalSpot => Self::TonalSpot,
            Scheme::Vibrant => Self::Vibrant,
            Scheme::Expressive => Self::Expressive,
            Scheme::Fidelity => Self::Fidelity,
            Scheme::Content => Self::Content,
            Scheme::FruitSalad => Self::FruitSalad,
            Scheme::Rainbow => Self::Rainbow,
            Scheme::Neutral => Self::Neutral,
            Scheme::Monochrome => Self::Monochrome,
        }
    }
}

#[derive(Clone, Copy, ValueEnum)]
enum Mode {
    Dark,
    Light,
}

impl Mode {
    fn name(self) -> &'static str {
        match self {
            Self::Dark => "dark",
            Self::Light => "light",
        }
    }
}

type Colors = Vec<(&'static str, Rgb)>;

struct Palette {
    dark: Colors,
    light: Colors,
}

impl Palette {
    fn new(source: Rgb, scheme: Scheme, contrast: f64) -> Self {
        let colors = |is_dark| {
            // matugen uses the 2021 spec, newer ones give different colors.
            let scheme = DynamicScheme::from_spec(
                source.into(),
                scheme.into(),
                is_dark,
                Some(contrast),
                Platform::Phone,
                SpecVersion::Spec2021,
            );
            MaterialDynamicColors::ALL
                .iter()
                .map(|role| (role.name(), scheme.get_rgb(role.color())))
                // Only newer specs define these.
                .filter(|(name, _)| {
                    !matches!(
                        *name,
                        "primary_dim" | "secondary_dim" | "tertiary_dim" | "error_dim"
                    )
                })
                .chain([("source_color", source)])
                .collect()
        };
        Self {
            dark: colors(true),
            light: colors(false),
        }
    }

    fn get(&self, mode: Mode) -> &Colors {
        match mode {
            Mode::Dark => &self.dark,
            Mode::Light => &self.light,
        }
    }
}

fn hex(c: Rgb) -> String {
    format!("#{:02x}{:02x}{:02x}", c.red, c.green, c.blue)
}

/// Runs a command and returns its stdout and stderr.
fn run(cmd: &str, args: &[&OsStr]) -> Result<(Vec<u8>, String)> {
    let out = match Command::new(cmd).args(args).output() {
        Err(e) if e.kind() == ErrorKind::NotFound => bail!("{cmd} not found; install ffmpeg"),
        out => out.with_context(|| format!("cannot run {cmd}"))?,
    };
    let stderr = String::from_utf8_lossy(&out.stderr).trim().to_owned();
    Ok((out.stdout, stderr))
}

/// Decodes up to `count` frames as SIZE x SIZE RGBA.
fn grab(url: &OsStr, before: &[&str], select: &str, count: usize) -> Result<(Vec<u8>, String)> {
    let filter = format!("{select}scale={SIZE}:{SIZE}:flags=area,format=rgba");
    let count = count.to_string();
    let mut args: Vec<&OsStr> = ["-v", "error"].map(OsStr::new).to_vec();
    args.extend(before.iter().map(OsStr::new));
    args.extend([OsStr::new("-i"), url]);
    args.extend(["-map", "0:v:0", "-vf", &filter].map(OsStr::new));
    args.extend(["-fps_mode", "passthrough", "-frames:v", &count].map(OsStr::new));
    args.extend(["-f", "rawvideo", "-"].map(OsStr::new));
    run("ffmpeg", &args)
}

/// Grabs one frame at each time, a few at once.
fn grab_at(url: &OsStr, times: &[f64], before: &[&str]) -> Result<Vec<(Vec<u8>, String)>> {
    let mut shots = thread::scope(|s| {
        let workers: Vec<_> = (0..WORKERS)
            .map(|w| {
                s.spawn(move || {
                    let mine = times.iter().enumerate().skip(w).step_by(WORKERS);
                    mine.map(|(i, t)| {
                        let t = format!("{t:.3}");
                        let before = [before, &["-ss", &t]].concat();
                        Ok((i, grab(url, &before, "", 1)?))
                    })
                    .collect::<Result<Vec<_>>>()
                })
            })
            .collect();
        workers
            .into_iter()
            .map(|w| w.join().expect("frame worker panicked"))
            .collect::<Result<Vec<_>>>()
    })?
    .concat();
    shots.sort_by_key(|(i, _)| *i);
    Ok(shots.into_iter().map(|(_, shot)| shot).collect())
}

/// Returns the opaque pixels of an image, or of frames spread over a video.
// shortcut: HDR video is not tone-mapped, add zscale/tonemap if its colors look washed out
fn pixels(path: &Path, frames: usize) -> Result<Vec<Rgb>> {
    let mut url = OsString::from("file:");
    url.push(path);
    let mut probe = ["-v", "error", "-show_entries", "format=duration"]
        .map(OsStr::new)
        .to_vec();
    probe.extend([OsStr::new("-of"), OsStr::new("csv=p=0"), &url]);
    let (duration, _) = run("ffprobe", &probe)?;
    let duration: f64 = String::from_utf8_lossy(&duration)
        .trim()
        .parse()
        .unwrap_or(0.0);

    let shots = if duration > 0.1 {
        let times: Vec<f64> = (0..frames)
            .map(|i| duration * (i as f64 + 0.5) / frames as f64)
            .collect();
        // The keyframe before each time is far cheaper than the exact frame, but a short
        // clip may only have one or two, which would hide the rest of it.
        let keyframes = "-threads 1 -skip_frame nokey -noaccurate_seek";
        let before: Vec<&str> = keyframes.split(' ').collect();
        let shots = grab_at(&url, &times, &before)?;
        let distinct: HashSet<&[u8]> = shots
            .iter()
            .map(|(data, _)| data.as_slice())
            .filter(|data| !data.is_empty())
            .collect();
        if distinct.len() < frames.min(8) {
            grab_at(&url, &times, &[])?
        } else {
            shots
        }
    } else {
        // An image, or a video that does not state its length: take a frame each second.
        let select = r"select=isnan(prev_selected_t)+gte(t-prev_selected_t\,1),";
        vec![grab(&url, &[], select, frames)?]
    };

    if shots.iter().all(|(data, _)| data.is_empty()) {
        let error = shots.first().map_or("", |(_, e)| e.as_str());
        let error = if error.is_empty() {
            "no frames decoded"
        } else {
            error
        };
        bail!("cannot read {}: {error}", path.display());
    }
    Ok(shots
        .iter()
        .flat_map(|(data, _)| data.as_chunks::<4>().0)
        .filter(|px| px[3] == 255)
        .map(|px| Rgb::new(px[0], px[1], px[2]))
        .collect())
}

fn parse_hex(text: &str) -> Option<Rgb> {
    let digits = text.strip_prefix('#').unwrap_or(text);
    if digits.len() != 6 || !digits.bytes().all(|b| b.is_ascii_hexdigit()) {
        return None;
    }
    u32::from_str_radix(digits, 16).ok().map(Rgb::from_u32)
}

fn expand(path: &Path) -> PathBuf {
    match (path.strip_prefix("~"), env::home_dir()) {
        (Ok(rest), Some(home)) => home.join(rest),
        _ => path.to_owned(),
    }
}

/// Returns the possible source colors, best first, and the path of the file they came from.
fn candidates(source: &Path, frames: usize) -> Result<(Vec<Rgb>, Option<PathBuf>)> {
    if !source.exists()
        && let Some(color) = source.to_str().and_then(parse_hex)
    {
        return Ok((vec![color], None));
    }
    let path = expand(source);
    ensure!(path.is_file(), "no such file: {}", source.display());
    let path = path
        .canonicalize()
        .with_context(|| format!("cannot open {}", source.display()))?;
    let px = pixels(&path, frames)?;
    ensure!(!px.is_empty(), "{} has no opaque pixels", source.display());
    let counts = QuantizerCelebi::quantize(&px, 128).color_to_count;
    Ok((Score::score(&counts, None, None, None), Some(path)))
}

fn tag(name: &str, palette: &Palette, mode: Mode, image: &str) -> Option<String> {
    match name {
        "image" => return Some(image.to_owned()),
        "mode" => return Some(mode.name().to_owned()),
        _ => {}
    }
    let parts: Vec<&str> = name.split('.').collect();
    let &["colors", color, mode_name, format] = parts.as_slice() else {
        return None;
    };
    let mode = match mode_name {
        "default" => mode,
        "dark" => Mode::Dark,
        "light" => Mode::Light,
        _ => return None,
    };
    let (_, c) = *palette.get(mode).iter().find(|(name, _)| *name == color)?;
    let Rgb { red, green, blue } = c;
    Some(match format {
        "hex" => hex(c),
        "hex_stripped" => hex(c)[1..].to_owned(),
        "rgb" => format!("rgb({red}, {green}, {blue})"),
        "rgba" => format!("rgba({red}, {green}, {blue}, 1.0)"),
        "red" => red.to_string(),
        "green" => green.to_string(),
        "blue" => blue.to_string(),
        _ => return None,
    })
}

fn render(text: &str, palette: &Palette, mode: Mode, image: &str) -> Result<String> {
    let mut out = String::with_capacity(text.len());
    let mut rest = text;
    while let Some(start) = rest.find("{{") {
        let Some(len) = rest[start + 2..].find("}}") else {
            break;
        };
        let name = rest[start + 2..start + 2 + len].trim();
        if name.contains('\n') {
            // Nested braces of the config itself, not a tag.
            out.push_str(&rest[..=start]);
            rest = &rest[start + 1..];
            continue;
        }
        let value = tag(name, palette, mode, image)
            .with_context(|| format!("unknown tag {{{{{name}}}}}"))?;
        out.push_str(&rest[..start]);
        out.push_str(&value);
        rest = &rest[start + len + 4..];
    }
    out.push_str(rest);
    Ok(out)
}

/// Renders every template before writing any, so a bad one leaves all configs untouched.
fn apply(config: &Path, palette: &Palette, mode: Mode, image: &str) -> Result<()> {
    let config = config.canonicalize()?;
    let base = config.parent().unwrap_or(Path::new("/"));
    let table: toml::Table = fs::read_to_string(&config)?.parse()?;
    let templates = table
        .get("templates")
        .and_then(toml::Value::as_table)
        .filter(|t| !t.is_empty())
        .context("no [templates.*] found")?;

    let mut outputs = Vec::with_capacity(templates.len());
    let mut hooks = Vec::new();
    for (name, template) in templates {
        let path = |key: &str| {
            template
                .get(key)
                .and_then(toml::Value::as_str)
                .map(|p| base.join(expand(Path::new(p))))
                .with_context(|| format!("template '{name}' needs '{key}'"))
        };
        let (input, output) = (path("input_path")?, path("output_path")?);
        let in_template = || format!("template '{name}': {}", input.display());
        let text = fs::read_to_string(&input).with_context(in_template)?;
        ensure!(
            input.canonicalize().ok() != output.canonicalize().ok(),
            "template '{name}': output_path would overwrite the template"
        );
        let text = render(&text, palette, mode, image).with_context(in_template)?;
        outputs.push((output, text));
        if let Some(hook) = template.get("post_hook") {
            let hook = hook
                .as_str()
                .with_context(|| format!("template '{name}': post_hook must be a string"))?;
            hooks.push((name, hook));
        }
    }

    for (path, text) in outputs {
        if let Some(dir) = path.parent() {
            fs::create_dir_all(dir).with_context(|| dir.display().to_string())?;
        }
        fs::write(&path, text).with_context(|| path.display().to_string())?;
        eprintln!("wrote {}", path.display());
    }

    let mut failed = Vec::new();
    for (name, hook) in hooks {
        if !Command::new("sh").args(["-c", hook]).status()?.success() {
            failed.push(name.as_str());
        }
    }
    ensure!(failed.is_empty(), "post_hook failed: {}", failed.join(", "));
    Ok(())
}

fn to_json(sources: &[Rgb], palette: &Palette, mode: Mode) -> Value {
    let colors = |colors: &Colors| -> Map<String, Value> {
        colors
            .iter()
            .map(|&(name, c)| (name.to_owned(), hex(c).into()))
            .collect()
    };
    json!({
        "source_colors": sources.iter().copied().map(hex).collect::<Vec<_>>(),
        "mode": mode.name(),
        "colors": { "dark": colors(&palette.dark), "light": colors(&palette.light) },
    })
}

fn show(sources: &[Rgb], pick: usize, palette: &Palette, mode: Mode) -> Result<String> {
    let block = |c: Rgb| format!("\x1b[48;2;{};{};{}m      \x1b[0m", c.red, c.green, c.blue);
    let mut out = String::from("source colors (--pick):\n");
    for (i, &c) in sources.iter().enumerate() {
        let mark = if i == pick { "  <" } else { "" };
        writeln!(out, "  {i} {} {}{mark}", block(c), hex(c))?;
    }
    writeln!(out, "\n{}:", mode.name())?;
    for &(name, c) in palette.get(mode) {
        writeln!(out, "  {} {} {name}", block(c), hex(c))?;
    }
    Ok(out)
}

fn exts(args: &Args) -> Result<()> {
    ensure!(
        (-1.0..=1.0).contains(&args.contrast),
        "--contrast must be between -1 and 1"
    );
    ensure!(args.frames >= 1, "--frames must be at least 1");

    let (sources, path) = candidates(&args.source, args.frames)?;
    let source = *sources.get(args.pick).with_context(|| {
        let last = sources.len().saturating_sub(1);
        format!("--pick must be between 0 and {last} for this source")
    })?;
    let palette = Palette::new(source, args.scheme, args.contrast);

    if let Some(config) = &args.config {
        let image = path.unwrap_or_default();
        apply(config, &palette, args.mode, &image.to_string_lossy())
            .with_context(|| config.display().to_string())?;
    }
    let out = if args.json {
        format!("{:#}\n", to_json(&sources, &palette, args.mode))
    } else if args.config.is_none() {
        show(&sources, args.pick, &palette, args.mode)?
    } else {
        return Ok(());
    };
    match io::stdout().write_all(out.as_bytes()) {
        // The reader (head, less) had enough.
        Err(e) if e.kind() == ErrorKind::BrokenPipe => Ok(()),
        written => written.context("cannot write the palette"),
    }
}

fn main() -> ExitCode {
    match exts(&Args::parse()) {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("exts: {e:#}");
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests;
