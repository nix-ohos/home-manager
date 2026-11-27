{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.targets.ohos;

  # The private storage of the terminal app (HiShell), where Nix lives. The
  # same path on every device.
  appStorage = "/data/storage/el2/base/files";
in
{
  options.targets.ohos = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = pkgs.stdenv.hostPlatform.isOHOS or false;
      defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isOHOS";
      description = ''
        Whether to adapt the user environment to HarmonyOS, as its Nix
        installer does:

        - temporary files go to the terminal app's storage rather than the
          home directory, which the system sets `TMPDIR` to: `/tmp` is
          read-only, and the home directory (hmdfs) cannot hold Unix sockets;
        - so do runtime files (`XDG_RUNTIME_DIR`), for the same reason;
        - `XDG_CONFIG_HOME` is the same in HiShell, which points it at its
          private storage, and in ssh sessions.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      (lib.hm.assertions.assertPlatform "targets.ohos" pkgs lib.platforms.ohos)
    ];

    home.sessionVariables = {
      TMPDIR = "${appStorage}/tmp";
      XDG_RUNTIME_DIR = "${appStorage}/run";
      XDG_CONFIG_HOME = config.xdg.configHome;
    };

    home.activation.ohosDirectories = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
      run mkdir -p ${appStorage}/tmp ${appStorage}/run
    '';
  };
}
