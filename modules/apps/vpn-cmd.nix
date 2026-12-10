# modules/apps/vpn-cmd.nix — lệnh `vpn`: bật/tắt WireGuard + OpenVPN qua
# NetworkManager bằng một cú pháp. Dùng ở hosts/nixos/vpn.nix, hosts/ubuntu/vpn.nix:
#   pkgs.callPackage ../../modules/apps/vpn-cmd.nix { }
#
#   vpn                    danh sách (● = đang bật)
#   vpn menu               chọn bằng rofi → bật/tắt
#   vpn up|down <tên>      bật / tắt
#   vpn toggle <tên>       đang bật thì tắt, đang tắt thì bật
#   vpn import <file> [tên]  .conf → WireGuard, .ovpn → OpenVPN (làm 1 lần)
#   vpn rm <tên>           xoá khỏi NetworkManager
#
# Pritunl và Proton VPN có app riêng, không qua lệnh này (Proton VPN tạo kết
# nối WireGuard trong NetworkManager nên vẫn hiện trong `vpn`).
# nmcli lấy từ hệ thống (NixOS: NetworkManager; Ubuntu: apt), không kèm bản Nix
# để khỏi lệch phiên bản với daemon.
{ writeShellApplication, coreutils, gawk, gnugrep, gnused, libnotify }:
writeShellApplication {
  name = "vpn";
  runtimeInputs = [ coreutils gawk gnugrep gnused libnotify ];
  text = ''
    usage() {
      cat >&2 <<'EOF'
    Dùng: vpn                      danh sách (● = đang bật)
          vpn menu                 chọn bằng rofi → bật/tắt
          vpn up|down|toggle <tên>
          vpn import <file> [tên]  .conf = WireGuard, .ovpn = OpenVPN
          vpn rm <tên>
    EOF
      exit 2
    }

    # Kết nối WireGuard ("wireguard") và OpenVPN ("vpn") trong NetworkManager
    names() {
      nmcli -t -f NAME,TYPE connection show | awk -F: '$2=="wireguard"||$2=="vpn"{print $1}'
    }
    list() {
      nmcli -t -f NAME,TYPE,ACTIVE connection show | awk -F: '
        $2=="wireguard"||$2=="vpn" {
          printf "%s %s  (%s)\n", ($3=="yes" ? "●" : "○"), $1, ($2=="vpn" ? "openvpn" : $2)
        }'
    }
    is_active() { nmcli -t -f NAME connection show --active | grep -Fxq -- "$1"; }
    need() { [ -n "''${1:-}" ] || usage; names | grep -Fxq -- "$1" || { echo "vpn: không có '$1'. Xem: vpn" >&2; exit 1; }; }

    up() {
      # --ask: hỏi mật khẩu/OTP trong terminal nếu VPN cần
      if [ -t 0 ]; then nmcli --ask connection up id "$1"; else nmcli connection up id "$1"; fi
    }
    down() { nmcli connection down id "$1"; }
    toggle() { if is_active "$1"; then down "$1"; else up "$1"; fi; }

    cmd="''${1:-ls}"; shift || true
    case "$cmd" in
      ls|list|status) list ;;
      up)     need "''${1:-}"; up "$1" ;;
      down)   need "''${1:-}"; down "$1" ;;
      toggle) need "''${1:-}"; toggle "$1" ;;
      rm)     need "''${1:-}"; nmcli connection delete id "$1" ;;

      menu)
        command -v rofi >/dev/null || { echo "vpn: không có rofi, dùng: vpn up <tên>" >&2; exit 1; }
        choice=$(list | rofi -dmenu -i -p "VPN" -no-custom) || exit 0
        name=$(printf '%s\n' "$choice" | sed -E 's/^[●○] //; s/  \([a-z]+\)$//')
        if toggle "$name" >/dev/null 2>&1; then
          if is_active "$name"; then state="BẬT"; else state="TẮT"; fi
          notify-send -a vpn -t 2500 "VPN $name: $state"
        else
          notify-send -a vpn -u critical "VPN $name: lỗi" "Chạy trong terminal để xem: vpn toggle '$name'"
        fi
        ;;

      import)
        file="''${1:-}"; [ -r "$file" ] || usage
        case "$file" in
          *.conf) type=wireguard ;;
          *.ovpn) type=openvpn ;;
          *) echo "vpn: chỉ nhận .conf (WireGuard) hoặc .ovpn (OpenVPN)" >&2; exit 1 ;;
        esac
        nmcli connection import type "$type" file "$file"
        # NetworkManager đặt tên kết nối = tên file (bỏ đuôi)
        id=$(basename "$file"); id="''${id%.*}"
        # Không tự bật khi khởi động máy; bật khi cần bằng `vpn up`
        nmcli connection modify id "$id" connection.autoconnect no
        if [ -n "''${2:-}" ]; then
          nmcli connection modify id "$id" connection.id "$2"; id=$2
        fi
        echo "Đã thêm '$id'. Bật: vpn up '$id'"
        echo "Chỉ cho mạng nội bộ đi qua VPN (split tunnel):"
        echo "  nmcli connection modify '$id' ipv4.never-default yes"
        echo "File gốc giờ không cần nữa (NetworkManager giữ bản sao, chỉ root đọc)."
        ;;

      -h|--help|help) usage ;;
      *) usage ;;
    esac
  '';
}
