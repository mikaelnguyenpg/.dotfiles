# =============================================================================
# openvpn.nix — OpenVPN qua NetworkManager
# =============================================================================
# Plugin cắm vào NetworkManager (chạy bằng root), nên phải khai báo ở tầng
# hệ thống qua networking.networkmanager.plugins, không dùng home.packages.
#
# Import 1 lần:  nmcli connection import type openvpn file ~/path/ten.ovpn
#                (hoặc icon mạng → VPN Connections → Add → Import saved VPN)
# Bật / tắt:     icon mạng → VPN, hoặc nmcli connection up|down <tên>
# File .ovpn có thể chứa khoá riêng → không để trong repo / vault.
{ pkgs, ... }: {
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];
}
