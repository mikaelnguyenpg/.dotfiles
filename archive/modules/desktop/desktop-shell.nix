# modules/desktop/desktop-shell.nix — phần DÙNG CHUNG cho 2 bộ desktop:
# lệnh `shell-ctl`, `bar-style`, và option my.desktop.shell (tên bộ đang chạy).
#
#   CHỌN BỘ: sửa `profile` trong modules/home/desktop.nix rồi `make nixos`,
#   sau đó đăng xuất / đăng nhập lại.
#
#   "noctalia" — modules/desktop/profiles/noctalia/ (C++ native, nhiều tính năng:
#                launcher, control center, dock, lock screen, OSD...)
#   "wayle"    — modules/desktop/profiles/wayle/ (thanh wayle + các tool rời)
#
# Mỗi bộ lo CẢ BỘ, không chỉ thanh trên:
#
#   Việc                 "noctalia" (mặc định)        "wayle"
#   thanh/wallpaper/màu  Noctalia                     wayle (wayle/bar.nix)
#   khoá màn hình        lockscreen của Noctalia      hyprlock
#   idle (10' tự khoá)   idle của Noctalia            hypridle
#   thông báo            daemon của Noctalia          mako (wayle/mako.nix)
#   clipboard (Super+V)  panel clipboard Noctalia     cliphist + rofi
#   menu nguồn (Super+X) launcher /session Noctalia   rofi power-menu
#   polkit               agent của Noctalia           hyprpolkitagent
#   pin yếu              Noctalia                     batsignal
#   icon mạng/bluetooth  widget trên thanh Noctalia   nm-applet, blueman-applet
#
# Cả hai đều: tự đổi wallpaper 5' từ Wallpaper-Bank, màu theo wallpaper.
# Dùng chung: rofi (Super+R), phím tắt, theme-sync (Super+T).
# Phím phụ thuộc shell đi qua lệnh `shell-ctl` (autostart cũng vậy) nên
# hyprland.lua không cần sửa khi đổi.
{ pkgs, config, lib, ... }:
let
  shell = config.my.desktop.shell;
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
    #           autostart | lock | lock-suspend | power | clipboard | dnd | mute-signal
    shell="${shell}"
    cmd="''${1:-}"; shift || true
    # Chạy nền, tách khỏi script (dùng cho autostart)
    bg() { ${pkgs.util-linux}/bin/setsid -f "$@" >/dev/null 2>&1; }
    case "$shell:$cmd" in
      *:bar-style)           ${bar-style}/bin/bar-style "$@" ;;

      # ── Autostart (hyprland.lua gọi lúc Hyprland khởi động) ────────────────
      # Safety net: service home-manager chỉ tự start khi Hyprland chạy qua UWSM.
      noctalia:autostart)    systemctl --user start noctalia.service ;;
      wayle:autostart)       systemctl --user start hypridle.service
                             systemctl --user start wayle.service
                             bg mako
                             bg wl-paste --watch cliphist store
                             bg hyprpolkitagent
                             bg nm-applet --indicator
                             bg blueman-applet ;;

      # ── Khoá / nguồn ───────────────────────────────────────────────────────
      noctalia:lock)         noctalia msg session lock ;;
      noctalia:lock-suspend) noctalia msg session lock-and-suspend ;;
      noctalia:power)        noctalia msg panel-toggle launcher /session ;;
      wayle:lock)            hyprlock ;;
      # Lock trước rồi mới suspend, tránh lộ màn hình vài giây lúc chờ ngủ
      wayle:lock-suspend)    hyprlock & sleep 1 && systemctl suspend ;;
      wayle:power)           power-menu ;;

      # ── Clipboard / thông báo ──────────────────────────────────────────────
      noctalia:clipboard)    noctalia msg panel-toggle clipboard ;;
      noctalia:dnd)          noctalia msg notification-dnd-toggle ;;
      noctalia:mute-signal)  ${notify} -a shell "Chưa hỗ trợ trên Noctalia" "Tắt riêng thông báo Signal chỉ có ở bộ wayle (mako). Dùng Super+N (Không làm phiền)." ;;
      wayle:clipboard)       cliphist list | rofi -dmenu | cliphist decode | wl-copy ;;
      wayle:dnd)             notif-mode do-not-disturb ;;
      wayle:mute-signal)     notif-mode mute-signal ;;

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
      *) echo "Dùng: shell-ctl wall-next|wall-prev|wall-set <ảnh>|wall-pick|launcher|shot|settings|bar-style [kiểu]|dock|autostart|lock|lock-suspend|power|clipboard|dnd|mute-signal  (shell: $shell)" >&2; exit 2 ;;
    esac
  '';
in {
  options.my.desktop.shell = lib.mkOption {
    type = lib.types.enum [ "wayle" "noctalia" ];
    # Không có default: file bộ (profiles/*/default.nix) tự đặt giá trị.
    # Đổi bộ ở modules/home/desktop.nix, KHÔNG sửa ở đây.
    description = "Bộ desktop đang chạy (do profiles/<bộ> đặt).";
  };

  config.home.packages = [ shell-ctl bar-style ];
}

