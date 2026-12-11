# modules/desktop/profiles/wayle — BỘ "wayle": thanh wayle + các tool rời
# (hyprlock, hypridle, mako, batsignal, cliphist, hyprpolkitagent, nm-applet,
# blueman-applet). Chọn bộ: modules/home/desktop.nix.
#
#   bar.nix     thanh wayle, wallpaper, waypaper
#   mako.nix    thông báo + notif-mode (Super+N, Super+Alt+N)
#   scripts.nix shell-ctl, bar-style (Super+B)
#   theme.nix   màu theo wallpaper cho theme-sync / Super+T
#   file này    khoá màn hình, idle, pin yếu, clipboard, polkit
#
# Các tool rời được chạy lúc đăng nhập bởi `shell-ctl autostart` (scripts.nix).
{ pkgs, ... }: {
  imports = [ ./bar.nix ./mako.nix ./scripts.nix ./theme.nix ];

  # Không có settings thì home-manager không ghi hypridle.conf -> hypridle
  # crash rồi restart mỗi 10s.
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
      };
      listener = [
        { timeout = 600; on-timeout = "loginctl lock-session"; } # 10 phút -> khoá
      ];
    };
  };
  programs.hyprlock.enable = true;

  # Hyprland không tự báo pin yếu (GNOME/KDE mới có) -> batsignal gửi thông
  # báo qua mako. Ngưỡng khớp với services.upower ở hosts/nixos/power.nix
  # (25/15/8%; tới 8% upower tự suspend).
  services.batsignal = {
    enable = true;
    extraArgs = [
      "-w" "25" "-c" "15" "-d" "8"
      "-W" "Pin còn dưới 25% — nên cắm sạc"
      "-C" "Pin còn dưới 15% — lưu công việc và cắm sạc ngay!"
      "-p" # báo khi cắm/rút sạc
    ];
  };

  home.packages = with pkgs; [
    cliphist          # lịch sử clipboard (Super+V)
    rofimoji wtype    # chọn emoji (Super+.) và gõ vào cửa sổ
    hyprpolkitagent   # hộp xác thực admin
  ];
}
