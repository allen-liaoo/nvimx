{
  description = "Project-based, modular Neovim configuration via NixVim.";
  inputs = {
    nixvim = {
      url = "github:nix-community/nixvim";
    };
    winresize = {
      url = "github:pogyomo/winresize.nvim";
      flake = false;
    };
    coil-nvim = {
      url = "github:allen-liaoo/coil.nvim";
      inputs.nixvim.follows = "nixvim";
      inputs.nixpkgs.follows = "nixvim/nixpkgs";
    };
  };

  outputs = { self, nixvim, ... }@inputs: let
    nixpkgs = nixvim.inputs.nixpkgs;
    nixvimModules = import ./presets.nix;
    forAllSystems = with nixpkgs.lib; genAttrs platforms.all;
    pkgsOf = system: import nixpkgs { inherit system; config.allowUnfree = true; };
    moduleArgs = system: (
      let 
        pkgs = pkgsOf system;
      in {
        inherit nixvim system inputs;
        inherit (pkgs) stdenv;
      }
    );
  in {
    inherit nixvimModules;
    makeNvimxWithModule = system: m:
      nixvim.legacyPackages.${system}.makeNixvimWithModule {
        pkgs = pkgsOf system;
        module = [
          m
          (import ./nvimx)
          inputs.coil-nvim.nixvimModules.default
          { _module.args = moduleArgs system; }
        ];
      };
    
    apps = forAllSystems (system: nixpkgs.lib.mapAttrs (_: pkg: {
        type = "app";
        program = "${pkg}/bin/nvim";
      }) self.packages.${system});

    packages = forAllSystems (system: 
      nixpkgs.lib.mapAttrs (_: self.makeNvimxWithModule system) nixvimModules);

    devShells = forAllSystems (system: let
      pkgs = pkgsOf system;
    in {
      default = pkgs.mkShell (let
        nixvimModule = {
          nvimx.preset.nix.enable = true;
          nvimx.preset.nix.nixd = { # enable lsp to lookup of nixvim options
            nixpkgsName = "nixpkgs";
            flakeInputs.nixvim = "nixvimConfigurations.${system}.default";
          };
          plugins.coil.thumbnails.enable = true;
        };
        nixvimPkg = self.makeNvimxWithModule system nixvimModule;
        nvimx-update = pkgs.callPackage ./pkgs/nvimx-update.nix { };
      in {
        packages = [ nixvimPkg nvimx-update ];
      });
    });
  };
}
