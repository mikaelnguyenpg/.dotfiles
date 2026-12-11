# modules/desktop/profiles/noctalia/scripts.nix — lệnh `shell-ctl` và `bar-style`
# của bộ "noctalia".
#
# QUY ƯỚC: bộ "wayle" (profiles/wayle/scripts.nix) có lệnh cùng tên, cùng các
# lệnh con. hyprland.lua / rofi.nix chỉ gọi `shell-ctl <lệnh con>`, nên thêm
# lệnh con mới ở đây thì thêm luôn bên wayle (không thì phím đó im lặng khi
# chạy bộ kia). Danh sách lệnh con: modules/home/desktop.nix.
{ pkgs, config, ... }:
let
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

  # Super+B — chọn kiểu thanh trên (6 kiểu, cùng tên với bộ wayle).
  # Sửa ~/.local/state/noctalia/settings.toml một lần + config-reload; file đó
  # ĐÈ lên config Nix. "Khối" = quay về mặc định. Màu thanh do Super+T lo.
  bar-style = pkgs.writeShellScriptBin "bar-style" ''
    state="${config.xdg.stateHome}/theme"; mkdir -p "$state"
    statefile="$state/bar-noctalia"

    # Không có lệnh "reset" nên mỗi kiểu đặt lại ĐỦ mọi khoá bên dưới
    # (giá trị "khoi" = mặc định gốc, xem `noctalia config export full`).
    # Không gọi `noctalia msg config-set` từng khoá: mỗi lần gọi là một lần
    # nạp lại toàn bộ (27 khoá -> thanh/dock nháy 27 lần). Gom hết vào $edits,
    # ghi settings.toml MỘT lần rồi config-reload MỘT lần (xem apply).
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
    apply() {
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
        | rofi -dmenu -i -p "Kiểu thanh (noctalia)" -no-custom -theme-str 'listview { lines: 6; }')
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
    case "$cmd" in
      bar-style)    ${bar-style}/bin/bar-style "$@" ;;

      # Autostart (hyprland.lua gọi lúc Hyprland khởi động). Safety net:
      # service home-manager chỉ tự start khi Hyprland chạy qua UWSM.
      autostart)    systemctl --user start noctalia.service ;;

      # Khoá / nguồn
      lock)         noctalia msg session lock ;;
      lock-suspend) noctalia msg session lock-and-suspend ;;
      power)        noctalia msg panel-toggle launcher /session ;;

      # Clipboard / thông báo
      clipboard)    noctalia msg panel-toggle clipboard ;;
      # Launcher ở chế độ emoji (tiền tố /emo); launcher.auto_paste tự dán
      emoji)        noctalia msg panel-toggle launcher /emo ;;
      dnd)          noctalia msg notification-dnd-toggle ;;
      mute-signal)  ${notify} -a shell "Chưa hỗ trợ trên Noctalia" "Tắt riêng thông báo Signal chỉ có ở bộ wayle (mako). Dùng Super+N (Không làm phiền)." ;;

      # Launcher / wallpaper / chụp màn hình / cài đặt
      launcher)     noctalia msg panel-toggle launcher ;;
      wall-pick)    noctalia msg panel-toggle wallpaper ;;
      wall-next)    noctalia msg wallpaper-next ;;
      wall-prev)    noctalia msg wallpaper-previous ;;
      wall-set)     noctalia msg wallpaper-set "$*" ;;
      # Super+S: chụp vùng → vẽ/chú thích → copy (không tự lưu; nút lưu → ~/Pictures/Screenshots)
      shot)         noctalia msg screenshot-region --annotate --copy-to-clipboard \
                      --no-save-to-file --close-on-copy --directory "$HOME/Pictures/Screenshots" ;;
      settings)     noctalia msg settings-toggle ;;
      dock)         noctalia msg dock-toggle ;;

      *) echo "Dùng: shell-ctl autostart|lock|lock-suspend|power|clipboard|emoji|dnd|mute-signal|launcher|wall-pick|wall-next|wall-prev|wall-set <ảnh>|shot|settings|dock|bar-style [kiểu]  (bộ noctalia)" >&2; exit 2 ;;
    esac
  '';
in {
  home.packages = [ shell-ctl bar-style ];
}
