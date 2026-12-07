{
  description = "a nix flake for deriving some github cli extensions";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = lib.genAttrs systems;

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };

      # nvfetcher does not compute these, so update.sh does
      vendorHashes = lib.importJSON ./vendor-hashes.json;
    in
    {
      overlays.default = final: _prev: {
        gh-extensions =
          let
            # Not callPackage: it would add override and overrideDerivation
            # to the set, and those are not extensions.
            sources = import ./_sources/generated.nix {
              inherit (final)
                fetchgit
                fetchurl
                fetchFromGitHub
                dockerTools
                ;
            };
          in
          lib.mapAttrs (
            name: source:
            final.buildGoModule rec {
              inherit (source) pname src;
              # Sources that track commits have a date, which reads better than a hash.
              version = if source ? date then "unstable-${source.date}" else source.version;

              # A new extension has no hash until update.sh has run
              vendorHash = vendorHashes.${name} or lib.fakeHash;

              ldflags = [
                "-s"
                "-w"
                "-X github.com/givensuman/${pname}/cmd.version=${version}"
              ];

              meta = {
                homepage = "https://github.com/givensuman/${pname}";
                license = lib.licenses.mit;
                mainProgram = pname;
              };
            }
          ) sources;
      };

      packages = forAllSystems (system: (pkgsFor system).gh-extensions);

      # Home Manager is what registers extensions with gh. There is no NixOS
      # module, because installing a package system-wide does not register it.
      homeModules.default =
        { config, ... }:
        let
          cfg = config.programs.gh-extensions;
        in
        {
          options.programs.gh-extensions = {
            enable = lib.mkEnableOption "gh extensions from nix-gh-extensions";
            plugins = lib.mkOption {
              type = lib.types.listOf lib.types.package;
              default = [ ];
              description = "List of gh extension packages to install.";
            };
          };

          config = lib.mkIf cfg.enable {
            programs.gh.extensions = cfg.plugins;
          };
        };

      checks = forAllSystems (
        system:
        import ./checks.nix {
          inherit self nixpkgs;
          pkgs = pkgsFor system;
        }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              jq
              just
              nvfetcher
            ];
          };
        }
      );
    };
}
