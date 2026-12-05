# Colour helpers for the theme targets' filters. A colour is "#rrggbb".
def bare: ltrimstr("#");
def channels: bare | [.[0:2], .[2:4], .[4:6]]
  | map(ascii_downcase | explode | map(if . >= 97 then . - 87 else . - 48 end) | .[0] * 16 + .[1]);
def tohex: map(if . < 0 then 0 elif . > 255 then 255 else round end)
  | map("0123456789abcdef"[(. / 16 | floor):(. / 16 | floor) + 1] + "0123456789abcdef"[(. % 16):(. % 16) + 1])
  | "#" + join("");
# "r,g,b", for apps that want decimal channels
def rgb: channels | map(tostring) | join(",");
# t of the way from this colour to $other
def mix($other; $t): [channels, ($other | channels)] | transpose | map(.[0] * (1 - $t) + .[1] * $t) | tohex;
# The 16 terminal colours from a palette, so every tool that draws with ANSI names follows the theme:
# black/white from its surfaces and text, red/green/yellow/blue from bad/good/warn/primary, magenta and cyan
# between primary and its neighbours. Brights lean towards the text.
def ansi:
  . as $p
  | [ (if $p.dark then $p.high else $p.text end), $p.bad, $p.good, $p.warn, $p.primary,
      ($p.primary | mix($p.bad; 0.5)), ($p.primary | mix($p.good; 0.5)),
      (if $p.dark then $p.dim else $p.highest end) ]
  | . + (map(mix(if $p.dark then $p.text else $p.surface end; 0.25)) | .[0] = $p.outline | .[7] = (if $p.dark then $p.text else $p.surface end));
