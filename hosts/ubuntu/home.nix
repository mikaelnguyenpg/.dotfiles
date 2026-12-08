# =============================================================================
# home.nix — Home-manager (standalone) cho máy Ubuntu
# =============================================================================
{ lib, ... }:
let
  # --- CẤU HÌNH TIER Ở ĐÂY ---
  # Chọn: "minimal", "standard", hoặc "full"  (xem modules/home/tiers.nix)
  tier = "full";
in {
  imports = import ../../modules/home/tiers.nix { inherit lib tier; }
    ++ [
      # Standalone home-manager tự quản lý nixpkgs.config (allowUnfree, ...)
      ../../modules/core/nixpkgs.nix
    ]
    ++ lib.optionals (tier == "full") [
      # App GUI trên distro không phải NixOS cần nixGL để chạy OpenGL
      ../../modules/core/nixGL.nix
      # VPN dùng chung (Pritunl không có: cần service root, ngoài home-manager)
      ../../modules/apps/vpn.nix
      # ../../archive/modules/ytdlp.nix

      # Gradia: chụp vùng → chú thích (thay cho Super+S của Hyprland/Noctalia).
      # GNOME Wayland chặn grim/slurp, Gradia đi qua portal nên chạy được.
      # Gán phím tắt bằng tay: Settings → Keyboard → Custom Shortcuts,
      # lệnh `gradia --screenshot` (không quản lý bằng dconf để khỏi ghi đè
      # các custom shortcut sẵn có).
      ({ config, pkgs, ... }: {
        home.packages = [ (config.lib.nixGL.wrap pkgs.gradia) ];
      })
    ];
}
