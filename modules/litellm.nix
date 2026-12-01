top:
let
  ollama = top.config.flake.ollama;
  port = 4000;

  remote = order: ip: {
    model_name = "gpt-oss-20b";
    litellm_params = {
      model = "openai/${ollama.model}";
      api_base = "http://${ip}:${toString ollama.port}/v1";
      api_key = "ollama";
      inherit order;
      timeout = 300;
      stream_timeout = 60;
    };
    model_info = {
      mode = "chat";
      health_check_model = "openai/${ollama.healthModel}";
      health_check_timeout = 10;
    };
  };

  remotes = builtins.filter (d: d != null) [
    (if ollama.hosts.industria != null then remote 1 ollama.hosts.industria else null)
    (remote 2 ollama.hosts.fortitudo)
  ];

  local = {
    model_name = "gpt-oss-20b";
    litellm_params = {
      model = "openai/${ollama.model}";
      api_base = "http://127.0.0.1:${toString ollama.port}/v1";
      api_key = "ollama";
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
        # LiteLLM has no master key. Only the firewall keeps it off the public IP.
        host = "0.0.0.0";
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
            allowed_fails = 0;
            cooldown_time = 30;
          };
          general_settings = {
            background_health_checks = true;
            health_check_interval = 30;
            enable_health_check_routing = true;
          };
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];
    };
}
