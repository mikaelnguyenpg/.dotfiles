-- modules/desktop/hyprland.lua -> ~/.config/hypr/hyprland.lua
-- Hyprland >= 0.57 bỏ hẳn hyprlang (hyprland.conf), chỉ đọc Lua.
-- Bản hyprlang cũ: archive/hyprland-hyprlang.conf
-- Kiểm tra cú pháp: Hyprland --verify-config -c modules/desktop/hyprland.lua
-- API: https://wiki.hypr.land/configuring/

local mod  = "SUPER"
local term = "ghostty"

------------------------------
---- ENV / MONITOR / LOOK ----
------------------------------

hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Adwaita")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("WLR_NO_HARDWARE_CURSORS", "1")
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("GBM_BACKEND", "nvidia-drm")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("GTK_IM_MODULE", "fcitx")
hl.env("QT_IM_MODULE", "fcitx")
hl.env("XMODIFIERS", "@im=fcitx")

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

hl.config({
    decoration = {
        rounding = 10,
        blur = { enabled = true, size = 6, passes = 3 },
    },
})

-- Màu viền cửa sổ theo theme (Super+T). theme-sync ghi file này; chưa có thì
-- dùng màu mặc định của Hyprland. pcall: lỗi ở file màu không làm hỏng config.
pcall(function()
    dofile(os.getenv("HOME") .. "/.cache/theme/hyprland.lua")
end)

hl.layer_rule({
    name  = "bar_blur",
    match = { namespace = "^(wayle-bar-.*)$" },
    blur  = true,
})
-- Noctalia (khi chọn shell "noctalia", xem modules/desktop/desktop-shell.nix)
hl.layer_rule({
    name  = "noctalia_blur",
    match = { namespace = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$" },
    blur  = true,
})

-- OPACITY CỬA SỔ: "lúc focus  lúc không focus", vd "0.85 0.78"
-- Hyprland làm mờ CẢ cửa sổ (chữ cũng nhạt theo), sau lưng là wallpaper đã blur.
--   1.0        đục hẳn            đọc lâu, video, chỉnh ảnh
--   0.95-0.97  gần như đục        trình duyệt, editor
--   0.90-0.92  thấy blur, chữ ổn  chat, cài đặt
--   0.85       kính rõ, chữ nhạt  file manager (icon to, ít chữ)
--   0.75-0.80  rất trong          chỉ dùng cho số "không focus"
--   <=0.70     chữ khó đọc        tránh
-- Số "không focus" thấp hơn số đầu ~0.07-0.1 để dễ thấy cửa sổ đang dùng.
-- Wallpaper sáng/rối thì để cao hơn. Ghostty dùng thang khác (ghostty.nix).
-- Class của cửa sổ: hyprctl clients | grep class

-- Trình quản lý file (Nautilus/Thunar) hơi trong suốt để blur (decoration.blur ở trên) xuyên qua.
-- "đang focus / không focus"; muốn đục hẳn thì xoá rule này.
hl.window_rule({
    name    = "file_manager_opacity",
    match   = { class = "^(org.gnome.Nautilus|thunar|Thunar)$" },
    opacity = "0.85 0.65",
})

-- Chrome: rõ hẳn khi đang dùng, hơi trong suốt khi không focus. Hyprland làm mờ
-- CẢ cửa sổ (chữ, video cũng mờ theo), Chrome không có kiểu "chỉ nền trong
-- suốt" như ghostty, nên lúc focus để 1.0 cho dễ đọc.
hl.window_rule({
    name    = "browser_opacity",
    match   = { class = "^(google-chrome)$" },
    opacity = "1.0 0.65",
})

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    -- Safety net: shell/hypridle (home-manager services) chỉ tự start khi
    -- Hyprland được launch qua UWSM (activate graphical-session.target). Nếu
    -- GDM lỡ chọn nhầm entry "Hyprland" thường, start thẳng từng service.
    -- Mỗi unit một lệnh riêng: shell không được chọn thì unit không tồn tại,
    -- lệnh đó lỗi nhưng không kéo theo các unit khác.
    hl.exec_cmd("systemctl --user start hypridle.service")
    hl.exec_cmd("systemctl --user start wayle.service")
    hl.exec_cmd("systemctl --user start noctalia.service")
    hl.exec_cmd("mako")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("hyprpolkitagent")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("blueman-applet")
    hl.exec_cmd("fcitx5 -d")
end)

---------------------
---- KEYBINDINGS ----
---------------------

local function bind(keys, cmd, flags)
    hl.bind(keys, hl.dsp.exec_cmd(cmd), flags)
end

-- Dòng "--# Phím | Mô tả" là nguồn cho bảng tra phím tắt (Super+K, script
-- hypr-keys trong modules/desktop/rofi.nix). Thêm/sửa bind thì sửa luôn dòng --#.

--# Super+K | Bảng tra phím tắt (gõ để lọc)
bind(mod .. " + K", "hypr-keys")
--# Super+X | Menu nguồn: khoá / đăng xuất / ngủ / khởi động lại / tắt máy
bind(mod .. " + X", "power-menu")

--# Super+Return | Mở terminal (ghostty)
bind(mod .. " + Return", term)
--# Super+Q | Đóng cửa sổ
hl.bind(mod .. " + Q", hl.dsp.window.close())
--# Super+E | Mở trình quản lý file (Thunar/Nautilus theo flag)
bind(mod .. " + E", "file-manager")
--# Super+R | Mở ứng dụng (rofi)
bind(mod .. " + R", "rofi -show drun")
--# Super+D | Mở ứng dụng (launcher của Noctalia; wayle thì rofi)
bind(mod .. " + D", "shell-ctl launcher")
--# Super+V | Lịch sử clipboard
bind(mod .. " + V", "cliphist list | rofi -dmenu | cliphist decode | wl-copy")
--# Super+Alt+P | Mật khẩu Bitwarden (rofi-rbw): chọn mục → tự gõ user/pass
bind(mod .. " + ALT + P", "rofi-rbw")
--# Super+T | Đổi theme màu (theo wallpaper / Tokyo Night / Catppuccin / Gruvbox / Nord)
bind(mod .. " + T", "theme-menu")
--# Super+B | Đổi kiểu thanh trên (khối / nổi / viên thuốc / icon vuông / tối giản / ở dưới)
bind(mod .. " + B", "shell-ctl bar-style")
--# Super+Shift+B | Bật/tắt dock (chỉ Noctalia)
bind(mod .. " + SHIFT + B", "shell-ctl dock")
--# Super+Shift+T | Cài đặt thanh trên (wayle / noctalia)
bind(mod .. " + SHIFT + T", "shell-ctl settings")
--# Super+W | Chọn wallpaper (trình của Noctalia; wayle thì waypaper)
bind(mod .. " + W", "shell-ctl wall-pick")
--# Super+Shift+N | Wallpaper kế tiếp
bind(mod .. " + SHIFT + N", "shell-ctl wall-next")
--# Super+Shift+P | Wallpaper trước đó
bind(mod .. " + SHIFT + P", "shell-ctl wall-prev")
--# Super+Shift+L | Khoá màn hình
bind(mod .. " + SHIFT + L", "hyprlock")
-- Lock màn hình trước rồi mới suspend, tránh lộ màn hình vài giây lúc chờ ngủ
--# Super+Shift+S | Khoá rồi ngủ (suspend)
bind(mod .. " + SHIFT + S", "hyprlock & sleep 1 && systemctl suspend")
-- Tắt/bật thông báo (xem modules/desktop/mako.nix)
--# Super+N | Bật/tắt Không làm phiền
bind(mod .. " + N", "notif-mode do-not-disturb")
--# Super+Alt+N | Bật/tắt thông báo Signal
bind(mod .. " + ALT + N", "notif-mode mute-signal")

--# Super+F | Phóng to cửa sổ (vẫn thấy thanh trên & khoảng cách)
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
--# Super+Shift+F | Toàn màn hình (che cả thanh trên)
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
--# Super+Alt+F | Bật/tắt cửa sổ nổi (floating)
hl.bind(mod .. " + ALT + F", hl.dsp.window.float({ action = "toggle" }))
--# Super+P | Pseudo-tile
hl.bind(mod .. " + P", hl.dsp.window.pseudo())

--# Super+←↑→↓ | Chuyển focus giữa các cửa sổ
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))

--# Super+1..9 | Sang workspace 1..9
--# Super+Shift+1..9 | Chuyển cửa sổ sang workspace 1..9
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad (special workspace)
--# Super+Space | Hiện/ẩn scratchpad
hl.bind(mod .. " + Space",         hl.dsp.workspace.toggle_special("special"))
--# Super+Shift+Space | Cất cửa sổ vào scratchpad
hl.bind(mod .. " + SHIFT + Space", hl.dsp.window.move({ workspace = "special:special" }))

--# Alt+Tab | Chuyển sang cửa sổ kế tiếp
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end)

-- Screenshot
--# Print | Chụp vùng → clipboard
bind("Print", [[grim -g "$(slurp)" - | wl-copy]])
--# Shift+Print | Chụp cả màn hình → clipboard
bind("SHIFT + Print", "grim - | wl-copy")
-- Noctalia: annotator của Noctalia; wayle: satty (modules/desktop/desktop-shell.nix)
--# Super+S | Chụp vùng → vẽ/chú thích → ✓ copy vào clipboard (nút lưu → ~/Pictures/Screenshots)
bind(mod .. " + S", "shell-ctl shot")

-- Volume / brightness (phím media vật lý)
--# Phím âm lượng / độ sáng | Tăng, giảm, tắt tiếng, độ sáng màn hình
local media = { locked = true, repeating = true }
bind("XF86AudioRaiseVolume",  "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+", media)
bind("XF86AudioLowerVolume",  "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", media)
bind("XF86AudioMute",         "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
bind("XF86MonBrightnessUp",   "brightnessctl set 5%+", media)
bind("XF86MonBrightnessDown", "brightnessctl set 5%-", media)

-- Kéo / resize cửa sổ floating bằng chuột
--# Super+Chuột trái | Kéo cửa sổ
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
--# Super+Chuột phải | Đổi kích thước cửa sổ
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Thoát Hyprland / reload config
--# Super+Shift+E | Thoát Hyprland (đăng xuất ngay, không hỏi)
hl.bind(mod .. " + SHIFT + E", hl.dsp.exit())
--# Super+Shift+R | Nạp lại config Hyprland
bind(mod .. " + SHIFT + R", "hyprctl reload")
