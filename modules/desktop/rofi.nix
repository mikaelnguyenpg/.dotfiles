{ pkgs, ... }:
let
  # Super+K — bảng tra phím tắt. Đọc các dòng "--# Phím | Mô tả" trong
  # hyprland.lua (file đang chạy thật), nên luôn khớp với config.
  hypr-keys = pkgs.writeShellScriptBin "hypr-keys" ''
    conf="$HOME/.config/hypr/hyprland.lua"
    ${pkgs.gnugrep}/bin/grep -E '^\s*--#' "$conf" \
      | ${pkgs.gnused}/bin/sed -E 's/^\s*--#\s*//' \
      | ${pkgs.gawk}/bin/awk -F' *\\| *' '{ printf "%-24s %s\n", $1, $2 }' \
      | rofi -dmenu -i -p "Phím tắt" -no-custom -theme-str 'window { width: 52em; } listview { lines: 18; }' \
      > /dev/null
  '';

  # Super+X — menu nguồn. Đăng xuất / khởi động lại / tắt máy phải xác nhận lại.
  power-menu = pkgs.writeShellScriptBin "power-menu" ''
    confirm() {
      [ "$(printf 'Không\nCó' | rofi -dmenu -i -p "$1?" -no-custom)" = "Có" ]
    }
    choice=$(printf '%s\n' \
      "󰌾  Khoá màn hình" \
      "󰤄  Ngủ (suspend)" \
      "󰍃  Đăng xuất" \
      "󰜉  Khởi động lại" \
      "󰐥  Tắt máy" \
      | rofi -dmenu -i -p "Nguồn" -no-custom -theme-str 'listview { lines: 5; }')
    case "$choice" in
      *"Khoá"*)       hyprlock ;;
      *"Ngủ"*)        hyprlock & sleep 1 && systemctl suspend ;;
      *"Đăng xuất"*)  confirm "Đăng xuất" && hyprctl dispatch 'hl.dsp.exit()' ;;
      *"Khởi động"*)  confirm "Khởi động lại" && systemctl reboot ;;
      *"Tắt máy"*)    confirm "Tắt máy" && systemctl poweroff ;;
    esac
  '';
in {
  programs.rofi = {
    enable = true;
    package = pkgs.rofi;
    settings = {
      terminal = "${pkgs.ghostty}/bin/ghostty";
      font = "JetBrainsMono Nerd Font 12";
    };
  };

  home.packages = [ hypr-keys power-menu ];
}
