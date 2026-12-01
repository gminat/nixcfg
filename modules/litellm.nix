top:
let
  ollama = top.config.flake.ollama;
  tailnet = top.config.flake.tailnet;
  port = 4000;

  remote = order: ip: {
    model_name = ollama.name;
    litellm_params = {
      model = "openai/${ollama.gpuModel}";
      api_base = "http://${ip}:${toString ollama.port}/v1";
      api_key = "ollama";
      allowed_openai_params = [ "reasoning_effort" ];
      inherit order;
      timeout = 300;
      stream_timeout = 120;
    };
    model_info = {
      mode = "chat";
      health_check_model = "openai/${ollama.healthModel}";
      health_check_timeout = 10;
    };
  };

  remotes = builtins.filter (d: d != null) [
    (if tailnet.industria != null then remote 1 tailnet.industria else null)
    (remote 2 tailnet.fortitudo)
  ];

  local = {
    model_name = ollama.name;
    litellm_params = {
      model = "openai/${ollama.model}";
      api_base = "http://127.0.0.1:${toString ollama.port}/v1";
      api_key = "ollama";
      allowed_openai_params = [ "reasoning_effort" ];
      order = 3;
      timeout = 900;
    };
    model_info = {
      mode = "chat";
      disable_background_health_check = true;
    };
  };
in
{
  flake.modules.nixos.litellm =
    { ... }:
    {
      services.litellm = {
        enable = true;
        host = "127.0.0.1";
        inherit port;
        environment = {
          SCARF_NO_ANALYTICS = "True";
          DO_NOT_TRACK = "True";
          ANONYMIZED_TELEMETRY = "False";
          LITELLM_LOCAL_MODEL_COST_MAP = "True";
        };
        settings = {
          model_list = remotes ++ [ local ];
          router_settings = {
            num_retries = 2;
            cooldown_time = 30;
          };
          general_settings = {
            background_health_checks = true;
            health_check_interval = 30;
            enable_health_check_routing = true;
          };
        };
      };

      services.nginx = {
        enable = true;
        virtualHosts.ollama = {
          default = true;
          serverAliases = [ "ollama.tail.minatel.dev" ];
          listen = [
            {
              addr = tailnet.caritas;
              port = 80;
            }
          ];
          locations."/" = {
            proxyPass = "http://127.0.0.1:${toString port}";
            extraConfig = ''
              proxy_buffering off;
              proxy_read_timeout 900s;
              client_max_body_size 50m;
            '';
          };
        };
      };

      networking.hosts.${tailnet.caritas} = [ "ollama" ];
    };
}
