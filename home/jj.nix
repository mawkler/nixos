# I put `nix` as language for the revsets because tree-sttier doesn't have a parser for them (yet)
{ pkgs, inputs, ... }:
let
  # TODO: 2026-12-08 remove workaround once 0.6.0 is in nixpkgs
  #
  # workaround: built from the pinned flake input rather than nixpkgs' 0.5.4, which
  # appends a `weave explain` hint line to conflicted files that jj then keeps in
  # the resolved file (0.6.0 moved it onto the conflict marker). Once nixpkgs
  # has >= 0.6.0, drop this and the `weave` input, and use `pkgs.weave`
  weave = pkgs.weave.overrideAttrs {
    inherit ((pkgs.lib.importTOML "${inputs.weave}/crates/weave-cli/Cargo.toml").package) version;
    src = inputs.weave;
    cargoDeps = pkgs.rustPlatform.importCargoLock { lockFile = "${inputs.weave}/Cargo.lock"; };
    # Two of its tests run `git commit`, which fails without a git identity
    # in the build sandbox
    doCheck = false;
  };

  # diffnav's keys aren't configurable, so patch in `]`/`[` as aliases of `n`/`N`
  # (next/prev file, or next/prev match while searching)
  diffnav = pkgs.diffnav.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace pkg/ui/keys.go \
        --replace-fail 'key.WithKeys("n"),' 'key.WithKeys("n", "]"),' \
        --replace-fail 'key.WithKeys("p", "N"),' 'key.WithKeys("p", "N", "["),' \
        --replace-fail 'key.WithKeys("N"),' 'key.WithKeys("N", "["),'
    '';
  });
in
{
  programs.jujutsu = {
    enable = true;
    settings =
      let
        cmd = pkgs.lib.splitString " ";
        exec = command: (cmd "util exec -- bash -c") ++ [ command ] ++ [ "--" ];
      in
      {
        user = {
          name = "Melker Ulander";
          email = "melker.ulander@pm.me";
        };
        ui = {
          default-command = "status";
          # Conflicts that weave can't resolve are left for `jj resolve --tool codediff`
          merge-editor = "weave";
          diff-formatter = "delta";
          diff-instructions = false; # Don't include a virtual `JJ-INSTRUCTIONS` file in diff
          # Default value minus `-X`
          pager.command = [
            "less"
            "-FRK"
          ];
        };
        templates = {
          draft_commit_description = /* nix */ ''
            concat(
              builtin_draft_commit_description,
              "\nJJ: ignore-rest\n",
              diff.git(),
            )
          '';
        };
        merge-tools = {
          delta = {
            program = "sh";
            diff-args = [
              "-c" # sh
              # Go through `git diff -b` to ignore whitespace changes, which jj's `-b` doesn't do for
              # external formatters
              ''
                if [ "$3" -gt 200 ]; then
                  git diff --no-index -b "$1" "$2" | delta --side-by-side --width="$3"
                else
                  git diff --no-index -b "$1" "$2" | delta --features=one-window --width="$3"
                fi
              ''
              "_"
              "$left"
              "$right"
              "$width"
            ];
            # Fixes `tool exited with exit status: 1` warning
            diff-expected-exit-codes = [
              0
              1
            ];
          };
          diffconflicts = {
            program = "nvim";
            merge-tool-edits-conflict-markers = true;
            merge-args = [
              "-c"
              "let g:jj_diffconflicts_marker_length=$marker_length"
              "-c"
              "JJDiffConflicts!"
              "$output"
              "$base"
              "$left"
              "$right"
            ];
          };
          codediff = {
            program = "sh";
            # codediff.nvim reads base/ours/theirs from git's index stages (:1/:2/:3), which jj doesn't
            # populate, so turn jj's temp dir into a git repo with `$output` staged as conflicted
            merge-args = [
              "-c" # sh
              ''
                set -e
                dir="$(dirname "$4")"
                name="$(basename "$4")"
                git -C "$dir" init -q
                stage() { printf '100644 %s %s\t%s\n' "$(git -C "$dir" hash-object -w "$2")" "$1" "$name"; }
                { stage 1 "$1"; stage 2 "$2"; stage 3 "$3"; } | git -C "$dir" update-index --index-info
                # $4 is outside the repo, so a formatter would ignore the project's config
                nvim "$4" -c "let b:format_on_write = v:false" -c "CodeDiff --exit-on-close merge \"$4\""
              ''
              "_"
              "$base"
              "$left"
              "$right"
              "$output"
            ];
          };
          # Entity-level (function, class, etc.) semantic merge.
          # https://github.com/Ataraxy-Labs/weave#jujutsu-jj
          weave = {
            program = "weave-driver";
            merge-args = cmd "$base $left $right -o $output -l $marker_length -p $path";
            merge-conflict-exit-codes = [ 1 ];
            merge-tool-edits-conflict-markers = true;
            conflict-marker-style = "git";
          };
        };
        snapshot.auto-update-stale = true;
        revsets = {
          bookmark-advance-to = "closest_pushable(@)";
        };
        git = {
          # `jj git push` refuses these and their descendants
          private-commits = /* nix */ "description('TEMPORARY*')";
        };
        revset-aliases = {
          "closest_pushable(to)" = # nix
            ''heads(::to & mutable() & ~description(exact:"") & ~description('TEMPORARY*') & (~empty() | merges()))'';
          "closest_bookmark(to)" = # nix
            "heads(::to & bookmarks())";
          # The bookmark (or trunk fork point) that the branch of `closest_bookmark(to)` is stacked on
          "previous_bookmark(to)" = # nix
            "heads(::closest_bookmark(to)- & (bookmarks() | ::trunk()))";

          "stack()" = /* nix */ "stack(@)";
          "stack(x)" = /* nix */ "stack(::x, 2)";
          "stack(x, n)" = /* nix */ "ancestors(reachable(::x, mutable()), n)";
          "feature_branch(x)" = /* nix */ "reachable(::x, ~::trunk())";
        };
        aliases = {
          pull = exec /* sh */ ''
            stack="$(jj log -r 'trunk()..@ & bookmarks()' --no-graph -T 'local_bookmarks.map(|b| b.name() ++ "\n")')"
            jj git fetch
            # Rebase onto each base `@` is no longer on, from the top of the stack down to trunk
            # shortcut: a squash-merged or force-pushed bookmark's old commits stay if they
            # conflict, abandon them via `at_operation()` if doing so by hand gets old
            for base in $stack 'trunk()'; do
              moved="$(jj log -r "present($base) ~ ::@" -T '"n"' --no-graph)"
              [[ -n "$moved" ]] && jj rebase -d "$base" --skip-emptied
            done
          '';

          push = exec /* sh */ ''
            advancable="$(jj log -r 'closest_bookmark(@)..closest_pushable(@)' -T '"n"' --no-graph)"
            [[ -n "$advancable" ]] && jj bookmark advance
            pushable="$(jj log -r 'remote_bookmarks(remote=origin)..@' -T 'bookmarks' --no-graph)"
            [[ -n "$pushable" ]] && jj git push "$@" || echo "Nothing to push."
            closest="$(jj log -r 'closest_bookmark(@)' -n 1 -T 'bookmarks' --no-graph | cut -d ' ' -f 1)"
            closest="''${closest%\*}"
            tracked="$(jj bookmark list -r ''${closest} -t -T 'if(remote == "origin", name)')"
            [[ "$tracked" == "$closest" ]] || jj bookmark track ''${closest} --remote origin
          '';

          init = exec /* sh */ ''
            jj git init --colocate
            jj bookmark track 'glob:*' --remote 'origin' # only track origin branches, not upstream or others
          '';

          clone = exec /* sh */ ''
            git clone "$@" || exit
            # The last argument is either the target directory or the URL
            dir="''${@: -1}"
            [ -d "$dir/.git" ] || dir="$(basename "$dir" .git)"
            cd "$dir" && jj init
          '';

          z = exec /* sh */ ''
            if [ "x$1" = "x" ]; then
              jj bookmark list
            else
              jj bookmark list -a -T 'separate("@", name, remote) ++ "
            "' 2> /dev/null \
                | sort | uniq | fzf -f "$1" | head -n1 | xargs jj new
            fi

          '';
          za = cmd "bookmark list -a";

          pr = exec /* sh */ ''
            gh pr create --head $(jj log -r 'closest_bookmark(@)' \
              -T 'bookmarks' --no-graph | cut -d ' ' -f 1)
          '';

          mr = exec /* sh */ ''
            glab mr create --source-branch $(jj log -r 'closest_bookmark(@)' \
              -T 'bookmarks' --no-graph| cut -d ' ' -f 1)
          '';
        };
      };
  };
  home.packages = with pkgs; [
    lazyjj
    jjui
    diffnav
    weave
  ];
}
