{
  flake.modules.homeManager.dev =
    { config, ... }:
    let
      signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
    in
    {
      programs.git = {
        enable = true;
        signing = {
          format = "ssh";
          key = signingKey;
          signByDefault = true;
        };
        settings = {
          core.editor = "hx";
          user = {
            name = "Gabriel Minatel";
            email = "gabriel@minatel.dev";
          };
          init.defaultBranch = "main";
        };
      };

      programs.gh = {
        enable = true;
        gitCredentialHelper.enable = true;
      };

      programs.jujutsu = {
        enable = true;
        settings = {
          user = {
            name = "Gabriel Minatel";
            email = "gabriel@minatel.dev";
          };
          # jj rewrites commits constantly, so sign once on push instead of on every snapshot.
          signing = {
            behavior = "drop";
            backend = "ssh";
            key = signingKey;
          };
          revsets.git-sign-on-push = "~signed() & mine()";
          aliases.up = [
            "util"
            "exec"
            "--"
            "sh"
            "-c"
            "jj bookmark move --from @-- --to @- && jj git push"
          ];
        };
      };
    };
}
