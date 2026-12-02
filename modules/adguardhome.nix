top:
let
  tailnet = top.config.flake.tailnet;
  domain = "adguard.tail.minatel.dev";
  uiPort = 3000;
in
{
  flake.modules.nixos.adguardhome =
    { ... }:
    {
      services.adguardhome = {
        enable = true;
        host = "127.0.0.1";
        port = uiPort;
        settings = {
          dns = {
            bind_hosts = [ tailnet.caritas ];
            port = 53;
            upstream_dns = [ "https://dns.quad9.net/dns-query" ];
            bootstrap_dns = [
              "9.9.9.9"
              "149.112.112.112"
            ];
          };
          filters = [
            {
              id = 1;
              enabled = true;
              name = "AdGuard DNS filter";
              url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt";
            }
            {
              id = 2;
              enabled = true;
              name = "HaGeZi Pro";
              url = "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock/pro.txt";
            }
          ];
        };
      };

      systemd.services.adguardhome = {
        after = [ "tailscaled.service" ];
        wants = [ "tailscaled.service" ];
      };

      networking.firewall.interfaces.tailscale0 = {
        allowedTCPPorts = [ 53 ];
        allowedUDPPorts = [ 53 ];
      };

      services.nginx = {
        enable = true;
        virtualHosts.${domain} = {
          serverAliases = [ "adguard" ];
          listen = [
            {
              addr = tailnet.caritas;
              port = 80;
            }
          ];
          locations."/".proxyPass = "http://127.0.0.1:${toString uiPort}";
        };
      };
    };
}
