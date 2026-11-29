// Turns a theme's colours into the config text other programs understand (terminals, GTK, Qt, Hyprland).
// Every function takes `c`, the theme's colour map ({ primary: "a8c8ff", ... } hex WITHOUT "#"), and returns text.
// Generated files start with the word "wernixshell-managed" so the shell knows they are its own and may rewrite them.
.pragma library

const hash = h => "#" + h;
const MARK = "wernixshell-managed";

// The 16 terminal colours: term0..term15 from the theme.
const ansi = c => Array.from({ length: 16 }, (_, i) => c["term" + i] ?? "888888");

function kitty(c) {
    const a = ansi(c);
    const lines = [`# ${MARK}: written by Wernix Shell, changes are overwritten`,
        `foreground ${hash(c.onSurface)}`, `background ${hash(c.background)}`,
        `selection_foreground ${hash(c.onPrimary)}`, `selection_background ${hash(c.primary)}`,
        `cursor ${hash(c.primary)}`, `cursor_text_color ${hash(c.onPrimary)}`,
        `url_color ${hash(c.info ?? c.primary)}`,
        `active_border_color ${hash(c.primary)}`, `inactive_border_color ${hash(c.outlineVariant)}`,
        `active_tab_foreground ${hash(c.onPrimary)}`, `active_tab_background ${hash(c.primary)}`,
        `inactive_tab_foreground ${hash(c.onSurfaceVariant)}`, `inactive_tab_background ${hash(c.surfaceContainer)}`];
    a.forEach((h, i) => lines.push(`color${i} ${hash(h)}`));
    return lines.join("\n") + "\n";
}

// Ghostty theme file (used with `theme = wernixshell` in the Ghostty config).
function ghostty(c) {
    const lines = [`# ${MARK}`, `background = ${c.background}`, `foreground = ${c.onSurface}`,
        `cursor-color = ${c.primary}`, `cursor-text = ${c.onPrimary}`,
        `selection-background = ${c.primary}`, `selection-foreground = ${c.onPrimary}`];
    ansi(c).forEach((h, i) => lines.push(`palette = ${i}=${hash(h)}`));
    return lines.join("\n") + "\n";
}

// GTK 3 and 4, written as colors.css. Two sets of names: libadwaita's (GTK4 apps, adw-gtk3) and the "_breeze" ones
// the Breeze GTK3 theme reads. The kde-gtk-config module watches this file, so open GTK3 apps repaint at once.
function gtk(c) {
    const pairs = {
        accent_color: "primary", accent_bg_color: "primary", accent_fg_color: "onPrimary",
        window_bg_color: "background", window_fg_color: "onSurface",
        view_bg_color: "surface", view_fg_color: "onSurface",
        headerbar_bg_color: "surfaceContainer", headerbar_fg_color: "onSurface",
        headerbar_border_color: "outlineVariant", headerbar_backdrop_color: "background",
        card_bg_color: "surfaceContainer", card_fg_color: "onSurface",
        dialog_bg_color: "surfaceContainer", dialog_fg_color: "onSurface",
        popover_bg_color: "surfaceContainerHigh", popover_fg_color: "onSurface",
        sidebar_bg_color: "surfaceContainerLow", sidebar_fg_color: "onSurface",
        sidebar_backdrop_color: "background", sidebar_border_color: "outlineVariant",
        destructive_color: "error", destructive_bg_color: "error", destructive_fg_color: "onError",
        success_color: "success", success_bg_color: "success", success_fg_color: "onSuccess",
        warning_color: "warning", warning_bg_color: "warning", warning_fg_color: "onSurface",
        error_color: "error", error_bg_color: "error", error_fg_color: "onError",
        borders: "outlineVariant", theme_bg_color: "background", theme_fg_color: "onSurface",
        theme_base_color: "surface", theme_text_color: "onSurface",
        theme_selected_bg_color: "primary", theme_selected_fg_color: "onPrimary",
        // Breeze GTK3
        borders_breeze: "outlineVariant", unfocused_borders_breeze: "outlineVariant", insensitive_borders_breeze: "outlineVariant",
        unfocused_insensitive_borders_breeze: "outlineVariant",
        content_view_bg_breeze: "surface", theme_base_color_breeze: "surface", theme_unfocused_base_color_breeze: "surface",
        theme_unfocused_view_bg_color_breeze: "surface", insensitive_base_color_breeze: "surfaceContainer",
        theme_bg_color_breeze: "surfaceContainer", theme_unfocused_bg_color_breeze: "surfaceContainer",
        insensitive_bg_color_breeze: "surfaceContainer", insensitive_unfocused_bg_color_breeze: "surfaceContainer",
        theme_fg_color_breeze: "onSurface", theme_text_color_breeze: "onSurface", theme_unfocused_fg_color_breeze: "onSurface",
        theme_unfocused_text_color_breeze: "onSurface", theme_unfocused_view_text_color_breeze: "onSurface",
        insensitive_fg_color_breeze: "onSurfaceVariant", insensitive_base_fg_color_breeze: "onSurfaceVariant",
        insensitive_unfocused_fg_color_breeze: "onSurfaceVariant",
        theme_selected_bg_color_breeze: "primary", theme_unfocused_selected_bg_color_breeze: "primary",
        theme_unfocused_selected_bg_color_alt_breeze: "primary", theme_hovering_selected_bg_color_breeze: "primary",
        theme_selected_fg_color_breeze: "onPrimary", theme_unfocused_selected_fg_color_breeze: "onPrimary",
        insensitive_selected_bg_color_breeze: "surfaceContainer", insensitive_selected_fg_color_breeze: "onSurfaceVariant",
        theme_view_active_decoration_color_breeze: "primary", theme_view_hover_decoration_color_breeze: "primary",
        theme_button_background_normal_breeze: "surfaceContainerHigh", theme_button_background_backdrop_breeze: "surfaceContainerHigh",
        theme_button_background_insensitive_breeze: "surfaceContainer", theme_button_foreground_normal_breeze: "onSurface",
        theme_button_foreground_backdrop_breeze: "onSurface", theme_button_foreground_insensitive_breeze: "onSurfaceVariant",
        theme_button_foreground_active_breeze: "onPrimary", theme_button_decoration_focus_breeze: "primary",
        theme_button_decoration_hover_breeze: "primary", theme_button_decoration_focus_backdrop_breeze: "primary",
        theme_button_decoration_hover_backdrop_breeze: "primary",
        theme_header_background_breeze: "surfaceContainer", theme_header_background_backdrop_breeze: "surfaceContainer",
        theme_header_background_light_breeze: "surfaceContainer", theme_header_foreground_breeze: "onSurface",
        theme_header_foreground_backdrop_breeze: "onSurfaceVariant",
        theme_titlebar_background_breeze: "surfaceContainer", theme_titlebar_background_backdrop_breeze: "surfaceContainer",
        theme_titlebar_background_light_breeze: "surfaceContainer", theme_titlebar_foreground_breeze: "onSurface",
        theme_titlebar_foreground_backdrop_breeze: "onSurfaceVariant",
        tooltip_background_breeze: "surfaceContainerHighest", tooltip_border_breeze: "outlineVariant", tooltip_text_breeze: "onSurface",
        link_color_breeze: "info", link_visited_color_breeze: "tertiary",
        error_color_breeze: "error", error_color_backdrop_breeze: "error",
        success_color_breeze: "success", success_color_backdrop_breeze: "success",
        warning_color_breeze: "warning", warning_color_backdrop_breeze: "warning"
    };
    const val = k => hash(c[k] ?? c.primary);
    return `/* ${MARK}: written by Wernix Shell, changes are overwritten */\n` +
        Object.keys(pairs).map(n => `@define-color ${n} ${val(pairs[n])};`).join("\n") + "\n";
}

// Qt (via qtengine / qt6ct): a KDE colour scheme file.
function qt(c) {
    const common = {
        DecorationFocus: c.primary, DecorationHover: c.primary, ForegroundActive: c.primary,
        ForegroundInactive: c.onSurfaceVariant, ForegroundLink: c.info ?? c.primary,
        ForegroundNegative: c.error, ForegroundNeutral: c.warning ?? c.tertiary,
        ForegroundPositive: c.success ?? c.secondary, ForegroundVisited: c.tertiary
    };
    const sec = (name, bg, alt, fg, extra) => {
        const o = Object.assign({ BackgroundAlternate: alt, BackgroundNormal: bg, ForegroundNormal: fg }, common, extra ?? {});
        return `[${name}]\n` + Object.keys(o).sort().map(k => `${k}=${hash(o[k])}`).join("\n") + "\n";
    };
    return `# ${MARK}\n` + [
        `[ColorEffects:Disabled]\nColor=${hash(c.surfaceContainerHigh)}\nColorAmount=0.5\nColorEffect=3\nContrastAmount=0\nContrastEffect=0\nIntensityAmount=0\nIntensityEffect=0\n`,
        `[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=${hash(c.surfaceContainerLowest ?? c.background)}\nColorAmount=0.025\nColorEffect=0\nContrastAmount=0.1\nContrastEffect=0\nEnable=true\nIntensityAmount=0\nIntensityEffect=0\n`,
        sec("Colors:Button", c.surfaceContainerHigh, c.surfaceContainerHighest, c.onSurface),
        sec("Colors:Complementary", c.surfaceContainer, c.background, c.onSurfaceVariant),
        sec("Colors:Header", c.surfaceContainer, c.surfaceContainer, c.onSurface),
        sec("Colors:Header][Inactive", c.surfaceContainer, c.surfaceContainer, c.onSurfaceVariant),
        sec("Colors:Selection", c.primary, c.primary, c.onPrimary, { ForegroundActive: c.onPrimary, ForegroundInactive: c.onPrimary }),
        sec("Colors:Tooltip", c.surfaceContainerHighest, c.surfaceContainerHigh, c.onSurface),
        sec("Colors:View", c.surface, c.surfaceContainer, c.onSurface),
        sec("Colors:Window", c.surfaceContainer, c.surfaceContainerHigh, c.onSurface),
        `[General]\nColorScheme=Wernix\nName=Wernix\nshadeSortColumn=true\n\n[KDE]\ncontrast=4\n`
    ].join("\n");
}

// Hyprland border colours in its "rgba(rrggbbaa)" form: a strong accent border for the focused window, a faint one
// for the others.
function hyprBorders(c) {
    return { active: `rgba(${c.primary}e6)`, inactive: `rgba(${c.onSurfaceVariant}11)` };
}
