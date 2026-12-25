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
  caBundle = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
  # The shell setup that the Nix installer for HarmonyOS writes.
  nixShellSetup = "${appStorage}/nix/etc/profile.d/nix-ohos.sh";
  loadNix = ''
    if [ -e ${nixShellSetup} ]; then . ${nixShellSetup}; fi
  '';
in
{
  options.targets.ohos = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = pkgs.stdenv.hostPlatform.isOHOS or false;
      defaultText = lib.literalExpression "pkgs.stdenv.hostPlatform.isOHOS";
      description = ''
        Whether to apply the HarmonyOS session defaults.

        - Temporary and runtime files use the terminal app's private storage.
          `/tmp` is read-only and the home directory cannot hold Unix sockets.
        - `XDG_CONFIG_HOME` uses {option}`xdg.configHome` in both HiShell and
          SSH sessions.
        - TLS clients use the Nixpkgs CA bundle because the standard
          certificate paths do not exist on HarmonyOS.
        - Home Manager assumes that Nix uses XDG base directories, as the Nix
          installer for HarmonyOS configures it to.
        - The shells that Home Manager configures load Nix, which the lines
          the Nix installer adds to the shell startup files did.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      (lib.hm.assertions.assertPlatform "targets.ohos" pkgs lib.platforms.ohos)
    ];

    # The Nix installer for HarmonyOS sets use-xdg-base-directories in the
    # global nix.conf, so the profile is ~/.local/state/nix/profile.
    nix.assumeXdg = lib.mkDefault true;

    home.sessionVariables = {
      TMPDIR = "${appStorage}/tmp";
      XDG_RUNTIME_DIR = "${appStorage}/run";
      XDG_CONFIG_HOME = config.xdg.configHome;
      SSL_CERT_FILE = lib.mkDefault caBundle;
      NIX_SSL_CERT_FILE = lib.mkDefault caBundle;
      GIT_SSL_CAINFO = lib.mkDefault caBundle;
      CURL_CA_BUNDLE = lib.mkDefault caBundle;
    };

    # Home Manager replaces the startup files of the shells it configures,
    # and with them the lines that the Nix installer added. A non-login Bash
    # reads neither .profile nor the session variables; see generic-linux.nix.
    home.sessionVariablesExtra = loadNix;
    programs.bash.initExtra = loadNix + ''
      . "${config.home.profileDirectory}/etc/profile.d/hm-session-vars.sh"
    '';

    home.activation.ohosDirectories = lib.hm.dag.entryBefore [ "writeBoundary" ] ''
      run mkdir -p ${appStorage}/tmp ${appStorage}/run
    '';
  };
}
