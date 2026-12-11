# modules/home/desktop.nix — Hyprland desktop, độc lập với tier CLI
#
# ── CHỌN BỘ DESKTOP ── sửa `profile` bên dưới rồi `make nixos`, sau đó
# đăng xuất / đăng nhập lại. Chỉ thư mục của bộ được chọn được đọc.
#
#   Việc                 "noctalia" (mặc định)        "wayle"
#   thanh/wallpaper/màu  Noctalia                     wayle (wayle/bar.nix)
#   khoá màn hình        lockscreen của Noctalia      hyprlock
#   idle (10' tự khoá)   idle của Noctalia            hypridle
#   thông báo            daemon của Noctalia          mako (wayle/mako.nix)
#   clipboard (Super+V)  panel clipboard Noctalia     cliphist + rofi
#   emoji (Super+.)      launcher /emo Noctalia       rofimoji + rofi
#   menu nguồn (Super+X) launcher /session Noctalia   rofi power-menu
#   polkit               agent của Noctalia           hyprpolkitagent
#   pin yếu              Noctalia                     batsignal
#   icon mạng/bluetooth  widget trên thanh Noctalia   nm-applet, blueman-applet
#   dock (Super+Shift+B) có                           không
#
# Mỗi bộ = một thư mục modules/desktop/profiles/<bộ>/, phải cung cấp:
#   - lệnh `shell-ctl` (scripts.nix) với ĐỦ các lệnh con mà hyprland.lua /
#     rofi.nix gọi: autostart lock lock-suspend power clipboard emoji dnd mute-signal
#     launcher wall-pick wall-next wall-prev wall-set shot settings dock bar-style
#   - lệnh `bar-style` (Super+B)
#   - my.desktop.theme.* (theme.nix): file màu theo wallpaper cho theme-sync
let
  profile = "noctalia"; # ← ĐỔI Ở ĐÂY: "noctalia" | "wayle"
in
{ ... }: {
  imports = [
    # Dùng chung cho cả 2 bộ
    ../desktop/hypr-config.nix
    ../desktop/file-manager.nix
    ../desktop/rofi.nix
    ../desktop/theme.nix
    ../desktop/hypr-daemons.nix

    # Bộ đang chọn
    (../desktop/profiles + "/${profile}")
  ];
}
