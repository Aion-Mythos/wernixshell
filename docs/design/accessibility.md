# Accessibility

Every palette is checked against WCAG 2.1 AA in both modes: text 4.5:1, UI parts (control borders, focus rings, icons, buttons against the page) 3:1.

## Contrast

| Palette | Pairs checked | Failing | Tightest pair |
|---|---|---|---|
| Wernix | 33 | 0 | accent-ui a500/n950 → 3.27:1 |
| Verdigris | 33 | 0 | button n50/a500 → 4.95:1 |
| Multani | 33 | 0 | accent-ui a500/n950 → 3.1:1 |
| Foundry | 33 | 0 | button n50/a500 → 4.96:1 |
| Nightshade | 33 | 0 | accent-ui a500/n950 → 3.17:1 |
| Jamun | 33 | 0 | accent-ui a500/n950 → 3.06:1 |
| Graphite | 33 | 0 | accent-ui a500/n950 → 3.25:1 |

Wernix dark: body text 14.0:1, button text 8.3:1, links 11.2:1.

| Role | Measured | Requirement |
|---|---|---|
| `border-control` on surfaces | 3.2–4.4:1 | 3:1 |
| `accent-indicator` on `surface-selected` | 7.5–8.3:1 dark, 4.2–4.6:1 light | 3:1 |
| `border-default` / `border-subtle` | 1.52–1.67:1 | none: decorative only |
| `surface-selected` vs surface | 1.02–1.22:1 | none: paired with an indicator |

## OKLCH ramp tests

`python3 test_ramps.py wernix-tokens.json` (needs `pip install coloraide`) checks every accent and neutral ramp and exits non-zero on failure, so it can gate CI. Each ramp must:

1. Get darker at every step, from 50 to 900/950.
2. Have no kinks: no step more than 1.6× its larger neighbour, none under 0.02 L. The light end is packed tighter on purpose, like Tailwind and Radix, so equal steps are not required.
3. Hold its hue: drift ≤ 12° where chroma > 0.03.
4. Stay inside the sRGB gamut.

```
wernix     accent  L 0.97->0.23  steps 0.042-0.141  peak C 0.050  PASS
wernix     neutral L 0.98->0.22  steps 0.028-0.130  peak C 0.016  PASS
verdigris  accent  L 0.97->0.23  steps 0.041-0.141  peak C 0.069  PASS
verdigris  neutral L 0.98->0.21  steps 0.026-0.132  peak C 0.027  PASS
multani    accent  L 0.96->0.23  steps 0.040-0.135  peak C 0.199  PASS
multani    neutral L 0.98->0.22  steps 0.025-0.132  peak C 0.027  PASS
foundry    accent  L 0.97->0.23  steps 0.040-0.141  peak C 0.084  PASS
foundry    neutral L 0.98->0.22  steps 0.027-0.132  peak C 0.019  PASS
nightshade accent  L 0.96->0.23  steps 0.043-0.138  peak C 0.200  PASS
nightshade neutral L 0.98->0.18  steps 0.026-0.133  peak C 0.032  PASS
jamun      accent  L 0.97->0.23  steps 0.039-0.141  peak C 0.116  PASS
jamun      neutral L 0.98->0.22  steps 0.026-0.131  peak C 0.028  PASS
graphite   accent  L 0.97->0.23  steps 0.042-0.142  peak C 0.000  PASS
graphite   neutral L 0.98->0.21  steps 0.027-0.133  peak C 0.000  PASS

0 failing ramp(s)
```

Run against a deliberately broken ramp, the test caught all three faults: a lightness reversal, kinks and a 115° hue jump.
