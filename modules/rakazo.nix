top:
let
  tailnet = top.config.flake.tailnet;
  version = "v0.16.0";
  model = "gpt-oss-20b";
  webPort = 5173;
in
{
  flake.modules.nixos.rakazo =
    { pkgs, ... }:
    let
      composeFile = pkgs.fetchurl {
        url = "https://raw.githubusercontent.com/elie222/rakazo/${version}/infra/compose/docker-compose.standalone.yml";
        hash = "sha256-lEMXMUyajny5ZROq3s0boKIPXhcfm76l1hH8CrYJ620=";
      };
      compose = "${pkgs.docker-compose}/bin/docker-compose -p rakazo -f ${composeFile}";
    in
    {
      virtualisation.docker = {
        enable = true;
        autoPrune.enable = true;
      };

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
        environment = {
          RAKAZO_IMAGE_TAG = version;
          RAKAZO_COMPUTER_IMAGE_TAG = version;
          RAKAZO_PUBLIC_URL = "http://rakazo";
          RAKAZO_ALLOWED_HOSTS = "rakazo.tail.minatel.dev";
          RAKAZO_LOCAL_MODELS = model;
          RAKAZO_LOCAL_MODELS_URL = "http://${tailnet.caritas}/v1";
          RAKAZO_LOCAL_REASONING_MODELS = model;
          RAKAZO_LOCAL_CONTEXT_WINDOW = "32768";
          RAKAZO_LOCAL_MAX_TOKENS = "4096";
          PI_DEFAULT_PROVIDER = "local";
          PI_DEFAULT_MODEL = model;
          PI_DEFAULT_CREDENTIALS = "host";
        };
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${compose} up -d --remove-orphans";
          ExecStop = "${compose} down";
          TimeoutStartSec = "30min";
        };
      };

      services.nginx = {
        enable = true;
        virtualHosts.rakazo = {
          serverAliases = [ "rakazo.tail.minatel.dev" ];
          listen = [
            {
              addr = tailnet.caritas;
              port = 80;
            }
          ];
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
    };
}
