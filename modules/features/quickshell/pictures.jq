# The lock screen's, the login screen's and the profile picture a theme names, as the island's settings keys,
# like theme.jq. A lock picture it doesn't name is its wallpaper (the island's default for an empty one).
{ "lock.image": "lock", "lock.greeterImage": "greeter", "lock.avatar": "avatar" } as $keys
| [$keys | to_entries[] | select(($tweaks[.value] // "") != "")] as $set
| { values: ($set | map({(.key): $tweaks[.value]}) | add // {}),
    slots: ($set | map({(.key): "pictures.\(.value)"}) | add // {}) }
