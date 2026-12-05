{
  # cf-tool: parse, test and submit Codeforces problems from the terminal (github.com/xalanq/cf-tool).
  # Set up as its README says, with `cf config` (login, code template, editor). That writes ~/.cf/config
  # itself, so no credentials end up here in the world-readable store.
  flake.modules.nixos.codeforces = { pkgs, ... }: {
    environment.systemPackages = [ pkgs.cf-tool ];
  };
}
