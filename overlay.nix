{
  final,
  prev,
  ...
}:

let
  utils = import ./utils.nix { pkgs = prev; };
  sources = import ./sources.nix { pkgs = prev; };
  isX86Linux = prev.stdenv.hostPlatform.isLinux && prev.stdenv.hostPlatform.isx86_64;

  cudaOverrides =
    if isX86Linux then
      {
        blender = prev.blender.override { cudaSupport = true; };
        ollama = prev.ollama-cuda;
        ffmpeg-full = prev.ffmpeg-full.override { withCudaNVCC = true; };
        obs-studio = prev.obs-studio.override { cudaSupport = true; };
        kdePackages = prev.kdePackages.overrideScope (
          _kfinal: kprev: {
            mlt = kprev.mlt.override { cudaSupport = true; };
          }
        );
        pythonPackagesExtensions = (prev.pythonPackagesExtensions or [ ]) ++ [
          (_pfinal: pprev: {
            opencv4 = pprev.opencv4.override { enableCuda = true; };
          })
        ];
      }
    else
      { };
in
cudaOverrides
// (prev.lib.foldl (acc: pkg: acc // ((import ./overlays/${pkg}.nix) final prev)) { } (
  utils.overlayNames
))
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
