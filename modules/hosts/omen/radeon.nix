{ ... }:
{
  # Electron apps on the Radeon only. Their GPU process opens every GPU it finds, and holding the offloaded
  # GeForce kept it powered on with nothing to draw (power/runtime_status "active"): wrapped, their graphics
  # libraries see only the Radeon. Apps started from their terminals inherit this, so `nvidia-offload`
  # there gets the Radeon too. An overlay, so the vscode and antigravity features (which add the keyring
  # flag on top) wrap these. Applies where VS Code / Antigravity are on.
  flake.modules.nixos.omen.nixpkgs.overlays = [
    (final: prev:
      let
        radeonOnly = pkg: bin: prev.symlinkJoin {
          inherit (pkg) pname version;
          paths = [ pkg ];
          meta.mainProgram = bin;
          nativeBuildInputs = [ prev.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/${bin} \
              --set __EGL_VENDOR_LIBRARY_FILENAMES /run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json \
              --set __GLX_VENDOR_LIBRARY_NAME mesa \
              --set VK_DRIVER_FILES /run/opengl-driver/share/vulkan/icd.d/radeon_icd.x86_64.json
          '';
        };
      in
      {
        vscode-fhs = radeonOnly prev.vscode-fhs "code";
        antigravity-ide = radeonOnly prev.antigravity-ide "antigravity-ide";
      })
  ];
}
