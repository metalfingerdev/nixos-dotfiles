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
# libadwaita's named colours from a palette, [name, colour] pairs (gtk3.jq through adw-gtk3, gtk4.jq)
def adw:
  . as $p
  | [ ["window_bg_color", $p.surface], ["window_fg_color", $p.text],
      ["view_bg_color", $p.container], ["view_fg_color", $p.text],
      ["headerbar_bg_color", $p.container], ["headerbar_fg_color", $p.text],
      ["headerbar_border_color", $p.outline], ["headerbar_backdrop_color", $p.surface],
      ["sidebar_bg_color", $p.container], ["sidebar_fg_color", $p.text],
      ["card_bg_color", $p.high], ["card_fg_color", $p.text],
      ["popover_bg_color", $p.high], ["popover_fg_color", $p.text],
      ["dialog_bg_color", $p.container], ["dialog_fg_color", $p.text],
      ["accent_bg_color", $p.primary], ["accent_fg_color", $p.onPrimary], ["accent_color", $p.primary],
      ["destructive_bg_color", $p.bad], ["destructive_fg_color", $p.surface], ["destructive_color", $p.bad],
      ["success_bg_color", $p.good], ["success_fg_color", $p.surface], ["success_color", $p.good],
      ["warning_bg_color", $p.warn], ["warning_fg_color", $p.surface], ["warning_color", $p.warn],
      ["error_bg_color", $p.bad], ["error_fg_color", $p.surface], ["error_color", $p.bad] ];
# A theme's tweak for one slot of a target, else the filter's own default (docs/adr/0003).
def slot($t; $k; $default): $t[$k] // $default;
# A tweak or role override, resolved against palette $p: "#rrggbb" (lowercased), "@role" (that role of $p),
# or "mix(a,b,t)" of two such values, t from 0 to 1. Nothing else: $where names the theme/app/slot in errors.
# (Top-level helpers, not nested defs: jq 1.8 miscompiles nested recursive defs that read the outer
# function's parameters once they are called from another module.)
def _trim: sub("^\\s+"; "") | sub("\\s+$"; "");
def _args:   # mix's three arguments, split on its top-level commas
  explode
  | reduce .[] as $ch ({d: 0, cur: [], out: []};
      if $ch == 40 then .d += 1 | .cur += [$ch]
      elif $ch == 41 then .d -= 1 | .cur += [$ch]
      elif $ch == 44 and .d == 0 then .out += [.cur | implode] | .cur = []
      else .cur += [$ch] end)
  | .out + [.cur | implode];
def _value($p; $where):
  _trim
  | if test("^#[0-9a-fA-F]{6}$") then ascii_downcase
    elif test("^@[A-Za-z]+$") then
      .[1:] as $r
      | ($p[$r] // error("\($where): no role \"\($r)\""))
      | if type == "string" and test("^#[0-9a-fA-F]{6}$") then ascii_downcase
        else error("\($where): role \"\($r)\" is not a colour") end
    elif test("^mix\\(.*\\)$") then
      (.[4:-1] | _args) as $a
      | if ($a | length) != 3 then error("\($where): mix takes 3 arguments, got \($a | length)") else
          ($a[2] | _trim | tonumber? // null) as $t
          | if $t == null or $t < 0 or $t > 1 then error("\($where): mix's t must be a number from 0 to 1, got \"\($a[2] | _trim)\"")
            else ($a[1] | _value($p; $where)) as $b | $a[0] | _value($p; $where) | mix($b; $t) end
        end
    else error("\($where): \"\(.)\" is not a colour (#rrggbb, @role or mix(a,b,t))") end;
def value($p; $where): if type == "string" then _value($p; $where) else error("\($where): \(tojson) is not a string") end;
