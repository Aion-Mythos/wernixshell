use super::*;

/// A folder that is removed when the test ends.
struct Dir(PathBuf);

impl Dir {
    fn new(name: &str) -> Self {
        let dir = env::temp_dir().join(format!("exts-{}-{name}", std::process::id()));
        fs::create_dir_all(&dir).unwrap();
        Self(dir)
    }

    fn ffmpeg(&self, args: &str, out: &str) -> PathBuf {
        let out = self.0.join(out);
        let status = Command::new("ffmpeg")
            .args(["-v", "error"])
            .args(args.split_whitespace())
            .arg(&out)
            .status();
        assert!(status.unwrap().success());
        out
    }
}

impl Drop for Dir {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.0);
    }
}

/// The video is 2s of red, then 6s of blue: three quarters of the pixels must be blue.
fn assert_covers_whole_video(name: &str, file: &str, args: &str) {
    let dir = Dir::new(name);
    let red_then_blue = "-f lavfi -i color=red:s=320x180:d=2 \
        -f lavfi -i color=blue:s=320x180:d=6 -filter_complex concat=n=2";
    let px = pixels(&dir.ffmpeg(&format!("{red_then_blue} {args}"), file), 16).unwrap();
    let blue = px.iter().filter(|c| c.blue > 200).count() as f64 / px.len() as f64;
    assert!((blue - 0.75).abs() < 0.1, "blue share is {blue}");
}

#[test]
fn video_with_many_keyframes() {
    assert_covers_whole_video("many", "a.mp4", "-g 5");
}

#[test]
fn video_with_one_keyframe() {
    assert_covers_whole_video("one", "a.mp4", "-g 9999 -sc_threshold 0");
}

#[test]
fn video_without_duration() {
    assert_covers_whole_video("raw", "a.h264", "-g 50");
}

#[test]
fn animated_gif() {
    assert_covers_whole_video("gif", "a.gif", "");
}

#[test]
fn images() {
    let dir = Dir::new("images");
    for file in ["a.png", "a.jpg", "a.webp"] {
        let path = dir.ffmpeg("-f lavfi -i color=0x2060c0:s=64x64 -frames:v 1", file);
        assert_eq!(pixels(&path, 16).unwrap().len(), SIZE * SIZE, "{file}");
    }
}

#[test]
fn transparent_pixels_are_ignored() {
    let dir = Dir::new("alpha");
    let args = "-f lavfi -i color=red@0:s=64x64,format=rgba -frames:v 1";
    let path = dir.ffmpeg(args, "a.png");
    assert!(pixels(&path, 16).unwrap().is_empty());
}

#[test]
fn unreadable_file_is_an_error() {
    let dir = Dir::new("bad");
    let path = dir.0.join("a.mp4");
    fs::write(&path, "nope").unwrap();
    let error = pixels(&path, 16).unwrap_err().to_string();
    assert!(error.starts_with("cannot read"), "{error}");
}

fn color(palette: &Palette, mode: Mode, name: &str) -> String {
    tag(&format!("colors.{name}.default.hex"), palette, mode, "").unwrap()
}

#[test]
fn matches_matugen() {
    let source = parse_hex("#0286bb").unwrap();
    let palette = Palette::new(source, Scheme::TonalSpot, 0.0);
    assert_eq!(color(&palette, Mode::Dark, "primary"), "#92cdf6");
    assert_eq!(color(&palette, Mode::Light, "primary"), "#226488");
    let surface = color(&palette, Mode::Dark, "surface_container_high");
    assert_eq!(surface, "#262a2e");
}

#[test]
fn every_scheme_resolves_every_color() {
    for &scheme in Scheme::value_variants() {
        let palette = Palette::new(Rgb::new(2, 134, 187), scheme, 0.0);
        assert_eq!(palette.dark.len(), palette.light.len());
        let dark = color(&palette, Mode::Dark, "primary");
        assert_ne!(dark, color(&palette, Mode::Light, "primary"), "{scheme:?}");
    }
}

fn small_palette() -> Palette {
    Palette {
        dark: vec![("primary", Rgb::new(10, 11, 12))],
        light: vec![("primary", Rgb::new(255, 255, 255))],
    }
}

#[test]
fn render_tags() {
    let text = "a{{ b\nc }} {{colors.primary.default.hex}} \
        {{ colors.primary.light.hex_stripped }} {{colors.primary.dark.rgb}} {{mode}}";
    assert_eq!(
        render(text, &small_palette(), Mode::Dark, "").unwrap(),
        "a{{ b\nc }} #0a0b0c ffffff rgb(10, 11, 12) dark"
    );
    for bad in ["{{nope}}", "{{colors.primary.default.nope}}"] {
        assert!(render(bad, &small_palette(), Mode::Dark, "").is_err());
    }
}

#[test]
fn bad_template_leaves_all_configs_untouched() {
    let dir = Dir::new("config");
    fs::write(dir.0.join("good"), "{{colors.primary.default.hex}}").unwrap();
    fs::write(dir.0.join("bad"), "{{colors.nope.default.hex}}").unwrap();
    let entry = |n: &str| format!("[templates.{n}]\ninput_path = '{n}'\noutput_path = '{n}.out'\n");
    let config = dir.0.join("config.toml");
    let run = || apply(&config, &small_palette(), Mode::Dark, "");

    fs::write(&config, entry("good") + &entry("bad")).unwrap();
    assert!(run().is_err());
    assert!(!dir.0.join("good.out").exists());

    fs::write(&config, entry("good") + "post_hook = 'false'\n").unwrap();
    assert!(run().unwrap_err().to_string().contains("post_hook failed"));
    assert_eq!(
        fs::read_to_string(dir.0.join("good.out")).unwrap(),
        "#0a0b0c"
    );
}
