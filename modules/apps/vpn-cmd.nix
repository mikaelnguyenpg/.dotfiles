# modules/apps/vpn-cmd.nix — lệnh `vpn`: bật/tắt WireGuard + OpenVPN qua
# NetworkManager bằng một cú pháp. Dùng ở hosts/nixos/vpn.nix, hosts/ubuntu/vpn.nix:
#   pkgs.callPackage ../../modules/apps/vpn-cmd.nix { }
#
#   vpn                    danh sách (● = đang bật)
#   vpn menu               chọn bằng rofi → bật/tắt
#   vpn up|down <tên>      bật / tắt
#   vpn toggle <tên>       đang bật thì tắt, đang tắt thì bật
#   vpn check <tên> [IP]   kiểm tra chạy thật: IP, có nhận dữ liệu, ping, DNS
#   vpn import <file> [tên]  .conf → WireGuard, .ovpn → OpenVPN (làm 1 lần)
#   vpn rm <tên>           xoá khỏi NetworkManager
#
# Pritunl và Proton VPN có app riêng, không qua lệnh này (Proton VPN tạo kết
# nối WireGuard trong NetworkManager nên vẫn hiện trong `vpn`).
# nmcli, ping, resolvectl lấy từ hệ thống (NixOS: ping là bản có quyền ở
# /run/wrappers; Ubuntu: apt), không kèm bản Nix để khỏi lệch với daemon.
{ writeShellApplication, coreutils, gawk, gnugrep, gnused, iproute2, libnotify }:
writeShellApplication {
  name = "vpn";
  runtimeInputs = [ coreutils gawk gnugrep gnused iproute2 libnotify ];
  text = ''
    usage() {
      cat >&2 <<'EOF'
    Dùng: vpn                      danh sách (● = đang bật)
          vpn menu                 chọn bằng rofi → bật/tắt
          vpn up|down|toggle <tên>
          vpn check <tên> [IP]     kiểm tra chạy thật (IP để ping, tuỳ chọn)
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

    # Tên card mạng hợp lệ cho WireGuard: chỉ chữ, số, _ -; tối đa 15 ký tự.
    # Bỏ phần ghi chú trong [...] trước: "Michael[Wireguard]" → "Michael"
    ifname() {
      printf '%s' "$1" | sed -E 's/\[[^]]*\]//g' | tr -c 'A-Za-z0-9_-' '-' \
        | sed -E 's/-+/-/g; s/^-//' | cut -c1-15 | sed -E 's/-$//'
    }

    check() {
      local n=$1 target=''${2:-} ok=0 type addr ip iface rx gw net
      if ! is_active "$n"; then echo "✗ $n chưa bật. Bật: vpn up '$n'"; return 1; fi
      type=$(nmcli -g connection.type connection show id "$n")
      [ "$type" = vpn ] && type=openvpn
      addr=$(nmcli -g IP4.ADDRESS connection show id "$n" | head -1 | cut -d'|' -f1 | tr -d ' ')
      ip=''${addr%/*}
      if [ -z "$ip" ]; then echo "✗ đang bật nhưng chưa có IP từ VPN"; return 1; fi
      iface=$(ip -o -4 addr show | awk -v ip="$ip" '{split($4, a, "/"); if (a[1] == ip) print $2}' | head -1)
      echo "✓ đang bật ($type, card ''${iface:-?}, IP $addr)"

      # Máy để ping: tham số > gateway server gửi về > host .1 của mạng đầu tiên
      # đi qua card VPN (vd 10.30.0.0/24 → 10.30.0.1)
      if [ -z "$target" ]; then
        gw=$(nmcli -g IP4.GATEWAY connection show id "$n" | head -1)
        if [ -n "$gw" ] && [ "$gw" != "$ip" ]; then target=$gw; fi
      fi
      if [ -z "$target" ] && [ -n "$iface" ]; then
        net=$(ip -4 route show dev "$iface" | awk '$1 ~ /\// && $1 !~ /\/32$/ {print $1; exit}')
        if [ -n "$net" ]; then
          target=$(printf '%s' "''${net%/*}" | awk -F. '{printf "%s.%s.%s.%s", $1, $2, $3, $4 + 1}')
          [ "$target" = "$ip" ] && target=""
        fi
      fi
      if [ -n "$target" ]; then
        if out=$(ping -c3 -W2 -q "$target" 2>&1); then
          avg=$(printf '%s\n' "$out" | awk -F/ '/^rtt|^round-trip/ {printf "%.0f ms", $5}')
          echo "✓ ping $target: OK ($avg)"
        else
          echo "✗ ping $target: không trả lời (máy đó có thể chặn ping; thử: vpn check '$n' <IP khác>)"
          ok=1
        fi
      else
        echo "· không đoán được máy để ping → vpn check '$n' <IP trong mạng VPN>"
      fi

      # Sau khi ping: card VPN phải có NHẬN dữ liệu. WireGuard báo "bật" kể cả
      # khi server không trả lời, nên đây là dấu hiệu bắt tay thành công.
      if [ -n "$iface" ] && [ -r "/sys/class/net/$iface/statistics/rx_bytes" ]; then
        rx=$(cat "/sys/class/net/$iface/statistics/rx_bytes")
        if [ "$rx" -gt 0 ]; then
          echo "✓ đã nhận dữ liệu từ server ($(numfmt --to=iec "$rx")B)"
        else
          echo "✗ chưa nhận byte nào từ server (sai key / server tắt / port bị chặn)"
          ok=1
        fi
      fi

      if [ -n "$iface" ] && command -v resolvectl >/dev/null; then
        dns=$(resolvectl dns "$iface" 2>/dev/null | sed -E 's/^[^:]*: ?//') || dns=""
        dom=$(resolvectl domain "$iface" 2>/dev/null | sed -E 's/^[^:]*: ?//') || dom=""
        if [ -n "$dns" ]; then echo "· DNS của VPN: $dns''${dom:+ (tên miền: $dom)}"; fi
      fi
      return "$ok"
    }

    cmd="''${1:-ls}"; shift || true
    case "$cmd" in
      ls|list|status) list ;;
      up)     need "''${1:-}"; up "$1" ;;
      down)   need "''${1:-}"; down "$1" ;;
      toggle) need "''${1:-}"; toggle "$1" ;;
      check)  need "''${1:-}"; check "$1" "''${2:-}" ;;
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
        base=$(basename "$file"); base="''${base%.*}"
        case "$file" in
          *.conf)
            # Tên file = tên card mạng → phải hợp lệ. Chép sang thư mục tạm với
            # tên đã làm sạch (vd "Michael[Wireguard]" → "Michael-Wireguard"),
            # file gốc giữ nguyên.
            id=$(ifname "''${2:-$base}")
            [ -n "$id" ] || { echo "vpn: tên '$base' không dùng được, đặt tên: vpn import <file> <tên>" >&2; exit 1; }
            if names | grep -Fxq -- "$id"; then echo "vpn: đã có '$id'. Đặt tên khác: vpn import <file> <tên>" >&2; exit 1; fi
            tmp=$(mktemp -d); chmod 700 "$tmp"
            cp "$file" "$tmp/$id.conf"
            nmcli connection import type wireguard file "$tmp/$id.conf" || { rm -rf "$tmp"; exit 1; }
            rm -rf "$tmp"
            [ "$id" = "''${2:-$base}" ] || echo "(tên '$base' không hợp lệ cho card mạng → dùng '$id')"
            ;;
          *.ovpn)
            # Import file gốc tại chỗ (cert/key ngoài file được tìm theo đường dẫn
            # tương đối), rồi đổi tên nếu có.
            nmcli connection import type openvpn file "$file"
            id=$base
            if [ -n "''${2:-}" ]; then
              nmcli connection modify id "$id" connection.id "$2"; id=$2
            fi
            ;;
          *) echo "vpn: chỉ nhận .conf (WireGuard) hoặc .ovpn (OpenVPN)" >&2; exit 1 ;;
        esac
        # Không tự bật khi khởi động máy; bật khi cần bằng `vpn up`
        nmcli connection modify id "$id" connection.autoconnect no
        echo "Đã thêm '$id'. Bật: vpn up '$id'   Kiểm tra: vpn check '$id'"
        case "$file" in
          *.ovpn)
            echo "Chỉ cho mạng nội bộ đi qua VPN (split tunnel):"
            echo "  nmcli connection modify '$id' ipv4.never-default yes" ;;
          *)
            echo "Đi hết hay chỉ mạng nội bộ qua VPN: do dòng AllowedIPs trong file .conf quyết định." ;;
        esac
        echo "File gốc giờ không cần nữa (NetworkManager giữ bản sao, chỉ root đọc)."
        ;;

      -h|--help|help) usage ;;
      *) usage ;;
    esac
  '';
}
