{ config, inputs, ... }:
let
  nixos = config.flake.modules.nixos;
  sshKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKoIJOXJxo8qvxwGL/c2IFvNgNlXEI6564fcwVYAJhfE gabriel@minatel.dev"
    "ecdsa-sha2-nistp256 AAAAE2VjZHNhLXNoYTItbmlzdHAyNTYAAAAIbmlzdHAyNTYAAABBBOaQl+6c95Y1pDqRwLU1c4jQVcJ6cuI5woLcJuqV8YhTtTe2cqLbfkZhWcs7DfiTA7C4SG35Op1Hde0tkIf0Bh8="
    "ssh-mldsa44-ed25519@openssh.com AAAAH3NzaC1tbGRzYTQ0LWVkMjU1MTlAb3BlbnNzaC5jb20AAAVAVtTLOTR84wZxPc/GXgmaqUGHolxYILBcxR4Yk9Ex0WKzAk6nCN2qWx81QzMOkGCSJNpEG8I3ndeDrXmXt8FQ3LjRwNXbRP1nD3pZSz0+YADYAode6mhiry2p+voKtYeElmJQbhBo3ussfV0y0LEY0Fr6f36l01Gz0tuPX3o2s6Y8xDtoRVzjpBeTNXchcfU0p820yWpjD3MbKEBbusUvvv1UWp5Qf9LDn844EwS+fN5BcEKlxCHx3Eg4kbG0xslse74SJXLFliCVf2cVp2Y0BozCNOkwJdR+01ZBRsPTiyvfKrvUzRs8tYxiNyNdJvyT6QUbpUFEV61dqSJDYKgc6cFwk3G+f9H2W9SbKg3+qfUCmruyhQH4FIor1/N/UMiqwP8HD9GLoo0nYsYoHcQKxqaD1jKyswQng5bBLPhMGhyWib4NAlk1AfFTcH3FN3iaZyupR1NbJfsiE/KXh5VQzDh0zH88quLpv6Nk+ADBPWcvq43bGqwew24CBD7bikaUoZKWso4rv5BFFk1zVAOtOp9zZWZpaFXE5HImEVQtluKTZ46k5ppgo+Rc/S+Iz6OSaj008SJntG3lwgglLJMdQpiK+65bCKMe1dn3RO3GEd0MUMwJRvCqbKl6UsyZjrei8gnQqgC4RIAvdnb7yR+XUCOQEOcdAUO0+HxliNhdObNaRqR+CwjIkk+NDfJM4Z106NApM5f8LZf53dslmH4DYFNmhrkmH53y5kzus38ma2H4JzEqfwZFe+wXcHLagan5lSI+iYxziGpsjxAeSL6oFH+QmsNrnEWfnzseAJt7WIxpCfcDyRql/nDSIo9P7ftMD7zwR4vyalrVMhi0uQ4LtGEgMXtKC7MExFxrLkoSDzJmRdOdQ9LenUoyBEurucDxOM+PgjSD3SslmcmuNDS0kcOpZAd//MVxX1wQ4MdG/au1v3sWcu4UR1GaEXWshRZgFWpdACS7zfCATORMHF2uxIgRYaasiOfP12fPBJuaj3ANVbfxpmKNzsF7YxfyGg9SBAPOdoFfWBvfMeQLQ3hRBdoLoh4RlxdwiRKdHmftge0Lqj8nBNS6wuanlbjL2nd43q/z0YpqiVA741Z6Hke6yxs8B9NdW4m0Jzwc5TlkM8FcGbjaKbN8b5QnBmIm9N1IlBcP9tRJlpXNIzttgA1MKcpPMgV+2vJXrEzwjvPhrF3btR0pREaW911aGJ0cJ70Lhd59Hqb7lSDG014DKyFFt4g/gjBcnMOo7LdUDj+aczNxv8HRo9n67PoFoUMpc9SpT9q6Z2dENR0NKcmjsd7lA8WoSoGb0gZCD15BNX4Wi+dUYOaTWQv2nMaoqyiKa5OvM+fQMN996ilMxh3aZd14vGr1GjBEhG0UrBTtZzezyONJ1TuFzrlae3+VVeZR1RTuDdyV7Mmt1WLwOndJ9G/foHC2DPWzJeJ4qax/4NnvUacpG2un6m7IcehW2LG8WYvUZ7bzoRgxm9OqZWKBFeDb7jRT7WRiMBbBpEzfZKbbsw7WfXar7bJjp3CP/vk5XuMwjW2iOurE7OFEnwSDU8CLscSw9fXqUynmPdtxICtAIaALgsk1yuTQDK6/JGjV0biv7YeLo3PY2KJ5pjtojklD9BoKmeRbSN2/N4X4djn3p7crCdB9iqOxV2zNFY8Z2b6BncoRxrVB5mH0E6ICccPObSqntjHTkzfttDV0RClcHzX9iUvI/Hmpa1ZKjAUfr/QxADuBVoJqQAWYG+Ob74J4Q9TtdyTJVmPQ6qNNkr0QBaTVJE/AupxMpth4F40oi5Cb gabriel@minatel.dev"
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
          PubkeyAcceptedAlgorithms = "+ssh-mldsa44-ed25519@openssh.com";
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
