# =============================================================================
# pritunl.nix — Pritunl VPN Client system configuration
# =============================================================================
# Cần service chạy bằng root nên cài ở tầng hệ thống (macOS: cask "pritunl"
# trong hosts/macos/darwin.nix; Ubuntu: ngoài config, hoặc tải profile .ovpn
# rồi chạy bằng openvpn — xem modules/apps/vpn.nix).
#
# Dùng: app "Pritunl" → Import profile → Connect. Hoặc CLI:
#   pritunl-client add <file.tar | file.ovpn | URI> thêm profile
#   pritunl-client list                             danh sách + ID + trạng thái
#   pritunl-client start <ID>                       kết nối (thêm -r nếu cần nhập mật khẩu/PIN)
#   pritunl-client stop <ID>                        ngắt
#   pritunl-client logs <ID>                        xem log khi lỗi
#   pritunl-client                                  giao diện TUI trong terminal
{ pkgs, ... }:

{
  # 1. Cài đặt package GUI và CLI của Pritunl
  environment.systemPackages = with pkgs; [
    pritunl-client
  ];

  # 2. Báo systemd load file .service đi kèm trong package
  systemd.packages = [ pkgs.pritunl-client ];

  # 3. Cho phép background service tự động khởi chạy cùng hệ điều hành
  systemd.targets.multi-user.wants = [ "pritunl-client.service" ];
}
