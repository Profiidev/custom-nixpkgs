{
  description = "Custom Nixpkgs I use in my configurations.";

  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://projects.cache.profidev.io"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "profidev.cachix.org:tg4xEn64UMdvA5jJYT8omo/CQHk8+spLyeGT2YAku70="
    ];
    connect-timeout = 5;
    fallback = true;
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";

    flake-compat = {
      url = "github:NixOS/flake-compat";
      flake = false;
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs = {
        flake-compat.follows = "flake-compat";
        nixpkgs.follows = "nixpkgs";
      };
    };

    flake-utils = {
      url = "github:numtide/flake-utils";
      inputs.systems.follows = "systems";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        pre-commit.follows = "git-hooks";
      };
    };

    positron = {
      url = "github:profiidev/positron/latest";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    proton = {
      url = "github:profiidev/proton/latest";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    hibernation = {
      url = "github:profiidev/hibernation/latest";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    kuiper = {
      url = "github:profiidev/kuiper/latest";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    corona = {
      url = "github:profiidev/corona";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    aurora = {
      url = "github:profiidev/aurora";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        flake-utils.follows = "flake-utils";
      };
    };

    pollen = {
      url = "github:noctalia-dev/pollen";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    determinate-nix = {
      url = "github:DeterminateSystems/nix-src";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        # only used by nix-src's own tests
        nixpkgs-23-11.follows = "nixpkgs";
        nixpkgs-regression.follows = "nixpkgs";
        git-hooks-nix.follows = "git-hooks";
      };
    };
  };

  outputs =
    inputs@{
      flake-utils,
      nixpkgs,
      ...
    }:
    let
      overlay =
        final: prev:
        let
          system = prev.stdenv.hostPlatform.system;

          externalOverlays = [
            inputs.positron.overlays.default
            inputs.hibernation.overlays.default
            inputs.kuiper.overlays.default
            inputs.proton.overlays.default
            inputs.corona.overlays.default
            inputs.aurora.overlays.default
            # pollen flake has no overlay, build its umbriel packages against this nixpkgs
            (
              final: _:
              let
                nixDir = "${inputs.pollen}/packaging/nix";
              in
              {
                pollen-toolkit = final.callPackage "${nixDir}/pollen-toolkit.nix" { };
                umbriel = final.callPackage "${nixDir}/umbriel.nix" {
                  rev = inputs.pollen.shortRev or "unknown";
                };
                xdg-desktop-portal-umbriel = final.callPackage "${nixDir}/xdg-desktop-portal-umbriel.nix" { };
              }
            )
          ];

          localPkgs = prev.lib.optionalAttrs prev.stdenv.hostPlatform.isLinux {
            lzbt =
              (import inputs.lanzaboote {
                inherit system;
                pkgs = prev;
                rust-overlay = inputs.lanzaboote.inputs.rust-overlay;
                crane = inputs.lanzaboote.inputs.crane.mkLib prev;
              }).packages.lzbt;
          };

          externalPkgs = prev.lib.foldl (acc: overlay: acc // (overlay final prev)) { } externalOverlays;
        in
        externalPkgs
        // localPkgs
        // (import ./overlay.nix {
          inherit
            final
            inputs
            ;
          prev = (prev // externalPkgs // localPkgs);
        });

      cudaOverlay =
        _final: prev:
        prev.lib.optionalAttrs (prev.stdenv.hostPlatform.isLinux && prev.stdenv.hostPlatform.isx86_64) (
          let
            opencv4Cuda = prev.opencv4.override { enableCuda = true; };
            frei0rCuda = prev.frei0r.override {
              cudaSupport = true;
              opencv = opencv4Cuda;
            };
            suitesparseCuda = prev.suitesparse.override { enableCuda = true; };
            ceresSolverCuda = prev.ceres-solver.override {
              cudaSupport = true;
              suitesparse = suitesparseCuda;
            };
            whisperCppCuda = prev.whisper-cpp.override { cudaSupport = true; };
          in
          {
            blender = prev.blender.override {
              cudaSupport = true;
              ceres-solver = ceresSolverCuda;
            };
            ollama = prev.ollama-cuda;
            ffmpeg-full = prev.ffmpeg-full.override {
              frei0r = frei0rCuda;
              whisper-cpp = whisperCppCuda;
            };
            pythonPackagesExtensions = (prev.pythonPackagesExtensions or [ ]) ++ [
              (_pfinal: pprev: {
                opencv4 = pprev.opencv4.override { enableCuda = true; };
              })
            ];
            kdePackages = prev.kdePackages.overrideScope (
              _kfinal: kprev: {
                mlt = kprev.mlt.override {
                  cudaSupport = true;
                  frei0r = frei0rCuda;
                  opencv4 = opencv4Cuda;
                };
                kdenlive = kprev.kdenlive.override {
                  frei0r = frei0rCuda;
                };
              }
            );
          }
        );

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in
    (
      flake-utils.lib.eachSystem systems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config = {
              allowUnfree = true;
              allowUnfreePredicate = _: true;
              cudaCapabilities = [
                "8.9"
                "8.6"
              ]; # RTX 40xx + RTX 30xx
            };
            overlays = [
              overlay
              cudaOverlay
            ];
          };

          utils = import ./utils.nix { inherit pkgs; };
          sources = import ./sources.nix { inherit pkgs; };
        in
        {
          packages = builtins.listToAttrs (
            map (pkg: {
              name = pkg;
              value = pkgs.lib.attrByPath (pkgs.lib.splitString "." pkg) null pkgs;
            }) (utils.packageNames ++ utils.overlayNames ++ utils.buildPackageNames)
          );

          sources = sources;
        }
      )
      // {
        overlays = {
          default = overlay;
          cuda = cudaOverlay;
        };

        lanzaboote = inputs.lanzaboote;
        corona = inputs.corona;
        aurora = inputs.aurora;
        pollen = inputs.pollen;
      }
    );
}
