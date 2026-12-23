{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    tyr.url = "github:iogamaster/tyr";
  };

  outputs =
    { nixpkgs, tyr, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            alejandra # Nix Formatter

            # Odin stuff
            odin
            ols

            # C dep compilation (cross too)
            zig
            clang
            glibc.dev
            libcxx
            xwin

            # Luau example utils
            luau
            luau-lsp
          ];

          NIX_CFLAGS_COMPILE = "-isystem ${pkgs.glibc.dev}/include";
          CPATH = "${pkgs.glibc.dev}/include";
          ODIN_ROOT = tyr.lib.mkOdinRoot pkgs;

          shellHook = ''
            export WINSDK="$PWD/.tyr/winsdk"
            odin build build.odin -file
          '';
        };
      });
    };
}
