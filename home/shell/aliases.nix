{ rootPath, ... }:
let
  iconPath = "${rootPath}/assets/nix.svg";
  notifyDone = "notify-send --icon ${iconPath} NixOS Done";
  hms = "nh home switch";
  updateNeovim = "--update-input neovim";
  nhOs = cmd: "sudo true && nh os ${cmd} ${updateNeovim} && ${hms} || ${notifyDone}";
in
{
  # NixOS/home-manager
  n = "nh";
  nos = nhOs "switch";
  noS = "sudo true && nh os switch ${updateNeovim}";
  # Fish only. `nh-recap` (defined in ./fish) re-prints both diffs at the end
  nou = "sudo true && set nh_before (readlink -f /run/current-system ~/.local/state/nix/profiles/home-manager) && time begin nh os switch --update && ${hms} || ${notifyDone}; end; nh-recap $nh_before";
  not = nhOs "test";
  nob = "nh os build || ${notifyDone}";
  hms = "${hms} || ${notifyDone}";
  hm = "home-manager --flake ${rootPath}";
  nr = "nix run nixpkgs#";
  ns = "nix-search";
  noc =
    let
      dmsSettings = "home/dotfiles/dot-config/DankMaterialShell/settings.json";
    in
    # DankMaterialShell keeps adding new settings on updates
    ''prettier --write ${dmsSettings} && jj commit ${dmsSettings} flake.lock  -m "Update"'';

  # Git
  g = "git";
  gs = "git status";
  gl = "git log --decorate";
  gd = "git diff -- :!package-lock.json :!yarn.lock :!Cargo.lock";
  gds = "git diff --staged -- :!package-lock.json :!yarn.lock :!Cargo.lock";
  gc = "git commit -v";
  gco = "git checkout";
  gcom = "git checkout `_master_branch`";
  gmm = "git merge master";
  gp = "git pull --autostash";
  gP = "git push";
  gb = "git branch";
  gw = "git whatchanged";
  ga = "git add";
  gai = "git add --intent-to-add";
  gcm = "git commit -mv";
  gcam = "git commit -avm";
  gca = "git commit -av";
  gcaa = "git commit -av --amend";
  gcA = "git commit -v --amend";
  gu = "git diff HEAD@{1} HEAD";
  gly = "git log --since='yesterday'";
  gr = "git reset";
  grc = "git rebase --continue";
  gra = "git rebase --abort";
  gdm = "git diff `_master_branch`..HEAD";
  gdu = "diff upstream/`_master_branch`";
  gru = "git pull --rebase --autostash upstream `_master_branch`";
  gsp = "git stash pop";
  gss = "git stash show -p";
  glm = "git log `_master_branch`";
  gldm = "git log --decorate --oneline `_master_branch`..";

  # Jujutsu
  j = "jj";
  js = "jj split";
  jl = "jj log";
  jL = "jj log -r ..";
  jc = "jj commit";
  jci = "jj commit --interactive";
  jN = "jj new";
  jd = "jj diff";
  jdf = "jj diff --from";
  jdt = "jj diff -r 'fork_point(@ | trunk())..@'";
  jdp = "jj diff -r 'previous_bookmark(@)..@'";
  jD = "jj describe";
  je = "jj edit";
  jr = "jj rebase";
  jR = "jj resolve";
  jrot = "jj rebase --onto 'trunk()'";
  jS = "jj squash";
  jsp = "jj show @-";
  jb = "jj bookmark";
  jba = "jj bookmark advance";
  jbm = "jj bookmark move";
  jbs = "jj bookmark set";
  jbt = "jj bookmark track --remote=origin";
  jbtm = "jj bookmark track --remote=origin main";
  jgp = "jj git push";
  jgf = "jj git fetch";
  jpe = "jj prev --edit";
  jpc = "jj prev --conflict";
  jn = "jj next";
  jne = "jj next --edit";
  jnc = "jj next --conflict";
  jwu = "jj workspace update-stale";
  jwa = "jj workspace add";
  # Custom aliases
  jp = "jj pull";
  jP = "jj push";

  # Cargo
  cb = "cargo build";
  cr = "cargo run";
  ch = "cargo check";
  ct = "cargo test";
  cl = "cargo clippy";

  # Jujuts (custom commands)
  jt = "jj tug";
  J = "jjui";

  # Zoxide
  cd = "z";
  zoxide-add-directories = "fd --type directory --max-depth 1 | xargs zoxide add";

  # Mullvad
  mvc = "mullvad connect";
  mvd = "mullvad disconnect";
  mvr = "mullvad reconnect";

  # Other
  src = "exec zsh";
  screenkey = "screenkey -t 1.5 -s small";
  Bat = "bat --pager='less - mgi - -underline-special - -SILENT'";
  myip = "hostname -i";
  mv = "mv -i";
  ag = "ag --hidden --pager='less -R'";
  rg = "rg --hidden --smart-case";
  fd = "fd --hidden";
  o = "opencode";
  oc = "opencode --continue";
  ol = "opencode session list";
  c = "claude";
  cc = "claude --continue";
  cR = "claude --resume";
}
