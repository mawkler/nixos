{ pkgs, lib, ... }:
let
  # Previews images with the kitty graphics protocol when running in
  # Ghostty/kitty/herdr, or as text-based symbols otherwise. Other files are
  # previewed with bat.
  # Based on fzf's bin/fzf-preview.sh
  filePreview = pkgs.writeShellApplication {
    name = "fzf-file-preview";
    runtimeInputs = with pkgs; [
      bat
      chafa
      file
      gnused
      kitty
    ];
    text = ''
      file=$1
      if [[ $(file --brief --dereference --mime-type -- "$file") != image/* ]]; then
          exec bat --style=numbers --color=always --line-range :100 -- "$file"
      fi

      dim=''${FZF_PREVIEW_COLUMNS}x''${FZF_PREVIEW_LINES}
      if [[ ''${TERM_PROGRAM:-} =~ ^(ghostty|herdr)$ || -n ''${KITTY_WINDOW_ID:-} ]]; then
          kitten icat --clear --transfer-mode=memory --unicode-placeholder \
              --stdin=no --place="$dim@0x0" -- "$file" | sed '$d' | sed $'$s/$/\e[m/'
      else
          chafa --format=symbols --size="$dim" -- "$file"
      fi
    '';
  };
in
{
  programs.fzf.fileWidget.options = [ "--preview '${lib.getExe filePreview} {}'" ];
}
