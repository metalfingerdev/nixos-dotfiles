import "colour" as c;
# The lock screen's, the login screen's and the profile picture under a theme ("" = the island's own),
# merged into the island's settings only when the theme changes, so a picture picked since stays.
def s($k): c::slot($tweaks; $k; "");
{ lock: { image: s("lock"), greeterImage: s("greeter"), avatar: s("avatar") } }
