{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Ollama (CUDA) dùng nixpkgs riêng: CUDA là unfree nên cache.nixos.org không
    # build sẵn, mỗi lần nixpkgs đổi là phải tự compile CUDA rất lâu.
    # `make update` BỎ QUA input này; cập nhật ollama riêng: `make update-ollama`.
    nixpkgs-ollama.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    nixgl = {
      url = "github:nix-community/nixGL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Bí mật mã hoá trong git → /run/secrets (hosts/nixos/secrets.nix)
    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # nix-flatpak.url = "github:gmodena/nix-flatpak";
  };

  outputs = { nixpkgs, home-manager, nix-darwin, nixgl, ... }@inputs:
  let
    # 1. Load constants của Ubuntu ở đây
    constants = import ./hosts/ubuntu/constants.nix;
  in {
    # Ubuntu
    homeConfigurations."${constants.username}@${constants.hostname}" =
      home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
        extraSpecialArgs = { inherit inputs nixgl constants; };
        modules = [
          ./hosts/ubuntu/home.nix
        ];
      };

    # NixOS
    nixosConfigurations."nixos" =
      nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/nixos/system.nix
        ];
      };

    # macOS
    darwinConfigurations."macos" =
      nix-darwin.lib.darwinSystem {
        specialArgs = { inherit inputs; };
        modules = [
          home-manager.darwinModules.home-manager
          ./hosts/macos/darwin.nix
        ];
      };
  };
}
