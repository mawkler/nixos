# Run-or-raise with Jaunte, on GNOME custom shortcuts. Needs the Window Calls
# GNOME extension (https://github.com/ickyicky/window-calls).
{
  inputs,
  lib,
  pkgs,
  ...
}:
let
  jaunte = inputs.jaunte.packages.${pkgs.stdenv.hostPlatform.system}.default;

  shortcuts = {
    "<Super>b" = "beeper";
    "<Super>d" = "onlyoffice-desktopeditors onlyoffice";
    "<Super>e" = "dfiles dev.duxlabs.files";
    "<Super>n" = "neovide";
    "<Super>s" = "spotify";
    "<Super><Shift>s" = "slack";
    "<Super>t" = "ghostty";
    "<Super>w" = "brave-origin";
    "<Super>z" = "zen-beta";
  };

  # A dconf directory per shortcut, named after its app
  directory =
    args:
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/jaunte-${lib.head (lib.splitString " " args)}";

  unbound = lib.hm.gvariant.mkEmptyArray lib.hm.gvariant.type.string;
in
{
  home.packages = [ jaunte ];

  dconf.settings = {
    "org/gnome/settings-daemon/plugins/media-keys" = {
      custom-keybindings = [
        # System Monitor, set up by hand in GNOME Settings
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
      ]
      ++ map (args: "/${directory args}/") (lib.attrValues shortcuts);

      # GNOME's own Super + e, n, s and d, which Jaunte takes over
      home = unbound;
    };
    "org/gnome/shell/keybindings" = {
      focus-active-notification = unbound;
      toggle-quick-settings = unbound;
    };
    "org/gnome/desktop/wm/keybindings".show-desktop = unbound;
  }
  // lib.mapAttrs' (
    binding: args:
    lib.nameValuePair (directory args) {
      name = "Jaunte: ${args}";
      command = "${lib.getExe jaunte} ${args}";
      inherit binding;
    }
  ) shortcuts;
}
