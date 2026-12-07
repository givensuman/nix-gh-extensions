![nix-gh-extensions logo](./assets/logo.png)

# nix-gh-extensions

## Installation

Add the flake as an input:

```nix
inputs.gh-extensions.url = "github:givensuman/nix-gh-extensions";
```

## Usage

### Home Manager

The module passes the extensions to `programs.gh.extensions`, so `programs.gh` must be enabled too. It does not add the overlay, so take the packages from this flake's `packages` output. Here `gh-extensions` is the flake input, passed to your module through `extraSpecialArgs`. There is no NixOS module, because installing a package system-wide does not register it as a `gh` extension.

```nix
{ pkgs, gh-extensions, ... }:
{
  imports = [ gh-extensions.homeModules.default ];

  programs.gh.enable = true;
  programs.gh-extensions = {
    enable = true;
    plugins = with gh-extensions.packages.${pkgs.stdenv.hostPlatform.system}; [
      gh-package
      gh-readme
      gh-tag
    ];
  };
}
```

### Overlay

`overlays.default` provides every extension as `pkgs.gh-extensions.<name>`. These are built with your nixpkgs, which must have a recent enough Go.

### Run without installing

```bash
nix run github:givensuman/nix-gh-extensions#gh-readme -- --help
```

### Extensions

| Package | Source |
| --- | --- |
| `gh-package` | [givensuman/gh-package](https://github.com/givensuman/gh-package) |
| `gh-readme` | [givensuman/gh-readme](https://github.com/givensuman/gh-readme) |
| `gh-tag` | [givensuman/gh-tag](https://github.com/givensuman/gh-tag) |

## License

[MIT](./LICENSE)
