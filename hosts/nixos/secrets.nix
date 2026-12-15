# =============================================================================
# hosts/nixos/secrets.nix — bí mật của máy (sops-nix)
# =============================================================================
# SOPS mã hoá GIÁ TRỊ trong file YAML (tên khoá vẫn đọc được) → file bí mật
# commit vào git an toàn. Khi `make nixos`, sops-nix giải mã ra /run/secrets/<tên>
# (nằm trong RAM, mất khi tắt máy, mỗi lần boot giải mã lại).
#   SOPS       : bí mật cho MÁY dùng (service, config, token, khoá WireGuard...)
#   Bitwarden  : bí mật cho NGƯỜI dùng (đăng nhập web, 2FA) → modules/apps/passwords.nix
#
#   🔑 khoá age ──► sops secrets/secrets.yaml ──► git commit ──► make nixos ──► /run/secrets/x
#
# ─── Lần đầu (1 lần duy nhất) ────────────────────────────────────────────────
#   mkdir -p ~/.config/sops/age
#   age-keygen -o ~/.config/sops/age/keys.txt     tạo khoá; in ra "Public key: age1..."
#   chmod 600 ~/.config/sops/age/keys.txt
#   → CẤT BẢN SAO keys.txt VÀO BITWARDEN. Mất file này = mất mọi bí mật đã mã hoá.
#   age-keygen -y ~/.config/sops/age/keys.txt     xem lại public key (age1...)
#
#   Tạo .sops.yaml ở gốc repo (chỉ chứa public key → commit được):
#     keys:
#       - &michael age1xxxxxxxx...                 ← public key ở trên
#     creation_rules:
#       - path_regex: secrets/.*\.yaml$
#         key_groups:
#           - age: [*michael]
#
# ─── Dùng hằng ngày ──────────────────────────────────────────────────────────
#   sops secrets/secrets.yaml          mở editor ($EDITOR), lưu là tự mã hoá
#   sops -d secrets/secrets.yaml       xem bản giải mã (chỉ in ra màn hình)
#   sops set secrets/secrets.yaml '["ten"]' '"gia-tri"'   sửa 1 khoá không mở editor
#   sops updatekeys secrets/secrets.yaml   sau khi thêm/bớt khoá trong .sops.yaml
#   git add secrets/secrets.yaml       ⚠️ flake CHỈ thấy file đã git add
#
#   Nội dung (khi đang mở bằng `sops`):
#     github_token: ghp_xxx
#     wireguard_key: "abc...="
#
# ─── Khai báo bí mật cho hệ thống (sửa phần config bên dưới) ─────────────────
#   1. Bỏ comment sops.defaultSopsFile (file phải tồn tại + đã git add)
#   2. Thêm   sops.secrets.github_token = { };                   → /run/secrets/github_token (root, 0400)
#             sops.secrets.github_token.owner = "michael";       → user đọc được
#   3. Dùng ĐƯỜNG DẪN, không dùng nội dung:
#             someService.tokenFile = config.sops.secrets.github_token.path;
#      ❌ builtins.readFile ... → bí mật lộ trong /nix/store (ai cũng đọc được)
#   4. make nixos → kiểm tra:  sudo ls -l /run/secrets/   |   sudo cat /run/secrets/github_token
#
# ─── Thêm máy khác (VM agents, bachma...) đọc được bí mật ────────────────────
#   Trên máy đó: age-keygen (hoặc `ssh-to-age -i /etc/ssh/ssh_host_ed25519_key.pub`)
#   → thêm public key vào .sops.yaml → `sops updatekeys secrets/secrets.yaml` → commit.
#   Muốn mỗi máy thấy phần riêng: tách file (secrets/agents.yaml) + creation_rule riêng.
#
# ─── Lỗi hay gặp ─────────────────────────────────────────────────────────────
#   "no matching creation rules"     → file không khớp path_regex trong .sops.yaml
#   "failed to get the data key"     → máy không có khoá age khớp với recipient
#   "path ... does not exist" khi build → quên `git add` file secrets
#   Log khi giải mã lúc boot/switch:   journalctl -b | grep sops
# =============================================================================
{ pkgs, inputs, ... }: {
  imports = [ inputs.sops-nix.nixosModules.sops ];

  environment.systemPackages = with pkgs; [
    sops          # sửa/mã hoá file bí mật
    age           # age-keygen: tạo khoá
    ssh-to-age    # đổi SSH key (ed25519) thành khoá age
  ];

  # Khoá age để giải mã khi switch/boot (root đọc file này trong home của bạn).
  sops.age.keyFile = "/home/michael/.config/sops/age/keys.txt";
  # Không dùng SSH host key của máy (services.openssh đang tắt).
  sops.age.sshKeyPaths = [ ];
  sops.gnupg.sshKeyPaths = [ ];

  # Bật khi đã có file secrets/secrets.yaml (đã mã hoá + git add):
  # sops.defaultSopsFile = ../../secrets/secrets.yaml;
  # sops.secrets.github_token = { owner = "michael"; };
}
