# Accessibility

Every palette is checked against WCAG 2.1 AA in light, Deep dark and Tinted dark: text 4.5:1, UI parts (control borders, focus rings, icons, buttons against the page) 3:1. `python3 docs/design/test_colours.py` runs the whole set against `docs/design/wernix-colors.css` and exits non-zero on any failure, so it can gate CI.

## Contrast

38 pairs per palette and mode (text-primary, -secondary and -tertiary on background, surface, raised, overlay and selected; text-on-selected; accent-subtle-foreground; accent-foreground on accent-default; error-solid-foreground on error-solid and on its hover; every status text and strong on both status fills; border-control on background and surface), so 114 per palette over light, Deep and Tinted.

| Palette | Pairs checked | Failing | Tightest pair |
|---|---|---|---|
| Wernix | 114 | 0 | Tinted: text-tertiary on surface-selected → 4.72:1 |
| Verdigris | 114 | 0 | light: error-solid-foreground on error-solid → 4.84:1 |
| Multani | 114 | 0 | light: error-solid-foreground on error-solid → 4.83:1 |
| Foundry | 114 | 0 | light: error-solid-foreground on error-solid → 4.83:1 |
| Nightshade | 114 | 0 | light: error-solid-foreground on error-solid → 4.83:1 |
| Jamun | 114 | 0 | light: error-solid-foreground on error-solid → 4.81:1 |
| Graphite | 114 | 0 | light: error-solid-foreground on error-solid → 4.84:1 |

(The tightest pair is the one closest to its own limit, 4.5 or 3.) Worst text pair in each state: light 5.13:1, Deep 5.07:1 (Wernix, text-tertiary on the selected row), Tinted 4.72:1. Danger hover: white text is 6.6–6.7:1 on `error-600` in both modes. Wernix Deep: body text 15.9:1, button text 9.4:1, links 12.6:1; Wernix Tinted: 14.0:1, 8.3:1 and 11.1:1.

| Role | Measured | Requirement |
|---|---|---|
| `border-control` on background and surface | 3.28–4.59:1 in Deep, 3.83–4.47:1 in Tinted, 3.67–3.97:1 in light | 3:1 |
| `border-control` on raised and overlay | 3.0–3.8:1 Deep, 3.2–3.5:1 Tinted, 4.0:1 light; one exception: Wernix Deep on overlay is 2.85:1 (`--night-border-strong` is Wernix's own value and was left as it is; not part of the required set) | 3:1 where a control sits there |
| `accent-indicator` on `surface-selected` | 6.0–6.5:1 dark (Deep and Tinted), 4.2–4.6:1 light | 3:1 |
| `border-default` / `border-subtle` | decorative only | none |
| `surface-selected` vs surface | 1.29–1.36:1 Deep, 1.20–1.25:1 Tinted, 1.17–1.22:1 light | none: faint on purpose, paired with an indicator |
| `surface-hover` vs raised | 1.13–1.18:1 (dark) | none: visible but quiet |

## OKLCH ramp tests

The ramp part of `test_colours.py` (adapted from `test_ramps.py` of Colour System 6; needs `pip install coloraide`) checks every accent ramp, every Deep neutral ramp and every Tinted neutral ramp (Wernix has none: it reads `--night-*`). The derived 750 and 775 steps are not ramp steps; the test checks that they sit strictly between 800 and 700 and match `derive_steps.py`. Each ramp must:

1. Get darker at every step, from 50 to 900/950.
2. Have no kinks: no step more than 1.6× its larger neighbour, none under 0.02 L. The light end is packed tighter on purpose, like Tailwind and Radix, so equal steps are not required.
3. Hold its hue: drift ≤ 12° where chroma > 0.03.
4. Stay inside the sRGB gamut.

```
wernix     accent          L 0.97->0.23  steps 0.042-0.141  peak C 0.050  PASS
wernix     neutral deep    L 0.98->0.18  steps 0.028-0.130  peak C 0.018  PASS
verdigris  accent          L 0.97->0.23  steps 0.041-0.141  peak C 0.069  PASS
verdigris  neutral deep    L 0.98->0.17  steps 0.026-0.132  peak C 0.030  PASS
verdigris  neutral tinted  L 0.98->0.23  steps 0.026-0.132  peak C 0.045  PASS
multani    accent          L 0.96->0.23  steps 0.040-0.135  peak C 0.199  PASS
multani    neutral deep    L 0.98->0.17  steps 0.025-0.132  peak C 0.030  PASS
multani    neutral tinted  L 0.98->0.23  steps 0.025-0.132  peak C 0.047  PASS
foundry    accent          L 0.97->0.23  steps 0.040-0.141  peak C 0.084  PASS
foundry    neutral deep    L 0.98->0.18  steps 0.027-0.132  peak C 0.022  PASS
foundry    neutral tinted  L 0.98->0.23  steps 0.027-0.132  peak C 0.032  PASS
nightshade accent          L 0.96->0.23  steps 0.043-0.138  peak C 0.200  PASS
nightshade neutral deep    L 0.98->0.16  steps 0.026-0.135  peak C 0.034  PASS
nightshade neutral tinted  L 0.98->0.21  steps 0.026-0.133  peak C 0.052  PASS
jamun      accent          L 0.97->0.23  steps 0.039-0.141  peak C 0.116  PASS
jamun      neutral deep    L 0.98->0.17  steps 0.026-0.131  peak C 0.028  PASS
jamun      neutral tinted  L 0.98->0.22  steps 0.026-0.131  peak C 0.046  PASS
graphite   accent          L 0.97->0.23  steps 0.042-0.142  peak C 0.000  PASS
graphite   neutral deep    L 0.98->0.17  steps 0.027-0.133  peak C 0.000  PASS
graphite   neutral tinted  L 0.98->0.23  steps 0.027-0.133  peak C 0.000  PASS
```

Run against a deliberately broken ramp, the test caught all three faults: a lightness reversal, kinks and a 115° hue jump.
