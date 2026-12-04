{ ... }:
{
  # My account and git identity, for my machines only (omen, home). Kept apart from the shared git
  # feature: identity is per person. Someone new copies modules/users/changeme.
  flake.modules.nixos.admin = {
    users.users.admin = {
      isNormalUser = true;
      description = "admin";
      extraGroups = [ "networkmanager" "wheel" ];
    };
    home-manager.users.admin = {
      home.stateVersion = "26.05";
      programs.git.settings.user = {
        name = "metalfingerdev";
        email = "prajwalpal@protonmail.com";
      };
    };
  };
}
