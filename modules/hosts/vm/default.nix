{ inputs, self, ... }:
{
  # vm: a VMware guest to try the desktop in; its VMware workarounds are the `vmware` driver.
  flake.nixosConfigurations.vm = inputs.nixpkgs.lib.nixosSystem {
    modules = with self.modules.nixos; [
      vm
      admin
      greeter
      vmware
      zram
      development
      desktop
      terminal
      apps
    ];
  };
}
