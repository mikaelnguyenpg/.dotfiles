# modules/cli/tools.nix — CLI cốt lõi (tier minimal, dùng cho mọi host kể cả macOS)
# Đồ chơi / bản trùng chức năng nằm ở extras.nix (tier full).
{ pkgs, lib, ... }: {
  home.packages = with pkgs; [
    # ── Editor ────────────────────────────────────────────────────
    # Bản helix "trần" cho tier base (minimal, macOS); tier work có thêm
    # config + LSP qua helix.nix (cùng package nên không bị cài trùng)
    helix

    # ── Core CLI ──────────────────────────────────────────────────
    delta          # diff đẹp hơn
    jq             # xử lý JSON
    xh             # curl thân thiện
    jless          # xem JSON dạng cây (mở/đóng nhánh, tìm kiếm)
    glow           # xem markdown đã render trên terminal
    tealdeer       # hướng dẫn lệnh ngắn gọn(=tldr)
    lsd            # ls đẹp hơn
    duf            # disk usage đẹp hơn df
    ncdu           # disk usage interactive
    # mise
    devbox
    lsof
    btop           # system monitor TUI: CPU/RAM/disk/network real-time
  ]
  # ── Clipboard (chỉ Linux; macOS có sẵn pbcopy/pbpaste) ─────────
  ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
    xclip          # clipboard CLI for X11
    wl-clipboard   # clipboard CLI for Wayland
  ];

  # ── Programs với config riêng ─────────────────────────────────
  programs = {
    lazygit.enable      = true;
    neovim = {
      enable = true;
      # Không ghi ~/.config/nvim/init.lua (để LazyVim quản lý, modules/dev/lazyvim.nix);
      # phần init của home-manager (tắt provider) nạp qua wrapper của nvim.
      sideloadInitLua = true;
    };
    ripgrep.enable      = true;
    vim.enable          = true;
    yazi = {
      enable  = true;
      # Xem trước *.md bằng glow (đã render) thay vì text thô, qua piper.yazi
      # (glow.yazi trong nixpkgs dùng API cũ `Command:args`, lỗi trên yazi 26)
      plugins.piper = pkgs.yaziPlugins.piper;
      settings.plugin.prepend_previewers = [
        { url = "*.md"; run = ''piper -- CLICOLOR_FORCE=1 glow -w=$w -s=dark "$1"''; }
      ];
    };
    direnv = {
      enable            = true;
      nix-direnv.enable = true;
    };
  };
}
