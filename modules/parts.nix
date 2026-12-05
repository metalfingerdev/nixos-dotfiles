{ lib, moduleLocation, ... }:
{
  # flake-parts' flake.modules (extras/modules.nix) plus a key, so importing a module twice loads it once
  # -> a module can import what it needs instead of a "needs X" comment
  options.flake.modules = lib.mkOption {
    type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.deferredModule);
    apply = lib.mapAttrs (class: lib.mapAttrs (name: module: { ... }: {
      key = "modules.${class}.${name}";
      _class = class;
      _file = "${toString moduleLocation}#modules.${class}.${name}";
      imports = [ module ];
    }));
  };
  # one helper per file in modules/lib, merged
  options.flake.lib = lib.mkOption { type = lib.types.lazyAttrsOf lib.types.raw; default = { }; };
  config.systems = [ "x86_64-linux" ];
}
