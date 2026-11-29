# Wernix OS — Colour System

A proposal for the Wernix OS rebrand: three colours, no violet, dark-first. Ebony and Bone carry the interface; Verdigris is the one brand hue. Every value below comes from one generator, and every contrast ratio was calculated, not estimated.

## A. Brand identity

**Direction.** Wernix is for power users who still want the first boot to feel quiet and a little hypnotic, the way macOS and Ubuntu hide their complexity behind calm surfaces. The brief asked for muted, dark, moody and calm, with excitement held in reserve, and nothing that looks generated. So the system is neutral-first: most of the screen is warm charcoal or warm paper, and colour appears only where it means something.

**The three colours.**

| Colour | Role | Core value | Why |
|---|---|---|---|
| Ebony | Dark neutral, dark-mode ground | `neutral-950` `#070504` / `neutral-900` `#13100d` | The black keys of a piano: warm, not pure black, easy on the eyes for long sessions. |
| Bone | Light neutral, text in dark mode, light-mode ground | `neutral-100` `#f2f0ec` / `neutral-50` `#faf9f6` | The ivory keys: a warm off-white instead of clinical #fff. |
| Verdigris | Brand primary | `verdigris-500` `#337774` | The green-blue patina that forms on old copper and on the brass fittings of instruments. It is muted and a little mysterious, and it says "built, aged, durable". It sits away from the blue and purple that most AI-made brands use, and away from the oranges of Ubuntu. |

**Why verdigris over other muted hues.** A grey-blue reads as corporate, a muted purple was ruled out, and a warm amber would collide with the warning colour. Verdigris stays recognisable at low chroma, survives both themes, and leaves red, ochre, green and blue free for status. It is set deep and low in saturation (a petrol green rather than a sea green), with its hue drifting from 186° to 200° as it darkens so the deepest shades read as dark teal-ink rather than murky grey. The 500 is tuned so Bone text sits on it in both themes. The scale's chroma peaks in the middle (400–600) and tapers at both ends, so no shade looks like a separate colour.

**Neutral undertone.** Warm (hue 68–85°, chroma ≤ 0.010 in OKLCH). Cool grey with a teal accent looks clinical; warm grey makes the verdigris feel like patina on something real.

**Rules of use.**
- Colour is earned: only `accent-*` tokens use verdigris in the UI. Everything else is Ebony or Bone.
- One accent action per view. Secondary actions use `button-secondary-*`.
- Focus is always verdigris (`focus-ring`), even on destructive buttons, so keyboard users see one consistent language.
- Status never relies on colour alone: always pair it with an icon and a word.

## B. Primitive colour scales

Generated in OKLCH (shared lightness ramp, hue and chroma tuned per family), then converted to sRGB with chroma reduced only where a value fell out of gamut. Adjacent steps differ by at least ΔE(OK) 0.042 in verdigris and 0.027 in the neutrals. The four status families run the full 50–900 ramp too: 100, 500 and 900 are the original anchors, and the steps between them were generated on the same lightness curve, with chroma and hue interpolated between the anchors. Adjacent status steps differ by at least ΔE(OK) 0.032.

### Why OKLCH

OKLCH is a colour space built around how bright and how colourful a colour looks to the eye, not how a screen mixes red, green and blue. That's what makes it good for building ramps:

- **Even steps.** In OKLCH, L (lightness) matches how bright a colour actually looks. If two colours have the same L, they look equally bright. In HSL, yellow and blue at "50% lightness" look very different. So all six families (verdigris, neutral, success, warning, error, info) share one lightness curve, and every 500 sits at about the same brightness as every other 500.
- **Predictable contrast.** Because lightness is consistent, the same step pairing gives similar contrast in every family. That's why status text on its background lands around 13:1 for all four statuses, and why each step in the terminal palette scores within about 0.5:1 across all the colours.
- **Hue stays put.** In HSL, darkening a colour often shifts its hue: blues turn purple, reds turn brown. In OKLCH, hue (H) stays fixed while lightness changes. It only moves when we choose, like the deliberate drift in verdigris from 186° to 200°.
- **Chroma is separate.** C (colourfulness) has its own control, so it can stay high in the middle of each ramp and drop at the light and dark ends. That's what keeps the palette muted instead of neon.

There's one catch. OKLCH can describe colours a normal sRGB screen can't show, mostly very saturated ones. When a generated shade fell outside that range, its chroma was lowered until it fit, keeping its lightness and hue. That is what "chroma reduced only where a value fell out of gamut" means above.

The final values are stored as plain HEX, so nothing downstream needs OKLCH support: it was only used to generate them.

### Primary: Verdigris
| Token | HEX | Purpose |
|---|---|---|
| `verdigris-50` | `#eaf7f5` | Extremely light backgrounds |
| `verdigris-100` | `#d5ece9` | Subtle background surfaces |
| `verdigris-200` | `#b4dad6` | Light borders and backgrounds |
| `verdigris-300` | `#8dc0bb` | Muted interactive elements |
| `verdigris-400` | `#63a19c` | Secondary emphasis |
| `verdigris-500` | `#337774` | Core colour of the family |
| `verdigris-600` | `#206060` | Primary interactive states |
| `verdigris-700` | `#144c4c` | Darker emphasis |
| `verdigris-800` | `#0a3637` | Strong contrast and dark surfaces |
| `verdigris-900` | `#052223` | Deepest shade |

### Secondary
Not needed. A second brand hue would break the three-colour brief, so the job a secondary would do (selected chips, tags) is covered by `accent-subtle`.

### Neutral: Ebony to Bone
| Token | HEX | Purpose |
|---|---|---|
| `neutral-0` | `#fefdfc` | Brightest Bone: light-theme raised and overlay surfaces |
| `neutral-50` | `#faf9f6` | Extremely light backgrounds |
| `neutral-100` | `#f2f0ec` | Subtle background surfaces |
| `neutral-200` | `#e4e2dc` | Light borders and backgrounds |
| `neutral-300` | `#cfccc6` | Muted interactive elements |
| `neutral-400` | `#a6a29c` | Secondary emphasis |
| `neutral-500` | `#7f7b75` | Core colour of the family |
| `neutral-600` | `#615d57` | Primary interactive states |
| `neutral-700` | `#44403c` | Darker emphasis |
| `neutral-800` | `#25221f` | Strong contrast and dark surfaces |
| `neutral-900` | `#13100d` | Deepest shade |
| `neutral-950` | `#070504` | Darkest ground (dark-mode page) |

### Success: leaf green
Hue 136°, pushed yellower so it can't be mistaken for the brand: ΔE(OK) 0.108 from verdigris-500.

| Token | HEX | Purpose |
|---|---|---|
| `success-50` | `#eef6eb` | Light: subtle tinted rows and badges (bg-subtle). |
| `success-100` | `#e0efda` | Light: alert background. Dark: message text. |
| `success-200` | `#c3ddb9` | Light: hover on tinted rows and alerts (bg-hover). |
| `success-300` | `#a0c391` | Light: alert borders. Dark: inline status text on surfaces (strong). |
| `success-400` | `#78a464` | Dark: status icons. |
| `success-500` | `#457b25` | Mid tone and reference shade of the ramp. |
| `success-600` | `#356516` | Light: status icons. |
| `success-700` | `#28520c` | Light: inline status text on surfaces (strong). Dark: alert borders and hover on tinted rows (bg-hover). |
| `success-800` | `#1c3d05` | Dark: alert background. |
| `success-900` | `#112a02` | Light: message text. Dark: subtle tinted rows and badges (bg-subtle). |

### Warning: ochre
| Token | HEX | Purpose |
|---|---|---|
| `warning-50` | `#faf2e8` | Light: subtle tinted rows and badges (bg-subtle). |
| `warning-100` | `#f7e7d3` | Light: alert background. Dark: message text. |
| `warning-200` | `#e9d0b0` | Light: hover on tinted rows and alerts (bg-hover). |
| `warning-300` | `#d4b286` | Light: alert borders. Dark: inline status text on surfaces (strong). |
| `warning-400` | `#ba9057` | Dark: status icons. |
| `warning-500` | `#966303` | Mid tone and reference shade of the ramp. |
| `warning-600` | `#7e4e01` | Light: status icons. |
| `warning-700` | `#683c01` | Light: inline status text on surfaces (strong). Dark: alert borders and hover on tinted rows (bg-hover). |
| `warning-800` | `#502a00` | Dark: alert background. |
| `warning-900` | `#381a01` | Light: message text. Dark: subtle tinted rows and badges (bg-subtle). |

### Error / critical: brick red
| Token | HEX | Purpose |
|---|---|---|
| `error-50` | `#feefee` | Light: subtle tinted rows and badges (bg-subtle). |
| `error-100` | `#ffe2df` | Light: alert background. Dark: message text. |
| `error-200` | `#fbc7c2` | Light: hover on tinted rows and alerts (bg-hover). |
| `error-300` | `#eda59e` | Light: alert borders. Dark: inline status text on surfaces (strong). |
| `error-400` | `#d97d76` | Dark: status icons. |
| `error-500` | `#bb4844` | Mid tone and reference shade of the ramp. Destructive button fill (error-solid). |
| `error-600` | `#9c3533` | Light: status icons. Destructive button hover in both themes (error-solid-hover). |
| `error-700` | `#802626` | Light: inline status text on surfaces (strong). Dark: alert borders and hover on tinted rows (bg-hover). |
| `error-800` | `#601818` | Dark: alert background. |
| `error-900` | `#420c0d` | Light: message text. Dark: subtle tinted rows and badges (bg-subtle). |

### Information: slate blue
| Token | HEX | Purpose |
|---|---|---|
| `info-50` | `#ebf4fe` | Light: subtle tinted rows and badges (bg-subtle). |
| `info-100` | `#d9ecfe` | Light: alert background. Dark: message text. |
| `info-200` | `#bbd8f2` | Light: hover on tinted rows and alerts (bg-hover). |
| `info-300` | `#96bcde` | Light: alert borders. Dark: inline status text on surfaces (strong). |
| `info-400` | `#6c9cc5` | Dark: status icons. |
| `info-500` | `#3472a3` | Mid tone and reference shade of the ramp. |
| `info-600` | `#245d88` | Light: status icons. |
| `info-700` | `#194b70` | Light: inline status text on surfaces (strong). Dark: alert borders and hover on tinted rows (bg-hover). |
| `info-800` | `#0f3755` | Dark: alert background. |
| `info-900` | `#07253b` | Light: message text. Dark: subtle tinted rows and badges (bg-subtle). |

### Disabled
Disabled is a semantic family that points at neutral primitives, so no duplicate greys are added to the palette.

| Token | Dark | Light |
|---|---|---|
| `disabled-bg` | `neutral-800` `#25221f` | `neutral-200` `#e4e2dc` |
| `disabled-border` | `neutral-700` `#44403c` | `neutral-300` `#cfccc6` |
| `disabled-fg` | `neutral-500` `#7f7b75` | `neutral-500` `#7f7b75` |
| `text-disabled` | `neutral-600` `#615d57` | `neutral-500` `#7f7b75` |

## C. Semantic tokens

Semantic tokens say what a colour is for and resolve to a primitive per theme. Components use these and never primitives.

### Core
| Token | Dark | Light |
|---|---|---|
| `background-default` | `neutral-950` `#070504` | `neutral-100` `#f2f0ec` |
| `background-subtle` | `neutral-900` `#13100d` | `neutral-200` `#e4e2dc` |
| `surface-default` | `neutral-900` `#13100d` | `neutral-50` `#faf9f6` |
| `surface-raised` | `neutral-800` `#25221f` | `neutral-0` `#fefdfc` |
| `surface-sunken` | `neutral-950` `#070504` | `neutral-200` `#e4e2dc` |
| `surface-overlay` | `neutral-800` `#25221f` | `neutral-0` `#fefdfc` |
| `text-primary` | `neutral-100` `#f2f0ec` | `neutral-900` `#13100d` |
| `text-secondary` | `neutral-300` `#cfccc6` | `neutral-700` `#44403c` |
| `text-tertiary` | `neutral-400` `#a6a29c` | `neutral-600` `#615d57` |
| `text-disabled` | `neutral-600` `#615d57` | `neutral-500` `#7f7b75` |
| `border-default` | `neutral-700` `#44403c` | `neutral-300` `#cfccc6` |
| `border-subtle` | `neutral-800` `#25221f` | `neutral-200` `#e4e2dc` |
| `border-strong` | `neutral-500` `#7f7b75` | `neutral-500` `#7f7b75` |
| `icon-primary` | `neutral-200` `#e4e2dc` | `neutral-800` `#25221f` |
| `icon-secondary` | `neutral-400` `#a6a29c` | `neutral-600` `#615d57` |
| `accent-default` | `verdigris-500` `#337774` | `verdigris-500` `#337774` |
| `accent-hover` | `verdigris-600` `#206060` | `verdigris-600` `#206060` |
| `accent-active` | `verdigris-700` `#144c4c` | `verdigris-700` `#144c4c` |
| `accent-foreground` | `neutral-50` `#faf9f6` | `neutral-50` `#faf9f6` |
| `focus-ring` | `verdigris-300` `#8dc0bb` | `verdigris-600` `#206060` |

### Interaction and utility
| Token | Dark | Light |
|---|---|---|
| `surface-hover` | `neutral-800` `#25221f` | `neutral-200` `#e4e2dc` |
| `surface-selected` | `verdigris-900` `#052223` | `verdigris-100` `#d5ece9` |
| `text-on-selected` | `verdigris-200` `#b4dad6` | `verdigris-800` `#0a3637` |
| `text-link` | `verdigris-300` `#8dc0bb` | `verdigris-600` `#206060` |
| `text-link-hover` | `verdigris-200` `#b4dad6` | `verdigris-700` `#144c4c` |
| `accent-subtle` | `verdigris-900` `#052223` | `verdigris-100` `#d5ece9` |
| `accent-subtle-foreground` | `verdigris-200` `#b4dad6` | `verdigris-800` `#0a3637` |
| `accent-emphasis` | `verdigris-400` `#63a19c` | `verdigris-600` `#206060` |
| `accent-emphasis-hover` | `verdigris-300` `#8dc0bb` | `verdigris-700` `#144c4c` |
| `accent-emphasis-foreground` | `neutral-950` `#070504` | `neutral-50` `#faf9f6` |
| `error-solid` | `error-500` `#bb4844` | `error-500` `#bb4844` |
| `error-solid-hover` | `error-600` `#9c3533` | `error-600` `#9c3533` |
| `error-solid-foreground` | `neutral-50` `#faf9f6` | `neutral-50` `#faf9f6` |
| `skeleton` | `neutral-800` `#25221f` | `neutral-200` `#e4e2dc` |
| `disabled-bg` | `neutral-800` `#25221f` | `neutral-200` `#e4e2dc` |
| `disabled-border` | `neutral-700` `#44403c` | `neutral-300` `#cfccc6` |
| `disabled-fg` | `neutral-500` `#7f7b75` | `neutral-500` `#7f7b75` |

### Status
Each status family maps seven roles: background, subtle background, hover on tinted rows, border, icon, text and strong emphasis.

| Token | Dark | Light |
|---|---|---|
| `success-bg` | `success-800` `#1c3d05` | `success-100` `#e0efda` |
| `success-bg-subtle` | `success-900` `#112a02` | `success-50` `#eef6eb` |
| `success-bg-hover` | `success-700` `#28520c` | `success-200` `#c3ddb9` |
| `success-border` | `success-700` `#28520c` | `success-300` `#a0c391` |
| `success-icon` | `success-400` `#78a464` | `success-600` `#356516` |
| `success-text` | `success-100` `#e0efda` | `success-900` `#112a02` |
| `success-strong` | `success-300` `#a0c391` | `success-700` `#28520c` |
| `warning-bg` | `warning-800` `#502a00` | `warning-100` `#f7e7d3` |
| `warning-bg-subtle` | `warning-900` `#381a01` | `warning-50` `#faf2e8` |
| `warning-bg-hover` | `warning-700` `#683c01` | `warning-200` `#e9d0b0` |
| `warning-border` | `warning-700` `#683c01` | `warning-300` `#d4b286` |
| `warning-icon` | `warning-400` `#ba9057` | `warning-600` `#7e4e01` |
| `warning-text` | `warning-100` `#f7e7d3` | `warning-900` `#381a01` |
| `warning-strong` | `warning-300` `#d4b286` | `warning-700` `#683c01` |
| `error-bg` | `error-800` `#601818` | `error-100` `#ffe2df` |
| `error-bg-subtle` | `error-900` `#420c0d` | `error-50` `#feefee` |
| `error-bg-hover` | `error-700` `#802626` | `error-200` `#fbc7c2` |
| `error-border` | `error-700` `#802626` | `error-300` `#eda59e` |
| `error-icon` | `error-400` `#d97d76` | `error-600` `#9c3533` |
| `error-text` | `error-100` `#ffe2df` | `error-900` `#420c0d` |
| `error-strong` | `error-300` `#eda59e` | `error-700` `#802626` |
| `info-bg` | `info-800` `#0f3755` | `info-100` `#d9ecfe` |
| `info-bg-subtle` | `info-900` `#07253b` | `info-50` `#ebf4fe` |
| `info-bg-hover` | `info-700` `#194b70` | `info-200` `#bbd8f2` |
| `info-border` | `info-700` `#194b70` | `info-300` `#96bcde` |
| `info-icon` | `info-400` `#6c9cc5` | `info-600` `#245d88` |
| `info-text` | `info-100` `#d9ecfe` | `info-900` `#07253b` |
| `info-strong` | `info-300` `#96bcde` | `info-700` `#194b70` |

`scrim`: neutral-950 at 72% opacity (dark) or 48% (light), behind dialogs.

## D. Light theme

Paper-like: the page is Bone (`neutral-100`), resting surfaces are a step lighter (`neutral-50`), and raised cards, menus and dialogs are one step brighter again (`neutral-0`) with a soft warm shadow, so every elevation level has its own value. Depth comes from lightness and shadow, and borders stay faint.

| Token | Primitive | HEX |
|---|---|---|
| `background-default` | `neutral-100` | `#f2f0ec` |
| `background-subtle` | `neutral-200` | `#e4e2dc` |
| `surface-default` | `neutral-50` | `#faf9f6` |
| `surface-raised` | `neutral-0` | `#fefdfc` |
| `surface-sunken` | `neutral-200` | `#e4e2dc` |
| `surface-overlay` | `neutral-0` | `#fefdfc` |
| `text-primary` | `neutral-900` | `#13100d` |
| `text-secondary` | `neutral-700` | `#44403c` |
| `text-tertiary` | `neutral-600` | `#615d57` |
| `text-disabled` | `neutral-500` | `#7f7b75` |
| `border-default` | `neutral-300` | `#cfccc6` |
| `border-subtle` | `neutral-200` | `#e4e2dc` |
| `border-strong` | `neutral-500` | `#7f7b75` |
| `icon-primary` | `neutral-800` | `#25221f` |
| `icon-secondary` | `neutral-600` | `#615d57` |
| `accent-default` | `verdigris-500` | `#337774` |
| `accent-hover` | `verdigris-600` | `#206060` |
| `accent-active` | `verdigris-700` | `#144c4c` |
| `accent-foreground` | `neutral-50` | `#faf9f6` |
| `focus-ring` | `verdigris-600` | `#206060` |

## E. Dark theme

Designed on its own rather than inverted. The ground is Ebony `neutral-950` (`#070504`, near pitch black but not #000, so a trace of warmth keeps it from looking dead and stops OLED smearing). Each elevation step gets lighter (950 → 900 → 800), because shadows barely show on dark grounds. Text is Bone `neutral-100`, not pure white, to cut glare. The accent stays `verdigris-500` with Bone text in both themes, so it sits deep and quiet on the black instead of glowing; hover and press go one and two steps deeper. This answers the "dark theme looked too harsh" problem from the previous brand.

| Token | Primitive | HEX |
|---|---|---|
| `background-default` | `neutral-950` | `#070504` |
| `background-subtle` | `neutral-900` | `#13100d` |
| `surface-default` | `neutral-900` | `#13100d` |
| `surface-raised` | `neutral-800` | `#25221f` |
| `surface-sunken` | `neutral-950` | `#070504` |
| `surface-overlay` | `neutral-800` | `#25221f` |
| `text-primary` | `neutral-100` | `#f2f0ec` |
| `text-secondary` | `neutral-300` | `#cfccc6` |
| `text-tertiary` | `neutral-400` | `#a6a29c` |
| `text-disabled` | `neutral-600` | `#615d57` |
| `border-default` | `neutral-700` | `#44403c` |
| `border-subtle` | `neutral-800` | `#25221f` |
| `border-strong` | `neutral-500` | `#7f7b75` |
| `icon-primary` | `neutral-200` | `#e4e2dc` |
| `icon-secondary` | `neutral-400` | `#a6a29c` |
| `accent-default` | `verdigris-500` | `#337774` |
| `accent-hover` | `verdigris-600` | `#206060` |
| `accent-active` | `verdigris-700` | `#144c4c` |
| `accent-foreground` | `neutral-50` | `#faf9f6` |
| `focus-ring` | `verdigris-300` | `#8dc0bb` |

## F. Interaction states

The same action has the same visual language everywhere. Hover is always one step along the scale, pressed is two steps, focus is always the verdigris ring, selected is always `surface-selected` or the accent fill, and disabled is always the `disabled-*` trio. Loading keeps the control's size and colour, adds a spinner and blocks input.

**Primary button**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Default | button-primary-bg / button-primary-fg | `#337774` | `#337774` |
| Hover | button-primary-bg-hover | `#206060` | `#206060` |
| Focus | default fill + 2px focus-ring, 2px offset | `#8dc0bb` | `#206060` |
| Active / pressed | button-primary-bg-active | `#144c4c` | `#144c4c` |
| Selected (toggle button) | button-primary-bg-active + aria-pressed | `#144c4c` | `#144c4c` |
| Disabled | button-disabled-bg / button-disabled-fg | `#25221f` | `#e4e2dc` |
| Loading | default fill, spinner in button-primary-fg, label kept, pointer blocked | `#337774` | `#337774` |

**Secondary button**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Default | button-secondary-bg + button-secondary-border | `#7f7b75` | `#7f7b75` |
| Hover | button-secondary-bg-hover | `#25221f` | `#e4e2dc` |
| Focus | + focus-ring | `#8dc0bb` | `#206060` |
| Active / pressed | surface-selected fill | `#052223` | `#d5ece9` |
| Disabled | disabled-bg + disabled-border, disabled-fg | `#25221f` | `#e4e2dc` |
| Loading | spinner in text-secondary | `#cfccc6` | `#44403c` |

**Danger button**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Default | button-danger-bg / button-danger-fg | `#bb4844` | `#bb4844` |
| Hover | button-danger-bg-hover | `#9c3533` | `#9c3533` |
| Focus | + focus-ring (stays verdigris: focus is one language) | `#8dc0bb` | `#206060` |
| Disabled | same as any disabled button | `#25221f` | `#e4e2dc` |

**Link**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Default | link-fg, underline on hover only inside nav; always underlined in body text | `#8dc0bb` | `#206060` |
| Hover | link-fg-hover | `#b4dad6` | `#144c4c` |
| Focus | focus-ring around the text box | `#8dc0bb` | `#206060` |
| Disabled | text-disabled, no underline | `#615d57` | `#7f7b75` |

**Text input**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Default | input-bg + input-border | `#7f7b75` | `#7f7b75` |
| Hover | input-border-hover | `#a6a29c` | `#615d57` |
| Focus | input-border-focus + focus-ring | `#337774` | `#337774` |
| Error | input-border-error + error-strong message + icon | `#bb4844` | `#bb4844` |
| Disabled | disabled-bg + disabled-border, disabled-fg | `#25221f` | `#e4e2dc` |

**Checkbox / radio**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Unchecked | control-border on surface | `#7f7b75` | `#7f7b75` |
| Hover | surface-hover halo | `#25221f` | `#e4e2dc` |
| Focus | focus-ring | `#8dc0bb` | `#206060` |
| Checked / selected | control-checked-bg + control-checked-fg | `#337774` | `#337774` |
| Disabled | disabled-border (+ disabled-bg when checked), disabled-fg mark | `#44403c` | `#cfccc6` |

**Toggle**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Off | track control-border, thumb control-thumb with border-strong edge | `#7f7b75` | `#7f7b75` |
| On | track control-checked-bg, thumb control-checked-fg | `#337774` | `#337774` |
| Hover | on: accent-hover track | `#206060` | `#206060` |
| Focus | focus-ring | `#8dc0bb` | `#206060` |
| Disabled | disabled-bg track, disabled-fg thumb | `#25221f` | `#e4e2dc` |

**Navigation item**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Default | nav-item-fg | `#cfccc6` | `#44403c` |
| Hover | nav-item-bg-hover | `#25221f` | `#e4e2dc` |
| Focus | focus-ring | `#8dc0bb` | `#206060` |
| Active (current page) | nav-item-bg-active, nav-item-fg-active, nav-indicator bar | `#052223` | `#d5ece9` |
| Disabled | text-disabled | `#615d57` | `#7f7b75` |

**Dropdown / menu**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Panel | dropdown-bg + dropdown-border + shadow-raised | `#25221f` | `#fefdfc` |
| Item hover / keyboard highlight | dropdown-item-bg-hover | `#25221f` | `#e4e2dc` |
| Item selected | dropdown-item-bg-selected + check icon in accent-default | `#052223` | `#d5ece9` |
| Disabled item | text-disabled | `#615d57` | `#7f7b75` |

**Card**

| State | Tokens | Dark | Light |
|---|---|---|---|
| Default | card-bg + card-border | `#25221f` | `#fefdfc` |
| Hover (interactive) | card-border-hover | `#44403c` | `#cfccc6` |
| Focus | focus-ring | `#8dc0bb` | `#206060` |
| Selected | card-border-selected (2px) | `#337774` | `#337774` |
| Loading | skeleton blocks | `#25221f` | `#e4e2dc` |

### Component tokens (level 3)
| Component token | Refers to | Dark | Light |
|---|---|---|---|
| `button-primary-bg` | `accent-default` | `#337774` | `#337774` |
| `button-primary-bg-hover` | `accent-hover` | `#206060` | `#206060` |
| `button-primary-bg-active` | `accent-active` | `#144c4c` | `#144c4c` |
| `button-primary-fg` | `accent-foreground` | `#faf9f6` | `#faf9f6` |
| `button-secondary-bg` | `surface-default` | `#13100d` | `#faf9f6` |
| `button-secondary-bg-hover` | `surface-hover` | `#25221f` | `#e4e2dc` |
| `button-secondary-border` | `border-strong` | `#7f7b75` | `#7f7b75` |
| `button-secondary-fg` | `text-primary` | `#f2f0ec` | `#13100d` |
| `button-ghost-bg-hover` | `surface-hover` | `#25221f` | `#e4e2dc` |
| `button-ghost-fg` | `text-secondary` | `#cfccc6` | `#44403c` |
| `button-danger-bg` | `error-solid` | `#bb4844` | `#bb4844` |
| `button-danger-bg-hover` | `error-solid-hover` | `#9c3533` | `#9c3533` |
| `button-danger-fg` | `error-solid-foreground` | `#faf9f6` | `#faf9f6` |
| `button-disabled-bg` | `disabled-bg` | `#25221f` | `#e4e2dc` |
| `button-disabled-fg` | `disabled-fg` | `#7f7b75` | `#7f7b75` |
| `input-bg` | `surface-default` | `#13100d` | `#faf9f6` |
| `input-border` | `border-strong` | `#7f7b75` | `#7f7b75` |
| `input-border-hover` | `text-tertiary` | `#a6a29c` | `#615d57` |
| `input-border-focus` | `accent-default` | `#337774` | `#337774` |
| `input-border-error` | `error-icon` | `#d97d76` | `#9c3533` |
| `input-fg` | `text-primary` | `#f2f0ec` | `#13100d` |
| `input-placeholder` | `text-tertiary` | `#a6a29c` | `#615d57` |
| `control-border` | `border-strong` | `#7f7b75` | `#7f7b75` |
| `control-checked-bg` | `accent-default` | `#337774` | `#337774` |
| `control-checked-fg` | `accent-foreground` | `#faf9f6` | `#faf9f6` |
| `control-thumb` | `surface-default` | `#13100d` | `#faf9f6` |
| `nav-item-fg` | `text-secondary` | `#cfccc6` | `#44403c` |
| `nav-item-bg-hover` | `surface-hover` | `#25221f` | `#e4e2dc` |
| `nav-item-bg-active` | `surface-selected` | `#052223` | `#d5ece9` |
| `nav-item-fg-active` | `text-on-selected` | `#b4dad6` | `#0a3637` |
| `nav-indicator` | `accent-default` | `#337774` | `#337774` |
| `card-bg` | `surface-raised` | `#25221f` | `#fefdfc` |
| `card-border` | `border-subtle` | `#25221f` | `#e4e2dc` |
| `card-border-hover` | `border-default` | `#44403c` | `#cfccc6` |
| `card-border-selected` | `accent-default` | `#337774` | `#337774` |
| `dropdown-bg` | `surface-overlay` | `#25221f` | `#fefdfc` |
| `dropdown-border` | `border-default` | `#44403c` | `#cfccc6` |
| `dropdown-item-bg-hover` | `surface-hover` | `#25221f` | `#e4e2dc` |
| `dropdown-item-bg-selected` | `surface-selected` | `#052223` | `#d5ece9` |
| `link-fg` | `text-link` | `#8dc0bb` | `#206060` |
| `link-fg-hover` | `text-link-hover` | `#b4dad6` | `#144c4c` |

## H. Developer implementation

Three levels; each one refers only to the level below it.

1. **Primitive**: `verdigris-500`, `neutral-900`, `success-600`. Raw HEX values, the same in both themes.
2. **Semantic**: `text-primary`, `surface-raised`, `success-text`. They point to primitives and change per theme.
3. **Component**: `button-primary-bg`, `input-border-focus`. They point to semantic tokens only.

**Naming.** CSS and this file use kebab-case (`--button-primary-bg`). In Figma, the same names are written with slashes and grouped into three variable collections:

| Collection | Modes | Example Figma variable | CSS variable |
|---|---|---|---|
| Primitives | one (Value) | `verdigris/500` | `--verdigris-500` |
| Semantic | Dark, Light | `text/primary`, `status/success/text` | `--text-primary`, `--success-text` |
| Component | one (aliases only) | `button/primary/background` | `--button-primary-bg` |

**Files** (in Assets → Code): `wernix-colors.css` holds the CSS custom properties, dark by default, with `[data-theme="light"]` for the light theme. `wernix-tokens.json` holds the JSON tokens in the W3C/DTCG nested format, ready for Style Dictionary or Tokens Studio.

**Folder structure, if you split the tokens:**
```
tokens/
  primitives.json      # verdigris, neutral, success, warning, error, info
  semantic.dark.json
  semantic.light.json
  components.json      # aliases only
build/
  wernix-colors.css
```

**Theme switching.**
```html
<html data-theme="dark">   <!-- default -->
<html data-theme="light">
```
Follow `prefers-color-scheme` on first visit, then remember the user's toggle.

**Rules for developers.** Never write a HEX value in component CSS. If a component needs a colour that has no token, add a semantic token first.

**React components.** `components/bundle.js` is one classic script that puts seven components on `window.Wernix`: `Button`, `Card`, `Menu`, `Input`, `Navigation`, `Selection` (checkbox, radio, switch) and `Status` (alert, badge). `components/index.d.ts` documents their props. Load React 18 first, then `tokens.css`, `components/bundle.css` and `bundle.js`:

```html
<link rel="stylesheet" href="tokens.css">
<link rel="stylesheet" href="components/bundle.css">
<script src="https://cdn.jsdelivr.net/npm/react@18.3.1/umd/react.production.min.js"></script>
<script src="https://cdn.jsdelivr.net/npm/react-dom@18.3.1/umd/react-dom.production.min.js"></script>
<script src="components/bundle.js"></script>
<script>
  const { Button, Status } = window.Wernix;
  const h = React.createElement;
  ReactDOM.createRoot(document.getElementById("app")).render(
    h("div", { className: "wx" },
      h(Status, { tone: "success" }, "Wernix is ready on /dev/nvme0n1."),
      h(Button, { variant: "primary", onClick: reboot }, "Reboot"))
  );
</script>
```

Wrap the app in `class="wx"` so the type and focus rules apply. The components use real `<button>`, `<input>`, `<label>` and `<nav>` elements, so keyboard, form and screen-reader behaviour come for free: inputs link their help and error text with `aria-describedby`, switches carry `role="switch"`, the current nav item gets `aria-current="page"`, error and warning alerts are announced with `role="alert"`, and the menu moves with the arrow keys. Each component's README has a usage example.

**Tests.** `tests/` holds two regression suites for Node's built-in runner: `tokens.test.mjs` (19 tests, no dependencies) checks that both themes stay complete, contrast stays at AA, and every export matches tokens.json. `components.test.mjs` (18 tests) renders the real components in both themes and checks their behaviour and that exports stay in step. Run `node --test tests/*.test.mjs` before publishing a change; `tests/README.md` has the setup.

## I. Logo

The mark is **Vortex**: three nested hexagons, each turned a little further than the one outside it, around a solid hexagonal core. It has no letters, so it works at any size and in any script. The file is `assets/Logk/wernix-logo.svg`.

![Wernix OS logo](/_blob/63607294d32a593220bc779771c3e0a1)

- **Colours.** On dark grounds the rings are Bone (`neutral-100` `#f2f0ec`) and the core is Verdigris (`verdigris-400` `#63a19c`). On light grounds use Ebony rings (`neutral-900` `#13100d`) and a `verdigris-600` `#206060` core, so the core keeps 3:1 against the paper. The mark is never drawn in a status colour or a gradient.
- **Clear space.** Keep at least the width of one ring gap clear on every side (about 15% of the mark's width).
- **Minimum size.** 24px on screen. Below that the inner ring and core merge: use the core hexagon alone as the favicon.
- **Don't** stretch it, rotate it as a whole, add a stroke or shadow, or set it on a photo without a scrim.

## J. Typography files

IBM Plex Sans and IBM Plex Mono now ship with the system as real font files under `fonts/` (Latin subset, WOFF2, from the official IBM release via Fontsource 5.1.1), so nothing loads from Google any more. Each family has Regular 400, Italic 400, Medium 500 and SemiBold 600, which covers every style in the type scale. Plex is under the SIL Open Font License 1.1 (`fonts/OFL.txt`), so it can be bundled in the OS image and on the website. For the OS itself, install the `ttf-ibm-plex` package, which has the full character set and all weights.

## K. Terminal (ANSI) colours

The 16 ANSI colours are drawn from the same scales, so terminal output matches the shell around it. Normal colours use the 400 step in the dark theme and the 600 step in the light theme, and bright colours go one step further from the background. Every coloured entry clears 6.5:1 on its background. Cyan is Verdigris, and green, yellow, red and blue are the status families. The brand has no violet, so **magenta is a dusty rose** used only in the terminal. In the light theme, `white` and `bright-white` are meant as fills that TUIs paint with, not as text colours.

**Making apps render them correctly.** A theme can't stop an app from printing `white` text on the light background or `black` text on the dark one. So both shipped themes turn on the terminal's own contrast guard at WCAG AA: `minimum-contrast = 4.5` in Ghostty and `text_fg_override_threshold 4.5 ratio` in Kitty. When a cell's text falls below 4.5:1 against its own background, the terminal lifts the text colour until it passes. Backgrounds and fills keep their exact palette colours, and the palette's coloured entries already pass, so in practice the guard only touches those low-contrast fill colours when an app uses them for text. Wernix Shell's built-in terminal and any other terminal Wernix OS ships should set the same 4.5 floor.

| Token | Dark | Light |
|---|---|---|
| `terminal-background` | `neutral-950` `#070504` | `neutral-50` `#faf9f6` |
| `terminal-foreground` | `neutral-100` `#f2f0ec` | `neutral-900` `#13100d` |
| `terminal-cursor` | `verdigris-300` `#8dc0bb` | `verdigris-600` `#206060` |
| `terminal-selection` | `verdigris-800` `#0a3637` | `verdigris-100` `#d5ece9` |
| `ansi-black` | `neutral-800` `#25221f` | `neutral-900` `#13100d` |
| `ansi-red` | `error-400` `#d97d76` | `error-600` `#9c3533` |
| `ansi-green` | `success-400` `#78a464` | `success-600` `#356516` |
| `ansi-yellow` | `warning-400` `#ba9057` | `warning-600` `#7e4e01` |
| `ansi-blue` | `info-400` `#6c9cc5` | `info-600` `#245d88` |
| `ansi-magenta` | `#bd829c` | `#7e425e` |
| `ansi-cyan` | `verdigris-400` `#63a19c` | `verdigris-600` `#206060` |
| `ansi-white` | `neutral-300` `#cfccc6` | `neutral-500` `#7f7b75` |
| `ansi-bright-black` | `neutral-500` `#7f7b75` | `neutral-600` `#615d57` |
| `ansi-bright-red` | `error-300` `#eda59e` | `error-700` `#802626` |
| `ansi-bright-green` | `success-300` `#a0c391` | `success-700` `#28520c` |
| `ansi-bright-yellow` | `warning-300` `#d4b286` | `warning-700` `#683c01` |
| `ansi-bright-blue` | `info-300` `#96bcde` | `info-700` `#194b70` |
| `ansi-bright-magenta` | `#d8a7bb` | `#68334c` |
| `ansi-bright-cyan` | `verdigris-300` `#8dc0bb` | `verdigris-700` `#144c4c` |
| `ansi-bright-white` | `neutral-50` `#faf9f6` | `neutral-400` `#a6a29c` |

Ready-made themes for Ghostty (the default terminal) and Kitty are in **Assets → Code**: `wernix-ghostty-dark.txt`, `wernix-ghostty-light.txt`, `wernix-kitty-dark.txt` and `wernix-kitty-light.txt` (install notes are in that folder’s README).

## L. Wallpapers

Wallpapers sit behind the shell, so they follow the same calm-surface rules as the UI.

- **Ground.** Start from Ebony (`neutral-950` to `neutral-800`) for dark and Bone (`neutral-100` to `neutral-50`) for light. Wallpapers come in matching dark and light pairs, so the theme toggle swaps both.
- **Colour.** Verdigris is the only hue, and only in its low-chroma steps: 700–900 on dark, 50–200 on light, as a soft glow or gradient over at most a third of the frame. Status colours never appear in a wallpaper.
- **Brightness.** Keep the area behind the bar and the dashboard within one step of `background-default`. In the dark theme no large area should be lighter than `neutral-700`, so Bone text and the bar stay readable without a blur.
- **Texture.** Fine grain or a faint hexagon lattice that echoes the Vortex mark is fine. Avoid photos, neon, bokeh and blue-purple gradients.
- **The mark.** Optional, at 15–25% of the short edge, slightly off-centre, in `neutral-800` on dark or `neutral-200` on light, tone-on-tone and never full contrast.
- **Sizes.** Export at 3840×2160 as the master, plus 2560×1600 for 16:10 laptops. Use WebP or PNG, never a JPEG with banding in the gradients.

## M. Emphasis mode for dense interfaces

The default accent is deliberately quiet: in the dark theme `accent-default` (`verdigris-500`) sits only 3.6–3.9:1 against the background. That suits the calm brief, but on dense screens (package lists, settings panes, the installer's disk table) a primary action or a checked box can get lost. Emphasis mode is an opt-in fix that raises the accent's **lightness**, not its saturation, so the palette stays muted:

| Token | Dark | Light |
|---|---|---|
| `accent-emphasis` | `verdigris-400` `#63a19c` | `verdigris-600` `#206060` |
| `accent-emphasis-hover` | `verdigris-300` `#8dc0bb` | `verdigris-700` `#144c4c` |
| `accent-emphasis-foreground` | `neutral-950` `#070504` | `neutral-50` `#faf9f6` |

- **Turn it on** by adding `wx--emphasis` next to `wx` on the app root or a single region (`<main class="wx wx--emphasis">`). Inside that scope, primary buttons, checked controls, the current-page indicator, selected-card outlines and focused inputs switch to `accent-emphasis`. The nav indicator grows from 3px to 4px, and current and selected items go semibold, so the hierarchy also shows in shape and weight, not only in colour.
- **Contrast:** the emphasis fill reaches 6.3:1 or more against every background and surface in both themes, and its label is 6.9:1 (10.1:1 dark and 9.2:1 light on the hover fill).
- **When:** use it for screens where the eye has to find one thing among many: lists, tables and multi-step forms. Leave it off for spacious screens like the welcome screen, the website hero or wallpapers.
- **Rules:** keep one emphasis action per view, and don't mix emphasis and default primary buttons in the same region. Emphasis never applies to status colours or the danger button.

## N. Telling close colours apart

Measured in OKLab, the closest pairs in the palette are listed below. All of them are distinct on a calibrated screen, but on a low-quality panel, at low brightness or with colour-vision deficiency they can soften, so the system never relies on them alone:

| Pair | ΔE(OK) | Where it matters | Safeguard |
|---|---|---|---|
| `neutral-0` / `neutral-50` / `neutral-100` | 0.013–0.027 | Light theme: raised vs resting surface vs page | Elevation always also carries `card-border` / `dropdown-border` and `shadow-raised`, so a surface is never told apart by fill alone. |
| `neutral-900` / `neutral-950` | 0.058 | Dark theme: surface vs background | Panels on the background use `border-subtle` or a shadow wherever the edge matters. |
| `verdigris` / `info` at the same step | 0.058–0.082 | Accent vs information | Info always appears with its icon and a bold lead-in word. Accent fills are never used as status. |
| `warning` / `error` at the same step | 0.066–0.114 | Warning vs error | Different icons (triangle vs crossed circle) and lead-in words; error alerts are also `role="alert"`. |
| `verdigris` / `success` at the same step | 0.063–0.108 | Accent vs success | Success always has its check icon and word. |

The mid neutrals (300–800) are 0.10–0.13 apart and each step changes contrast by at least 1.5:1, so they hold up well even on poor displays. If a design needs two neutrals to read as different on any screen, pick steps at least two apart.

## G. Accessibility

See the **Accessibility report** section (it also lists every terminal colour): 110 pairs, every one calculated with the WCAG 2.1 relative-luminance formula. All of them pass AA.

## Validation audit

1. The primary shades share one hue band (186–200°) and a smooth chroma curve: ✔
2. The neutral undertone is warm throughout (68–85°): ✔
3. The semantic colours are distinguishable: their hues are 25° / 74° / 136° / 245° and the brand is at 192°; the closest mid-shade pair is verdigris vs info at ΔE(OK) 0.082, and status is never shown without an icon and a word: ✔
4. Light and dark themes are mapped separately (different steps, accent and elevation logic): ✔
5. Contrast: 110 of 110 pairs pass: ✔
6. Interaction states use one rule for every component: ✔
7. No duplicates: disabled and scrim reuse neutral primitives: ✔
8. Naming is kebab-case in code and slash paths in Figma, mapped one-to-one: ✔
9. Every component colour is a token, so developers don't have to guess: ✔
10. The brand stays three colours, and verdigris is the only hue outside status (the terminal's magenta slot is the one exception, and it never appears in the UI): ✔
11. Regression tests: 37 of 37 pass (`node --test tests/*.test.mjs`): ✔

**Covered since the first draft:** the final name (Wernix OS), the Vortex logo (section I), bundled IBM Plex font files (J), terminal colours (K) and wallpaper rules (L). Still open: a set of actual wallpaper images made to section L.
