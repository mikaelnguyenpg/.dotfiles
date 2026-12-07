# modules/desktop/theme.nix — đổi màu toàn hệ thống (Super+T)
#
# Nguồn màu:
#   - "auto": wayle (theme-provider = matugen) mỗi lần đổi wallpaper ghi
#     ~/.cache/wayle/matugen-colors.json → systemd path unit thấy file đổi →
#     chạy theme-sync → đổ màu sang ghostty, rofi, viền cửa sổ Hyprland.
#   - theme cố định (tokyonight, catppuccin, gruvbox, nord): bảng màu bên dưới.
# Chế độ đang chọn lưu ở ~/.local/state/theme/mode. File màu sinh ra nằm ở
# ~/.cache/theme/ (config Nix chỉ "nạp" các file này, không bị ghi đè).
# Bước 2 (chưa làm): hyprlock, mako. Thanh wayle luôn theo wallpaper.
{ pkgs, config, lib, ... }:
let
  cache = "${config.xdg.cacheHome}/theme";

  # Nguồn màu "theo wallpaper" tuỳ shell (modules/desktop/desktop-shell.nix):
  #   wayle    → JSON matugen wayle tự ghi
  #   noctalia → file text "tên #hex" do template bên dưới sinh ra mỗi lần đổi màu
  isNoctalia = config.my.desktop.shell == "noctalia";
  colorsFile =
    if isNoctalia then "${cache}/noctalia-colors.txt"
    else "${config.xdg.cacheHome}/wayle/matugen-colors.json";
  noctaliaTemplate = pkgs.writeText "noctalia-colors.tpl" ''
    <* for name, value in colors *>
    {{ name }} {{ value.default.hex }}
    <* endfor *>
  '';
  readColors =
    if isNoctalia then ''
      while read -r k v; do
        [[ "$v" =~ ^#[0-9a-fA-F]{6}$ ]] && C[$k]=$v
      done < "$src"
    '' else ''
      m=$(jq -r '.mode // "dark"' "$src")
      # Một lần jq: in "tên màu" mỗi dòng; chỉ nhận mã hex hợp lệ.
      while read -r k v; do
        [[ "$v" =~ ^#[0-9a-fA-F]{6}$ ]] && C[$k]=$v
      done < <(jq -r --arg m "$m" '.colors | to_entries[] | "\(.key) \(.value[$m].color)"' "$src")
    '';
  # Tên palette builtin của Noctalia tương ứng theme cố định
  noctaliaScheme = {
    auto = "wallpaper m3-tonal-spot"; tokyonight = "builtin Tokyo-Night";
    catppuccin = "builtin Catppuccin"; gruvbox = "builtin Gruvbox"; nord = "builtin Nord";
  };

  # Bảng màu theme cố định: bg bgalt fg muted accent accent2 onaccent urgent | tên theme ghostty
  fixedThemes = {
    tokyonight = { c = "#1a1b26 #24283b #c0caf5 #565f89 #7aa2f7 #bb9af7 #1a1b26 #f7768e"; ghostty = "TokyoNight"; };
    catppuccin = { c = "#1e1e2e #313244 #cdd6f4 #6c7086 #cba6f7 #89b4fa #1e1e2e #f38ba8"; ghostty = "Catppuccin Mocha"; };
    gruvbox    = { c = "#282828 #3c3836 #ebdbb2 #928374 #fabd2f #fe8019 #282828 #fb4934"; ghostty = "Gruvbox Dark"; };
    nord       = { c = "#2e3440 #3b4252 #eceff4 #4c566a #88c0d0 #81a1c1 #2e3440 #bf616a"; ghostty = "Nord"; };
  };
  fixedCase = lib.concatStrings (lib.mapAttrsToList (name: t: ''
    ${name}) read -r bg bgalt fg muted accent accent2 onaccent urgent <<< "${t.c}"; ghostty_theme="${t.ghostty}" ;;
  '') fixedThemes);

  theme-sync = pkgs.writeShellScriptBin "theme-sync" ''
    set -u
    PATH=${lib.makeBinPath [ pkgs.jq pkgs.coreutils pkgs.procps pkgs.gnugrep ]}:$PATH
    state="${config.xdg.stateHome}/theme"
    out="${cache}"
    src="${colorsFile}"
    mkdir -p "$state" "$out"
    mode=$(cat "$state/mode" 2>/dev/null || echo auto)

    ghostty_theme=""
    case "$mode" in
    ${fixedCase}
      *)
        mode=auto
        [ -r "$src" ] || { echo "theme-sync: chưa có $src"; exit 0; }
        declare -A C
    ${readColors}
        bg=''${C[surface]:-#1a1b26};            bgalt=''${C[surface_container_high]:-#24283b}
        fg=''${C[on_surface]:-#c0caf5};         muted=''${C[outline]:-#565f89}
        accent=''${C[primary]:-#7aa2f7};        accent2=''${C[tertiary]:-#bb9af7}
        onaccent=''${C[on_primary]:-#1a1b26};   urgent=''${C[error]:-#f7768e}
        ;;
    esac

    # ── ghostty ──────────────────────────────────────────────────────────────
    if [ -n "$ghostty_theme" ]; then
      echo "theme = $ghostty_theme" > "$out/ghostty.tmp"
    else
      {
        echo "background = $bg"
        echo "foreground = $fg"
        echo "cursor-color = $accent"
        echo "selection-background = ''${C[primary_container]:-$bgalt}"
        echo "selection-foreground = ''${C[on_primary_container]:-$fg}"
        # Không lấy 16 màu ANSI từ base16 của matugen: thường gần như toàn
        # xám (đã thử) -> chữ khó đọc. Giữ palette của theme chính (TokyoNight
        # trong ghostty.nix), chỉ đổi nền/chữ/con trỏ/vùng chọn theo wallpaper.
      } > "$out/ghostty.tmp"
    fi
    mv "$out/ghostty.tmp" "$out/ghostty"

    # ── rofi ─────────────────────────────────────────────────────────────────
    cat > "$out/rofi.tmp" <<EOF
    * {
      bg: $bg; bg-alt: $bgalt; fg: $fg; muted: $muted;
      accent: $accent; on-accent: $onaccent; urgent: $urgent;
      background-color: transparent; text-color: @fg;
      font: "JetBrainsMono Nerd Font 12";
    }
    window { background-color: @bg; border: 2px; border-color: @accent; border-radius: 12px; width: 40em; padding: 12px; }
    mainbox { spacing: 10px; }
    inputbar { background-color: @bg-alt; border-radius: 8px; padding: 8px 12px; spacing: 10px; children: [ prompt, entry ]; }
    prompt { text-color: @accent; }
    entry { placeholder: "Tìm…"; placeholder-color: @muted; }
    listview { lines: 10; spacing: 4px; scrollbar: false; }
    element { padding: 6px 10px; border-radius: 8px; spacing: 10px; }
    element selected { background-color: @accent; text-color: @on-accent; }
    element urgent { text-color: @urgent; }
    element-text, element-icon { background-color: transparent; text-color: inherit; }
    element-icon { size: 1.2em; }
    EOF
    mv "$out/rofi.tmp" "$out/rofi.rasi"

    # ── Hyprland (viền cửa sổ) ───────────────────────────────────────────────
    a=''${accent#\#}; a2=''${accent2#\#}; mu=''${muted#\#}
    echo "hl.config({ general = { col = { active_border = { colors = {\"rgba(''${a}ee)\", \"rgba(''${a2}ee)\"}, angle = 45 }, inactive_border = \"rgba(''${mu}aa)\" } } })" \
      > "$out/hyprland.lua"

    # ── Áp dụng ngay ─────────────────────────────────────────────────────────
    if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null; then
      hyprctl eval "$(cat "$out/hyprland.lua")" >/dev/null 2>&1 || hyprctl reload config-only >/dev/null 2>&1
    fi
    # Ghostty >= 1.2: SIGUSR2 = nạp lại config (khớp đúng tên tiến trình, không -f)
    pkill -USR2 -x .ghostty-wrappe 2>/dev/null; pkill -USR2 -x ghostty 2>/dev/null
    echo "theme-sync: $mode"
  '';

  # Super+T — chọn chế độ màu
  theme-menu = pkgs.writeShellScriptBin "theme-menu" ''
    state="${config.xdg.stateHome}/theme"; mkdir -p "$state"
    cur=$(cat "$state/mode" 2>/dev/null || echo auto)
    mark() { [ "$cur" = "$1" ] && printf '󰄬 ' || printf '   '; }
    choice=$(printf '%s\n' \
      "$(mark auto)󰸉  Theo wallpaper (tự đổi)" \
      "$(mark tokyonight)󰏘  Tokyo Night" \
      "$(mark catppuccin)󰏘  Catppuccin Mocha" \
      "$(mark gruvbox)󰏘  Gruvbox" \
      "$(mark nord)󰏘  Nord" \
      | rofi -dmenu -i -p "Theme" -no-custom -theme-str 'listview { lines: 5; }')
    case "$choice" in
      *wallpaper*)  new=auto ;;
      *Tokyo*)      new=tokyonight ;;
      *Catppuccin*) new=catppuccin ;;
      *Gruvbox*)    new=gruvbox ;;
      *Nord*)       new=nord ;;
      *) exit 0 ;;
    esac
    echo "$new" > "$state/mode"
    ${lib.optionalString isNoctalia ''
      # Thanh Noctalia cũng đổi theo (wayle thì luôn theo wallpaper)
      case "$new" in
        ${lib.concatStrings (lib.mapAttrsToList (k: v: "${k}) noctalia msg color-scheme-set ${v} >/dev/null 2>&1 ;; ") noctaliaScheme)}
      esac
    ''}
    ${theme-sync}/bin/theme-sync >/dev/null
    ${pkgs.libnotify}/bin/notify-send -a theme -t 2000 "Theme: $new"
  '';
in {
  home.packages = [ theme-sync theme-menu ];

  # Noctalia: mỗi lần đổi palette thì render template → file màu cho theme-sync
  programs.noctalia.settings.theme.templates.user.theme_sync = lib.mkIf isNoctalia {
    input_path = "${noctaliaTemplate}";
    output_path = "${cache}/noctalia-colors.txt";
  };

  # ghostty nạp file màu SAU config chính ("?" = bỏ qua nếu chưa có file)
  programs.ghostty.settings.config-file = [ "?${cache}/ghostty" ];
  # rofi dùng theme sinh ra
  programs.rofi.theme = "${cache}/rofi.rasi";

  # Chạy theme-sync khi shell ghi bảng màu mới (đổi wallpaper)
  systemd.user.services.theme-sync = {
    Unit = { Description = "Đổ màu theme sang ghostty/rofi/Hyprland"; After = [ "graphical-session.target" ]; };
    Service = { Type = "oneshot"; ExecStart = "${theme-sync}/bin/theme-sync"; };
    Install.WantedBy = [ "graphical-session.target" ];
  };
  systemd.user.paths.theme-sync = {
    Unit.Description = "Theo dõi bảng màu theo wallpaper (wayle/noctalia)";
    Path.PathChanged = colorsFile;
    Install.WantedBy = [ "default.target" ];
  };

  # Lần đầu (chưa có file) thì sinh ngay để rofi không thiếu theme
  home.activation.themeSync = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    [ -f "${cache}/rofi.rasi" ] || ${theme-sync}/bin/theme-sync >/dev/null 2>&1 || true
  '';
}
