# rex-nix

A flake-free Nix package for [Rex](https://superlogical.com). It installs the official prebuilt binaries from the [stable channel](https://pkgs.superlogical.com/rex/nix/stable.tar.gz).

## Build or install

From this repository, with `<nixpkgs>` available on `NIX_PATH`:

```sh
nix-build
./result/bin/rex --help
nix-env -if .
```

Supported platforms: `x86_64-linux`, `aarch64-linux`, and `aarch64-darwin` (Apple silicon).

The package includes the `rex-open` alias, Rex terminfo entries, and the upstream SSH guard at `share/rex/ssh_config.d/50-rex.conf`. It does not configure SSH or install a Rex service. Review the guard before adding it to your SSH configuration: its `Match exec` rule runs a local command.

## Use as an overlay

In your NixOS or standalone Home Manager configuration:

```nix
{ lib, pkgs, ... }:
{
  nixpkgs.overlays = [ (import /path/to/rex-nix/overlay.nix) ];
  nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "rex";
  environment.systemPackages = [ pkgs.rex ];
}
```

For Home Manager, use `home.packages` instead of `environment.systemPackages`. If Home Manager uses the system's `pkgs`, set the overlay and license policy in the system configuration. Merge the predicate with any existing unfree package policy.

## Update

```sh
# Requires Bash, curl, tar, and jq
./update.sh
nix-build
```

The updater reads only the release manifest and terminal support files from the upstream tarball. It does not import the upstream flake. The package checks each binary archive against the SHA-256 in `sources.json`.

GitHub Actions checks for updates every six hours and can also run on demand. When release data changes, it builds and runs the install checks on all three supported platforms before committing the update to the default branch. Pull requests build the checked-in release without updating it. Automatic updates trust upstream builds and require the repository and branch rules to allow pushes with `GITHUB_TOKEN`.
