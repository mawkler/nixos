{
  imports = [
    # keep-sorted start
    ./fish
    ./fzf-preview.nix
    ./lig.nix
    ./os.nix
    ./zoxide.nix
    ./zsh.nix
    # keep-sorted end
  ];

  programs = {
    nix-index = {
      enable = true;
      enableFishIntegration = true;
    };

    mergiraf = {
      enable = true;
      enableJujutsuIntegration = false;
    };

    atuin = {
      enable = true;
      flags = [ "--disable-up-arrow" ];
      enableZshIntegration = true;
      enableFishIntegration = true;
    };
    fzf.historyWidget.command = ""; # Use atuin's `ctrl + r` instead of fzf's

    tealdeer = {
      enable = true;
      settings.updates.auto_update = true;
    };

    direnv = {
      enable = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;
    };

    nix-your-shell = {
      enable = true;

      # Optional: Enable for selected shells. Default: `home.shell.enable<Shell>Integration`.
      # enableFishIntegration = true;
      nix-output-monitor.enable = true;
    };
  };
}
