import "colour" as c;
# The boot splash's look (splash.nix builds it into the boot image, from the build's default theme only:
# the boot image can't follow a live switch). A logo of the theme's own ("./logo.png") or "": the snowflake.
{ background: c::slot($tweaks; "background"; .surface), accent: c::slot($tweaks; "accent"; .primary),
  text: c::slot($tweaks; "text"; .text), logo: c::slot($tweaks; "logo"; "") }
