# Học Quickshell / QML: tự dựng bảng điều khiển

Bắt đầu 2026-11-26. Mục tiêu: hiểu QML đủ để chuyển dần giao diện desktop (rofi, Waybar, swaync) sang một shell Quickshell của riêng mình, hiểu từng dòng.

## Chỗ làm

- Đề bài: thư mục này (`orbit/notes`, mở bằng Obsidian), mỗi bài một file
- Code: `~/Documents/personal/orbit/src/` (ngoài repo dotfiles, hỏng không sao)
- Chạy: `qs -p ~/Documents/personal/orbit/src` (lưu file là tự cập nhật, Ctrl+C để tắt). Bảng nào hiện là do `src/shell.qml` quyết định
- Code tham khảo: `dotfiles-hyprland/dotfiles/.config/quickshell/` (`settings`, `wallpicker`, `power`). Bản clone Caelestia đã xoá 2026-11-28; cách chia thư mục dưới đây học theo nó

## Cấu trúc thư mục `src/`: MỘT shell (kiểu Caelestia)

Đích cuối: một shell duy nhất thay power menu, Waybar, swaync, rofi… Nên dựng đúng khung đó từ đầu.

```
src/
├── shell.qml                ← file chính DUY NHẤT: chỉ liệt kê các bảng
├── config/Theme.qml         ← màu, cỡ chữ (singleton)
├── components/              ← đồ vẽ dùng chung: Button, Slider, Toggle
├── services/                ← dữ liệu dùng chung: Audio, Network, Sound (không vẽ)
├── assets/sounds/           ← file âm thanh (bài 9)
└── modules/                 ← mỗi bảng một thư mục
    ├── clock/ClockPanel.qml         ← bài 1–4
    ├── power/PowerPanel.qml, Actions.qml   ← bài 5
    ├── control/ControlPanel.qml     ← bài 6–8
    ├── power/PowerMenu.qml, Tile.qml, Actions.qml   ← bài 9
    └── bar/Bar.qml, Workspaces.qml  ← bài 10
```

Quy tắc:
- **Import bằng tiền tố `qs.`** = thư mục `src/`. Ví dụ `import qs.config`, `import qs.components`, `import qs.services`, `import qs.modules.power`. Ở file nào, sâu mấy cấp cũng viết giống nhau. Web: giống alias `@/components`.
- **Không cần file `qmldir`**: Quickshell tự nhận ra file nào là singleton (`pragma Singleton`).
- `shell.qml` chỉ liệt kê bảng. Lúc học, chỉ để bảng của bài đang làm, các bảng khác **comment lại** (`//`).
- Bảng dùng singleton nằm **cùng thư mục** với nó (như `Actions` cạnh `PowerPanel`): thêm `import qs.modules.<tên>` để qmlls hiểu.
- **Đặt tên**: file component viết hoa chữ đầu (`ControlPanel.qml` = tên kiểu `ControlPanel`), thư mục viết thường. Phần tử gốc của mỗi file luôn là `id: root`; phần tử con đặt theo vai trò (`content`, `label`, `mouse`).
- `components/` và `services/` không bao giờ import từ `modules/` (đồ chung không phụ thuộc bảng cụ thể).
- File `.qmlls.ini` (rỗng) ở `src/`: Quickshell tự điền khi chạy, để qmlls trong nvim hiểu `qs.`. Nếu qmlls báo "not declared as singleton in qmldir" khi mở chính file `Theme.qml`/`Actions.qml`: bỏ qua, code vẫn đúng.

## Các bài

| Bài | Làm | Học | Xong |
|---|---|---|---|
| 1 | Cửa sổ nổi có một dòng chữ | `PanelWindow`, `Text`, `qs -p` | [x] |
| 2 | Đồng hồ chạy | `property`, `Timer`, binding | [x] |
| 3 | Tách màu/cỡ ra `config/Theme.qml` | Singleton, `qmldir` | [x] |
| 4 | Component `Button` tự viết | component, `signal`, `MouseArea`, `Row`, `Column`, `FontMetrics` | [x] |
| 5 | [[05 Hàng nút nguồn\|Hàng nút nguồn]] | `Repeater`, `required property`, `execDetached`, singleton dữ liệu | [x] |
| 6 | [[06 Thanh âm lượng\|Thanh âm lượng]] | service `Audio` (Pipewire) + `Slider` | [x] |
| 7 | [[07 Công tắc Wi-Fi\|Công tắc Wi-Fi]] | service `Network` + `Toggle` | [x] |
| 8 | [[08 Phím tắt và hiệu ứng\|Phím tắt mở/đóng, hiệu ứng]] | IPC, `Keys`, animation | [x] |
| 9 | [[09 Power menu\|**Power menu thật**]]: thay bản trong dotfiles, gắn vào SUPER+Esc | cửa sổ phủ màn hình, `FileView` (màu matugen), hỏi lại, âm thanh | [ ] |
| 10 | [[10 Thanh trạng thái\|Thanh trạng thái]]: mỗi màn hình một thanh, chạy cạnh Waybar | `Variants`, `default property`, `Process` | [ ] |
| 11 | Nền sáng / tối: một công tắc đổi cả hệ thống (viết sau bài 10) | Matugen `--mode`, `gsettings` | [ ] |
| 12 | Đa ngôn ngữ Anh / Việt (viết sau bài 11) | service `I18n`, `JSON.parse`, hàm `tr()` | [ ] |

Nguyên tắc: mỗi bài một khái niệm; tự gõ code; chữ trên giao diện bằng tiếng Anh.

Chuẩn bị sẵn cho bài 11 và 12, áp dụng từ bài 9:
- **Không viết mã màu ngoài `Theme.qml`.** Mọi màu lấy từ Matugen, kể cả lớp phủ (`Theme.scrim`).
- **Viết nguyên câu, chỗ thay đổi để `%1`:** `"Up %1 min".arg(minutes)`, không ghép `"Up " + minutes + " min"`.
- Tiếng Anh là chữ gốc nằm trong code, bản dịch nằm ở file riêng.

Phạm vi bài 11: orbit đổi theo tự động. Phần việc chính là `bin/colors` trong dotfiles (đang cố định `MODE=dark`) và từng ứng dụng: GTK, Qt, kitty, Firefox, rofi, Waybar, swaync, hyprlock.

## Chuyển dotfiles sang QML (song song, mỗi bước thay thế và gỡ bản cũ)

1. [x] Power menu (SUPER+Esc), commit 5e721db
2. [ ] Capture menu (SUPER+CTRL+4/5)
3. [ ] Clipboard, timer, calc
4. [ ] Launcher
5. [ ] OSD + thông báo (thay swaync)
6. [ ] Thanh trạng thái (thay Waybar): làm ngay sau bài 10, danh sách việc còn thiếu nằm cuối [[10 Thanh trạng thái|bài 10]]
- Giữ hyprlock. Về sau: một template matugen JSON cho Quickshell thay vì đọc `rofi/colors.rasi`.
