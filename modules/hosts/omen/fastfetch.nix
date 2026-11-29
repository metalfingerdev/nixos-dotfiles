{ ... }:
{
  # omen's fastfetch logo, shown in kitty (assets/README.md says where the picture comes from). From the store,
  # so it works wherever the repo is checked out. Another logo: set
  # programs.fastfetch.settings.logo.source to a path (a plain string isn't copied into the store, so it can
  # be a live file). Merged into the `omen` module; needs `fastfetch`.
  flake.modules.nixos.omen.home-manager.sharedModules = [ {
    programs.fastfetch.settings.logo = {
      type = "kitty-icat";
      source = "${../../../assets/fastfetch/logo.gif}";
      width = 60;
      height = 20;
      padding = { top = 1; left = 0; };
    };
  } ];
}
