{
  pkgs,
  inputs,
  rootPath,
  ...
}:
let
  flake = name: name.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  imports = [
    # keep-sorted start
    ./hyprland.nix
    ./interception-tools.nix
    ./jaunte.nix
    ./kache.nix
    ./opencode.nix
    ./stylix.nix
    ./tmux.nix
    inputs.neovim.nixosModules.default
    inputs.nix-index-database.nixosModules.nix-index
    # keep-sorted end
  ];

  nixpkgs.config.allowUnfree = true;

  # Fonts
  fonts.packages = with pkgs; [
    font-awesome
    nerd-fonts.fira-code
    noto-fonts-color-emoji
  ];

  # Programs
  programs = {
    nh = {
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--keep-since 7d --keep 10";
      flake = rootPath;
    };

    nix-index-database.comma.enable = true;

    kdeconnect.enable = true;

    steam.enable = true;

    dux-files = {
      enable = true;
      # Keep the daemon running so that `dfiles` opens a window instantly
      systemd.enable = true;
    };
  };

  # Services
  services = {
    # Required by DankMaterialShell
    power-profiles-daemon.enable = true;
    upower.enable = true;

    mullvad-vpn = {
      enable = true;
      gui.enable = true;
    };
  };

  # All other packages
  environment.systemPackages = with pkgs; [
    # keep-sorted start
    # (flake inputs.nox)
    antigen
    bacon
    bat
    beeper
    bitwarden-cli
    # bitwarden-desktop # depends electron-39.8.10 which is EOL
    btop
    # calibre
    cargo
    cargo-nextest
    cargo-update
    cheese
    claude-code
    clippy
    clipboard-jh
    comma
    delta
    discord
    duf
    dust
    entr
    evil-helix
    eza
    fd
    file
    fx
    fzf
    git
    git-standup
    github-cli
    gnome-disk-utility
    gnumake
    go
    gram
    gum
    headsetcontrol
    herdr
    home-manager
    htop-vim
    hurl
    hyperfine
    jless
    jq
    kdePackages.dolphin
    kdePackages.filelight
    kdePackages.kate
    kdePackages.kcmutils
    kdePackages.kwallet-pam
    kdePackages.kwalletmanager
    kdePackages.qt5compat
    killall
    kitty
    libnotify
    librepods
    localsend
    loupe
    maestral
    maestral-gui
    manix
    nautilus
    networkmanager
    networkmanagerapplet
    nix-converter
    nix-inspect
    nix-search
    nodejs
    nps
    nurl
    overskride
    plotinus
    popsicle
    quicktype
    ripdrag
    ripgrep
    rumdl
    rust-analyzer
    rustc
    rustfmt
    screenkey
    shutter
    signal-desktop
    sioyek
    slides
    spicetify-cli
    spotify
    spotube
    sshfs
    stable.anytype
    stable.gimp
    stable.grayjay
    stable.mission-center
    stable.onlyoffice-desktopeditors
    stable.python3
    stable.ranger
    stable.spacedrive # "broken: This package is broken"
    superfile
    sushi
    tailscale
    tokei
    trash-cli
    tree
    tuicr
    typst
    unp
    unzip
    vifm
    vlc
    wget
    # wl-clipboard-rs
    wl-clipboard
    wlogout
    zathura
    zsh
    zsh-powerlevel10k
    # keep-sorted end
  ];

  environment.sessionVariables = {
    RUMDL_CACHE_DIR = "$HOME/.cache/rumdl";
    # nixpkgs' rustc sysroot has no std source, which rust-analyzer needs
    RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
  };
}
