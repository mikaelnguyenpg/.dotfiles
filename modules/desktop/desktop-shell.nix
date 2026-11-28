# modules/desktop/desktop-shell.nix — chọn desktop shell (thanh trên + wallpaper)
#
#   ĐỔI SHELL: sửa `default` của my.desktop.shell bên dưới rồi `make nixos`
#   (đăng xuất / đăng nhập lại nếu thanh cũ chưa tắt hẳn).
#
#   "wayle"    — modules/desktop/wayle.nix (Rust + GTK4, gọn, Super+B đổi kiểu thanh)
#   "noctalia" — cấu hình ngay dưới đây (C++ native, nhiều tính năng: launcher,
#                control center, dock, lock screen, OSD...; ZaneyOS dùng cái này)
#
# Cả hai đều: tự đổi wallpaper 5' từ Wallpaper-Bank, màu theo wallpaper.
# Những thứ GIỮ NGUYÊN dù chọn shell nào: thông báo (mako, Super+N), khoá
# màn hình (hyprlock), idle (hypridle), rofi, phím tắt.
# Phím phụ thuộc shell đi qua lệnh `shell-ctl` nên hyprland.lua không cần sửa.
{ pkgs, config, lib, ... }:
let
  shell = config.my.desktop.shell;
  viz = config.my.desktop.barVisualizer;
  # ID .desktop của trình quản lý file đang chọn (file-manager.nix), ghim lên dock
  fmDesktopId = if config.my.desktop.fileManager == "thunar" then "thunar" else "org.gnome.Nautilus";
  wallpaperBank = "${config.home.homeDirectory}/Pictures/Wallpaper-Bank/wallpapers";
  notify = "${pkgs.libnotify}/bin/notify-send";

  # Sửa nhiều khoá trong settings.toml của Noctalia trong MỘT lần ghi.
  # stdin: mỗi dòng "đường.dẫn.khoá giá-trị-TOML" (vd: "dock.position 'left'").
  # tomlkit giữ nguyên phần còn lại của file (widget nền, lockscreen, ...);
  # ghi ra file tạm rồi os.replace để Noctalia không đọc phải file ghi dở.
  noctalia-settings-set = pkgs.writers.writePython3Bin "noctalia-settings-set" {
    libraries = [ pkgs.python3Packages.tomlkit ];
    flakeIgnore = [ "E501" ];
  } ''
    import os
    import sys
    import tempfile

    import tomlkit

    path = sys.argv[1]
    try:
        with open(path, encoding="utf-8") as f:
            doc = tomlkit.parse(f.read())
    except FileNotFoundError:
        doc = tomlkit.document()

    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        key, raw = line.split(" ", 1)
        value = tomlkit.parse("v = " + raw)["v"]
        *parents, leaf = key.split(".")
        node = doc
        for p in parents:
            if p not in node:
                node[p] = tomlkit.table()
            node = node[p]
        node[leaf] = value

    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".settings.")
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        f.write(tomlkit.dumps(doc))
    os.chmod(tmp, 0o644)
    os.replace(tmp, path)
  '';

  # Super+B — chọn kiểu thanh trên (cùng 6 kiểu cho cả hai shell).
  #   wayle:    `wayle config set` -> ~/.config/wayle/runtime.toml
  #   noctalia: sửa ~/.local/state/noctalia/settings.toml một lần + config-reload
  # Cả hai file đó ĐÈ lên config Nix. "Khối" = quay về mặc định.
  # Màu thanh vẫn do Super+T / màu theo wallpaper lo.
  bar-style = pkgs.writeShellScriptBin "bar-style" ''
    shell="${shell}"
    state="${config.xdg.stateHome}/theme"; mkdir -p "$state"
    statefile="$state/bar-$shell"

    # ── wayle ──────────────────────────────────────────────────────────────
    wayle_keys="location rounding shadow inset-edge inset-ends background-opacity
                button-variant button-rounding button-bg-opacity padding"
    wset() { wayle config set "bar.$1" "$2" >/dev/null; }
    apply_wayle() {
      for k in $wayle_keys; do wayle config reset "bar.$k" >/dev/null 2>&1; done
      case "$1" in
        khoi) ;;  # mặc định: thanh liền mép, icon trong khối màu
        noi)
          wset inset-edge 0.5; wset inset-ends 1.0; wset rounding '"full"'
          wset shadow '"floating"'; wset background-opacity 85; wset button-rounding '"full"' ;;
        thuoc)
          wset inset-edge 0.3; wset background-opacity 0; wset button-rounding '"full"'
          wset button-variant '"basic"' ;;
        vuong)
          wset inset-edge 0.4; wset inset-ends 0.8; wset rounding '"md"'; wset shadow '"drop"'
          wset button-variant '"icon-square"'; wset button-rounding '"md"' ;;
        toigian)
          wset button-variant '"basic"'; wset button-bg-opacity 0; wset background-opacity 60
          wset padding 0.2 ;;
        duoi)
          apply_wayle noi; wset location '"bottom"' ;;
      esac
    }

    # ── noctalia ───────────────────────────────────────────────────────────
    # Không có lệnh "reset" nên mỗi kiểu đặt lại ĐỦ mọi khoá bên dưới
    # (giá trị "khoi" = mặc định gốc, xem `noctalia config export full`).
    # Không gọi `noctalia msg config-set` từng khoá: mỗi lần gọi là một lần
    # nạp lại toàn bộ (27 khoá -> thanh/dock nháy 27 lần). Gom hết vào $edits,
    # ghi settings.toml MỘT lần rồi config-reload MỘT lần (xem apply_noctalia).
    edits=""
    nset() { edits+="bar.default.$1 $2"$'\n'; }
    #          position edge ends radius opacity capsule cap_pad shadow thick pad concave
    npreset() {
      nset position "'$1'"; nset margin_edge "$2"; nset margin_ends "$3"
      for r in radius radius_top_left radius_top_right radius_bottom_left radius_bottom_right; do
        nset "$r" "$4"
      done
      nset background_opacity "$5"; nset capsule "$6"; nset capsule_padding "$7"
      nset shadow "$8"; nset thickness "$9"; nset padding "''${10}"
      nset concave_edge_corners "''${11}"
    }
    # Dock đi theo kiểu thanh (chỉ đổi dáng; bật/tắt dock là Super+Shift+B)
    dset() { edits+="dock.$1 $2"$'\n'; }
    #          position edge radius opacity shadow concave border icon_size
    dpreset() {
      dset position "'$1'"; dset margin_edge "$2"
      for r in radius radius_top_left radius_top_right radius_bottom_left radius_bottom_right; do
        dset "$r" "$3"
      done
      dset background_opacity "$4"; dset shadow "$5"; dset concave_edge_corners "$6"
      dset border_width "$7"; dset icon_size "$8"
    }
    apply_noctalia() {
      case "$1" in
        khoi)    npreset top    0 100 12 1.0  false 6.0 true  34 14 true
                 dpreset bottom 0 16 0.88 true  true  0.0 48 ;;
        noi)     npreset top    8 12  20 0.85 false 6.0 true  34 14 false
                 dpreset bottom 8 20 0.85 true  false 0.0 48 ;;
        thuoc)   npreset top    6 12  20 0.0  true  6.0 false 34 14 false
                 dpreset bottom 8 24 0.3  false false 1.0 48 ;;
        vuong)   npreset top    6 12  8  0.9  true  4.0 true  34 14 false
                 dpreset bottom 8 8  0.9  true  false 0.0 48 ;;
        toigian) npreset top    0 0   0  0.6  false 6.0 false 28 8  false
                 dpreset bottom 0 0  0.6  false false 0.0 40 ;;
        # thanh nằm dưới -> dock sang cạnh trái để không chồng lên nhau
        duoi)    npreset bottom 8 12  20 0.85 false 6.0 true  34 14 false
                 dpreset left   8 20 0.85 true  false 0.0 48 ;;
      esac
      printf '%s' "$edits" \
        | ${noctalia-settings-set}/bin/noctalia-settings-set "${config.xdg.stateHome}/noctalia/settings.toml" \
        && noctalia msg config-reload >/dev/null
    }

    # ── menu ───────────────────────────────────────────────────────────────
    if [ -n "''${1:-}" ]; then key=$1; else
      cur=$(cat "$statefile" 2>/dev/null || echo khoi)
      mark() { [ "$cur" = "$1" ] && printf '󰄬 ' || printf '   '; }
      choice=$(printf '%s\n' \
        "$(mark khoi)󰕮  Khối (mặc định)" \
        "$(mark noi)󰌨  Nổi, bo tròn" \
        "$(mark thuoc)󰐂  Viên thuốc" \
        "$(mark vuong)󰄱  Icon vuông" \
        "$(mark toigian)󰍴  Tối giản" \
        "$(mark duoi)󰁅  Nổi, ở dưới" \
        | rofi -dmenu -i -p "Kiểu thanh ($shell)" -no-custom -theme-str 'listview { lines: 6; }')
      case "$choice" in
        *Khối*) key=khoi ;; *"Nổi, bo"*) key=noi ;; *thuốc*) key=thuoc ;;
        *vuông*) key=vuong ;; *"Tối giản"*) key=toigian ;; *"ở dưới"*) key=duoi ;;
        *) exit 0 ;;
      esac
    fi
    case "$key" in khoi|noi|thuoc|vuong|toigian|duoi) ;; *) echo "bar-style: không có kiểu '$key'" >&2; exit 2 ;; esac
    "apply_$shell" "$key"
    echo "$key" > "$statefile"
  '';

  shell-ctl = pkgs.writeShellScriptBin "shell-ctl" ''
    # shell-ctl wall-next | wall-prev | wall-set <ảnh> | wall-pick | launcher | shot | settings | bar-style | dock
    shell="${shell}"
    cmd="''${1:-}"; shift || true
    case "$shell:$cmd" in
      *:bar-style)           ${bar-style}/bin/bar-style "$@" ;;
      wayle:wall-next)       wayle wallpaper next ;;
      wayle:wall-prev)       wayle wallpaper previous ;;
      wayle:wall-set)        wayle wallpaper set "$*" ;;
      wayle:settings)        wayle panel settings ;;
      wayle:dock)            ${notify} -a shell "Dock chỉ có với Noctalia" "Đổi shell trong modules/desktop/desktop-shell.nix" ;;
      wayle:launcher)        rofi -show drun ;;
      wayle:wall-pick)       waypaper ;;
      noctalia:launcher)     noctalia msg panel-toggle launcher ;;
      noctalia:wall-pick)    noctalia msg panel-toggle wallpaper ;;
      # Super+S: chụp vùng → vẽ/chú thích → copy (không tự lưu; nút lưu → ~/Pictures/Screenshots)
      noctalia:shot)         noctalia msg screenshot-region --annotate --copy-to-clipboard \
                               --no-save-to-file --close-on-copy --directory "$HOME/Pictures/Screenshots" ;;
      wayle:shot)            mkdir -p "$HOME/Pictures/Screenshots"
                             grim -g "$(slurp)" - | ${pkgs.satty}/bin/satty --filename - \
                               --copy-command wl-copy --actions-on-enter save-to-clipboard --early-exit copy \
                               --output-filename "$HOME/Pictures/Screenshots/%Y-%m-%d_%H-%M-%S.png" ;;
      noctalia:wall-next)    noctalia msg wallpaper-next ;;
      noctalia:wall-prev)    noctalia msg wallpaper-previous ;;
      noctalia:wall-set)     noctalia msg wallpaper-set "$*" ;;
      noctalia:settings)     noctalia msg settings-toggle ;;
      noctalia:dock)         noctalia msg dock-toggle ;;
      *) echo "Dùng: shell-ctl wall-next|wall-prev|wall-set <ảnh>|wall-pick|launcher|shot|settings|bar-style [kiểu]|dock  (shell: $shell)" >&2; exit 2 ;;
    esac
  '';
in {
  options.my.desktop.shell = lib.mkOption {
    type = lib.types.enum [ "wayle" "noctalia" ];
    default = "noctalia"; # ← ĐỔI Ở ĐÂY: "wayle" | "noctalia"
    description = "Desktop shell (thanh trên + wallpaper) dùng trên Hyprland.";
  };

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

  config = lib.mkMerge [
    { home.packages = [ shell-ctl bar-style ]; }

    (lib.mkIf (shell == "noctalia") {
      # Theme GTK3 giống libadwaita; template "gtk3" của Noctalia chuyển
      # gtk-theme giữa adw-gtk3 / adw-gtk3-dark theo sáng/tối (xem theme.templates)
      home.packages = [ pkgs.adw-gtk3 ];

      programs.noctalia = {
        enable = true;
        systemd.enable = true;
        # Giá trị mặc định; chỉnh trong Settings của Noctalia (Super+Shift+T)
        # sẽ ghi đè lúc chạy. Tham khảo: example.toml trong source noctalia.
        settings = {
          # mako giữ việc hiện thông báo (Super+N / Super+Alt+N dùng makoctl)
          notification.enable_daemon = false;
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
    })
  ];
}
