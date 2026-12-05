{ lib, ... }:
{
  # the checkout as ~/…, from a home-manager config: shorter in aliases, prompts and deny rules
  flake.lib.flakePath = config:
    lib.replaceStrings [ config.home.homeDirectory ] [ "~" ] config.home.sessionVariables.NIXOS_FLAKE;
}
