# =============================================================================
# hosts/macos/vpn.nix — TẤT CẢ VPN của máy macOS ở một chỗ (nix-darwin)
# =============================================================================
# macOS không có NetworkManager → không dùng lệnh `vpn` như Linux.
#
#   Tool         Cài bởi           Bật/tắt
#   WireGuard    CLI (file này)    sudo $(which wg-quick) up|down ~/vpn/wireguard/ten.conf
#                                  (app có giao diện: "WireGuard" trên App Store)
#   OpenVPN      CLI (file này)    sudo $(which openvpn) --config ~/vpn/openvpn/ten.ovpn
#                                  (app có giao diện: thêm cask "tunnelblick" bên dưới)
#   Proton VPN   cask              app "Proton VPN" → đăng nhập → Connect
#   Pritunl      cask              app "Pritunl" → Import profile → Connect
#
# File gốc để ở ~/vpn/{wireguard,openvpn}/ (chmod 700), KHÔNG để trong repo/vault.
{ pkgs, ... }: {
  environment.systemPackages = with pkgs; [
    wireguard-tools
    openvpn
  ];

  homebrew.casks = [
    "protonvpn"
    "pritunl"
    # "tunnelblick"   # OpenVPN có giao diện: import .ovpn → bật/tắt trên menu bar
  ];
}
