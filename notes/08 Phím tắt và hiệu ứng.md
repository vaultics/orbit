---
bài: 8
học: IpcHandler, Keys, Behavior / NumberAnimation
trạng thái: xong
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

- [x] **Bước 1. Cờ hiện/ẩn.** Trong `PanelWindow` của `ControlPanel.qml` thêm:
  ```qml
  property bool shown: true
  visible: root.shown
  ```
  Lưu: chưa có gì khác.

- [x] **Bước 2. Mở cửa IPC.** IPC là việc của **cả chương trình**, nên đặt ở file chính `src/shell.qml`, không đặt trong bảng. Sửa file đó:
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

- [x] **Bước 3. Gọi thử từ terminal khác.** Cần **hai** terminal cùng lúc. Terminal 1 chạy shell và **để yên, không Ctrl+C**:
  ```
  qs -p ~/Documents/personal/orbit/src
  ```
  Terminal 2 gọi lệnh (nếu báo `No running instances` nghĩa là terminal 1 chưa chạy hoặc đã tắt):
  ```
  qs ipc -p ~/Documents/personal/orbit/src call control toggle
  ```
  Chạy lần 1: bảng biến mất. Lần 2: hiện lại. ✅
  - `-p …/src`: chọn shell nào (máy bạn còn chạy các shell khác của dotfiles).
  - `call control toggle`: gọi hàm `toggle` ở cửa `control`.
  - Xem danh sách cửa và hàm: `qs ipc -p ~/Documents/personal/orbit/src show`.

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

- [x] **Bước 4. Xin bàn phím.** Thêm `import Quickshell.Wayland` ở đầu file. Trong `PanelWindow`:
  ```qml
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
  ```

- [x] **Bước 5. Nghe phím.** Trên `Rectangle` nền (cái có `Theme.bg`), thêm:
  ```qml
  focus: true
  Keys.onEscapePressed: root.shown = false
  Keys.onUpPressed: Audio.setVolume(Math.round((Audio.volume + 0.05) * 20) / 20)
  Keys.onDownPressed: Audio.setVolume(Math.round((Audio.volume - 0.05) * 20) / 20)
  ```
  Lưu. **Bấm chuột một lần vào bảng** (cho nó nhận bàn phím), rồi bấm ↑ ↓: âm lượng đổi 5% mỗi lần. Bấm Esc: bảng ẩn. Gọi lại lệnh `toggle` ở Bước 3 để hiện bảng.

  `Audio.setVolume` đã tự ép giá trị trong 0..1 (bài 6), nên ↑ ở 100% không vượt quá. `Math.round(… * 20) / 20` giống hệt dòng `onMoved` của Slider trong `ControlPanel.qml`: làm tròn về bước 5%, để không ra số lẻ kiểu 0.45000001.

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

- [x] **Bước 6. Thanh âm lượng mượt.** Trong `components/Slider.qml` có hai thứ cùng chạy theo `root.value`: phần đã đầy (`id: slide`, đổi `width`) và núm tròn (`id: knob`, đổi `x`). Nếu chỉ làm mượt một cái, cái kia sẽ nhảy trước, núm tách khỏi thanh.
  1. Cho núm **bám theo đầu thanh** thay vì tự tính: sửa dòng `x` của `knob` thành `x: slide.width - width / 2`. Lưu: chưa thấy khác gì (vẫn cùng một vị trí).
  2. Bên trong `Rectangle` `slide`, thêm `Behavior on width` như mẫu trên. Lưu, bấm ↑/↓ hoặc phím âm lượng: thanh **trượt**, núm trượt theo, vì `x` của núm đi theo `slide.width` đang chạy từ từ.

- [x] **Bước 7. Công tắc mượt.** Trong `components/Toggle.qml`: bên trong chấm tròn (`id: knob`) thêm `Behavior on x` (`NumberAnimation`, 120ms); rãnh chính là `Rectangle` gốc (`id: root`, có dòng `color: checked ? …`), nên thêm `Behavior on color` (`ColorAnimation`, 120ms) ngay trong gốc, ngang hàng với dòng `color`. Gạt thử công tắc Mute (bài tập 2 bài 7) cho đỡ phải tắt Wi-Fi: chấm **lướt** sang, màu **chuyển dần**.

- [x] **Bước 8. Bảng hiện/ẩn mờ dần.** Phần này có một cái bẫy, đọc kỹ.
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

- [x] **Bài tập 1. Lệnh `open` và `close`.**
  - **Đề.** Cửa IPC `control` mới có `toggle`. Thêm hai lệnh `open` (luôn hiện bảng) và `close` (luôn ẩn bảng), gọi được từ terminal.
  - **Bạn cần biết.** Mỗi `function` trong `IpcHandler` là một lệnh gọi được từ ngoài (Phần A). Đừng đặt tên hàm là `show`: `qs ipc` đã có sẵn lệnh con `show` (in danh sách hàm), nên `call control show` chỉ in danh sách, không gọi hàm của bạn.
  - **Kết quả đúng.** `qs ipc -p ~/Documents/personal/orbit/src call control close` chạy hai lần liền: bảng ẩn và vẫn ẩn. `… call control open` hai lần liền: bảng hiện và vẫn hiện. `qs ipc -p ~/Documents/personal/orbit/src show` liệt kê đủ 3 hàm.
  - **Nghĩ thêm.** Một script muốn chắc chắn bảng đang hiện thì nên gọi `open` hay `toggle`? Vì sao?

> [!tip]- Gợi ý (bấm để mở)
> `toggle` gán `panel.shown = !panel.shown`. `open` và `close` cũng gán `panel.shown`, nhưng là một giá trị cố định.

> [!success]- Đáp án (bấm để mở)
> ```qml
> function open(): void {
>     panel.shown = true
> }
> function close(): void {
>     panel.shown = false
> }
> ```
> Script nên gọi `open`: `toggle` phụ thuộc trạng thái hiện tại (đang hiện thì thành ẩn), còn `open` gọi bao nhiêu lần kết quả cũng như nhau.

- [x] **Bài tập 2. Phím M bật/tắt tiếng.**
  - **Đề.** Khi bảng đang nhận bàn phím, bấm phím M thì bật/tắt tiếng loa.
  - **Bạn cần biết.** Qt có sẵn `Keys.onEscapePressed`, `Keys.onUpPressed`… cho phím đặc biệt, nhưng **không có** `Keys.onMPressed`. Với phím chữ, dùng `Keys.onPressed: event => { … }` (nghe mọi phím) rồi so `event.key === Qt.Key_M`. Hàm tắt tiếng bạn đã có: `Audio.setMuted` (bài tập 2 bài 7).
  - **Kết quả đúng.** Bấm chuột vào bảng, bấm M: công tắc Mute gạt sang, chữ thêm `(muted)`; bấm M lần nữa: trở lại.

> [!tip]- Gợi ý (bấm để mở)
> Đặt dòng mới ngay dưới các `Keys.on…Pressed` của Bước 5. Ví dụ có thật: power menu trong dotfiles, file `dotfiles-hyprland/dotfiles/.config/quickshell/power/shell.qml`, tìm `Keys.onPressed`.

> [!success]- Đáp án (bấm để mở)
> ```qml
> Keys.onPressed: event => {
>     if (event.key === Qt.Key_M)
>         Audio.setMuted(!Audio.muted)
> }
> ```

- [x] **Bài tập 3. Chọn thời gian hiệu ứng.**
  - **Đề.** Đổi `duration` của Bước 8 thành `1000`, gọi `toggle` vài lần; rồi đổi thành `50`, thử lại. Chọn một số bạn thấy vừa và ghi vào "Ghi chú của bạn" kèm lý do.
  - **Bạn cần biết.** `duration` tính bằng mili giây (1000 = 1 giây). Bảng hay mở thì hiệu ứng phải nhanh: người dùng không nên phải chờ.
  - **Kết quả đúng.** Không có đáp án duy nhất; thường từ 100 đến 200 là vừa.

---

## Câu hỏi

Trả lời ngắn, bằng lời của bạn, ngay dưới mỗi câu.

1. **Bỏ `focus: true` thì sao?** Ở Bước 5, xoá dòng `focus: true` rồi bấm chuột vào bảng và bấm ↑. Âm lượng có đổi không? Vì sao?
   - *Gợi ý:* đọc lại hai điều kiện ở đầu Phần B.
	   - Trả lời: Vì khi muốn sử dụng phím thì phải khai báo 2 yếu tố 1 là ở Window Panel thì khai báo là OnDemand hoặc Exclusive để biết phím muốn chiếm quyền hoàn toàn khi hiện cửa sổ hoặc rê chuột và thì mới nhận phím và khai báo focus: true là buộc phải có ở trên các khai báo của các phím chức năng.

2. **`Exclusive` khác `OnDemand` thế nào?** Nếu đổi `OnDemand` thành `Exclusive`, khi bảng đang hiện bạn còn gõ được vào terminal không? Kiểu nào hợp với bảng điều khiển, kiểu nào hợp với power menu?
   - *Gợi ý:* power menu mở lên là để chọn ngay một việc rồi đóng.
		Trả lời: Nếu đổi thành Exclusive thì terminal không gõ được nữa và nó phù hợp với kiểm power menu thì để ưu tiên quyền điều khiển hơn các cửa sổ khác đang mở

3. **Vì sao `IpcHandler` nằm ở `shell.qml`?** Vì sao không đặt nó trong `ControlPanel.qml`?
   - *Gợi ý:* sau này shell có nhiều bảng (control, power, thanh bar). Lệnh `toggle` muốn bật bảng nào thì cần ai biết **tất cả** các bảng?
     Trả lời: Nó phù hợp đặt ở Shell thì đó là sẽ là nơi điều khiển tập trung, và nhìn vào là biết shell đang chạy có những gì và chỉ cần gọi id của bảng đó là xử lý được ngay chứ không phải đi vào từng bảng rồi code đi code lại 1 hành vi đáng lẽ không phải code nhiều lần và cũng sẽ khó quản lý sau này.

---

## Tự kiểm tra

- [x] `qs ipc … call control toggle` bật/tắt bảng, mờ dần cả hai chiều
- [x] Bấm chuột vào bảng rồi: ↑/↓ chỉnh âm lượng, Esc ẩn bảng
- [x] Thanh và công tắc chuyển động mượt
- [x] Wi-Fi đang bật; không `ERROR` trong terminal `qs`

---

## Ghi chú của bạn

---

## Chấm bài (2026-12-12)

**Code:** Phần A, B, C và bài tập 2, 3 đúng. Bài tập 1 viết đúng logic nhưng đề đặt tên hàm sai (`show` trùng lệnh có sẵn của `qs ipc`); đề đã sửa thành `open` / `close`.

**Câu 1: đúng ý chính, thiếu kết luận.** Đúng là cần đủ hai điều kiện: cửa sổ được nhận phím và phần tử có `focus: true`. Câu trả lời trực tiếp: âm lượng **không đổi**, vì cửa sổ nhận được phím nhưng không có phần tử nào bên trong đang giữ focus để xử lý. `focus: true` không cần nằm *phía trên* các dòng `Keys`: thứ tự dòng không quan trọng, chỉ cần nằm trong **cùng phần tử**.

**Câu 2: đúng, thiếu một nửa.** `Exclusive` hợp với power menu, và terminal không gõ được khi bảng hiện. Phần còn thiếu: bảng điều khiển hợp với `OnDemand`, vì có thể để bảng mở mà vẫn gõ ở app khác.

**Câu 3: đúng.** `shell.qml` là nơi duy nhất biết tất cả các bảng, nên nó quyết định lệnh nào bật bảng nào.
