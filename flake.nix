{
  description = "Development environment";

  inputs = {
    systems.url = "github:nix-systems/default";
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    {
      self,
      nixpkgs,
      systems,
    }:

    let
      inherit (nixpkgs) lib;

      eachSystem = lib.flip lib.mapAttrs (
        lib.genAttrs (import systems) (system: nixpkgs.legacyPackages.${system})
      );

      package = pkgs: pkgs.callPackage ./package.nix { version = self.shortRev or "latest"; };
    in

    {
      overlays.default = final: prev: {
        vimPlugins = prev.vimPlugins.extend (_: _: { deja-view-nvim = package final; });
      };

      packages = eachSystem (
        _: pkgs: rec {
          default = deja-view-nvim;
          deja-view-nvim = package pkgs;
        }
      );

      devShells = eachSystem (
        system: pkgs:
        let
          default = pkgs.mkShell {
            packages = [
              pkgs.just
              pkgs.lua-language-server
              pkgs.luajitPackages.luacheck
              pkgs.luajitPackages.vusted
              pkgs.nixfmt
              pkgs.prettier
              pkgs.stylua
              pkgs.treefmt
            ];
          };
        in
        {
          inherit default;

          ci = pkgs.mkShell {
            inputsFrom = [ default ];
            packages = [ pkgs.neovim ];
          };
        }
      );
    };
}
