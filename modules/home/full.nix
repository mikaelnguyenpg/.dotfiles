# modules/home/full.nix — module tier full dùng chung cho mọi host Linux
# App chỉ dành cho 1 host (vd. browsers/communication trên NixOS) thì import ở host đó.
{ ... }: {
  imports = [
    # ../../archive/modules/carbonyl.nix
    ../cli/extras.nix
    ../dev/ai.nix
    ../dev/ide.nix
    ../dev/packagemanager.nix
    ../dev/vscode.nix
    ../apps/design.nix
    ../apps/ghostty.nix
  ];
}
