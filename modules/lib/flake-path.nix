{ lib, ... }:
{
  # the checkout as ~/…, from a NixOS config: shorter in aliases and prompts
  flake.lib.flakePath = config:
    let homes = map (u: u.home) (lib.filter (u: u.isNormalUser) (lib.attrValues config.users.users));
    in lib.replaceStrings ([ "\${HOME}" ] ++ homes) ([ "~" ] ++ map (_: "~") homes)
      config.environment.sessionVariables.NIXOS_FLAKE;
}
