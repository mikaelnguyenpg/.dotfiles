# modules/apps/design.nix
{ pkgs, ... }: {
  home.packages = with pkgs; [
    figma-linux
    # kdePackages.kolourpaint # Edit photo like Microsoft Paint
  ];
}
