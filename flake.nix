{
  description = "NixOS system configuration";

  # The other inputs are pinned with tack, in `.tack/pins.toml`
  inputs = {
    # A local path, which tack can only use with `--impure`
    neovim.url = "path:/home/melker/.config/nvim";
  };

  outputs =
    { neovim, ... }:
    let
      inputs = import ./.tack // { inherit neovim; };
      inherit (inputs) nixpkgs home-manager;
      overlays = import ./overlays { inherit inputs; };
      specialArgs = {
        inherit
          inputs
          overlays
          username
          rootPath
          ;
      };
      system = "x86_64-linux";
      username = "melker";
      rootPath = "/home/melker/.config/nixos";

      # The keys double as hostnames, which are used in `trusted-substituters`
      # in nix-serve
      hosts = {
        thinkpad-nixos = [
          ./features/core.nix
          ./features/laptop.nix
          ./packages
        ];

        beauty = [
          ./features/core.nix
          ./features/gpu/nvidia.nix
          ./features/ssh.nix
          ./packages
        ];

        framework13-df = [
          ./features/core.nix
          ./packages
          ./hosts/framework13-df/packages
        ];
      };

      mkNixosConfigs =
        hosts:
        builtins.mapAttrs (
          hostname: modules:
          nixpkgs.lib.nixosSystem {
            specialArgs = specialArgs // {
              inherit hostname;
              hostnames = builtins.attrNames hosts;
            };
            inherit modules;
          }
        ) hosts;
    in
    {
      # NixOS
      nixosConfigurations = mkNixosConfigs hosts;

      # Home Manager
      homeConfigurations =
        let
          config = hostname: {
            pkgs = nixpkgs.legacyPackages.${system};
            extraSpecialArgs = specialArgs // {
              inherit hostname;
              hostnames = builtins.attrNames hosts;
            };
          };
        in
        {
          "${username}@thinkpad-nixos" = home-manager.lib.homeManagerConfiguration (
            config "thinkpad-nixos"
            // {
              modules = [
                ./home
                ./home/dux
                ./home/vicinae.nix
              ];
            }
          );

          "${username}@beauty" = home-manager.lib.homeManagerConfiguration (
            config "beauty"
            // {
              modules = [
                ./home
                ./home/dux
                ./home/vicinae.nix
              ];
            }
          );

          "${username}@framework13-df" = home-manager.lib.homeManagerConfiguration (
            config "framework13-df"
            // {
              modules = [
                ./home
                ./hosts/framework13-df/home
              ];
            }
          );
        };
    };
}
