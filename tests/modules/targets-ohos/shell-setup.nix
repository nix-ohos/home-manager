{ config, ... }:

let
  loadNix = "if [ -e /data/storage/el2/base/files/nix/etc/profile.d/nix-ohos.sh ]; then . /data/storage/el2/base/files/nix/etc/profile.d/nix-ohos.sh; fi";
in
{
  programs.bash.enable = true;

  nmt.script = ''
    assertFileContains home-path/etc/profile.d/hm-session-vars.sh '${loadNix}'
    assertFileContains home-files/.bashrc '${loadNix}'
    assertFileContains home-files/.bashrc \
      '. "${config.home.profileDirectory}/etc/profile.d/hm-session-vars.sh"'
  '';
}
