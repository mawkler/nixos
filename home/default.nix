{
  pkgs,
  config,
  overlays,
  rootPath,
  ...
}:
let
  dotfileUtils = (import ./dotfiles { inherit pkgs config; });
  inherit (dotfileUtils) mkSymlinks;
  dotfiles = "${rootPath}/home/dotfiles";
in
{
  imports = [
    # keep-sorted start
    ./agent-skills.nix
    ./agents
    ./dux-files.nix
    ./ghostty.nix
    ./jj.nix
    ./oyui
    ./mimeapps.nix
    ./other.nix
    ./shell
    # keep-sorted end
  ];

  nixpkgs = { inherit overlays; };

  home = rec {
    username = "melker";
    homeDirectory = "/home/${username}";
    stateVersion = "25.05";

    pointerCursor = {
      enable = true;
      name = "phinger-cursors-dark";
      package = pkgs.phinger-cursors;
      gtk.enable = true;
    };
  };

  # System variables
  systemd.user.sessionVariables = {
    # keep-sorted start
    HYPRLAND_LUA_STUBS = "${pkgs.hyprland}/share/hypr/stubs";
    UWSM_FINALIZE_VARNAMES = "ZK_NOTEBOOK_DIR";
    ZK_NOTEBOOK_DIR = "${config.home.homeDirectory}/Dropbox/Dokument/Markdowns/";
    # keep-sorted end
  };

  # Symlink every file in `./dotfiles/dot-config` to `~/.config/`
  xdg.configFile = mkSymlinks ./dotfiles/dot-config "${dotfiles}/dot-config";

  # Symlink every file in `./dotfiles/home/` to `~/`
  home.file = mkSymlinks ./dotfiles/home "${dotfiles}/home";

  home.sessionVariables.CLAUDE_CODE_NO_FLICKER = "1";

  # Minimal version of Neovim (fewer plugins, faster startup time)
  # Wrapped in a script since some programs (e.g. OpenCode and Claude Code)
  # split $EDITOR on whitespace without respecting quotes
  home.sessionVariables.EDITOR = pkgs.lib.getExe (
    pkgs.writeShellScriptBin "nvim-minimal" ''
      exec nvim --cmd 'lua vim.g.minimal_config = true' "$@"
    ''
  );
}
