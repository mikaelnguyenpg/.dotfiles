# modules/home/desktop.nix — Hyprland desktop, độc lập với tier CLI
{ ... }: {
  imports = [
    ../desktop/hypr-config.nix
    ../desktop/desktop-shell.nix
    ../desktop/file-manager.nix
    ../desktop/wayle.nix
    ../desktop/rofi.nix
    ../desktop/theme.nix
    ../desktop/mako.nix
    ../desktop/hypr-daemons.nix
  ];
}
