# modules/desktop/profiles/noctalia — BỘ "noctalia": Noctalia lo hết
# (thanh, wallpaper, màu, khoá màn hình, idle, thông báo, clipboard, menu nguồn,
# polkit, pin yếu). Chọn bộ: modules/home/desktop.nix.
#
#   file này    cấu hình Noctalia + visualizer trên thanh
#   scripts.nix shell-ctl, bar-style (Super+B)
#   theme.nix   màu theo wallpaper cho theme-sync / Super+T
{ pkgs, config, lib, ... }:
let
  viz = config.my.desktop.barVisualizer;
  # ID .desktop của trình quản lý file đang chọn (file-manager.nix), ghim lên dock
  fmDesktopId = if config.my.desktop.fileManager == "thunar" then "thunar" else "org.gnome.Nautilus";
  wallpaperBank = "${config.home.homeDirectory}/Pictures/Wallpaper-Bank/wallpapers";
in {
  # Visualizer âm thanh trên thanh trên (chỉ Noctalia). Đổi rồi `make nixos`.
  # Lưu ý: chỉnh widget này trong Settings của Noctalia sẽ đè các giá trị ở đây.
  options.my.desktop.barVisualizer = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = false; # ← BẬT/TẮT: false = bỏ khỏi thanh
      description = "Hiện visualizer âm thanh trên thanh Noctalia.";
    };
    width = lib.mkOption {
      type = lib.types.ints.between 8 1000;
      default = 120; # ← độ rộng (px), tăng nếu muốn to hơn
      description = "Độ rộng visualizer.";
    };
    bands = lib.mkOption {
      type = lib.types.ints.between 2 256;
      default = 24; # ← số cột sóng
      description = "Số cột sóng của visualizer.";
    };
  };

  imports = [ ./scripts.nix ./theme.nix ];

  config = {
    # Theme GTK3 giống libadwaita; template "gtk3" của Noctalia chuyển
    # gtk-theme giữa adw-gtk3 / adw-gtk3-dark theo sáng/tối (xem theme.templates)
    home.packages = [ pkgs.adw-gtk3 ];

    # nm-applet / blueman-applet tự chạy lúc đăng nhập (XDG autostart của
    # package networkmanagerapplet, blueman trong hypr-daemons.nix) → icon
    # wifi/bluetooth trùng với widget của Noctalia. Hidden=true ở
    # ~/.config/autostart đè file cùng tên của package → không tự chạy nữa.
    # App vẫn cài: nm-connection-editor, blueman-manager mở tay được.
    xdg.configFile."autostart/nm-applet.desktop".text = "[Desktop Entry]\nHidden=true\n";
    xdg.configFile."autostart/blueman.desktop".text = "[Desktop Entry]\nHidden=true\n";

    # Noctalia thoát với mã 0 khi mất kết nối Wayland (vd lỗi lúc khoá/ngủ) →
    # on-failure không restart, thanh/dock biến mất. "always" để tự hiện lại
    # (stop khi logout vẫn được tôn trọng).
    systemd.user.services.noctalia.Service = {
      Restart = lib.mkForce "always";
      RestartSec = 2;
    };

    programs.noctalia = {
      enable = true;
      systemd.enable = true;
      # Giá trị mặc định; chỉnh trong Settings của Noctalia (Super+Shift+T)
      # sẽ ghi đè lúc chạy. Xem đủ khoá: `noctalia config export full`.
      settings = {
        # ── Bộ noctalia lo luôn các việc của tool rời (xem bảng đầu file) ──
        # Thông báo (thay mako). Super+N = notification-dnd-toggle.
        notification.enable_daemon = true;
        # Khoá màn hình: lockscreen.enabled mặc định true, tự khoá trước khi
        # ngủ (lock_before_suspend). Xác thực qua PAM "login".
        # Idle (thay hypridle): 10 phút không dùng → khoá
        idle.behavior.lock = { enabled = true; timeout = 600; };
        # Hộp xác thực admin (thay hyprpolkitagent)
        shell.polkit_agent = true;
        # Báo pin yếu (thay batsignal)
        battery.warning_threshold = 15;
        wallpaper = {
          directory = wallpaperBank;
          fill_mode = "crop";
          automation = {
            enabled = true;
            interval_seconds = 300; # 5 phút, giống wayle
            order = "random";
            recursive = true;
          };
        };
        # Thanh trên: như mặc định, thêm visualizer cạnh widget media
        # (bật/tắt bằng my.desktop.barVisualizer ở trên)
        bar.default.end =
          [ "media" ] ++ lib.optional viz.enable "visualizer" ++ [
            "tray" "notifications" "clipboard" "network" "bluetooth"
            "volume" "brightness" "battery" "control-center" "session"
          ];
        # Giữa thanh: đồng hồ + thời tiết (cần location bên dưới)
        bar.default.center = [ "clock" "weather" ];
        widget.weather.type = "weather";
        # Vị trí cho thời tiết (open-meteo, chỉ gửi toạ độ) + giờ mặt trời
        # mọc/lặn cho night light. Có toạ độ thì không cần tra tên thành phố
        # qua api.noctalia.dev.
        location = {
          address = "Hà Nội";
          latitude = 21.0285;
          longitude = 105.8542;
        };
        # Widget thanh khai báo theo dạng [widget.<tên>] + type (gạch dưới),
        # giống [widget.media] trong `noctalia config export full`
        widget.visualizer = lib.mkIf viz.enable {
          type = "audio_visualizer";
          inherit (viz) width bands;
        };

        theme = {
          mode = "dark";
          source = "wallpaper"; # màu theo wallpaper (Super+T đổi được)
          # App GTK (Thunar = GTK3, Nautilus = GTK4) theo màu + sáng/tối của
          # Noctalia: mỗi lần đổi màu, Noctalia ghi ~/.config/gtk-{3,4}.0/noctalia.css,
          # thêm @import vào gtk.css, rồi đổi gtk-theme (adw-gtk3 / adw-gtk3-dark).
          # Tắt: bỏ id ra khỏi list, rồi xoá dòng @import trong gtk.css (hoặc
          # chạy undo-gtk3.sh / undo-gtk4.sh trong share/noctalia/assets/templates).
          templates.builtin_ids = [ "gtk3" "gtk4" ];
        };
        # Dock (Super+Shift+B bật/tắt; `dock-toggle` nhớ lựa chọn qua lần đăng nhập)
        dock = {
          enabled = false;
          auto_hide = false;
          # ID file .desktop (không đuôi), xem ~/.nix-profile/share/applications
          pinned = [ "com.mitchellh.ghostty" "google-chrome" fmDesktopId "code" "signal" ];
        };
      };
    };
  };
}
