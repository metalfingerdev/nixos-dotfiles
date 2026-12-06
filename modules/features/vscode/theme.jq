import "colour" as c;
# The "Island" colour theme for VS Code from a palette: the workbench from its surfaces, the terminal from
# colour.jq's ansi, code from its roles. Slots: every workbench colour key, and token.<kind> for code.
. as $p
| (c::ansi) as $a
| ["Black", "Red", "Green", "Yellow", "Blue", "Magenta", "Cyan", "White"] as $n
| {
    name: "Island",
    type: (if $p.dark then "dark" else "light" end),
    semanticHighlighting: true,
    colors: ({
      "editor.background": $p.surface, "editor.foreground": $p.text,
      "editorLineNumber.foreground": $p.outline, "editorLineNumber.activeForeground": $p.dim,
      "editor.selectionBackground": ($p.primary + "55"), "editor.lineHighlightBackground": $p.container,
      "editorCursor.foreground": $p.primary, "editorWidget.background": $p.container,
      "activityBar.background": $p.surface, "activityBar.foreground": $p.text,
      "activityBar.inactiveForeground": $p.outline, "activityBarBadge.background": $p.primary,
      "activityBarBadge.foreground": $p.onPrimary,
      "sideBar.background": $p.surface, "sideBar.foreground": $p.dim, "sideBarSectionHeader.background": $p.surface,
      "titleBar.activeBackground": $p.surface, "titleBar.activeForeground": $p.text,
      "titleBar.inactiveBackground": $p.surface,
      "statusBar.background": $p.container, "statusBar.foreground": $p.dim, "statusBar.noFolderBackground": $p.container,
      "tab.activeBackground": $p.container, "tab.inactiveBackground": $p.surface, "tab.activeForeground": $p.text,
      "tab.inactiveForeground": $p.outline, "editorGroupHeader.tabsBackground": $p.surface,
      "panel.background": $p.surface, "panel.border": $p.high,
      "terminal.background": $p.surface, "terminal.foreground": $p.text,
      "focusBorder": $p.primary, "button.background": $p.primary, "button.foreground": $p.onPrimary,
      "input.background": $p.container, "input.foreground": $p.text, "dropdown.background": $p.container,
      "list.activeSelectionBackground": $p.high, "list.hoverBackground": $p.container,
      "list.inactiveSelectionBackground": $p.container,
      "badge.background": $p.primary, "badge.foreground": $p.onPrimary, "textLink.foreground": $p.primary,
      "errorForeground": $p.bad, "editorError.foreground": $p.bad, "editorWarning.foreground": $p.warn,
      "gitDecoration.modifiedResourceForeground": $p.warn, "gitDecoration.untrackedResourceForeground": $p.good,
      "gitDecoration.deletedResourceForeground": $p.bad
    } + (reduce range(0; 16) as $i ({}; . + { ("terminal.ansi" + (if $i >= 8 then "Bright" else "" end) + $n[$i % 8]): $a[$i] }))
      | with_entries(.value = c::slot($tweaks; .key; .value))),   # a slot per workbench colour
    tokenColors: ([
      ["token.comment", { scope: ["comment"], settings: { foreground: $p.outline, fontStyle: "italic" } }],
      ["token.keyword", { scope: ["keyword", "storage", "storage.type"], settings: { foreground: $a[5] } }],
      ["token.string", { scope: ["string"], settings: { foreground: $p.good } }],
      ["token.number", { scope: ["constant.numeric", "constant.language"], settings: { foreground: $p.warn } }],
      ["token.function", { scope: ["entity.name.function", "support.function"], settings: { foreground: $p.primary } }],
      ["token.type", { scope: ["entity.name.type", "entity.name.class", "support.type"], settings: { foreground: $a[6] } }],
      ["token.variable", { scope: ["variable"], settings: { foreground: $p.text } }],
      ["token.invalid", { scope: ["invalid"], settings: { foreground: $p.bad } }]
    ] | map(.[0] as $s | .[1] | .settings.foreground = c::slot($tweaks; $s; .settings.foreground)))
  }
