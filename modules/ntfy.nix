{
  flake.modules.nixos.ntfy =
    { config, ... }:
    let
      domain = "ntfy.minatel.dev";
      alertTokenFile = "/var/lib/ntfy-alert-token";
    in
    {
      systemd.services."notify-failure@" = {
        description = "ntfy alert for failed unit %i";
        unitConfig.ConditionPathExists = alertTokenFile;
        serviceConfig.Type = "oneshot";
        path = [ config.systemd.package ];
        scriptArgs = "%i";
        script = ''
          ${config.services.ntfy-sh.package}/bin/ntfy publish \
            --token "$(< ${alertTokenFile})" \
            --title "$1 failed on ${config.networking.hostName}" \
            --priority high \
            --tags warning \
            http://${config.services.ntfy-sh.settings.listen-http}/${config.networking.hostName} \
            "$(systemctl status --no-pager -n 15 "$1" 2>&1 | tail -n 15)"
        '';
      };

      services.ntfy-sh = {
        enable = true;
        settings = {
          base-url = "https://${domain}";
          behind-proxy = true;
          enable-login = true;
          auth-default-access = "deny-all";
          upstream-base-url = "https://ntfy.sh";
        };
      };

      services.nginx = {
        enable = true;
        virtualHosts.${domain} = {
          enableACME = true;
          forceSSL = true;
          locations."/" = {
            proxyPass = "http://${config.services.ntfy-sh.settings.listen-http}";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_buffering off;
              proxy_read_timeout 3m;
              client_max_body_size 20m;
            '';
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
