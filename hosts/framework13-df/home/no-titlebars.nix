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
          # Mutter rewrites the client list whenever the hint is set, even to the same value, so
          # setting it unconditionally would retrigger this loop forever
          hints=$(xprop -id "$wid" -f _MOTIF_WM_HINTS 32c _MOTIF_WM_HINTS 2>/dev/null || true)
          [[ $hints == *"= 2, 0, 0, 0, 0" ]] && continue

          # The window may already be gone
          xprop -id "$wid" -f _MOTIF_WM_HINTS 32c -set _MOTIF_WM_HINTS "2, 0, 0, 0, 0" 2>/dev/null || true
        done
      done
    '';
  };

  # Copy of /usr/share/applications/slack.desktop, with `--ozone-platform=x11` added
  slack-desktop = ''
    [Desktop Entry]
    Name=Slack
    StartupWMClass=Slack
    Comment=Slack Desktop
    GenericName=Slack Client for Linux
    Exec=/usr/bin/slack --ozone-platform=x11 %U
    Icon=/usr/share/pixmaps/slack.png
    Type=Application
    StartupNotify=true
    Categories=GNOME;GTK;Network;InstantMessaging;
    MimeType=x-scheme-handler/slack;
  '';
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

  # Same for Slack, but it's installed with apt and its desktop entry runs it by absolute path, so
  # that entry is overridden instead, both for the launcher and for autostart
  xdg.dataFile."applications/slack.desktop".text = slack-desktop;
  xdg.configFile."autostart/slack.desktop".text = slack-desktop;
}
