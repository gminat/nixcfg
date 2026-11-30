{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
  sshKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMV/7uSAmR0dMbFDC1+10FbSEembAoNgRWAjHDmFoBNf gabriel@minatel.dev"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKoIJOXJxo8qvxwGL/c2IFvNgNlXEI6564fcwVYAJhfE gabriel@minatel.dev"
    "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBOaQl+6c95Y1pDqRwLU1c4jQVcJ6cuI5woLcJuqV8YhTtTe2cqLbfkZhWcs7DfiTA7C4SG35Op1Hde0tkIf0Bh8="
  ];
  address = config.flake.serverAddress;
in
{
  flake.serverAddress = {
    ipv4 = "158.69.26.57";
    ipv6 = "2607:5300:60:7f39::1";
  };

  flake.modules.nixos.server-disks =
    { ... }:
    let
      part = n: "/dev/disk/by-partlabel/disk-nvme${toString n}-root";
      btrfsOpts = [
        "compress=zstd"
        "noatime"
        "device=${part 0}"
        "device=${part 1}"
        "x-systemd.requires=${part 0}"
        "x-systemd.requires=${part 1}"
      ];
      subvol = mountpoint: {
        inherit mountpoint;
        mountOptions = btrfsOpts;
      };
      disk = device: esp: root: {
        type = "disk";
        inherit device;
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "1G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = esp;
                mountOptions = [
                  "umask=0077"
                  "nofail"
                ];
              };
            };
            root = {
              size = "100%";
            }
            // root;
          };
        };
      };
    in
    {
      disko.devices.disk = {
        nvme0 = disk "/dev/disk/by-id/nvme-SAMSUNG_MZVL2512HCJQ-00B07_S63CNX0Y909484" "/boot" { };
        nvme1 = disk "/dev/disk/by-id/nvme-SAMSUNG_MZVL2512HCJQ-00B07_S63CNX0YA00788" "/boot-fallback" {
          content = {
            type = "btrfs";
            extraArgs = [
              "-f"
              "-d"
              "raid1"
              "-m"
              "raid1"
              (part 0)
            ];
            subvolumes = {
              "@root" = subvol "/";
              "@nix" = subvol "/nix";
              "@home" = subvol "/home";
              "@log" = subvol "/var/log";
            };
          };
        };
      };

      services.btrfs.autoScrub = {
        enable = true;
        fileSystems = [ "/" ];
      };

      boot.initrd.systemd.emergencyAccess = true;

      boot.loader.grub = {
        enable = true;
        efiSupport = true;
        efiInstallAsRemovable = true;
        mirroredBoots = [
          {
            devices = [ "nodev" ];
            path = "/boot";
          }
          {
            devices = [ "nodev" ];
            path = "/boot-fallback";
          }
        ];
        configurationLimit = 10;
      };
      boot.loader.efi.canTouchEfiVariables = false;
    };

  flake.modules.nixos.server-host =
    { pkgs, ... }:
    {
      imports = [ ./_server/hardware-configuration.nix ];

      nixpkgs.hostPlatform = "x86_64-linux";
      networking.hostName = "caritas";
      system.stateVersion = "26.05";
      time.timeZone = "UTC";

      networking.useDHCP = false;
      networking.useNetworkd = true;
      systemd.network.networks."10-wan" = {
        matchConfig.MACAddress = "34:5a:60:01:5c:6c";
        address = [
          "${address.ipv4}/24"
          "${address.ipv6}/64"
        ];
        routes = [
          { Gateway = "158.69.26.254"; }
          {
            Gateway = "2607:5300:60:7fff:ff:ff:ff:ff";
            GatewayOnLink = true;
          }
        ];
        dns = [
          "213.186.33.99"
          "1.1.1.1"
          "2606:4700:4700::1111"
        ];
        networkConfig.IPv6AcceptRA = false;
        linkConfig.RequiredForOnline = "routable";
      };
      services.resolved.enable = true;

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "prohibit-password";
        };
      };

      users.users.root.openssh.authorizedKeys.keys = sshKeys;
      users.users.gabriel = {
        isNormalUser = true;
        extraGroups = [ "wheel" ];
        shell = pkgs.nushell;
        openssh.authorizedKeys.keys = sshKeys;
      };
      security.sudo.wheelNeedsPassword = false;
      environment.shells = [ pkgs.nushell ];

      nix.settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        trusted-users = [
          "root"
          "@wheel"
        ];
        auto-optimise-store = true;
      };
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };

      environment.systemPackages = with pkgs; [
        git
        jujutsu
        helix
        nushell
        htop
        tmux
      ];
    };

  flake.nixosConfigurations.server = inputs.nixpkgs-stable.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = [
      inputs.disko.nixosModules.disko
      nixos.server-disks
      nixos.server-host
      nixos.vaultwarden
      nixos.headscale
      nixos.tailscale-exit-node
      nixos.stalwart
    ];
  };
}
