{
  flake.modules.nixos.headscale =
    { config, ... }:
    let
      domain = "headscale.minatel.dev";
      cfg = config.services.headscale;
    in
    {
      services.headscale = {
        enable = true;
        address = "127.0.0.1";
        port = 8080;
        settings = {
          server_url = "https://${domain}";
          dns = {
            magic_dns = true;
            base_domain = "tail.minatel.dev";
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
