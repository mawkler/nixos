# Mutter adds a title bar to every XWayland window, even though most apps already have their own
# top bar. It removes it again when a window's Motif decorations hint is cleared
{ lib, pkgs, ... }:
let
  strip-titlebars = pkgs.writeShellApplication {
    name = "strip-xwayland-titlebars";
    runtimeInputs = with pkgs; [
      gnugrep
      xprop
    ];
    text = ''
      # Prints the client list once and then on every change, so windows that already exist are
      # handled too
      xprop -root -spy _NET_CLIENT_LIST | while read -r line; do
        mapfile -t wids < <(grep -o '0x[0-9a-f]\+' <<<"$line")
        for wid in "''${wids[@]}"; do
          # The window may already be gone
          xprop -id "$wid" -f _MOTIF_WM_HINTS 32c -set _MOTIF_WM_HINTS "2, 0, 0, 0, 0" 2>/dev/null || true
        done
      done
    '';
  };
in
{
  # GNOME starts this target together with Xwayland, and stops it when Xwayland exits
  systemd.user.services.strip-xwayland-titlebars = {
    Unit = {
      Description = "Remove Mutter's title bars from XWayland windows";
      After = [ "gnome-session-x11-services.target" ];
      PartOf = [ "gnome-session-x11-services.target" ];
    };
    Service = {
      ExecStart = lib.getExe strip-titlebars;
      Restart = "on-failure";
    };
    Install.WantedBy = [ "gnome-session-x11-services.target" ];
  };

  home.packages = [
    # Beeper runs natively on Wayland, where Electron draws its own title bar. Running it under
    # XWayland instead lets the service above remove it
    (lib.hiPrio (
      pkgs.writeShellScriptBin "beeper" ''
        exec ${lib.getExe pkgs.beeper} --ozone-platform=x11 "$@"
      ''
    ))
  ];
}
