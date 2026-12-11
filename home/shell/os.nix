{ pkgs, rootPath, ... }:
let
  # Wraps nh and tack for the common rebuild/update flows. See `os --help`
  os =
    pkgs.writers.writeFishBin "os"
      # fish
      ''
        argparse --name os h/help no-home -- $argv; or exit 2

        set -g icon ${rootPath}/assets/nix.svg
        set -g profiles /run/current-system $HOME/.local/state/nix/profiles/home-manager

        function usage
            echo "Usage: os <command> [--no-home]"
            echo
            echo "Commands:"
            echo "  switch  Switch NixOS (updating the neovim input), then home-manager"
            echo "  test    Like switch, but with `nh os test`"
            echo "  build   Build NixOS"
            echo "  home    Switch home-manager"
            echo "  update  Update all pins, switch, and recap both diffs"
            echo "  commit  Commit the lock files and DankMaterialShell's settings"
            echo
            echo "Options:"
            echo "  --no-home  Skip home-manager when switching, testing or updating"
        end

        function notify_failure
            notify-send --icon $icon NixOS Done
        end

        # Re-print the NixOS and home-manager diffs against the closures passed
        # as arguments, so the system's diff doesn't get buried by home-manager's
        function recap
            set -l titles NixOS home-manager
            for i in 1 2
                set -l new (readlink -f $profiles[$i])
                test -z "$argv[$i]" -o "$argv[$i]" = "$new"; and continue
                echo
                set_color --bold magenta
                echo "━━━ $titles[$i] ━━━"
                set_color normal
                ${pkgs.dix}/bin/dix diff $argv[$i] $new
            end
        end

        if set -q _flag_help
            usage
            exit
        end

        set -l home_switch nh home switch
        set -q _flag_no_home; and set home_switch true

        switch "$argv[1]"
            case switch test
                # Ask for the password up front, instead of after the build
                sudo true; or exit
                nh os $argv[1] --update-input neovim; and $home_switch
            case build
                nh os build
            case home
                nh home switch
            case update
                sudo true; or exit
                cd ${rootPath}; or exit
                # Without a token, GitHub's API only allows 60 requests per hour
                set -q GH_TOKEN; or set -q GITHUB_TOKEN; or set -gx GH_TOKEN (gh auth token)
                set -l before (readlink -f $profiles)
                time begin
                    tack update; and nh os switch --update; and $home_switch
                end
                set -l code $status
                test $code -eq 0; or notify_failure
                recap $before
                exit $code
            case commit
                cd ${rootPath}; or exit
                # DankMaterialShell keeps adding new settings on updates
                set -l dms_settings home/dotfiles/dot-config/DankMaterialShell/settings.json
                prettier --write $dms_settings
                and jj commit $dms_settings flake.lock .tack/pins.lock.json -m Update
                exit
            case ""
                usage >&2
                exit 2
            case "*"
                echo "os: unknown command '$argv[1]'" >&2
                usage >&2
                exit 2
        end

        set -l code $status
        test $code -eq 0; or notify_failure
        exit $code
      '';
in
{
  home.packages = [ os ];
}
