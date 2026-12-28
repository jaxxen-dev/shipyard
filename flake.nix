/* SPDX-License-Identifier: MIT
 * Copyright (C) 2026 Jaxxen
 */

{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixos-hardware = {
      url = "github:nixos/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-eac.url = "github:jaxxen-dev/nixos-eac";
    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
    age-plugin-fido2-rk = {
      url = "github:nixipi/age-plugin-fido2-rk";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim.url = "github:nix-community/nixvim";
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    reticle = {
      url = "github:jaxxen-dev/reticle";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-awscli2 = {
      url = "github:nixipi/nix-awscli2";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = {
    nixpkgs,
    nixos-hardware,
    disko,
    lanzaboote,
    nixos-eac,
    impermanence,
    sops-nix,
    home-manager,
    plasma-manager,
    age-plugin-fido2-rk,
    nixvim,
    llm-agents,
    reticle,
    nix-awscli2,
    ...
  }:
  let
    system = "x86_64-linux";
    overlays = [
      llm-agents.overlays.shared-nixpkgs
      age-plugin-fido2-rk.overlays.default
      reticle.overlays.default
      nix-awscli2.overlays.default
    ];
    pkgs = import nixpkgs { inherit system overlays; };
    inherit (nixpkgs) lib;
    host = name: modules: lib.nixosSystem {
      inherit system;
      modules = [
        disko.nixosModules.disko
        lanzaboote.nixosModules.lanzaboote
        nixos-eac.nixosModules.default
        impermanence.nixosModules.impermanence
        sops-nix.nixosModules.sops
        home-manager.nixosModules.home-manager
        ./disks.nix
        ./${name}/hardware-configuration.nix
        ./${name}/configuration.nix
        {
          nixpkgs.overlays = overlays;
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "hm-bak";
            sharedModules = [
              nixvim.homeModules.nixvim
              plasma-manager.homeModules.plasma-manager
            ];
            users.jaxxen = import ./jaxxen/home.nix;
          };
        }
      ] ++ modules;
    };
  in {
    nixosConfigurations = {
      galleon = host "galleon" [ ];
      qajaq = host "qajaq" [
        "${nixos-hardware}/common/cpu/intel/tiger-lake"
        nixos-hardware.nixosModules.common-pc-laptop
        nixos-hardware.nixosModules.common-pc-ssd
      ];
    };
    devShells.${system}.default = import ./shell.nix {
      inherit pkgs;
      nixvim = nixvim.legacyPackages.${system}.makeNixvimWithModule {
        module = { ... }: {
          imports = [ ./jaxxen/nixvim.nix ];
        };
      };
    };
  };
}
