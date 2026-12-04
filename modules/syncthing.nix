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
        "ereader"
      ];
    };
    vaults = {
      dir = "Vaults";
      ignore = [ ".obsidian/workspace*.json" ];
      clients = [
        "industria"
        "fortitudo"
        "phone"
        "ereader"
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
    caritas = "Z5GKJQS-TZSBVWP-N5PQV25-PCBB4ST-RAGLAAC-VBOLLCG-PXSDCGY-2J3FBQY";
    industria = null;
    fortitudo = "5RSNQ6S-74CNMJI-3SV34LF-ZG7DFIQ-VIL7NMP-CKHRD6M-JEEDAPJ-WK3QBA6";
    phone = "QYLFKVX-47DSAAO-TBOZSAC-LQ2Z7CB-2ZW7IHM-BIKXOO5-XGNRFWB-N54MCA2";
    ereader = "2FZYX6K-2W2TVNJ-FVXF4VM-EFWSTEF-SCPRWU4-GOYEKZB-JIVJQBI-4L6DTA3";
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
