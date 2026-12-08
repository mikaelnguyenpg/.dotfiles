# modules/apps/vpn.nix — VPN, dùng chung NixOS / Ubuntu / macOS
#
# Cách dùng giống nhau trên cả 3 máy. File cấu hình VPN (.conf/.ovpn) chứa
# khoá riêng → để ngoài repo/vault, vd ~/vpn/ (chmod 600).
#
# Tool       NixOS               Ubuntu              macOS
# WireGuard  file này            file này            file này
# OpenVPN    file này            file này            file này
# Proton VPN file này            file này            cask (hosts/macos/darwin.nix)
# Pritunl    hosts/nixos/        (ngoài config:      cask (hosts/macos/darwin.nix)
#            pritunl.nix          cần service root)
{ pkgs, lib, ... }: {
  home.packages = with pkgs; [
    # ─── WireGuard ────────────────────────────────────────────────────────────────
    #   sudo $(which wg-quick) up ~/vpn/ten.conf     bật (tên interface = tên file)
    #   sudo $(which wg-quick) down ~/vpn/ten.conf   tắt
    #   sudo $(which wg) show                        trạng thái, lần bắt tay cuối, lưu lượng
    # $(which …): sudo trên Ubuntu không thấy lệnh do Nix cài cho user; viết
    # vậy để cùng một lệnh chạy được trên cả 3 máy.
    wireguard-tools

    # ─── OpenVPN ──────────────────────────────────────────────────────────────────
    #   sudo $(which openvpn) --config ~/vpn/ten.ovpn    chạy, Ctrl+C để ngắt
    #   ... --daemon --log /tmp/openvpn.log              chạy nền; tắt: sudo pkill openvpn
    # Không tự áp DNS mà server gửi về: tên miền nội bộ của VPN có thể không
    # phân giải được (truy cập bằng IP vẫn được).
    # Profile Pritunl cũng tải được dạng .ovpn → chạy bằng lệnh này (vd trên Ubuntu).
    # NixOS: dùng NetworkManager thay thế (không sudo, có DNS): hosts/nixos/openvpn.nix
    openvpn
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    # ─── Proton VPN ───────────────────────────────────────────────────────────────
    # App GUI: mở "Proton VPN" từ launcher → đăng nhập → Connect.
    # Chỉ có bản Linux trong Nix; macOS cài cask "protonvpn" (darwin.nix).
    proton-vpn
  ];
}
