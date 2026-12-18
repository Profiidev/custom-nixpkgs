{ inputs, ... }:
final: prev:
let
  # nix-src pins pkgs.boost189, removed from nixpkgs; 1.90 is the closest before the 1.91 boost.url regression
  detsys = inputs.determinate-nix.overlays.internal (final // { boost189 = final.boost190; }) prev;
in
{
  # Built on this pkgs instance (no second nixpkgs eval); does not replace `nix`
  determinate-nix = detsys.nixComponents2.nix-cli;
}
