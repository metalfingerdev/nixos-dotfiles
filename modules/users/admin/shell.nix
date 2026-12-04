{ ... }:
{
  # my prompt theme and fastfetch logo, used where shell / fastfetch are on
  flake.modules.nixos.admin.home-manager.users.admin = {
    programs.oh-my-posh.useTheme = "catppuccin_mocha";    # icons need a nerd font
    programs.fastfetch.settings.logo = {
      type = "kitty-icat";
      source = "${../../../assets/fastfetch/logo.gif}";    # assets/README.md for where it's from
      width = 60;
      height = 20;
      padding = { top = 1; left = 0; };
    };
  };
}
