{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      forAllSystems =
        function:
        nixpkgs.lib.genAttrs [
          "x86_64-linux"
          "aarch64-linux"
        ] (system: function nixpkgs.legacyPackages.${system});
    in
    {
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          nativeBuildInputs = with pkgs; [
            just
            alejandra

            odin
            ols
            zig
            zls
            clang
            glibc.dev
          ];

          NIX_CFLAGS_COMPILE = "-isystem ${pkgs.glibc.dev}/include";
          CPATH = "${pkgs.glibc.dev}/include";
        };
      });
    };
}
