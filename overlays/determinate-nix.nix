{ inputs, ... }:
final: prev:
let
  # nix-src pins pkgs.boost189, removed from nixpkgs; 1.90 is the closest before the 1.91 boost.url regression
  detsys = inputs.determinate-nix.overlays.internal (final // { boost189 = final.boost190; }) prev;
  # cargo 1.100 moved build-script output to build/<pkg>/<hash>/out; nix-src's wasmtime still copies from build/<pkg>-<hash>/out
  # shortcut: drop once nix-src fixes packaging/wasmtime.nix
  components = detsys.nixComponents2.overrideScope (
    _: _: {
      wasmtime = detsys.nixDependencies2.wasmtime.overrideAttrs (old: {
        postInstall =
          builtins.replaceStrings [ "wasmtime-c-api-impl-*/out" ] [ "wasmtime-c-api-impl/*/out" ]
            old.postInstall;
      });
    }
  );
in
{
  # Built on this pkgs instance (no second nixpkgs eval); does not replace `nix`
  determinate-nix = components.nix-cli;
}
