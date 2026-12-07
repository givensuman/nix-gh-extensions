{
  self,
  nixpkgs,
  pkgs,
}:
let
  inherit (pkgs) lib;

  extensions = lib.attrValues pkgs.gh-extensions;

  # Home Manager is not an input, so this declares the one option the module sets
  home =
    (lib.evalModules {
      modules = [
        self.homeModules.default
        {
          options.programs.gh.extensions = lib.mkOption {
            type = lib.types.listOf lib.types.package;
            default = [ ];
          };
          config.programs.gh-extensions = {
            enable = true;
            plugins = extensions;
          };
        }
      ];
    }).config;
in
{
  # Each binary must start. Those that have a --version flag must report the
  # packaged version.
  run = pkgs.runCommand "gh-extensions-run" { } ''
    export HOME=$TMPDIR
    ${lib.concatMapStrings (extension: ''
      echo "running ${extension.pname}"
      # Home Manager looks for the binary here
      binary=${extension}/bin/${extension.pname}
      test -x "$binary"
      "$binary" --help > help.txt
      if grep -q -- '--version' help.txt; then
        "$binary" --version | grep -F -- '${extension.version}'
      fi
    '') extensions}
    touch $out
  '';

  home-module =
    assert home.programs.gh.extensions == extensions;
    pkgs.runCommand "gh-extensions-home-module" { } "touch $out";

  # A removed extension must not leave a hash behind
  vendor-hashes =
    assert lib.attrNames (lib.importJSON ./vendor-hashes.json) == lib.attrNames pkgs.gh-extensions;
    pkgs.runCommand "gh-extensions-vendor-hashes" { } "touch $out";
}
