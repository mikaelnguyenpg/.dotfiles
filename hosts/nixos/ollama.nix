# =============================================================================
# hosts/nixos/ollama.nix — Local AI Stack (Ollama + Open WebUI)
# =============================================================================
{ pkgs, lib, inputs, ... }:
let
  # nixpkgs riêng cho ollama (input nixpkgs-ollama trong flake.nix): `make update`
  # không đụng tới nên không phải compile lại CUDA. Cập nhật: `make update-ollama`.
  pkgsOllama = import inputs.nixpkgs-ollama {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true;
  };

  # Tắt cái này = false khi muốn skip build/download nặng của Ollama
  # (ollama-cuda + open-webui + models). Driver Nvidia phía dưới KHÔNG bị ảnh
  # hưởng, vẫn build bình thường vì màn hình phụ thuộc vào nó.
  ollamaStackEnable = true;
  # TẠM THỜI (2026-11): nixpkgs @ f4a03c0 build lỗi primp (thiếu pkg-config +
  # zstd) -> kéo theo ddgs -> open-webui. Bật lại khi nixpkgs sửa xong.
  openWebuiEnable = false;
in {

  # ─── Hardware Support (NVIDIA RTX 3070) ─────────────────────────────────────
  # Phần này LUÔN bật, không gộp vào toggle ở trên vì đây là driver màn hình
  # dùng chung cho cả hệ thống, tắt nhầm có thể mất hình khi reboot.
  hardware.graphics.enable      = true;
  services.xserver.enable = true;
  services.xserver.videoDrivers = [ "nvidia" ];
  nixpkgs.config.allowUnfree    = true;

  hardware.nvidia = {
    open                   = false; # Proprietary drivers for better CUDA stability
    modesetting.enable     = true;
    powerManagement.enable = true; # Critical for ASUS laptop sleep/wake
    nvidiaSettings         = true;
  };

  # ─── Storage & User Infrastructure ──────────────────────────────────────────
  # Redirect /var/lib/ollama to /mnt/build_cache to save Root partition space
  users.users.ollama = lib.mkIf ollamaStackEnable {
    isSystemUser = true;
    group        = "ollama";
    home         = "/var/lib/ollama";
  };
  users.groups.ollama = lib.mkIf ollamaStackEnable {};

  fileSystems."/var/lib/ollama" = lib.mkIf ollamaStackEnable {
    device  = "/mnt/build_cache/ollama";
    fsType  = "ext4";
    options = [ "bind" ];
    depends = [ "/mnt/build_cache" ];
  };

  # ─── Ollama Service ─────────────────────────────────────────────────────────
  services.ollama = {
    enable      = ollamaStackEnable;
    package     = pkgsOllama.ollama-cuda;
    loadModels  = [
      "llama3.2:3b"      # [2.0GB] Ultralight, extremely fast for daily tasks
      "gemma2:9b"        # [5.4GB] Google's best-in-class reasoning for 8GB VRAM
      "mistral:7b"       # [4.1GB] Reliable European model, great versatility
      # "mistral-nemo"   # [7.1GB] Mistral+NVIDIA collab, high-tier 12B model
      # "phi4"           # [9.1GB] Microsoft's logic powerhouse (spills to RAM)
    ];
  };

  # ─── Systemd Service Tuning ─────────────────────────────────────────────────
  systemd.services.ollama = lib.mkIf ollamaStackEnable {
    # Ensure hardware and storage are ready before starting
    after    = [ "local-fs.target" "nvidia-persistenced.service" ];

    serviceConfig = {
      DynamicUser   = lib.mkForce false; # Using static user for consistent file ownership
      User          = "ollama";
      Group         = "ollama";
      ProtectHome   = lib.mkForce false; # Allow access to bind-mounted storage
      ProtectSystem = lib.mkForce "full";
    };
  };

  # ─── Open WebUI (Local ChatGPT Interface) ───────────────────────────────────
  services.open-webui = {
    enable       = ollamaStackEnable && openWebuiEnable;
    host         = "127.0.0.1";
    # port         = 8080;
    port         = 8181;
    environment = {
      ENABLE_SIGNUP = "True";
    };
  };

  # ─── System Environment ─────────────────────────────────────────────────────
  environment.systemPackages = with pkgs;
    [ nvtopPackages.nvidia ] # Real-time GPU monitoring — giữ lại vì đi cùng driver Nvidia
    ++ lib.optionals ollamaStackEnable [ ollama ]; # CLI quản lý model, chỉ cần khi stack bật
}
