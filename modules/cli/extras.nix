# modules/cli/extras.nix — CLI/TUI bổ sung (tier full, xem modules/home/full.nix)
# Không thiết yếu: đồ chơi, và các tool trùng chức năng với bộ cốt lõi ở tools.nix.
{ pkgs, ... }: {
  home.packages = with pkgs; [
    # ─── File manager (bản chính là yazi trong tools.nix) ──────────────────────────
    superfile

    # ─── Terminal browser / search ────────────────────────────────────────────────
    # ddgr
    # w3m
    # browsh

    # ─── System info / monitor (bản chính là btop trong tools.nix) ──────────────────
    fastfetch
    gotop          # system monitor TUI viết bằng Go, nhẹ hơn btop
    gtop           # system monitor TUI viết bằng Node.js, style khác

    # ─── Terminal workspace ───────────────────────────────────────────────────────
    tuios
    herdr

    # ─── Fun / terminal eye-candy ─────────────────────────────────────────────────
    cmatrix        # matrix rain animation trên terminal
    cowsay         # in text với hình con bò (hoặc con vật khác) nói chuyện
    figlet         # tạo ASCII art text lớn từ string
    fortune        # in câu trích dẫn/câu đố ngẫu nhiên
    boxes          # vẽ khung hộp ASCII xung quanh text

    # ─── Media CLI ────────────────────────────────────────────────────────────────
    # cava           # audio visualizer
  ];

  programs = {
    cmus.enable = true;   # music player TUI
    lf.enable   = true;   # file manager TUI (bản chính là yazi)
  };
}
