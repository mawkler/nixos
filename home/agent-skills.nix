{ inputs, ... }:
{
  imports = [ inputs.agent-skills.homeManagerModules.default ];

  programs.agent-skills = {
    enable = true;
    targets.opencode.enable = true;
    targets.claude.enable = true;

    sources.skills = {
      path = inputs.skills;
      subdir = "skills";
    };
    sources.ponytail = {
      path = inputs.ponytail;
      subdir = "skills";
    };
    sources.tuicr = {
      path = inputs.tuicr;
      subdir = "skills";
    };
    sources.personal-preferences.path = ./agents/skills;
    skills.enable = [
      "neovim"
      "nix"
      "tuicr"
    ];
    skills.enableAll = [
      "ponytail"
      "personal-preferences"
    ];
  };

  # OpenCode instructions
  home.file.".config/opencode/opencode.json".text = builtins.toJSON {
    instructions = [ "${inputs.rust-skills}/.opencode/instructions/rust-skills.md" ];
  };
}
