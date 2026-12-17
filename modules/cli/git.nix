{ config, pkgs, lib, ... }:

{
  programs.git = {
    enable = true;

    settings = {
      # user = {
      #   name = "mikaelnguyenpg";
      #   email = "mikaelnguyenpg@gmail.com";
      # };
      init.defaultBranch = "main";
      pull.rebase = false;
      core.editor = "hx"; # Hoặc nvim, code...
    };
  };

  # ─── gh: GitHub CLI ─────────────────────────────────────────────────────────
  # git = quản lý code trên máy (commit, branch...). gh = điều khiển GITHUB.COM
  # từ terminal (PR, issue, CI, release, repo) — không thay git.
  #
  # Lần đầu (mỗi tài khoản 1 lần; chọn GitHub.com → SSH → bỏ qua upload key → Login with browser):
  #   gh auth login                  đăng nhập tài khoản thứ nhất
  #   gh auth login                  lần nữa cho tài khoản thứ hai
  #   gh auth status                 xem đã đăng nhập tài khoản nào, cái nào đang active
  #   gh auth switch                 đổi tài khoản active (gh dùng 1 tài khoản/lúc cho github.com)
  #
  # Hằng ngày (đứng trong thư mục repo):
  #   gh repo view --web             mở repo trên trình duyệt
  #   gh pr create                   tạo PR từ nhánh hiện tại (hỏi tiêu đề/mô tả)
  #   gh pr list / gh pr view 12     xem PR       gh pr checkout 12 (gh co 12)  lấy PR về máy
  #   gh pr checks                   CI của PR    gh pr diff                    xem thay đổi
  #   gh issue list / gh issue create
  #   gh run list / gh run watch     GitHub Actions
  #   gh browse                      mở trang của repo/nhánh hiện tại
  # Token đăng nhập nằm ở ~/.config/gh/hosts.yml (KHÔNG commit). Cấu hình dưới đây
  # do Nix quản lý → `gh config set` báo lỗi read-only là bình thường: sửa ở đây.
  programs.gh = {
    enable = true;
    settings = {
      git_protocol = "ssh";   # clone/push qua SSH (dùng key trong modules/cli/ssh.nix)
      editor       = "hx";
      aliases = {
        co = "pr checkout";
      };
    };
  };
}
