# modules/desktop/file-manager.nix — chọn trình quản lý file (Super+E)
#
#   ĐỔI: sửa `default` của my.desktop.fileManager bên dưới rồi `make nixos`
#
#   "nautilus" — GNOME (GTK4), đẹp, ít tuỳ chọn, mở hơi chậm
#   "thunar"   — XFCE (GTK3), nhẹ, mở nhanh, custom actions (chuột phải),
#                đổi tên hàng loạt, giải nén ngay trong menu chuột phải
#
# Super+E gọi lệnh `file-manager` nên hyprland.lua không cần sửa khi đổi.
# Theo flag này còn có: tumbler (ảnh thu nhỏ cho Thunar, hosts/nixos/system.nix)
# và icon ghim trên dock Noctalia (profiles/noctalia/).
# Nautilus luôn có sẵn (đi kèm GNOME), nên quay lại "nautilus" lúc nào cũng được.
{ pkgs, config, lib, ... }:
let
  fm = config.my.desktop.fileManager;
  thunar = pkgs.thunar.override {
    thunarPlugins = [ pkgs.thunar-archive-plugin pkgs.thunar-volman ];
  };
  file-manager = pkgs.writeShellScriptBin "file-manager" (
    if fm == "thunar"
    then ''exec ${thunar}/bin/thunar "$@"''
    else ''exec nautilus --new-window "$@"''
  );
in {
  options.my.desktop.fileManager = lib.mkOption {
    type = lib.types.enum [ "nautilus" "thunar" ];
    default = "thunar";
    description = "Trình quản lý file mở bằng Super+E.";
  };

  config.home.packages = [ file-manager ]
    # file-roller: backend nén/giải nén cho thunar-archive-plugin
    ++ lib.optionals (fm == "thunar") [ thunar pkgs.file-roller ];
}
