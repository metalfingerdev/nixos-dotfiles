import "colour" as c;
# The login screen's share of the theme (greeter/shell.qml in the quickshell repo; docs/theming-contract.md):
# its accent and red (slots primary, onPrimary, bad), the whole palette, the UI font, its material
# (tokens.surfaces.greeter), the motion, and the cursor its start script hands cage.
{ primary: c::slot($tweaks; "primary"; .primary), onPrimary: c::slot($tweaks; "onPrimary"; .onPrimary),
  bad: c::slot($tweaks; "bad"; .bad),
  palette: (. | with_entries(select(.key != "label"))),
  font: $tokens.type.ui,
  material: $tokens.surfaces.greeter,
  motion: $tokens.motion,
  cursor: $tokens.cursor }
