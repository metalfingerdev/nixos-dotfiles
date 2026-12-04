{ ... }:
{
  # omen's prompt theme, one of the bundled ones (ohmyposh.dev/docs/themes). Its icons need a Nerd Font.
  # Merged into the `omen` module; needs `shell`.
  flake.modules.nixos.omen.home-manager.sharedModules = [ {
    programs.oh-my-posh.useTheme = "catppuccin_mocha";
  } ];
}
