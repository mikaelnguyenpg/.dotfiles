# =============================================================================
# system.nix — NixOS system configuration
# =============================================================================
{ pkgs, inputs, lib, config, ... }:
let
  constants = import ./constants.nix;
in {

  # ─── Imports ────────────────────────────────────────────────────────────────
  imports = [
    /etc/nixos/configuration.nix
    # ./base.nix
    inputs.home-manager.nixosModules.home-manager
    ./mount.nix
    ./vm.nix
    ./keyboard.nix
    ./ollama.nix
    ./nvidia.nix
    ./vpn.nix         # mọi VPN: WireGuard, OpenVPN, Pritunl, Proton
    ./secrets.nix     # sops-nix: bí mật mã hoá trong git → /run/secrets
    ./hangar-https.nix  # Caddy: https://hangar|marina.michael-laptop... → Hangar qua tunnel
    ./hyprland.nix
    ./power.nix
  ];

  # ─── Home Manager ───────────────────────────────────────────────────────────
  home-manager = {
    useGlobalPkgs    = true;
    useUserPackages  = true;
    extraSpecialArgs = { inherit inputs constants; };
    users.${constants.username}.imports = [
      ./home.nix
    ];
    backupFileExtension = "backup";
  };

  # ─── System Packages ────────────────────────────────────────────────────────
  environment.systemPackages = with pkgs; [
    cacert            # ca-certificates
    curl
    gcc
    git
    gnumake           # make
    gnupg
    unzip
    wget
    # Cursor Adwaita (XCURSOR_THEME bên dưới) cần ở cấp hệ thống.
    # App GUI của user nằm ở home-manager (modules/apps/...).
    adwaita-icon-theme
  ];

  # ─── Services ───────────────────────────────────────────────────────────────
  services.dbus.enable = true;
  # SSH server (cho máy khác SSH VÀO máy này). Tắt: chưa dùng, và để bật thì
  # cổng 22 mở ra mạng. Cần bật lại thì dùng key thay vì mật khẩu:
  #   services.openssh = {
  #     enable = true;
  #     settings.PasswordAuthentication = false;
  #   };
  #   users.users.michael.openssh.authorizedKeys.keys = [ "ssh-ed25519 AAAA... máy-khác" ];
  # (lệnh `ssh`/`git push` đi ra ngoài là client, không bị ảnh hưởng)
  services.openssh.enable = false;
  # Ảnh thu nhỏ cho Thunar; bật theo my.desktop.fileManager (modules/desktop/file-manager.nix)
  services.tumbler.enable =
    config.home-manager.users.${constants.username}.my.desktop.fileManager == "thunar";
  programs.dconf.enable = true;

  environment.sessionVariables = {
   XCURSOR_THEME = "Adwaita";
   XCURSOR_SIZE = "24";
   # App GTK4 (Text Editor, Loupe, Nautilus...) mặc định vẽ bằng Vulkan, khởi tạo
   # trên driver NVIDIA chậm → mở app trễ. OpenGL mở nhanh hơn rõ (đã test).
   GSK_RENDERER = "gl";
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk pkgs.xdg-desktop-portal-hyprland ];
  };

  security.polkit.enable = true;

  # ─── Nix / Boot ─────────────────────────────────────────────────────────────
  boot.loader.systemd-boot.configurationLimit = 3;

  # Ghi đè giá trị `true` mặc định trong /etc/nixos/configuration.nix (installer
  # tự sinh lúc cài NixOS). Lý do tắt: firmware ASUS bị bug ghi NVRAM (ENOSPC khi
  # switch qua version systemd-boot mới). Boot0000 "Linux Boot Manager" đã có sẵn
  # và đúng, tắt option này an toàn — NixOS vẫn update file /boot bình thường,
  # chỉ ngừng cố ghi/sửa EFI boot variable trong NVRAM mỗi lần rebuild.
  boot.loader.efi.canTouchEfiVariables = lib.mkForce false;

  nixpkgs.config.permittedInsecurePackages = [
    "qtwebengine-5.15.19"
  ];

  nix.gc = {
    automatic = true;
    dates     = "weekly";
    options   = "--delete-older-than 3d";
  };

  nix.settings.auto-optimise-store = true;

  # Giới hạn log hệ thống (journalctl) ở 500M, log cũ tự bị xoá dần.
  services.journald.settings.Journal.SystemMaxUse = "500M";

  # ─── Nix-ld ─────────────────────────────────────────────────────────────────
  # to let external plugin/extension(of Cursor/VSCode/...) can run
  programs.nix-ld.enable = true;
}

# programs.zsh.shellAliases = {
#   rebuild-system            = "sudo nixos-rebuild switch --flake /etc/nixos#nixos";
#   rebuild-home-first-time   = "nix run home-manager/master -- switch --flake /etc/nixos#michael";
#   rebuild-home              = "home-manager switch --flake /etc/nixos#michael --impure";
#   rebuild-all               = "sudo nixos-rebuild switch --flake /etc/nixos#nixos && home-manager switch --flake /etc/nixos#michael";
# };
#
# sudo nix-collect-garbage -d
