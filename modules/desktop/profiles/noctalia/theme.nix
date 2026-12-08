# modules/desktop/profiles/noctalia/theme.nix — màu của bộ "noctalia" cho
# theme-sync / Super+T (phần chung: modules/desktop/theme.nix).
{ pkgs, config, lib, ... }:
let
  cache = "${config.xdg.cacheHome}/theme";
  # Noctalia render template này mỗi lần đổi palette → file text "tên #hex"
  template = pkgs.writeText "noctalia-colors.tpl" ''
    <* for name, value in colors *>
    {{ name }} {{ value.default.hex }}
    <* endfor *>
  '';
  # Tên palette builtin của Noctalia tương ứng theme cố định của Super+T
  scheme = {
    auto = "wallpaper m3-tonal-spot"; tokyonight = "builtin Tokyo-Night";
    catppuccin = "builtin Catppuccin"; gruvbox = "builtin Gruvbox"; nord = "builtin Nord";
  };
in {
  programs.noctalia.settings.theme.templates.user.theme_sync = {
    input_path = "${template}";
    output_path = "${cache}/noctalia-colors.txt";
  };

  my.desktop.theme = {
    colorsFile = "${cache}/noctalia-colors.txt";
    readColors = ''
      while read -r k v; do
        [[ "$v" =~ ^#[0-9a-fA-F]{6}$ ]] && C[$k]=$v
      done < "$src"
    '';
    # Super+T: thanh Noctalia đổi palette theo chế độ vừa chọn
    onModeChange = ''
      case "$new" in
        ${lib.concatStrings (lib.mapAttrsToList (k: v: "${k}) noctalia msg color-scheme-set ${v} >/dev/null 2>&1 ;; ") scheme)}
      esac
    '';
  };
}
