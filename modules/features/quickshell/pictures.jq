import "colour" as c;
# The lock screen's, the login screen's and the profile picture: the tokens' pictures (lock and login default
# to the wallpaper), each overridable by its slot; as the island's settings keys, like theme.jq.
{ "lock.image": ["lock", $tokens.pictures.lock], "lock.greeterImage": ["greeter", $tokens.pictures.greeter],
  "lock.avatar": ["avatar", $tokens.pictures.avatar] }
| { values: map_values(c::slot($tweaks; .[0]; .[1])), slots: map_values("pictures.\(.[0])") }
