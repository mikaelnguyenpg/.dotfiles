# =============================================================================
# openvpn.nix — OpenVPN qua NetworkManager
# =============================================================================
# Plugin cắm vào NetworkManager (chạy bằng root), nên phải khai báo ở tầng
# hệ thống qua networking.networkmanager.plugins, không dùng home.packages.
# So với `sudo openvpn --config` (modules/apps/vpn.nix): không cần sudo, chạy
# nền, tự kết nối lại, tự áp DNS server VPN gửi về (vd tên miền nội bộ).
#
# ─── Thêm VPN (1 lần) ────────────────────────────────────────────────────────
#   nmcli connection import type openvpn file ~/vpn/ten.ovpn
#       tên kết nối = tên file; cert/key nằm sẵn trong file (inline) được
#       tách ra ~/.cert/nm-openvpn/ → sau đó file .ovpn cất đi được
#   nmcli connection modify <tên> connection.id <tên-ngắn>       đổi tên
#   nmcli connection modify <tên> ipv4.never-default yes
#       chỉ đi qua VPN các mạng server đẩy về (split tunnel), web thường vẫn
#       đi mạng nhà. Bỏ qua nếu muốn MỌI thứ đi qua VPN.
#
# ─── Dùng hằng ngày ──────────────────────────────────────────────────────────
#   nmcli connection up <tên>          bật (hỏi mật khẩu nếu cần: nmcli --ask ...)
#   nmcli connection down <tên>        tắt
#   nmcli connection show --active     đang bật những gì
#   hoặc: icon mạng trên thanh → VPN
#
# ─── Kiểm tra đã kết nối ─────────────────────────────────────────────────────
#   ip -br addr | grep tun             có card tunX với IP của VPN
#   ping -c3 <gateway VPN>             0% packet loss = chạy thật
#   journalctl -u NetworkManager -f    log khi kết nối lỗi
#
# ─── Gỡ ──────────────────────────────────────────────────────────────────────
#   nmcli connection delete <tên>
#
# File .ovpn chứa khoá riêng → không để trong repo / vault.
{ pkgs, ... }: {
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];
}
