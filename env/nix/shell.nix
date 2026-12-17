{
  system ? builtins.currentSystem,
}:
# Development shell for nix-starter. Enter it with `nix-shell env/nix/shell.nix`, or let direnv
# load it (.envrc). nixpkgs is pinned with tack in ./.tack: `tack look` shows upstream drift
# and `tack update nixpkgs` moves the pin. Run tack from the host, not from inside this shell.
let
  pins = import ./.tack;
  pkgs = import pins.nixpkgs {
    inherit system;
    config = { };
    overlays = [ ];
  };
in
# Plain tools only, so no C compiler is needed: mkShellNoCC keeps the download small.
pkgs.mkShellNoCC {
  name = "nix-starter";

  packages = with pkgs; [
    just
    jq
  ];

  shellHook = ''
    echo "nix-starter shell: $(just --version), $(jq --version). Run 'just' to see the recipes."
  '';
}
