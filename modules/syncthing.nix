top:
let
  ids = top.config.flake.syncthing;
  hub = "caritas";
  port = 22000;
  folders = {
    sync = {
      dir = "Sync";
      ignore = [ ];
    };
    vaults = {
      dir = "Vaults";
      ignore = [ ".obsidian/workspace*.json" ];
    };
  };
  commonIgnores = [
    "(?d).DS_Store"
    "(?d)._*"
    "(?d).Trash-*"
    "*.swp"
    "*~"
  ];

  options = {
    globalAnnounceEnabled = false;
    relaysEnabled = false;
    natEnabled = false;
    urAccepted = -1;
  };

  known = builtins.filter (n: ids.${n} != null);
  device = name: {
    id = ids.${name};
    addresses =
      if name == hub then
        [ "tcp://${top.config.flake.tailnet.caritas}:${toString port}" ]
      else
        [ "dynamic" ];
  };
  devicesFor =
    names:
    builtins.listToAttrs (
      map (n: {
        name = n;
        value = device n;
      }) (known names)
    );
  clients = builtins.filter (n: n != hub) (builtins.attrNames ids);
  folderSettings =
    base: devices: extra:
    builtins.mapAttrs (
      _: f:
      {
        path = "${base}/${f.dir}";
        inherit devices;
        ignorePatterns = commonIgnores ++ f.ignore;
      }
      // extra
    ) folders;
in
{
  flake.syncthing = {
    caritas = null;
    industria = null;
    fortitudo = null;
  };

  flake.modules.nixos.syncthing =
    { config, ... }:
    {
      services.syncthing = {
        enable = true;
        settings = {
          inherit options;
          devices = devicesFor clients;
          folders = folderSettings config.services.syncthing.dataDir (known clients) {
            versioning = {
              type = "staggered";
              params.maxAge = toString (30 * 24 * 3600);
            };
          };
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];
    };

  flake.modules.homeManager.syncthing =
    { config, ... }:
    {
      services.syncthing = {
        enable = true;
        settings = {
          inherit options;
          devices = devicesFor [ hub ];
          folders = folderSettings config.home.homeDirectory (known [ hub ]) { };
        };
      };
    };
}
