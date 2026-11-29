# Accessibility report

WCAG 2.1 AA. Ratio = (L1 + 0.05) / (L2 + 0.05), using the sRGB relative luminance of the exact HEX values below, rounded to two decimals. Normal text needs 4.5:1, while icons, focus rings and control borders need 3:1. Disabled controls are exempt under WCAG, and their ratio is shown for information only.

## Dark theme (55/55 pass)

| Pair | Foreground | Background | Ratio | Required | Result |
|---|---|---|---|---|---|
| Primary text / background | `text-primary` `#f2f0ec` | `background-default` `#070504` | 17.87:1 | 4.5:1 | Pass |
| Primary text / surface | `text-primary` `#f2f0ec` | `surface-default` `#13100d` | 16.66:1 | 4.5:1 | Pass |
| Primary text / raised surface | `text-primary` `#f2f0ec` | `surface-raised` `#25221f` | 13.90:1 | 4.5:1 | Pass |
| Secondary text / background | `text-secondary` `#cfccc6` | `background-default` `#070504` | 12.69:1 | 4.5:1 | Pass |
| Secondary text / raised surface | `text-secondary` `#cfccc6` | `surface-raised` `#25221f` | 9.87:1 | 4.5:1 | Pass |
| Tertiary text / background | `text-tertiary` `#a6a29c` | `background-default` `#070504` | 8.01:1 | 4.5:1 | Pass |
| Tertiary text / raised surface | `text-tertiary` `#a6a29c` | `surface-raised` `#25221f` | 6.23:1 | 4.5:1 | Pass |
| Link / surface | `text-link` `#8dc0bb` | `surface-default` `#13100d` | 9.38:1 | 4.5:1 | Pass |
| Link / background | `text-link` `#8dc0bb` | `background-default` `#070504` | 10.06:1 | 4.5:1 | Pass |
| Button label / accent | `accent-foreground` `#faf9f6` | `accent-default` `#337774` | 4.95:1 | 4.5:1 | Pass |
| Button label / accent hover | `accent-foreground` `#faf9f6` | `accent-hover` `#206060` | 6.87:1 | 4.5:1 | Pass |
| Button label / accent active | `accent-foreground` `#faf9f6` | `accent-active` `#144c4c` | 9.20:1 | 4.5:1 | Pass |
| Accent (graphic) / surface | `accent-default` `#337774` | `surface-default` `#13100d` | 3.64:1 | 3.0:1 | Pass |
| Accent (graphic) / background | `accent-default` `#337774` | `background-default` `#070504` | 3.90:1 | 3.0:1 | Pass |
| Selected text / selected bg | `text-on-selected` `#b4dad6` | `surface-selected` `#052223` | 11.07:1 | 4.5:1 | Pass |
| Subtle-accent text / subtle accent | `accent-subtle-foreground` `#b4dad6` | `accent-subtle` `#052223` | 11.07:1 | 4.5:1 | Pass |
| Emphasis label / emphasis fill | `accent-emphasis-foreground` `#070504` | `accent-emphasis` `#63a19c` | 6.88:1 | 4.5:1 | Pass |
| Emphasis label / emphasis hover | `accent-emphasis-foreground` `#070504` | `accent-emphasis-hover` `#8dc0bb` | 10.06:1 | 4.5:1 | Pass |
| Emphasis (graphic) / surface | `accent-emphasis` `#63a19c` | `surface-default` `#13100d` | 6.42:1 | 3.0:1 | Pass |
| Emphasis (graphic) / background | `accent-emphasis` `#63a19c` | `background-default` `#070504` | 6.88:1 | 3.0:1 | Pass |
| Focus ring / surface | `focus-ring` `#8dc0bb` | `surface-default` `#13100d` | 9.38:1 | 3.0:1 | Pass |
| Focus ring / background | `focus-ring` `#8dc0bb` | `background-default` `#070504` | 10.06:1 | 3.0:1 | Pass |
| Control border / surface | `border-strong` `#7f7b75` | `surface-default` `#13100d` | 4.51:1 | 3.0:1 | Pass |
| Control border / raised surface | `border-strong` `#7f7b75` | `surface-raised` `#25221f` | 3.76:1 | 3.0:1 | Pass |
| Primary icon / surface | `icon-primary` `#e4e2dc` | `surface-default` `#13100d` | 14.64:1 | 3.0:1 | Pass |
| Secondary icon / surface | `icon-secondary` `#a6a29c` | `surface-default` `#13100d` | 7.47:1 | 3.0:1 | Pass |
| Secondary icon / raised surface | `icon-secondary` `#a6a29c` | `surface-raised` `#25221f` | 6.23:1 | 3.0:1 | Pass |
| Danger button label / danger | `error-solid-foreground` `#faf9f6` | `error-solid` `#bb4844` | 4.84:1 | 4.5:1 | Pass |
| Danger button label / danger hover | `error-solid-foreground` `#faf9f6` | `error-solid-hover` `#9c3533` | 6.71:1 | 4.5:1 | Pass |
| Nav text / hover row | `text-secondary` `#cfccc6` | `surface-hover` `#25221f` | 9.87:1 | 4.5:1 | Pass |
| Disabled label / disabled fill (exempt, info only) | `disabled-fg` `#7f7b75` | `disabled-bg` `#25221f` | 3.76:1 | exempt | Pass |
| Success text / success bg | `success-text` `#e0efda` | `success-bg` `#1c3d05` | 10.20:1 | 4.5:1 | Pass |
| Success text / success subtle bg | `success-text` `#e0efda` | `success-bg-subtle` `#112a02` | 12.93:1 | 4.5:1 | Pass |
| Success text / success hover bg | `success-text` `#e0efda` | `success-bg-hover` `#28520c` | 7.61:1 | 4.5:1 | Pass |
| Success icon / success bg | `success-icon` `#78a464` | `success-bg` `#1c3d05` | 4.24:1 | 3.0:1 | Pass |
| Success icon / surface | `success-icon` `#78a464` | `surface-default` `#13100d` | 6.58:1 | 3.0:1 | Pass |
| Success strong text / surface | `success-strong` `#a0c391` | `surface-default` `#13100d` | 9.67:1 | 4.5:1 | Pass |
| Warning text / warning bg | `warning-text` `#f7e7d3` | `warning-bg` `#502a00` | 10.36:1 | 4.5:1 | Pass |
| Warning text / warning subtle bg | `warning-text` `#f7e7d3` | `warning-bg-subtle` `#381a01` | 13.16:1 | 4.5:1 | Pass |
| Warning text / warning hover bg | `warning-text` `#f7e7d3` | `warning-bg-hover` `#683c01` | 7.75:1 | 4.5:1 | Pass |
| Warning icon / warning bg | `warning-icon` `#ba9057` | `warning-bg` `#502a00` | 4.31:1 | 3.0:1 | Pass |
| Warning icon / surface | `warning-icon` `#ba9057` | `surface-default` `#13100d` | 6.51:1 | 3.0:1 | Pass |
| Warning strong text / surface | `warning-strong` `#d4b286` | `surface-default` `#13100d` | 9.49:1 | 4.5:1 | Pass |
| Error text / error bg | `error-text` `#ffe2df` | `error-bg` `#601818` | 10.48:1 | 4.5:1 | Pass |
| Error text / error subtle bg | `error-text` `#ffe2df` | `error-bg-subtle` `#420c0d` | 13.33:1 | 4.5:1 | Pass |
| Error text / error hover bg | `error-text` `#ffe2df` | `error-bg-hover` `#802626` | 7.74:1 | 4.5:1 | Pass |
| Error icon / error bg | `error-icon` `#d97d76` | `error-bg` `#601818` | 4.35:1 | 3.0:1 | Pass |
| Error icon / surface | `error-icon` `#d97d76` | `surface-default` `#13100d` | 6.45:1 | 3.0:1 | Pass |
| Error strong text / surface | `error-strong` `#eda59e` | `surface-default` `#13100d` | 9.46:1 | 4.5:1 | Pass |
| Info text / info bg | `info-text` `#d9ecfe` | `info-bg` `#0f3755` | 10.24:1 | 4.5:1 | Pass |
| Info text / info subtle bg | `info-text` `#d9ecfe` | `info-bg-subtle` `#07253b` | 13.00:1 | 4.5:1 | Pass |
| Info text / info hover bg | `info-text` `#d9ecfe` | `info-bg-hover` `#194b70` | 7.62:1 | 4.5:1 | Pass |
| Info icon / info bg | `info-icon` `#6c9cc5` | `info-bg` `#0f3755` | 4.24:1 | 3.0:1 | Pass |
| Info icon / surface | `info-icon` `#6c9cc5` | `surface-default` `#13100d` | 6.50:1 | 3.0:1 | Pass |
| Info strong text / surface | `info-strong` `#96bcde` | `surface-default` `#13100d` | 9.52:1 | 4.5:1 | Pass |

## Light theme (55/55 pass)

| Pair | Foreground | Background | Ratio | Required | Result |
|---|---|---|---|---|---|
| Primary text / background | `text-primary` `#13100d` | `background-default` `#f2f0ec` | 16.66:1 | 4.5:1 | Pass |
| Primary text / surface | `text-primary` `#13100d` | `surface-default` `#faf9f6` | 18.01:1 | 4.5:1 | Pass |
| Primary text / raised surface | `text-primary` `#13100d` | `surface-raised` `#fefdfc` | 18.66:1 | 4.5:1 | Pass |
| Secondary text / background | `text-secondary` `#44403c` | `background-default` `#f2f0ec` | 9.03:1 | 4.5:1 | Pass |
| Secondary text / raised surface | `text-secondary` `#44403c` | `surface-raised` `#fefdfc` | 10.11:1 | 4.5:1 | Pass |
| Tertiary text / background | `text-tertiary` `#615d57` | `background-default` `#f2f0ec` | 5.74:1 | 4.5:1 | Pass |
| Tertiary text / raised surface | `text-tertiary` `#615d57` | `surface-raised` `#fefdfc` | 6.44:1 | 4.5:1 | Pass |
| Link / surface | `text-link` `#206060` | `surface-default` `#faf9f6` | 6.87:1 | 4.5:1 | Pass |
| Link / background | `text-link` `#206060` | `background-default` `#f2f0ec` | 6.35:1 | 4.5:1 | Pass |
| Button label / accent | `accent-foreground` `#faf9f6` | `accent-default` `#337774` | 4.95:1 | 4.5:1 | Pass |
| Button label / accent hover | `accent-foreground` `#faf9f6` | `accent-hover` `#206060` | 6.87:1 | 4.5:1 | Pass |
| Button label / accent active | `accent-foreground` `#faf9f6` | `accent-active` `#144c4c` | 9.20:1 | 4.5:1 | Pass |
| Accent (graphic) / surface | `accent-default` `#337774` | `surface-default` `#faf9f6` | 4.95:1 | 3.0:1 | Pass |
| Accent (graphic) / background | `accent-default` `#337774` | `background-default` `#f2f0ec` | 4.58:1 | 3.0:1 | Pass |
| Selected text / selected bg | `text-on-selected` `#0a3637` | `surface-selected` `#d5ece9` | 10.66:1 | 4.5:1 | Pass |
| Subtle-accent text / subtle accent | `accent-subtle-foreground` `#0a3637` | `accent-subtle` `#d5ece9` | 10.66:1 | 4.5:1 | Pass |
| Emphasis label / emphasis fill | `accent-emphasis-foreground` `#faf9f6` | `accent-emphasis` `#206060` | 6.87:1 | 4.5:1 | Pass |
| Emphasis label / emphasis hover | `accent-emphasis-foreground` `#faf9f6` | `accent-emphasis-hover` `#144c4c` | 9.20:1 | 4.5:1 | Pass |
| Emphasis (graphic) / surface | `accent-emphasis` `#206060` | `surface-default` `#faf9f6` | 6.87:1 | 3.0:1 | Pass |
| Emphasis (graphic) / background | `accent-emphasis` `#206060` | `background-default` `#f2f0ec` | 6.35:1 | 3.0:1 | Pass |
| Focus ring / surface | `focus-ring` `#206060` | `surface-default` `#faf9f6` | 6.87:1 | 3.0:1 | Pass |
| Focus ring / background | `focus-ring` `#206060` | `background-default` `#f2f0ec` | 6.35:1 | 3.0:1 | Pass |
| Control border / surface | `border-strong` `#7f7b75` | `surface-default` `#faf9f6` | 4.00:1 | 3.0:1 | Pass |
| Control border / raised surface | `border-strong` `#7f7b75` | `surface-raised` `#fefdfc` | 4.14:1 | 3.0:1 | Pass |
| Primary icon / surface | `icon-primary` `#25221f` | `surface-default` `#faf9f6` | 15.03:1 | 3.0:1 | Pass |
| Secondary icon / surface | `icon-secondary` `#615d57` | `surface-default` `#faf9f6` | 6.21:1 | 3.0:1 | Pass |
| Secondary icon / raised surface | `icon-secondary` `#615d57` | `surface-raised` `#fefdfc` | 6.44:1 | 3.0:1 | Pass |
| Danger button label / danger | `error-solid-foreground` `#faf9f6` | `error-solid` `#bb4844` | 4.84:1 | 4.5:1 | Pass |
| Danger button label / danger hover | `error-solid-foreground` `#faf9f6` | `error-solid-hover` `#9c3533` | 6.71:1 | 4.5:1 | Pass |
| Nav text / hover row | `text-secondary` `#44403c` | `surface-hover` `#e4e2dc` | 7.93:1 | 4.5:1 | Pass |
| Disabled label / disabled fill (exempt, info only) | `disabled-fg` `#7f7b75` | `disabled-bg` `#e4e2dc` | 3.25:1 | exempt | Pass |
| Success text / success bg | `success-text` `#112a02` | `success-bg` `#e0efda` | 12.93:1 | 4.5:1 | Pass |
| Success text / success subtle bg | `success-text` `#112a02` | `success-bg-subtle` `#eef6eb` | 14.03:1 | 4.5:1 | Pass |
| Success text / success hover bg | `success-text` `#112a02` | `success-bg-hover` `#c3ddb9` | 10.59:1 | 4.5:1 | Pass |
| Success icon / success bg | `success-icon` `#356516` | `success-bg` `#e0efda` | 5.80:1 | 3.0:1 | Pass |
| Success icon / surface | `success-icon` `#356516` | `surface-default` `#faf9f6` | 6.59:1 | 3.0:1 | Pass |
| Success strong text / surface | `success-strong` `#28520c` | `surface-default` `#faf9f6` | 8.66:1 | 4.5:1 | Pass |
| Warning text / warning bg | `warning-text` `#381a01` | `warning-bg` `#f7e7d3` | 13.16:1 | 4.5:1 | Pass |
| Warning text / warning subtle bg | `warning-text` `#381a01` | `warning-bg-subtle` `#faf2e8` | 14.38:1 | 4.5:1 | Pass |
| Warning text / warning hover bg | `warning-text` `#381a01` | `warning-bg-hover` `#e9d0b0` | 10.72:1 | 4.5:1 | Pass |
| Warning icon / warning bg | `warning-icon` `#7e4e01` | `warning-bg` `#f7e7d3` | 5.82:1 | 3.0:1 | Pass |
| Warning icon / surface | `warning-icon` `#7e4e01` | `surface-default` `#faf9f6` | 6.70:1 | 3.0:1 | Pass |
| Warning strong text / surface | `warning-strong` `#683c01` | `surface-default` `#faf9f6` | 8.92:1 | 4.5:1 | Pass |
| Error text / error bg | `error-text` `#420c0d` | `error-bg` `#ffe2df` | 13.33:1 | 4.5:1 | Pass |
| Error text / error subtle bg | `error-text` `#420c0d` | `error-bg-subtle` `#feefee` | 14.57:1 | 4.5:1 | Pass |
| Error text / error hover bg | `error-text` `#420c0d` | `error-bg-hover` `#fbc7c2` | 10.89:1 | 4.5:1 | Pass |
| Error icon / error bg | `error-icon` `#9c3533` | `error-bg` `#ffe2df` | 5.79:1 | 3.0:1 | Pass |
| Error icon / surface | `error-icon` `#9c3533` | `surface-default` `#faf9f6` | 6.71:1 | 3.0:1 | Pass |
| Error strong text / surface | `error-strong` `#802626` | `surface-default` `#faf9f6` | 8.97:1 | 4.5:1 | Pass |
| Info text / info bg | `info-text` `#07253b` | `info-bg` `#d9ecfe` | 13.00:1 | 4.5:1 | Pass |
| Info text / info subtle bg | `info-text` `#07253b` | `info-bg-subtle` `#ebf4fe` | 14.14:1 | 4.5:1 | Pass |
| Info text / info hover bg | `info-text` `#07253b` | `info-bg-hover` `#bbd8f2` | 10.64:1 | 4.5:1 | Pass |
| Info icon / info bg | `info-icon` `#245d88` | `info-bg` `#d9ecfe` | 5.80:1 | 3.0:1 | Pass |
| Info icon / surface | `info-icon` `#245d88` | `surface-default` `#faf9f6` | 6.66:1 | 3.0:1 | Pass |
| Info strong text / surface | `info-strong` `#194b70` | `surface-default` `#faf9f6` | 8.74:1 | 4.5:1 | Pass |

Lowest passing text pairs: dark Danger button label / danger 4.84:1, light Danger button label / danger 4.84:1, dark Button label / accent 4.95:1.

## Terminal colours

Each ANSI colour against `terminal-background`. Coloured text needs 4.5:1. `black` and the light theme's `white` and `bright-white` are fills TUIs paint with, so they are listed for information. The shipped Ghostty and Kitty themes turn on the terminal's contrast guard (`minimum-contrast = 4.5`, `text_fg_override_threshold 4.5 ratio`), so if an app does print one of them as text, the terminal lifts it to 4.5:1 against that cell's background.

| Colour | Dark | Ratio | Light | Ratio |
|---|---|---|---|---|
| `terminal-foreground` | `#f2f0ec` | 17.87:1 | `#13100d` | 18.01:1 |
| `terminal-cursor` | `#8dc0bb` | 10.06:1 | `#206060` | 6.87:1 |
| `ansi-black` | `#25221f` | 1.29:1 | `#13100d` | 18.01:1 |
| `ansi-red` | `#d97d76` | 6.92:1 | `#9c3533` | 6.71:1 |
| `ansi-green` | `#78a464` | 7.06:1 | `#356516` | 6.59:1 |
| `ansi-yellow` | `#ba9057` | 6.99:1 | `#7e4e01` | 6.70:1 |
| `ansi-blue` | `#6c9cc5` | 6.97:1 | `#245d88` | 6.66:1 |
| `ansi-magenta` | `#bd829c` | 6.62:1 | `#7e425e` | 7.05:1 |
| `ansi-cyan` | `#63a19c` | 6.88:1 | `#206060` | 6.87:1 |
| `ansi-white` | `#cfccc6` | 12.69:1 | `#7f7b75` | 4.00:1 |
| `ansi-bright-black` | `#7f7b75` | 4.84:1 | `#615d57` | 6.21:1 |
| `ansi-bright-red` | `#eda59e` | 10.15:1 | `#802626` | 8.97:1 |
| `ansi-bright-green` | `#a0c391` | 10.37:1 | `#28520c` | 8.66:1 |
| `ansi-bright-yellow` | `#d4b286` | 10.18:1 | `#683c01` | 8.92:1 |
| `ansi-bright-blue` | `#96bcde` | 10.21:1 | `#194b70` | 8.74:1 |
| `ansi-bright-magenta` | `#d8a7bb` | 9.84:1 | `#68334c` | 9.21:1 |
| `ansi-bright-cyan` | `#8dc0bb` | 10.06:1 | `#144c4c` | 9.20:1 |
| `ansi-bright-white` | `#faf9f6` | 19.32:1 | `#a6a29c` | 2.41:1 |
