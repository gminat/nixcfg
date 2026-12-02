top:
let
  ids = top.config.flake.syncthing;
  hub = "caritas";
  port = 22000;
  folders = {
    sync = {
      dir = "Sync";
      ignore = [ ];
      clients = [
        "industria"
        "fortitudo"
      ];
    };
    vaults = {
      dir = "Vaults";
      ignore = [ ".obsidian/workspace*.json" ];
      clients = [
        "industria"
        "fortitudo"
        "phone"
      ];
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
    base: devicesOf: extra:
    builtins.mapAttrs (
      _: f:
      {
        path = "${base}/${f.dir}";
        devices = devicesOf f;
        ignorePatterns = commonIgnores ++ f.ignore;
      }
      // extra
    );
in
{
  flake.syncthing = {
    caritas = null;
    industria = null;
    fortitudo = null;
    phone = "XK3LSIU-SGSIFQ4-RYGGFMO-ML7KMKT-KWOTQV5-YSBFL3B-4KV3ED2-CLR3LA5";
  };

  flake.modules.nixos.syncthing =
    { config, ... }:
    {
      services.syncthing = {
        enable = true;
        settings = {
          inherit options;
          devices = devicesFor clients;
          folders = folderSettings config.services.syncthing.dataDir (f: known f.clients) {
            versioning = {
              type = "staggered";
              params.maxAge = toString (30 * 24 * 3600);
            };
          } folders;
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];
    };

  flake.modules.homeManager.syncthing =
    {
      config,
      lib,
      osConfig,
      ...
    }:
    let
      host = osConfig.networking.hostName;
    in
    {
      services.syncthing = {
        enable = true;
        settings = {
          inherit options;
          devices = devicesFor [ hub ];
          folders = folderSettings config.home.homeDirectory (_: known [ hub ]) { } (
            lib.filterAttrs (_: f: builtins.elem host f.clients) folders
          );
        };
      };
    };
}
