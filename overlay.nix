{
  final,
  prev,
  inputs,
  ...
}:

let
  utils = import ./utils.nix { pkgs = prev; };
  sources = import ./sources.nix { pkgs = prev; };
  # overlays may optionally take `{ inputs, ... }:` before `final: prev:`
  loadOverlay =
    pkg:
    let
      o = import ./overlays/${pkg}.nix;
    in
    if builtins.functionArgs o ? inputs then o { inherit inputs; } else o;
in
(prev.lib.foldl (acc: pkg: acc // ((loadOverlay pkg) final prev)) { } (utils.overlayNames))
// builtins.listToAttrs (
  map (pkg: {
    name = pkg;
    value = final.lib.callPackageWith (
      final
      // {
        inherit
          sources
          ;
      }
    ) ./packages/${pkg}.nix { };
  }) (utils.packageNames)
)
