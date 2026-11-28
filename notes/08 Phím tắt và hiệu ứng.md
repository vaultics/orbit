---
bài: 8
học: IpcHandler, Keys, Behavior / NumberAnimation
trạng thái: chưa làm
---

# Bài 8: Phím tắt và hiệu ứng

← [[07 Công tắc Wi-Fi|Bài 7]] · [[00 Kế hoạch|Kế hoạch]] · Bài sau: Bài 9 (tổng kết: power menu)

> [!abstract] Mục tiêu
> Bảng điều khiển (bài 6–7) trở thành một bảng dùng được thật:
> 1. Một **lệnh terminal** bật/tắt bảng (sau này gắn vào phím SUPER+…).
> 2. **Bàn phím** trong bảng: Esc đóng, ↑/↓ chỉnh âm lượng.
> 3. **Chuyển động mượt**: thanh âm lượng, công tắc, và bảng hiện/ẩn từ từ.

Ba phần độc lập, làm theo thứ tự. Mỗi phần một khái niệm.

---

## Phần A. Bật/tắt bảng từ bên ngoài (IPC)

### Khái niệm

**IPC** (Inter-Process Communication) = một chương trình gọi hàm trong chương trình khác. Bảng của bạn đang chạy; bạn muốn từ terminal (hoặc phím tắt Hyprland) bảo nó "ẩn đi".

`IpcHandler` mở một "cửa" có tên. Mỗi `function` bên trong thành một lệnh gọi được từ ngoài.

Web: giống khai báo một **API endpoint**: `target` là đường dẫn, `function` là route. Lệnh `qs ipc call` giống `curl`.

### Các bước

- [ ] **Bước 1. Cờ hiện/ẩn.** Trong `PanelWindow` của `ControlPanel.qml` thêm:
  ```qml
  property bool shown: true
  visible: root.shown
  ```
  Lưu: chưa có gì khác.

- [ ] **Bước 2. Mở cửa IPC.** IPC là việc của **cả chương trình**, nên đặt ở file chính `src/shell.qml`, không đặt trong bảng. Sửa file đó:
  - thêm `import Quickshell.Io`
  - đặt tên cho bảng: `ControlPanel { id: panel }`
  - ngang hàng với `ControlPanel`, thêm:
  ```qml
  IpcHandler {
      target: "control"

      function toggle(): void {
          panel.shown = !panel.shown
      }
  }
  ```
  `panel.shown` = property `shown` (Bước 1) của bảng tên `panel`. Từ ngoài file, chỉ đọc được những `property` khai báo ở **gốc** file bảng (`PanelWindow`), giống props công khai của một component.

- [ ] **Bước 3. Gọi thử từ terminal thứ ba.**
  ```
  qs ipc -p ~/Documents/personal/orbit/src call control toggle
  ```
  Chạy lần 1: bảng biến mất. Lần 2: hiện lại. ✅
  - `-p …/src`: chọn shell nào (máy bạn còn chạy các shell khác của dotfiles).
  - `call control toggle`: gọi hàm `toggle` ở cửa `control`.
  - Xem danh sách cửa và hàm: `qs ipc -p …/src show`.

> [!tip] Sau này
> Ở bài 9, phím SUPER+… trong Hyprland sẽ chạy đúng kiểu lệnh này. Power menu hiện tại của bạn dùng cách khác (mỗi lần mở là chạy chương trình mới, chọn xong thì thoát). Bảng điều khiển hay mở lại nên giữ chạy sẵn và bật/tắt bằng IPC thì nhanh hơn.

---

## Phần B. Bàn phím

### Khái niệm

Hai việc phải có, thiếu một là phím không tới:
1. **Cửa sổ được nhận bàn phím.** Bảng kiểu `PanelWindow` mặc định **không** nhận phím (để không cướp phím của app khác). Phải xin: `WlrLayershell.keyboardFocus`.
   - `OnDemand`: nhận phím khi bạn **bấm chuột vào bảng**. Dùng cho bài này.
   - `Exclusive`: giành hết bàn phím khi bảng hiện (power menu của bạn dùng cái này).
2. **Một phần tử có `focus: true`** và các dòng `Keys.on...Pressed` đặt trên chính phần tử đó.

Web: giống `tabIndex` + `onKeyDown` trên một `div`: phải có focus thì mới nhận phím.

### Các bước

- [ ] **Bước 4. Xin bàn phím.** Thêm `import Quickshell.Wayland` ở đầu file. Trong `PanelWindow`:
  ```qml
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  ```

- [ ] **Bước 5. Nghe phím.** Trên `Rectangle` nền (cái có `Theme.bg`), thêm:
  ```qml
  focus: true
  Keys.onEscapePressed: root.shown = false
  Keys.onUpPressed: Audio.setVolume(Audio.volume + 0.05)
  Keys.onDownPressed: Audio.setVolume(Audio.volume - 0.05)
  ```
  Lưu. **Bấm chuột một lần vào bảng** (cho nó nhận bàn phím), rồi bấm ↑ ↓: âm lượng đổi 5% mỗi lần. Bấm Esc: bảng ẩn. Gọi lại lệnh `toggle` ở Bước 3 để hiện bảng.

  `Audio.setVolume` đã tự ép giá trị trong 0..1 (bài 6), nên ↑ ở 100% không vượt quá.

---

## Phần C. Chuyển động

### Khái niệm

`Behavior on <thuộc tính>` = "mỗi khi thuộc tính này **đổi giá trị**, đừng nhảy ngay, hãy chạy từ từ tới giá trị mới". Bạn không phải viết lúc nào bắt đầu chạy: cứ đổi giá trị như cũ, Behavior lo phần mượt.

```qml
Behavior on width {
    NumberAnimation { duration: 120 }   // milliseconds
}
```

Web: giống CSS `transition: width 120ms`.

- `NumberAnimation`: cho thuộc tính là số (`width`, `x`, `opacity`).
- `ColorAnimation`: cho màu.

### Các bước

- [ ] **Bước 6. Thanh âm lượng mượt.** Trong `components/Slider.qml`, bên trong `Rectangle` phần đã đầy, thêm `Behavior on width` như mẫu trên. Lưu, bấm ↑/↓ hoặc phím âm lượng: thanh **trượt** thay vì nhảy.

- [ ] **Bước 7. Công tắc mượt.** Trong `components/Toggle.qml`: chấm tròn thêm `Behavior on x` (`NumberAnimation`, 120ms); rãnh thêm `Behavior on color` (`ColorAnimation`, 120ms). Gạt thử công tắc Mute (bài tập 2 bài 7) cho đỡ phải tắt Wi-Fi: chấm **lướt** sang, màu **chuyển dần**.

- [ ] **Bước 8. Bảng hiện/ẩn mờ dần.** Phần này có một cái bẫy, đọc kỹ.
  1. Trên `Rectangle` nền, thêm:
     ```qml
     opacity: root.shown ? 1 : 0
     Behavior on opacity {
         NumberAnimation { duration: 150 }
     }
     ```
  2. Lưu, gọi `toggle`: bảng **hiện** thì mờ dần lên, nhưng **ẩn** thì vẫn biến mất ngay. Vì sao? `visible: root.shown` (Bước 1) tắt cửa sổ **ngay lập tức**, Behavior chưa kịp chạy.
  3. Cách sửa: cửa sổ chỉ tắt khi **đã mờ hết**. Đặt `id: bg` cho Rectangle nền, rồi sửa dòng `visible` của `PanelWindow` thành:
     ```qml
     visible: root.shown || bg.opacity > 0
     ```
     Đọc là: "hiện khi đang được bật, **hoặc** khi còn đang mờ dần chưa xong".
  4. Lưu, gọi `toggle` vài lần: hiện và ẩn đều mượt. ✅

---

## Bài tập

- [ ] **Bài tập 1. Thêm lệnh IPC.** Thêm vào `IpcHandler` hai hàm `show()` và `hide()` (ngoài `toggle`). Gọi thử từ terminal. Khi nào cần `show` thay vì `toggle`?

- [ ] **Bài tập 2. Phím M để tắt tiếng.** Trong bảng, bấm M thì bật/tắt tiếng loa. Không có `Keys.onMPressed`: dùng `Keys.onPressed: event => { ... }` và so `event.key === Qt.Key_M`. (Power menu của bạn có ví dụ: tìm `Keys.onPressed` trong `dotfiles-hyprland/dotfiles/.config/quickshell/power/shell.qml`.)

- [ ] **Bài tập 3. Thử thời gian.** Đổi `duration` của Bước 8 thành 1000 rồi 50. Chọn số bạn thấy "vừa", ghi lại vì sao. Nhớ: tối giản = nhanh, không bắt người dùng chờ.

---

## Câu hỏi

1. Ở Bước 5, nếu bỏ `focus: true` thì sao? Nếu đổi `OnDemand` thành `Exclusive` thì khi bảng đang hiện, bạn còn gõ được vào terminal không?
2. Vì sao `IpcHandler` nằm ở file chính `shell.qml` mà không nằm trong `ControlPanel.qml`? Gợi ý: shell của bạn sẽ có **nhiều** bảng (control, power, sau này cả thanh bar), ai quyết định lệnh `toggle` bật bảng nào?

---

## Tự kiểm tra

- [ ] `qs ipc … call control toggle` bật/tắt bảng, mờ dần cả hai chiều
- [ ] Bấm chuột vào bảng rồi: ↑/↓ chỉnh âm lượng, Esc ẩn bảng
- [ ] Thanh và công tắc chuyển động mượt
- [ ] Wi-Fi đang bật; không `ERROR` trong terminal `qs`

---

## Ghi chú của bạn

