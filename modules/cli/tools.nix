# modules/cli/tools.nix
{ pkgs, ... }: {
  home.packages = with pkgs; [
    # ── Clipboard ─────────────────────────────────────────────────
    xclip          # clipboard CLI for X11
    wl-clipboard   # clipboard CLI for Wayland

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

    # ── Fun / terminal eye-candy ──────────────────────────────────
    cmatrix        # matrix rain animation trên terminal
    cowsay         # in text với hình con bò (hoặc con vật khác) nói chuyện
    figlet         # tạo ASCII art text lớn từ string
    fortune        # in câu trích dẫn/câu đố ngẫu nhiên
    boxes          # vẽ khung hộp ASCII xung quanh text
    btop           # system monitor TUI: CPU/RAM/disk/network real-time, đẹp nhất
    gotop          # system monitor TUI viết bằng Go, nhẹ hơn btop
    gtop           # system monitor TUI viết bằng Node.js, style khác

    # ── Media CLI ─────────────────────────────────────────────────
    # cava           # audio visualizer
    # yt-dlp         # uncomment nếu cần

    # ── Screenshots ───────────────────────────────────────────────
  ];
  
  # ── Programs với config riêng ─────────────────────────────────
  programs = {
    cmus.enable         = true;
    lazygit.enable      = true;
    lf.enable           = true;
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

  # ── Services ─────────────────────────────────────────────────
}
