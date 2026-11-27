# modules/home/desktop.nix — Hyprland desktop, độc lập với tier CLI
{ ... }: {
  imports = [
    ../desktop/hyprland.nix
    ../desktop/shell.nix
    ../desktop/wayle.nix
    ../desktop/rofi.nix
    ../desktop/theme.nix
    ../desktop/mako.nix
    ../desktop/hypr-daemons.nix
  ];
}
