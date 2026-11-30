{
  flake.modules.nixos.vaultwarden =
    { ... }:
    let
      domain = "vault.minatel.dev";
    in
    {
      services.vaultwarden = {
        enable = true;
        inherit domain;
        configureNginx = true;
        backupDir = "/srv/backup/vaultwarden";
        environmentFile = "/var/lib/vaultwarden.env";
        config = {
          SIGNUPS_ALLOWED = false;
          INVITATIONS_ALLOWED = true;
          SHOW_PASSWORD_HINT = false;
          ROCKET_LOG = "critical";
        };
      };

      services.nginx = {
        recommendedProxySettings = true;
        recommendedTlsSettings = true;
        recommendedGzipSettings = true;
        recommendedOptimisation = true;
        clientMaxBodySize = "128m";
        virtualHosts.${domain}.enableACME = true;
      };

      security.acme.acceptTerms = true;

      networking.firewall.allowedTCPPorts = [
        80
        443
      ];
    };
}
