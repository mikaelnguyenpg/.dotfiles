# =============================================================================
# hosts/ubuntu/vpn.nix — TẤT CẢ VPN của máy Ubuntu ở một chỗ (home-manager)
# =============================================================================
# Cách dùng giống NixOS (xem hosts/nixos/vpn.nix): WireGuard + OpenVPN đi qua
# NetworkManager, bật/tắt bằng icon mạng của GNOME hoặc lệnh `vpn`.
#
#   Tool         Cài bởi                       Bật/tắt
#   WireGuard    file này (NM có sẵn)          icon mạng GNOME, hoặc `vpn`
#   OpenVPN      file này + plugin NM (apt)    icon mạng GNOME, hoặc `vpn`
#   Proton VPN   file này                      app "Proton VPN"
#   Pritunl      NGOÀI config (apt)            app "Pritunl"
#
# Phần home-manager KHÔNG cài được (cần root) → chạy tay 1 lần:
#   sudo apt install network-manager-openvpn-gnome     plugin OpenVPN cho NM
#   Pritunl: theo https://client.pritunl.com (thêm repo apt rồi
#            `sudo apt install pritunl-client-electron`)
#
#   vpn import ~/vpn/wireguard/ten.conf   thêm 1 lần (.ovpn → OpenVPN)
#   vpn / vpn up ten / vpn down ten / vpn check ten / vpn menu / vpn rm ten
# File gốc để ở ~/vpn/{wireguard,openvpn}/ (chmod 700), KHÔNG để trong repo/vault.
#
# Lệnh tay (không qua NM): sudo $(which wg-quick) up <file.conf>,
# sudo $(which openvpn) --config <file.ovpn>  ($(which …): sudo trên Ubuntu
# không thấy lệnh Nix cài cho user).
{ pkgs, ... }: {
  home.packages = with pkgs; [
    wireguard-tools
    openvpn
    proton-vpn
    (pkgs.callPackage ../../modules/apps/vpn-cmd.nix { })
  ];
}
