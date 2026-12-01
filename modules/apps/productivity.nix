# modules/apps/productivity.nix
{ pkgs, lib, ... }: let
  # Các loại file text mở bằng Notepad Next khi bấm đúp / xdg-open (Thunar, spf...)
  textTypes = [
    "text/plain" "text/markdown" "text/x-markdown"
    "application/json" "application/x-yaml" "application/yaml" "text/x-yaml"
    "application/toml" "text/x-toml" "application/xml" "text/xml"
    "text/x-csrc" "text/x-python" "text/x-shellscript" "application/x-shellscript"
    "text/x-log" "text/csv" "application/x-nix" "text/x-nix"
  ];
in {
  home.packages = with pkgs; [
    # ─── Notes ────────────────────────────────────────────────────────────────────
    obsidian
    notepad-next

    # ─── Office ───────────────────────────────────────────────────────────────────
    libreoffice

    # ─── Task / Focus ─────────────────────────────────────────────────────────────
    super-productivity

    # ─── Tiện ích desktop ─────────────────────────────────────────────────────────
    # flameshot       # Screenshot + annotate — thay bằng Super+S (annotator của Noctalia)
    crow-translate    # GUI translate (Google/Yandex), tray icon
    # goldendict-ng   # Popup: copy → auto dịch (StarDict)
  ];

  # Đặt Notepad Next làm mặc định cho file text. Dùng xdg-mime thay vì xdg.mimeApps:
  # xdg.mimeApps biến ~/.config/mimeapps.list thành symlink read-only, ghi đè
  # các mục app khác tự đăng ký (chrome, signal, claude-cli...).
  # Bỏ notepad-next thì xoá luôn khối này.
  home.activation.notepadNextDefaultText = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.xdg-utils}/bin/xdg-mime default NotepadNext.desktop ${lib.concatStringsSep " " textTypes}
  '';
}
