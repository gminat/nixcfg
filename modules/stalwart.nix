{
  flake.modules.nixos.stalwart =
    { ... }:
    let
      domain = "mail.minatel.dev";
      httpPort = 8081;
      certDir = "/var/lib/acme/${domain}";
      creds = "/run/credentials/stalwart.service";
    in
    {
      services.stalwart = {
        enable = true;
        stateVersion = "26.05";
        credentials = {
          cert = "${certDir}/fullchain.pem";
          key = "${certDir}/key.pem";
          admin_password = "/var/lib/stalwart-admin-password";
        };
        settings = {
          server.hostname = domain;
          server.listener = {
            smtp = {
              bind = [ "[::]:25" ];
              protocol = "smtp";
            };
            submission = {
              bind = [ "[::]:587" ];
              protocol = "smtp";
            };
            submissions = {
              bind = [ "[::]:465" ];
              protocol = "smtp";
              tls.implicit = true;
            };
            imaps = {
              bind = [ "[::]:993" ];
              protocol = "imap";
              tls.implicit = true;
            };
            http = {
              bind = [ "127.0.0.1:${toString httpPort}" ];
              protocol = "http";
            };
          };

          certificate.default = {
            cert = "%{file:${creds}/cert}%";
            private-key = "%{file:${creds}/key}%";
            default = true;
          };

          authentication.fallback-admin = {
            user = "admin";
            secret = "%{file:${creds}/admin_password}%";
          };

          http = {
            url = "'https://${domain}'";
            use-x-forwarded = true;
          };
        };
      };

      systemd.services.stalwart = {
        wants = [ "acme-${domain}.service" ];
        after = [ "acme-${domain}.service" ];
      };

      security.acme.certs.${domain}.reloadServices = [ "stalwart.service" ];

      services.nginx = {
        enable = true;
        virtualHosts.${domain} = {
          enableACME = true;
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://127.0.0.1:${toString httpPort}";
            proxyWebsockets = true;
          };
        };
      };

      security.acme.acceptTerms = true;

      networking.firewall.allowedTCPPorts = [
        25
        80
        443
        465
        587
        993
      ];
    };
}
