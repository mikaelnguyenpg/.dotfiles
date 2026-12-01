# =============================================================================
# hosts/nixos/nvidia.nix — Driver NVIDIA (RTX 3070 Laptop)
# =============================================================================
# Driver màn hình dùng chung cho cả hệ thống (Hyprland, CUDA của ollama, ...).
# Tách khỏi ollama.nix để bỏ/tắt ollama không kéo theo mất driver.
{ pkgs, ... }: {
  hardware.graphics.enable      = true;
  services.xserver.enable       = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  nixpkgs.config.allowUnfree    = true;

  hardware.nvidia = {
    open                   = false; # Proprietary drivers for better CUDA stability
    modesetting.enable     = true;
    powerManagement.enable = true; # Critical for ASUS laptop sleep/wake
    nvidiaSettings         = true;
  };

  # Framebuffer qua DRM của nvidia (console/Plymouth + Wayland mượt hơn)
  boot.kernelParams = [ "nvidia_drm.fbdev=1" ];

  # Real-time GPU monitoring (nvtopPackages.nvidia đã gộp vào nvtop)
  environment.systemPackages = [ pkgs.nvtop ];
}
