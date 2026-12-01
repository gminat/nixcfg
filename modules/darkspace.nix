top:
let
  tailnet = top.config.flake.tailnet;
  tokenFile = "/var/lib/darkspace-token";
  passkeyFile = "/var/lib/darkspace-passkey.json";
in
{
  flake.modules.nixos.darkspace =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ top.inputs.darkspace.nixosModules.default ];

      services.darkspace = {
        enable = true;
        inherit tokenFile passkeyFile;
        package =
          top.inputs.darkspace.packages.${pkgs.stdenv.hostPlatform.system}.default.overridePythonAttrs
            (old: {
              makeWrapperArgs = lib.concatMap (lib.splitString " ") old.makeWrapperArgs;
            });
      };

      systemd.services.darkspace.unitConfig.ConditionPathExists = [
        tokenFile
        passkeyFile
      ];

      services.nginx = {
        enable = true;
        virtualHosts.darkspace = {
          serverAliases = [ "darkspace.tail.minatel.dev" ];
          listen = [
            {
              addr = tailnet.caritas;
              port = 80;
            }
          ];
          locations."/" = {
            proxyPass = "http://127.0.0.1:${toString config.services.darkspace.port}";
            extraConfig = ''
              proxy_buffering off;
              proxy_read_timeout 300s;
            '';
          };
        };
      };
    };
}
