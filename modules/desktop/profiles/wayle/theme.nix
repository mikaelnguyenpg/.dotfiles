# modules/desktop/profiles/wayle/theme.nix — màu của bộ "wayle" cho
# theme-sync / Super+T (phần chung: modules/desktop/theme.nix).
# wayle (theme-provider = matugen) mỗi lần đổi wallpaper ghi JSON màu.
# Thanh wayle luôn theo wallpaper, Super+T không đổi màu thanh.
{ config, ... }: {
  my.desktop.theme = {
    colorsFile = "${config.xdg.cacheHome}/wayle/matugen-colors.json";
    readColors = ''
      m=$(jq -r '.mode // "dark"' "$src")
      # Một lần jq: in "tên màu" mỗi dòng; chỉ nhận mã hex hợp lệ.
      while read -r k v; do
        [[ "$v" =~ ^#[0-9a-fA-F]{6}$ ]] && C[$k]=$v
      done < <(jq -r --arg m "$m" '.colors | to_entries[] | "\(.key) \(.value[$m].color)"' "$src")
    '';
  };
}
