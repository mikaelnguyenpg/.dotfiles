# =============================================================================
# hosts/nixos/vpn.nix — TẤT CẢ VPN của máy NixOS ở một chỗ
# =============================================================================
# Hướng dẫn đầy đủ: docs/vpn.md. Thêm/bớt tool VPN: sửa file này. (Ubuntu: hosts/ubuntu/vpn.nix,
# macOS: hosts/macos/vpn.nix)
#
#   Tool         Quản lý bởi       Bật/tắt
#   WireGuard    NetworkManager    panel mạng Noctalia, hoặc `vpn`
#   OpenVPN      NetworkManager    panel mạng Noctalia, hoặc `vpn`
#   Pritunl      app riêng         app "Pritunl" (hoặc pritunl-client)
#   Proton VPN   app riêng         app "Proton VPN"
#
# ─── WireGuard + OpenVPN: lệnh `vpn` (modules/apps/vpn-cmd.nix) ──────────────
#   vpn import ~/vpn/wireguard/ten.conf      thêm 1 lần (.ovpn → OpenVPN)
#   vpn                                      danh sách, ● = đang bật
#   vpn up ten / vpn down ten / vpn toggle ten
#   vpn check ten                            kiểm tra chạy thật (ping + có nhận dữ liệu)
#   vpn menu                                 chọn bằng rofi
#   vpn rm ten                               xoá
# Không cần sudo; NetworkManager tự áp DNS của VPN và tự kết nối lại.
# Sau khi import, NetworkManager giữ bản sao (kể cả khoá) trong
# /etc/NetworkManager/system-connections/ (chỉ root đọc) → file gốc cất đi.
# File gốc để ở ~/vpn/{wireguard,openvpn}/ (chmod 700), KHÔNG để trong repo/vault.
#
# Kiểm tra đã kết nối:
#   ip -br addr | grep -E 'wg|tun'           có card với IP của VPN
#   ping -c3 <gateway VPN>                   0% loss = chạy thật
#   journalctl -u NetworkManager -f          log khi lỗi
# Lệnh tay (khi không dùng NetworkManager, vd debug):
#   sudo $(which wg-quick) up ~/vpn/wireguard/ten.conf      Ctrl+C không tắt; down để tắt
#   sudo $(which openvpn) --config ~/vpn/openvpn/ten.ovpn   Ctrl+C để ngắt, không áp DNS
#
# ─── Pritunl ─────────────────────────────────────────────────────────────────
# Cần service chạy bằng root. App "Pritunl" → Import profile → Connect. CLI:
#   pritunl-client add <file.tar | file.ovpn | URI>    thêm profile
#   pritunl-client list                                ID + trạng thái
#   pritunl-client start <ID> [-r]                     kết nối (-r: hỏi mật khẩu/PIN)
#   pritunl-client stop <ID> / logs <ID>
#
# ─── Proton VPN ──────────────────────────────────────────────────────────────
# App "Proton VPN" từ launcher → đăng nhập → Connect.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    wireguard-tools                               # wg, wg-quick
    openvpn
    pritunl-client
    proton-vpn
    (pkgs.callPackage ../../modules/apps/vpn-cmd.nix { })
  ];

  # OpenVPN trong NetworkManager cần plugin (WireGuard thì NM có sẵn)
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];

  # Pritunl: nạp file .service đi kèm package + tự chạy cùng hệ thống
  systemd.packages = [ pkgs.pritunl-client ];
  systemd.targets.multi-user.wants = [ "pritunl-client.service" ];
}
