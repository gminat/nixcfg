top: {
  flake.modules.nixos.tailscale =
    { ... }:
    {
      services.tailscale = {
        enable = true;
        useRoutingFeatures = "client";
      };
    };

  flake.modules.nixos.tailscale-exit-node =
    { ... }:
    {
      services.tailscale = {
        enable = true;
        useRoutingFeatures = "server";
        openFirewall = true;
        authKeyFile = "/var/lib/tailscale-authkey";
        extraUpFlags = [
          "--login-server=${top.config.flake.headscaleUrl}"
          "--advertise-exit-node"
          "--accept-dns=false"
        ];
      };
    };

  flake.modules.darwin.tailscale =
    { ... }:
    {
      services.tailscale.enable = true;
    };
}
