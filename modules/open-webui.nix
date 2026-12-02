top:
let
  tailnet = top.config.flake.tailnet;
  domain = "chat.tail.minatel.dev";
  port = 8082;
in
{
  flake.modules.nixos.open-webui =
    { config, lib, ... }:
    {
      nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "open-webui";

      services.open-webui = {
        enable = true;
        host = "127.0.0.1";
        inherit port;
        environment = {
          WEBUI_URL = "http://${domain}";
          ENABLE_OLLAMA_API = "False";
          OPENAI_API_BASE_URL = "http://127.0.0.1:${toString config.services.litellm.port}/v1";
          OPENAI_API_KEY = "litellm";
          SCARF_NO_ANALYTICS = "True";
          DO_NOT_TRACK = "True";
          ANONYMIZED_TELEMETRY = "False";
        };
      };

      systemd.services.open-webui = {
        after = [ "litellm.service" ];
        wants = [ "litellm.service" ];
      };

      services.nginx = {
        enable = true;
        virtualHosts.${domain} = {
          serverAliases = [ "chat" ];
          listen = [
            {
              addr = tailnet.caritas;
              port = 80;
            }
          ];
          locations."/" = {
            proxyPass = "http://127.0.0.1:${toString port}";
            proxyWebsockets = true;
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
