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
in {
  # Driver NVIDIA: xem nvidia.nix

  # ─── Storage & User Infrastructure ──────────────────────────────────────────
  # Redirect /var/lib/ollama to /mnt/build_cache to save Root partition space
  users.users.ollama = {
    isSystemUser = true;
    group        = "ollama";
    home         = "/var/lib/ollama";
  };
  users.groups.ollama = {};

  fileSystems."/var/lib/ollama" = {
    device  = "/mnt/build_cache/ollama";
    fsType  = "ext4";
    options = [ "bind" ];
    depends = [ "/mnt/build_cache" ];
  };

  # ─── Ollama Service ─────────────────────────────────────────────────────────
  services.ollama = {
    enable      = true;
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
  systemd.services.ollama = {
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
  # http://127.0.0.1:8181 — lần đầu vào tạo tài khoản admin (lưu trên máy).
  # Unfree nên cache.nixos.org không có, phải build frontend tại máy; lấy từ
  # nixpkgs-ollama để `make update` không build lại (chỉ `make update-ollama`).
  services.open-webui = {
    enable       = true;
    package      = pkgsOllama.open-webui;
    host         = "127.0.0.1";
    # port         = 8080;
    port         = 8181;
    environment = {
      ENABLE_SIGNUP = "True";
    };
  };
  # CLI `ollama`: services.ollama tự đưa package (ollama-cuda ở trên) vào PATH,
  # nên không thêm pkgs.ollama nữa (khác version với server).
}
