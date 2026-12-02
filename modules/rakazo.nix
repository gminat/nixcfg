top:
let
  tailnet = top.config.flake.tailnet;
  domain = "rakazo.minatel.dev";
  version = "v0.16.0";
  model = top.config.flake.ollama.name;
  webPort = 5173;
  composioKeyFile = "/var/lib/rakazo-composio-key";
  env = {
    RAKAZO_IMAGE_TAG = version;
    RAKAZO_COMPUTER_IMAGE_TAG = version;
    RAKAZO_PUBLIC_URL = "https://${domain}";
    SIGNUPS_ENABLED = "false";
    RAKAZO_LOCAL_MODELS = model;
    RAKAZO_LOCAL_MODELS_URL = "http://${tailnet.caritas}/v1";
    RAKAZO_LOCAL_REASONING_MODELS = model;
    RAKAZO_LOCAL_CONTEXT_WINDOW = "32768";
    RAKAZO_LOCAL_MAX_TOKENS = "4096";
    PI_DEFAULT_PROVIDER = "local";
    PI_DEFAULT_MODEL = model;
    PI_DEFAULT_CREDENTIALS = "host";
  };
in
{
  flake.modules.nixos.rakazo =
    { pkgs, lib, ... }:
    let
      composeFile = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/elie222/rakazo/${version}/infra/compose/docker-compose.standalone.yml";
        hash = "sha256-lEMXMUyajny5ZROq3s0boKIPXhcfm76l1hH8CrYJ620=";
      };
      rakazo-compose = pkgs.writeShellScriptBin "rakazo-compose" ''
        ${lib.toShellVars env}
        export ${lib.concatStringsSep " " (builtins.attrNames env)}
        if [ -r ${composioKeyFile} ]; then
          COMPOSIO_API_KEY=$(<${composioKeyFile})
          export COMPOSIO_API_KEY
        fi
        exec ${pkgs.docker-compose}/bin/docker-compose -p rakazo -f ${composeFile} "$@"
      '';
    in
    {
      virtualisation.docker = {
        enable = true;
        autoPrune.enable = true;
      };

      environment.systemPackages = [ rakazo-compose ];

      systemd.services.rakazo = {
        description = "Rakazo";
        after = [
          "docker.service"
          "network-online.target"
          "litellm.service"
        ];
        requires = [ "docker.service" ];
        wants = [ "network-online.target" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${rakazo-compose}/bin/rakazo-compose up -d --remove-orphans";
          ExecStop = "${rakazo-compose}/bin/rakazo-compose down";
          TimeoutStartSec = "30min";
        };
      };

      services.nginx = {
        enable = true;
        virtualHosts.${domain} = {
          enableACME = true;
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:${toString webPort}";
            proxyWebsockets = true;
            recommendedProxySettings = true;
            extraConfig = ''
              proxy_buffering off;
              proxy_read_timeout 900s;
              client_max_body_size 50m;
            '';
          };
        };
      };

      security.acme.acceptTerms = true;
    };
}
