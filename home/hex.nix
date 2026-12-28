{ inputs, pkgs, ... }:
{
  imports = [ inputs.hex.homeManagerModules.hex ];

  programs.hex = {
    enable = true;
    package = pkgs.anomaly-hex; # Cached, unlike the flake's package
    autostart = true;
    installModel = true;
    settings = {
      # Paste with Ctrl+Shift+V, which terminals need (Ghostty sends Ctrl+V to
      # the program), and which GUI apps treat as paste without formatting
      paste_with_shift = true;

      # Limit the Auto language to these, on models that support it
      "labs.only_my_languages" = true;
      "labs.auto_languages" = [
        "en"
        "sv"
      ];
    };
  };
}
