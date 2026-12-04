# modules/apps/passwords.nix — Bitwarden
#
#   bitwarden-desktop : app chính (xem/sửa/thêm mục). Trình duyệt dùng extension
#                       Bitwarden cài từ Chrome Web Store (không qua Nix).
#   rbw               : CLI (Rust) có agent giữ kho đã mở khoá → `rbw get github`
#   rofi-rbw          : Super+Alt+P → chọn mục → tự gõ user/pass vào ô đang chọn
#
# Lần đầu:  rbw login   (nếu bị đòi xác minh thiết bị: `rbw register` với
#           API key cá nhân, web vault → Settings → Security → Keys)
{ pkgs, constants, ... }: {
  home.packages = with pkgs; [
    bitwarden-desktop
    rofi-rbw-wayland   # rofi-rbw kèm wtype (gõ trên Wayland) + wl-copy
  ];

  programs.rbw = {
    enable = true;
    settings = {
      # Email tài khoản Bitwarden — đổi nếu khác email git
      email        = constants.gitEmail;
      lock_timeout = 3600;            # tự khoá lại sau 1 giờ
      pinentry     = pkgs.pinentry-qt; # hộp nhập mật khẩu chính dạng GUI
    };
  };
}
