# modules/desktop/profiles/wayle/scripts.nix — lệnh `shell-ctl` và `bar-style`
# của bộ "wayle".
#
# QUY ƯỚC: bộ "noctalia" (profiles/noctalia/scripts.nix) có lệnh cùng tên, cùng
# các lệnh con. hyprland.lua / rofi.nix chỉ gọi `shell-ctl <lệnh con>`, nên thêm
# lệnh con mới ở đây thì thêm luôn bên noctalia (không thì phím đó im lặng khi
# chạy bộ kia). Danh sách lệnh con: modules/home/desktop.nix.
{ pkgs, config, ... }:
let
  notify = "${pkgs.libnotify}/bin/notify-send";

  # Super+B — chọn kiểu thanh trên (6 kiểu, cùng tên với bộ noctalia).
  # `wayle config set` -> ~/.config/wayle/runtime.toml, file đó ĐÈ lên config
  # Nix. "Khối" = quay về mặc định. Màu thanh do Super+T / wallpaper lo.
  bar-style = pkgs.writeShellScriptBin "bar-style" ''
    state="${config.xdg.stateHome}/theme"; mkdir -p "$state"
    statefile="$state/bar-wayle"

    keys="location rounding shadow inset-edge inset-ends background-opacity
          button-variant button-rounding button-bg-opacity padding"
    wset() { wayle config set "bar.$1" "$2" >/dev/null; }
    apply() {
      for k in $keys; do wayle config reset "bar.$k" >/dev/null 2>&1; done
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
          apply noi; wset location '"bottom"' ;;
      esac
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
        | rofi -dmenu -i -p "Kiểu thanh (wayle)" -no-custom -theme-str 'listview { lines: 6; }')
      case "$choice" in
        *Khối*) key=khoi ;; *"Nổi, bo"*) key=noi ;; *thuốc*) key=thuoc ;;
        *vuông*) key=vuong ;; *"Tối giản"*) key=toigian ;; *"ở dưới"*) key=duoi ;;
        *) exit 0 ;;
      esac
    fi
    case "$key" in khoi|noi|thuoc|vuong|toigian|duoi) ;; *) echo "bar-style: không có kiểu '$key'" >&2; exit 2 ;; esac
    apply "$key"
    echo "$key" > "$statefile"
  '';

  shell-ctl = pkgs.writeShellScriptBin "shell-ctl" ''
    cmd="''${1:-}"; shift || true
    # Chạy nền, tách khỏi script (dùng cho autostart)
    bg() { ${pkgs.util-linux}/bin/setsid -f "$@" >/dev/null 2>&1; }
    case "$cmd" in
      bar-style)    ${bar-style}/bin/bar-style "$@" ;;

      # Autostart (hyprland.lua gọi lúc Hyprland khởi động). Safety net:
      # service home-manager chỉ tự start khi Hyprland chạy qua UWSM.
      autostart)    systemctl --user start hypridle.service
                    systemctl --user start wayle.service
                    bg mako
                    bg wl-paste --watch cliphist store
                    bg hyprpolkitagent
                    # XDG autostart (UWSM) thường đã chạy 2 applet này
                    pgrep -x nm-applet >/dev/null || bg nm-applet --indicator
                    pgrep -f blueman-applet >/dev/null || bg blueman-applet ;;

      # Khoá / nguồn
      lock)         hyprlock ;;
      # Lock trước rồi mới suspend, tránh lộ màn hình vài giây lúc chờ ngủ
      lock-suspend) hyprlock & sleep 1 && systemctl suspend ;;
      power)        power-menu ;;

      # Clipboard / thông báo
      clipboard)    cliphist list | rofi -dmenu | cliphist decode | wl-copy ;;
      # Chọn emoji bằng rofi; Enter = gõ vào cửa sổ đang mở (wtype), kèm copy
      emoji)        rofimoji --selector rofi --typer wtype --clipboarder wl-copy --action type copy ;;
      dnd)          notif-mode do-not-disturb ;;
      mute-signal)  notif-mode mute-signal ;;

      # Launcher / wallpaper / chụp màn hình / cài đặt
      launcher)     rofi -show drun ;;
      wall-pick)    waypaper ;;
      wall-next)    wayle wallpaper next ;;
      wall-prev)    wayle wallpaper previous ;;
      wall-set)     wayle wallpaper set "$*" ;;
      shot)         mkdir -p "$HOME/Pictures/Screenshots"
                    grim -g "$(slurp)" - | ${pkgs.satty}/bin/satty --filename - \
                      --copy-command wl-copy --actions-on-enter save-to-clipboard --early-exit copy \
                      --output-filename "$HOME/Pictures/Screenshots/%Y-%m-%d_%H-%M-%S.png" ;;
      settings)     wayle panel settings ;;
      dock)         ${notify} -a shell "Dock chỉ có ở bộ noctalia" "Đổi bộ trong modules/home/desktop.nix" ;;

      *) echo "Dùng: shell-ctl autostart|lock|lock-suspend|power|clipboard|emoji|dnd|mute-signal|launcher|wall-pick|wall-next|wall-prev|wall-set <ảnh>|shot|settings|dock|bar-style [kiểu]  (bộ wayle)" >&2; exit 2 ;;
    esac
  '';
in {
  home.packages = [ shell-ctl bar-style ];
}
