# This was once a `configuration.nix`
{
  pkgs,
  overlays,
  hostname,
  ...
}:
{
  imports = [
    ./boot.nix
    ./cachyos.nix
    ./nix-serve.nix
    ./zswap.nix
    ../hosts/${hostname}
  ];

  # Overlays
  nixpkgs = { inherit overlays; };

  # Networking
  networking.hostName = hostname;
  networking.networkmanager.enable = true;
  # DMS Cast plugin: Chromecasts fetch played files from this port
  networking.firewall.allowedTCPPorts = [ 47830 ];

  # Locale
  time.timeZone = "Europe/Stockholm";
  console.keyMap = "us";
  i18n =
    let
      swedish = "sv_SE.UTF-8";
    in
    {
      defaultLocale = "en_US.UTF-8";
      extraLocaleSettings = {
        LC_ADDRESS = swedish;
        LC_IDENTIFICATION = swedish;
        LC_MEASUREMENT = swedish;
        LC_MONETARY = swedish;
        LC_NAME = swedish;
        LC_NUMERIC = swedish;
        LC_PAPER = swedish;
        LC_TELEPHONE = swedish;
        LC_TIME = swedish;
      };
    };

  # Printing
  services.printing.enable = true;

  # Sound
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    audio.enable = true;
    pulse.enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
  };

  # Bluetooth
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  # Users
  users.users.melker = {
    isNormalUser = true;
    description = "Melker";
    extraGroups = [
      "networkmanager"
      "wheel"
      # Enable serial port access in the browser (i.e. CharaCorder connection)
      "dialout"
    ];
  };

  # Shell
  users.defaultUserShell = pkgs.zsh;
  programs.zsh.enable = true;
  programs.fish.enable = true;

  security.sudo.extraConfig = # sh
    ''
      Defaults lecture = never      # Remove the sudo lecture
      Defaults pwfeedback           # Make typed password visible as asterisks
      Defaults timestamp_timeout=60 # Re-ask for password after an hour
    '';

  # Display  manager
  services.displayManager = {
    # Enable automatic login for the user.
    autoLogin.enable = true;
    autoLogin.user = "melker";
  };

  # To be able to see disks in file explorers
  services.gvfs.enable = true;

  # Kill the biggest process before running out of memory freezes the system
  services.earlyoom = {
    enable = true;
    enableNotifications = true;
  };

  # Nix
  nix = {
    settings = {
      experimental-features = [
        "flakes"
        "nix-command"
        "pipe-operators"
      ];

      auto-optimise-store = true;
      connect-timeout = 2;
      # Skip unreachable substituters instead of aborting the build
      fallback = true;

      # DMS/Dux binary cache
      extra-substituters = [ "https://nix-cache.duxlabs.dev" ];
      extra-trusted-public-keys = [ "dux-1:lrBykuzHKu9F6WsCbK83C9/uOrfqUY1kflRZtrUcMF0=" ];
    };

    # Only use CPU/disk time that interactive programs don't want
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
    # Limit concurrent compilers to avoid memory swapping
    settings.max-jobs = 2;
    settings.cores = 6;

    extraOptions = # toml
      ''
        warn-dirty = false # Disable `Git tree '...' is dirty` warnings
      '';

    gc.options = "--delete-older-than 14d";
    optimise.automatic = true;
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?
}
