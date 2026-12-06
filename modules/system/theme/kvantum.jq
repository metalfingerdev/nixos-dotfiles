import "colour" as c;
# The Kvantum theme "Island": no SVG of its own, so Kvantum draws its built-in one, tinted by these colours
. as $p
| [ "[General]", "author=nixos-dotfiles theme", "comment=The theme's palette", "composite=true",
    "translucent_windows=false", "blurring=false", "reduce_window_opacity=0", "spread_menuitems=true",
    "menu_shadow_depth=6", "",
    "[GeneralColors]",
    "window.color=\($p.surface)", "base.color=\($p.surface)", "alt.base.color=\($p.container)",
    "button.color=\($p.container)", "light.color=\($p.high)", "mid.light.color=\($p.high)",
    "dark.color=\($p.surface)", "mid.color=\($p.secondary)", "highlight.color=\($p.primary)",
    "inactive.highlight.color=\($p.secondary)", "text.color=\($p.text)", "window.text.color=\($p.text)",
    "button.text.color=\($p.text)", "disabled.text.color=\($p.dim)", "tooltip.base.color=\($p.container)",
    "tooltip.text.color=\($p.text)", "highlight.text.color=\($p.onPrimary)", "link.color=\($p.primary)",
    "link.visited.color=\($p.primary)" ]
| map(if test("^[a-z.]+\\.color=#") then (split("=") as $kv | "\($kv[0])=\(c::slot($tweaks; $kv[0]; $kv[1]))") else . end)   # a slot per colour key
| join("\n")
