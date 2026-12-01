# modules/dev/ide.nix
{ pkgs, ... }: {
  home.packages = with pkgs; [
    # vimPlugins.LazyVim
    android-studio
    # devin-desktop # windsurf
    # geany

    # (Optional)
    # code-cursor
    # zed-editor
    # jetbrains.webstorm
    # kdePackages.kate
    # lite-xl
    # lapce
  ];
}
