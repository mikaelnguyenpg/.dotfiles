# modules/desktop/wayle.nix
# HyprPanel is archived (2026-04-27); upstream migrated to Wayle
# (https://wayle.app). Wayle's `services.wayle` home-manager module manages
# its own systemd user service, so no autostart needed in hyprland.lua.
{ pkgs, config, lib, ... }:
let
  wallpaperDir = "${config.home.homeDirectory}/Pictures/Wallpapers";
  wallpaperBank = "${config.home.homeDirectory}/Pictures/Wallpaper-Bank/wallpapers";

  # TẠM THỜI (2026-11): nixpkgs @ f4a03c0 link wayle với sqlite của hệ thống
  # nhưng package quên khai báo sqlite -> "ld: cannot find -lsqlite3".
  # Chỉ thêm khi còn thiếu, nixpkgs sửa rồi thì tự thành no-op -> xoá được.
  wayle =
    if lib.elem pkgs.sqlite (pkgs.wayle.buildInputs or [ ]) then pkgs.wayle
    else pkgs.wayle.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.sqlite ];
    });

  # Super+B — chọn kiểu thanh trên. Dùng `wayle config set` (ghi vào
  # ~/.config/wayle/runtime.toml, đè lên config Nix bên dưới); "Khối" = reset
  # hết các khoá này về config Nix. Màu vẫn do Super+T / matugen lo.
  bar-style = pkgs.writeShellScriptBin "bar-style" ''
    state="${config.xdg.stateHome}/theme"; mkdir -p "$state"
    keys="location rounding shadow inset-edge inset-ends background-opacity
          button-variant button-rounding button-bg-opacity padding"
    reset_all() { for k in $keys; do wayle config reset "bar.$k" >/dev/null 2>&1; done; }
    set_() { wayle config set "bar.$1" "$2" >/dev/null; }

    apply() {
      reset_all
      case "$1" in
        khoi) ;;  # mặc định: thanh liền mép, icon trong khối màu
        noi)
          set_ inset-edge 0.5; set_ inset-ends 1.0; set_ rounding '"full"'
          set_ shadow '"floating"'; set_ background-opacity 85; set_ button-rounding '"full"' ;;
        thuoc)
          set_ inset-edge 0.3; set_ background-opacity 0; set_ button-rounding '"full"'
          set_ button-variant '"basic"' ;;
        vuong)
          set_ inset-edge 0.4; set_ inset-ends 0.8; set_ rounding '"md"'; set_ shadow '"drop"'
          set_ button-variant '"icon-square"'; set_ button-rounding '"md"' ;;
        toigian)
          set_ button-variant '"basic"'; set_ button-bg-opacity 0; set_ background-opacity 60
          set_ padding 0.2 ;;
        duoi)
          apply noi; set_ location '"bottom"'; return ;;
      esac
    }

    if [ -n "''${1:-}" ]; then choice_key=$1; else
      cur=$(cat "$state/bar" 2>/dev/null || echo khoi)
      mark() { [ "$cur" = "$1" ] && printf '󰄬 ' || printf '   '; }
      choice=$(printf '%s\n' \
        "$(mark khoi)󰕮  Khối (mặc định)" \
        "$(mark noi)󰌨  Nổi, bo tròn" \
        "$(mark thuoc)󰐂  Viên thuốc" \
        "$(mark vuong)󰄱  Icon vuông" \
        "$(mark toigian)󰍴  Tối giản" \
        "$(mark duoi)󰁅  Nổi, ở dưới" \
        | rofi -dmenu -i -p "Kiểu thanh" -no-custom -theme-str 'listview { lines: 6; }')
      case "$choice" in
        *Khối*) choice_key=khoi ;; *"Nổi, bo"*) choice_key=noi ;; *thuốc*) choice_key=thuoc ;;
        *vuông*) choice_key=vuong ;; *"Tối giản"*) choice_key=toigian ;; *"ở dưới"*) choice_key=duoi ;;
        *) exit 0 ;;
      esac
    fi
    apply "$choice_key"
    echo "$choice_key" > "$state/bar"
  '';
in {
  # Gom vài wallpaper vào 1 thư mục để wayle list/cycle được (giữ luôn 3 hình
  # mặc định của Hyprland — wall0/1/2.png, trong đó có hình "cô gái ngồi" —
  # phòng khi muốn quay lại).
  home.file = {
    "Pictures/Wallpapers/hyprland-wall0.png".source = "${pkgs.hyprland}/share/hypr/wall0.png";
    "Pictures/Wallpapers/hyprland-wall1.png".source = "${pkgs.hyprland}/share/hypr/wall1.png";
    "Pictures/Wallpapers/hyprland-wall2.png".source = "${pkgs.hyprland}/share/hypr/wall2.png";
    "Pictures/Wallpapers/nixos-simple-blue.png".source =
      "${pkgs.nixos-artwork.wallpapers.simple-blue}/share/backgrounds/nixos/nix-wallpaper-simple-blue.png";
    "Pictures/Wallpapers/nixos-catppuccin-mocha.png".source =
      "${pkgs.nixos-artwork.wallpapers.catppuccin-mocha}/share/backgrounds/nixos/nixos-wallpaper-catppuccin-mocha.png";
    "Pictures/Wallpapers/nixos-dracula.png".source =
      "${pkgs.nixos-artwork.wallpapers.dracula}/share/backgrounds/nixos/nix-wallpaper-dracula.png";
  };

  # waypaper: cửa sổ xem trước & chọn wallpaper bằng chuột. backend "none" +
  # post_command -> waypaper chỉ chọn hình, còn việc đặt hình vẫn do wayle làm
  # (giữ auto-retheme matugen, không 2 tool tranh nhau vẽ nền).
  # use_xdg_state: waypaper ghi trạng thái vào ~/.local/state thay vì ghi đè
  # config.ini (file này do Nix quản lý, chỉ đọc).
  home.packages = [ pkgs.waypaper bar-style ];
  xdg.configFile."waypaper/config.ini".text = ''
    [Settings]
    folder = ${wallpaperBank}
    all_subfolders = True
    backend = none
    fill = fill
    post_command = wayle wallpaper set $wallpaper
    use_xdg_state = True
  '';

  services.wayle = {
    enable = true;
    package = wayle;
    autoInstallDependencies = true;
    settings = {
      # bar.layout phải là MẢNG các layout theo từng monitor (schema: BarLayout[]),
      # và tên module đúng theo BarModule enum (vd: "hyprland-workspaces", không phải "workspaces").
      bar.layout = [
        {
          left = [ "hyprland-workspaces" ];
          center = [ "clock" ];
          # systray: hiện icon của app chạy nền (nm-applet -> menu VPN/WireGuard,
          # fcitx, blueman, signal, pritunl, ...)
          right = [ "media" "microphone" "volume" "network" "bluetooth" "battery" "systray" "dashboard" ];
        }
      ];
      # Auto-retheme: đổi wallpaper (qua `wayle wallpaper set ...`) là màu bar/
      # dropdown tự đổi theo (Material You), nhờ matugen trích màu từ ảnh.
      # Cần package matugen + swww (xem hypr-daemons.nix).
      styling.theme-provider = "matugen";
      wallpaper = {
        cycling-enabled = true;
        cycling-mode = "shuffle";
        cycling-interval-mins = 5;
        # Bộ ảnh riêng của bạn (~160 hình), không phải thư mục curated ở trên.
        # Lưu ý: chỉnh wallpaper trong Settings của wayle sẽ ghi vào
        # ~/.config/wayle/runtime.toml và ĐÈ lên các giá trị ở đây
        # -> `wayle config reset wallpaper.<field>` để quay về config Nix.
        cycling-directory = wallpaperBank;
        monitors = [ { name = "eDP-1"; fit-mode = "fill"; } ];
      };
      modules = {
        clock.format = "%H:%M";
        # Default (loginctl lock-session / terminate-session) cần 1 trình lắng
        # nghe D-Bus signal từ logind mà Hyprland không có sẵn (GNOME thì có
        # gnome-shell làm việc này) nên bấm không có tác dụng. Đổi sang đúng
        # lệnh mà keybind $mod+SHIFT+L / $mod+SHIFT+E trong hyprland.lua đang
        # dùng và đã biết chắc hoạt động.
        dashboard = {
          dropdown-lock-command = "hyprlock";
          # Hyprland >= 0.57: dispatcher là biểu thức Lua
          dropdown-logout-command = "hyprctl dispatch 'hl.dsp.exit()'";
        };
      };
    };
  };
}
