# modules/apps/vpn.nix
{ pkgs, ... }: {
  home.packages = with pkgs; [
    # (gnome-boxes chuyển sang hosts/nixos/vm.nix)

    # ─── VPN ──────────────────────────────────────────────────────────────────────
    proton-vpn

    wireguard-tools
  ];
}
