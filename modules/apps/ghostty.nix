{ config, pkgs, lib, nixGL, ... }:

{
  # Hiệu ứng con trỏ "kéo đuôi" kiểu Neovide (custom shader của Ghostty).
  # Tắt: đổi default thành false rồi `make nixos`; cửa sổ Ghostty đang mở
  # nạp lại config bằng ctrl+shift+, (hoặc mở cửa sổ mới).
  options.my.ghostty.cursorTrail = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Vệt kéo đuôi khi con trỏ di chuyển (ghostty-shaders/cursor_smear.glsl).";
  };

  config.programs.ghostty = {
    enable = true;
    enableZshIntegration = true;
    # QUAN TRỌNG: Bảo Ghostty dùng bản đã wrap nixGL thay vì bản gốc
    package = config.lib.nixGL.wrap pkgs.ghostty; 

    settings = {
       # --- Giao diện ---
       theme = "TokyoNight"; # Hoặc tên bất kỳ bạn tìm thấy trong ghostty +list-themes
       # chỉ NỀN trong suốt, chữ vẫn rõ → để thấp được; khác thang opacity của
       # Hyprland (làm mờ cả cửa sổ, xem bảng trong modules/desktop/hyprland.lua)
       background-opacity = 0.95;
       # File tự sửa, không cần make nixos: ~/.config/ghostty/local
       # (vd `background-opacity = 0.85`), lưu rồi Ctrl+Shift+, để nạp lại.
       # Giá trị trong đó đè lên file này. "?" = không có file cũng không lỗi.
       config-file = [ "?${config.xdg.configHome}/ghostty/local" ];
       background-blur-radius = 20;
  
       # --- Font chữ ---
       font-family = "JetBrainsMono Nerd Font";
       font-size = 12;
  
       # --- Cursor ---
       cursor-style = "block";
       cursor-style-blink = true;
       custom-shader = lib.mkIf config.my.ghostty.cursorTrail "${./ghostty-shaders/cursor_smear.glsl}";

       # --- Cửa sổ ---
       window-decoration = false;
       window-height = 40;
       window-width = 120;
       window-padding-x = 10;
       window-padding-y = 10;
       copy-on-select = true;
  
       # --- Lệnh khởi chạy ---
       command = "${pkgs.zsh}/bin/zsh --login";
  
       # --- Phím tắt ---
       keybind = [
         "ctrl+shift+t=new_tab"
         "ctrl+shift+w=close_surface"
      ];
    };
  };
}
