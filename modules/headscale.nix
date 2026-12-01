top: {
  flake.headscaleUrl = "https://headscale.minatel.dev";

  flake.modules.nixos.headscale =
    { config, lib, ... }:
    let
      domain = lib.removePrefix "https://" top.config.flake.headscaleUrl;
      cfg = config.services.headscale;
    in
    {
      services.headscale = {
        enable = true;
        address = "127.0.0.1";
        port = 8080;
        settings = {
          server_url = top.config.flake.headscaleUrl;
          dns = {
            magic_dns = true;
            base_domain = "tail.minatel.dev";
            extra_records =
              map
                (name: {
                  inherit name;
                  type = "A";
                  value = top.config.flake.tailnet.caritas;
                })
                [
                  "ollama"
                  "ollama.tail.minatel.dev"
                  "darkspace"
                  "darkspace.tail.minatel.dev"
                  "rakazo.minatel.dev"
                ];
            nameservers.global = [
              "1.1.1.1"
              "2606:4700:4700::1111"
            ];
          };
        };
      };

      services.nginx = {
        enable = true;
        virtualHosts.${domain} = {
          enableACME = true;
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://${cfg.address}:${toString cfg.port}";
            proxyWebsockets = true;
          };
        };
      };

      security.acme.acceptTerms = true;

      networking.firewall.allowedTCPPorts = [
        80
        443
      ];
    };
}
