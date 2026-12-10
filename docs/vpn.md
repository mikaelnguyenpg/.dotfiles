# VPN: thêm, bật/tắt, kiểm tra

> WireGuard · OpenVPN · Pritunl · Proton VPN — trên NixOS, Ubuntu, macOS
> Cấu hình: mỗi máy một file `hosts/<máy>/vpn.nix`. Lệnh `vpn`: `modules/apps/vpn-cmd.nix`.
> Cập nhật: 2026-12-10

---

## 1. Tóm gọn

**WireGuard và OpenVPN do NetworkManager quản lý → bật/tắt giống hệt nhau** (icon mạng
trên thanh, hoặc lệnh `vpn`). **Pritunl và Proton VPN dùng app riêng.**
File cấu hình VPN chứa khoá riêng → để ở `~/vpn/`, **không** để trong repo hay vault.

| Tool | Quản lý bởi | Thêm profile | Bật / tắt |
|---|---|---|---|
| WireGuard (`.conf`) | NetworkManager | `vpn import file.conf tên` | icon mạng trên thanh, hoặc `vpn up/down tên` |
| OpenVPN (`.ovpn`) | NetworkManager | `vpn import file.ovpn tên` | icon mạng trên thanh, hoặc `vpn up/down tên` |
| Pritunl | app Pritunl | app → Import profile | app → Connect / Disconnect |
| Proton VPN | app Proton VPN | đăng nhập trong app | app → Connect |

---

## 2. Thêm VPN (làm 1 lần cho mỗi profile)

```bash
# Chỗ cất file gốc (lần đầu)
mkdir -p ~/vpn/wireguard ~/vpn/openvpn && chmod 700 ~/vpn

# WireGuard
mv ~/Downloads/ten.conf ~/vpn/wireguard/
vpn import ~/vpn/wireguard/ten.conf ten-ngan

# OpenVPN
mv ~/Downloads/ten.ovpn ~/vpn/openvpn/
vpn import ~/vpn/openvpn/ten.ovpn ten-ngan
```

- `ten-ngan` là tên để gõ cho tiện; bỏ trống thì lấy theo tên file.
- `vpn import` tắt chế độ tự kết nối lúc khởi động máy.
- Sau khi import, NetworkManager giữ bản sao (kể cả khoá) trong
  `/etc/NetworkManager/system-connections/` (chỉ root đọc). File ở `~/vpn/` chỉ còn là
  bản lưu để import lại khi cài máy mới.

**Split tunnel** — chỉ mạng nội bộ của VPN đi qua VPN, web thường vẫn đi mạng nhà:

```bash
nmcli connection modify ten-ngan ipv4.never-default yes
```

Bỏ qua bước này nếu muốn **mọi** traffic đi qua VPN (vd Proton, VPN ẩn danh).

---

## 3. Dùng hằng ngày

| Việc | Lệnh |
|---|---|
| Danh sách (● = đang bật) | `vpn` |
| Bật / tắt | `vpn up tên` / `vpn down tên` |
| Đảo trạng thái | `vpn toggle tên` |
| Chọn bằng menu rofi | `vpn menu` |
| Xoá | `vpn rm tên` |
| Đổi tên | `nmcli connection modify tên connection.id tên-mới` |
| Trợ giúp | `vpn help` |

Hoặc bấm icon mạng trên thanh Noctalia → mục VPN. Icon 🛡 cạnh tên wifi = đang có VPN bật.

VPN cần **nhập mật khẩu / OTP** lúc kết nối: dùng `vpn up tên` trong terminal (lệnh hỏi
ngay tại chỗ).

---

## 4. Kiểm tra đã kết nối

```bash
vpn                                   # ● trước tên
ip -br addr | grep -E 'wg|tun'        # có card mạng với IP của VPN
ping -c3 <gateway hoặc máy trong VPN> # 0% packet loss = chạy thật
journalctl -u NetworkManager -f       # xem log khi kết nối lỗi
```

---

## 5. Pritunl

App "Pritunl" → Import profile (file `.tar`, `.ovpn` hoặc URI) → Connect. CLI:

```bash
pritunl-client add <file.tar | file.ovpn | URI>   # thêm profile
pritunl-client list                               # ID + trạng thái
pritunl-client start <ID> [-r]                    # kết nối (-r: hỏi mật khẩu/PIN)
pritunl-client stop <ID>
pritunl-client logs <ID>                          # log khi lỗi
```

Nếu server Pritunl cho tải profile dạng `.ovpn`, có thể `vpn import` như OpenVPN thường.

---

## 6. Proton VPN

Mở app "Proton VPN" → đăng nhập → Connect. Khi đang bật, kết nối của Proton (WireGuard)
cũng hiện trong `vpn` và trên icon 🛡.

---

## 7. Khác nhau giữa các máy

| | NixOS | Ubuntu | macOS |
|---|---|---|---|
| File cấu hình | `hosts/nixos/vpn.nix` | `hosts/ubuntu/vpn.nix` | `hosts/macos/vpn.nix` |
| WireGuard / OpenVPN | NetworkManager + `vpn` | NetworkManager + `vpn` | CLI `wg-quick` / `openvpn` (hoặc app WireGuard, Tunnelblick) |
| Plugin OpenVPN cho NM | config lo | `sudo apt install network-manager-openvpn-gnome` (1 lần) | — |
| Pritunl | config lo | cài tay bằng apt (client.pritunl.com) | cask |
| Proton VPN | config lo | config lo | cask |
| Bật/tắt bằng giao diện | icon mạng Noctalia | icon mạng GNOME | menu bar của từng app |

macOS (không có NetworkManager):

```bash
sudo $(which wg-quick) up ~/vpn/wireguard/ten.conf     # bật; down để tắt
sudo $(which openvpn) --config ~/vpn/openvpn/ten.ovpn  # Ctrl+C để ngắt
```

---

## 8. Thêm / bớt tool VPN

Sửa đúng file của máy đó (`hosts/<máy>/vpn.nix`) rồi `make nixos` / `make ubuntu` /
`make macos`. Bảng ở đầu mỗi file ghi tool nào, ai quản lý, bật/tắt ra sao.

---

## 9. Lỗi hay gặp

| Triệu chứng | Nguyên nhân / cách xử lý |
|---|---|
| Bật được nhưng tên miền nội bộ không phân giải | Đang chạy `sudo openvpn` tay (không áp DNS) → dùng `vpn up` (qua NetworkManager) |
| Pritunl import được nhưng không connect | Xem `pritunl-client logs <ID>`; nếu log báo không có server (`remotes=[]`), thử tải `.ovpn` rồi `vpn import` |
| Bấm trên thanh không có hộp nhập mật khẩu | Dùng `vpn up tên` trong terminal |
| `vpn import` báo lỗi tên interface (WireGuard) | Tên file `.conf` dài quá 15 ký tự hoặc có ký tự lạ → đổi tên file ngắn lại rồi import |
