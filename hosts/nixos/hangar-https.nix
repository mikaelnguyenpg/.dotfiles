# =============================================================================
# hosts/nixos/hangar-https.nix — mở Hangar/Marina bằng HTTPS trên laptop (Caddy)
# =============================================================================
# Rex cấp tên + chứng chỉ (Let's Encrypt, *.michael-laptop.lab.futurelastic.com):
#   https://hangar.michael-laptop.lab.futurelastic.com  → 127.0.0.1:8780   (Hangar)
#   https://marina.michael-laptop.lab.futurelastic.com  → 127.0.0.1:47820  (Marina)
# Hai tên trỏ về IP VPN của laptop (10.30.0.75, card tun1) → cần BẬT VPN.
# Caddy chỉ nghe trên IP VPN: Wi-Fi/LAN không mở gì, không cần mở firewall.
#
#   🌐 trình duyệt ──► 🚪 Caddy (10.30.0.75:443) ──► 127.0.0.1:8780 ──► 🔌 SSH tunnel ──► Hangar thật
#
# ─── Lần đầu (sau `make nixos`, vì user `caddy` lúc đó mới có) ──────────────
#   cd ~/Downloads/michael-laptop-https
#   sudo install -d -m 750 -o caddy -g caddy /var/lib/caddy/certs
#   sudo install -m 644 -o caddy -g caddy michael-laptop-lab.crt /var/lib/caddy/certs/
#   sudo install -m 600 -o caddy -g caddy michael-laptop-lab.key /var/lib/caddy/certs/
#   sudo systemctl restart caddy
#   → cất michael-laptop-lab.key vào Bitwarden, rồi xoá thư mục tải về (cả bản trong VM chill).
#   KHÔNG đưa .key vào repo/vault/Nix (mọi thứ trong /nix/store ai cũng đọc được).
#
# ─── Dùng hằng ngày: chạy TRÊN HOST 1 tunnel cho cổng 8780/47820 ───────────
# Tunnel quyết định 2 trang trên mở ra Hangar NÀO (Caddy không cần sửa gì):
#   ① bachma:     ssh -N -L 8780:localhost:8780 -L 47820:localhost:47820 hangar@bachma.lab.futurelastic.com
#   ② VM agents:  ssh -N -L 8780:localhost:8780 -L 47820:localhost:47820 box@192.168.122.133
#   Mỗi lúc chỉ 1 tunnel (cùng chiếm cổng 8780). Ctrl+C để tắt / đổi sang cái kia.
#   Lệnh im lặng như treo là BÌNH THƯỜNG — nhưng kẹt lúc kết nối cũng im lặng y vậy:
#   ss -tln | grep -E ':(8780|47820) '   phải thấy 2 dòng = tunnel đã mở thật
#   ssh -v ... exit                       kẹt ở "Connecting to" = máy bên kia tắt/không tới được
#
# ─── Kiểm tra / lỗi hay gặp ──────────────────────────────────────────────────
#   systemctl status caddy             đang chạy?   journalctl -u caddy -f   xem log
#   ip -br addr | grep 10.30           VPN có lên + đúng IP 10.30.0.75?
#   curl -sI http://127.0.0.1:8780     tunnel có chạy? (không có = 502 trên trình duyệt)
#   502 Bad Gateway         → chưa bật tunnel / tunnel sai cổng (phải 8780 + 47820) / Hangar bên kia tắt
#   không vào được trang    → VPN tắt / IP VPN đổi khác 10.30.0.75 (sửa default_bind bên dưới)
#   lỗi "open ...key"       → chưa chép cert/key, hoặc sai quyền (phải chủ caddy)
#   Chứng chỉ hết hạn 2027-03-15 → Rex gửi cái mới → lặp lại bước "Lần đầu".
#   Tắt hẳn: đổi enable = false bên dưới, rồi make nixos.
# =============================================================================
{ ... }: {
  services.caddy = {
    enable = true;
    globalConfig = ''
      auto_https disable_redirects
      default_bind 10.30.0.75
    '';
    extraConfig = ''
      (lab) {
        tls /var/lib/caddy/certs/michael-laptop-lab.crt /var/lib/caddy/certs/michael-laptop-lab.key
      }
      hangar.michael-laptop.lab.futurelastic.com {
        import lab
        reverse_proxy 127.0.0.1:8780
      }
      marina.michael-laptop.lab.futurelastic.com {
        import lab
        reverse_proxy 127.0.0.1:47820
      }
    '';
  };

  # Cho Caddy khởi động được cả khi VPN chưa lên (chưa có IP 10.30.0.75)
  boot.kernel.sysctl."net.ipv4.ip_nonlocal_bind" = 1;
}
