{ pkgs, ... }:

let
  caBundle = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
in
{
  home.sessionVariables.CURL_CA_BUNDLE = "/custom/ca-bundle.crt";

  nmt.script = ''
    sessionVarsFile=home-path/etc/profile.d/hm-session-vars.sh
    assertFileContains "$sessionVarsFile" 'export SSL_CERT_FILE="${caBundle}"'
    assertFileContains "$sessionVarsFile" 'export NIX_SSL_CERT_FILE="${caBundle}"'
    assertFileContains "$sessionVarsFile" 'export GIT_SSL_CAINFO="${caBundle}"'
    assertFileContains "$sessionVarsFile" 'export CURL_CA_BUNDLE="/custom/ca-bundle.crt"'
  '';
}
