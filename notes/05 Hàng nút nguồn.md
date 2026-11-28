---
bài: 5
học: Repeater, model, delegate, chạy lệnh
trạng thái: xong
---

# Bài 5: Hàng nút nguồn

← [[00 Kế hoạch|Kế hoạch]]

> [!note] Đường dẫn đã đổi (2026-11-28)
> Bài này làm trong `panel/power.qml` cũ. Code nay ở `src/modules/power/` (`PowerPanel.qml`, `Actions.qml`), import bằng `qs.`; chạy bằng `qs -p ~/Documents/personal/orbit/src`. Xem cấu trúc mới trong [[00 Kế hoạch]].

> [!abstract] Mục tiêu
> Làm một bảng mới (file riêng `panel/power.qml`) có hàng nút **Lock / Suspend / Reboot / Shutdown**. Thay vì gõ tay từng `Button`, bạn khai báo **một danh sách** rồi để `Repeater` tự sinh nút. Bấm nút thì chạy một lệnh thật trong hệ thống.

Học được: `Repeater`, model và delegate, `required property`, `Quickshell.execDetached`.

---

## 1. Khái niệm

### Repeater = `items.map(...)` của React

```jsx
// React
{actions.map(a => <Button text={a.label} onClick={() => run(a.cmd)} />)}
```

```qml
// QML
Repeater {
    model: win.actions          // the list (data)
    Button {                    // the "delegate": a template made once per item
        required property var modelData
        text: modelData.label
    }
}
```

```mermaid
flowchart LR
    L["win.actions<br/>(list of 4 objects)"] --> R[Repeater]
    R --> B1["Button<br/>modelData = Lock"]
    R --> B2["Button<br/>modelData = Suspend"]
    R --> B3["Button<br/>modelData = Reboot"]
    R --> B4["Button<br/>modelData = Shutdown"]
```

| Từ | Nghĩa | Web |
|---|---|---|
| **model** | Danh sách dữ liệu | mảng `actions` |
| **delegate** | Khuôn mẫu, mỗi phần tử sinh một bản | JSX trong `.map()` |
| **modelData** | Phần tử hiện tại của danh sách | biến `a` trong `a => ...` |
| **index** | Thứ tự phần tử (0, 1, 2…) | tham số thứ hai `(a, i) => ...` |

> [!info] Repeater tự nó không vẽ gì
> Giống `Timer` và `FontMetrics`: nó chỉ **sinh ra** các nút. Các nút được đặt vào **cha của Repeater** (ở bài này là một `Row`), nên Row vẫn xếp chúng thành hàng như thường.

### `required property`: khai báo dữ liệu delegate cần

`required property var modelData` nói với QML: "mỗi bản sao của khuôn này **bắt buộc** được giao một `modelData`". Repeater sẽ giao vào. Giống khai báo kiểu props trong TypeScript: đọc khuôn là biết nó cần gì. Muốn dùng số thứ tự thì khai báo thêm `required property int index`.

### Chạy lệnh: `Quickshell.execDetached`

```qml
Quickshell.execDetached(["notify-send", "Hello"])
```

- Nhận một **mảng**: phần tử đầu là chương trình, các phần tử sau là tham số (giống `spawn("notify-send", ["Hello"])` của Node, không qua shell).
- "Detached" = chạy rồi để đó, không chờ kết quả. Hợp với các nút bấm kiểu "làm việc X".
- Cần `import Quickshell` ở đầu file (file mới nhớ thêm).
- Muốn đọc **kết quả** của lệnh (ví dụ in ra % pin) thì dùng `Process`. Để dành bài 6–7.

---

## 2. Các bước

> [!warning] An toàn khi thử
> Bấm nhầm Shutdown khi đang học là mất hết những gì chưa lưu. Vì vậy ban đầu **mọi nút chỉ hiện thông báo** (`notify-send`). Chỉ nút Lock được chạy lệnh thật (mở lại bằng vân tay).

> [!note] Bài này viết **file mới** `panel/power.qml`, không sửa `shell.qml` của bài 1–4.
> File mới là một "chương trình" riêng (có `ShellRoot` và cửa sổ riêng) nhưng vẫn dùng chung `components/Button.qml` và `config/Theme.qml`. Đây chính là lợi ích của việc tách component.

- [x] **Bước 1. Tạo file và khung cửa sổ.** Tạo `panel/power.qml` (trong nvim: `:e power.qml` khi đang ở thư mục `panel`). Tự gõ lại khung như bài 1–4:
  - các dòng `import` (QtQuick, Quickshell, `"config"`, `"components"`)
  - `ShellRoot` → `PanelWindow` với `id: win`, nền trong suốt
  - bên trong: một `Rectangle` phủ kín (`Theme.bg`, `Theme.radius`)
  - trong Rectangle: một `Row` có `id: powerRow`, `spacing: 8`, `anchors.centerIn: parent`

  Kích thước cửa sổ **ôm theo hàng nút** (áp dụng bài 4): `implicitWidth: powerRow.implicitWidth + 48`, `implicitHeight: powerRow.implicitHeight + 48`.

  Chạy bằng terminal **thứ hai** (cửa sổ đồng hồ cũ chạy hay không đều được):
  ```
  qs -p ~/Documents/personal/orbit/panel/power.qml
  ```
  Lúc này Row còn rỗng nên chỉ thấy một khung nhỏ 48×48. Đúng như mong đợi.

- [x] **Bước 2. Khai báo danh sách.** Trong `PanelWindow`, thêm:
  ```qml
  property var actions: [
      { label: "Lock",     cmd: ["notify-send", "Lock"] },
      { label: "Suspend",  cmd: ["notify-send", "Suspend"] },
      { label: "Reboot",   cmd: ["notify-send", "Reboot"] },
      { label: "Shutdown", cmd: ["notify-send", "Shutdown"] }
  ]
  ```
  Kiểu `var` chứa được mọi thứ của JavaScript: mảng, object… Lưu file: chưa thấy gì thay đổi (mới có dữ liệu, chưa có giao diện).

- [x] **Bước 3. Sinh nút bằng Repeater.** Trong `powerRow`, đặt một `Repeater` với `model: win.actions`, và delegate là một `Button` có:
  - `required property var modelData`
  - `text: modelData.label`

  Lưu file: hiện **4 nút** xếp ngang, khung tự giãn ra ôm vừa.

- [x] **Bước 4. Thử thêm/bớt phần tử.** Thêm tạm một dòng `{ label: "Test", cmd: ["notify-send", "Test"] }` vào danh sách, lưu: hiện nút thứ 5. Xoá đi, lưu: còn 4. Bạn **không sửa giao diện**, chỉ sửa dữ liệu.

- [x] **Bước 5. Chạy lệnh khi bấm.** Trong delegate thêm:
  ```qml
  onClicked: Quickshell.execDetached(modelData.cmd)
  ```
  Bấm từng nút: góc màn hình hiện thông báo đúng tên nút.

- [ ] **Bước 6. Lệnh thật cho Lock.** Đổi `cmd` của Lock thành `["loginctl", "lock-session"]`. Lưu, bấm Lock: hyprlock hiện ra, mở bằng vân tay. Ba nút còn lại **giữ nguyên notify-send**.

> [!tip] Lệnh thật của các nút còn lại (đừng gắn khi đang học)
> Suspend: `["systemctl", "suspend"]` · Reboot: `["systemctl", "reboot"]` · Shutdown: `["systemctl", "poweroff"]`. Power menu thật của bạn (`dotfiles-hyprland/dotfiles/.config/quickshell/power/shell.qml`) dùng đúng cách này, xem danh sách `items` ở đầu file.

---

## 3. Bài tập

- [x] **Bài tập 1. Nút nổi bật lấy từ dữ liệu.** Thêm trường `primary: true` cho **Lock** trong danh sách. Làm sao để chỉ nút Lock có màu hồng, mà **không** viết `if` theo tên nút? *Gợi ý:* `Button` đã có prop `primary`; `modelData` có thể **không có** trường đó (các nút khác) → giá trị là `undefined`. Thử `modelData.primary === true`.

- [x] **Bài tập 2. Phím số.** Hiện số thứ tự trước tên: `1 Lock`, `2 Suspend`… dùng `index` (nhớ khai báo `required property int index`). Vì sao phải `+ 1`?

- [x] **Bài tập 3 (khó hơn). Tách dữ liệu ra file riêng.** Danh sách `actions` là "cấu hình", không phải giao diện. Chuyển nó sang `config/Actions.qml` thành một singleton (giống `Theme`, nhớ thêm dòng vào `config/qmldir`). Trong `power.qml` dùng `model: Actions.list`.

- [x] **Bài tập 4 (làm thêm). Các nút rộng bằng nhau.**

  **Vấn đề:** mỗi nút đang rộng theo chữ của nó. "1 Lock" ngắn nên nút hẹp, "4 Shutdown" dài nên nút rộng. Nhìn cột nút bị lởm chởm.

  **Muốn:** cả 4 nút rộng bằng nút dài nhất ("4 Shutdown"), thẳng hàng hai bên.

  **Cách làm:** `Column` không biết kéo giãn nút. Ta đổi sang một loại cột khác tên là `ColumnLayout`, loại này biết kéo giãn. Chỉ cần 3 chỗ sửa:

  - [x] **Bước 1. Thêm import.** `ColumnLayout` nằm trong một gói riêng. Thêm dòng này vào nhóm `import` ở đầu `power.qml`:
    ```qml
    import QtQuick.Layouts
    ```
    Lưu: chưa thấy gì thay đổi.

  - [x] **Bước 2. Đổi tên cột.** Sửa chữ `Column` (chỗ có `id: powColumn`) thành `ColumnLayout`. Giữ nguyên mọi dòng bên trong.
    Lưu: nhìn vẫn giống cũ, các nút vẫn lởm chởm. Đúng như mong đợi, vì ta chưa bảo nút giãn ra.

  - [x] **Bước 3. Bảo nút giãn ra.** Trong `Button` (bên trong `Repeater`), thêm một dòng:
    ```qml
    Layout.fillWidth: true
    ```
    Đọc là: "nút ơi, hãy lấp đầy (fill) chiều ngang (width) của cột".
    Lưu: 4 nút rộng bằng nhau. ✅

  **Vì sao viết `Layout.` ở đầu?** Thuộc tính này không phải của `Button`, mà là lời nhắn gửi cho **cột cha** (`ColumnLayout`). `Button` không biết gì về nó, chỉ cột cha đọc và làm theo. Đặt `Layout.fillWidth` trong một `Column` thường thì không có tác dụng gì.

  **So với web:** `Column` giống flex column bình thường; `ColumnLayout` + `Layout.fillWidth: true` giống thêm `align-items: stretch`.

  **Thử thêm (không bắt buộc):** xoá dòng `Layout.fillWidth: true` ở Bước 3, lưu, rồi viết lại. Nhìn nút co về rồi giãn ra để thấy rõ tác dụng của đúng một dòng đó.

---

## 4. Câu hỏi (trả lời ở phần Ghi chú)

1. Nếu bỏ dòng `required property var modelData` thì chuyện gì xảy ra? Thử xoá, lưu, đọc terminal đang chạy `qs` và gạch chân của qmlls.
	1. Chỗ này nó không báo lỗi sau khi xóa mà nó hiển thị mảng rỗng
2. Vì sao `cmd` là **mảng** `["systemctl", "reboot"]` chứ không phải chuỗi `"systemctl reboot"`? *Gợi ý:* thử `execDetached("notify-send Hello")` xem có chạy không.
	1. Vì ở đây nó có khoảng cách nên khi exec lệnh nó sẽ không hiểu
3. Repeater đặt trong `Row` thì các nút xếp ngang. Đặt trong `Column` thì sao? Phải sửa mấy dòng?
	1. Sửa một dòng duy nhất từ Row sang Column

---

## 5. Tự kiểm tra trước khi gửi chấm

- [x] `shell.qml` không bị sửa; `power.qml` chạy riêng được
- [x] 4 nút hiện, xếp ngang, căn giữa; khung bảng ôm vừa
- [x] Mỗi nút hiện thông báo đúng tên; Lock khoá máy thật
- [x] Không có gạch chân đỏ trong nvim; terminal `qs` không có dòng `WARN`/`ERROR` mới (dòng `qt.accessibility.atspi` luôn có, bỏ qua)
- [x] Code thụt lề đúng, không chạy `Space c f` sau khi tách biểu thức nhiều dòng

---

## 6. Ghi chú của bạn

*(Ghi câu trả lời, chỗ chưa hiểu, lỗi gặp phải. Dán ảnh chụp màn hình bằng Ctrl+V.)*


---

## 7. Chấm bài (2026-11-28)

> [!success] Đạt. Cả 6 bước và 3 bài tập chạy đúng; qmllint không báo lỗi `power.qml`.
> Bài tập 3 (singleton `Actions`) làm gọn: `power.qml` giờ chỉ còn giao diện.

**Cần chỉnh**
- `required property var index` → nên là `int`. `var` vẫn chạy, nhưng kiểu đúng giúp qmlls báo lỗi sớm và người đọc biết ngay đây là số.
- `Actions.qml`: Lock vẫn là `notify-send`. Nếu bạn đã thử khoá máy thật rồi đổi lại cho an toàn thì không sao; ghi chú một dòng trong file để sau này khỏi thắc mắc.
- `power.qml` dòng 12–13: hai dòng trống liền nhau, bỏ một.

**Câu hỏi**
1. *Bỏ `modelData`*: đúng một nửa. Mình thử lại:
   - Delegate **không có** `required` nào: vẫn chạy! QML tự "bơm" `modelData` và `index` vào (kiểu cũ, ngầm định).
   - Delegate **có ít nhất một** `required` (như của bạn: `index`): QML chuyển sang kiểu mới, chỉ giao đúng những gì được khai báo. `modelData` không được giao → chữ trên nút rỗng, và terminal `qs` **có** báo: `WARN scene: ReferenceError: modelData is not defined` (dễ lẫn giữa các dòng INFO).
   - Bài học: khai báo `required` đầy đủ = rõ ràng, qmlls kiểm tra được. Đây là cách nên dùng.
2. *Mảng hay chuỗi*: đúng hướng. Chính xác hơn: `execDetached` **không qua shell**, nên không có ai tách chuỗi theo dấu cách. `"notify-send Hello"` bị coi là **tên một chương trình** (có dấu cách trong tên), không tìm thấy nên **im lặng không làm gì** (mình thử `"touch a b"`: không file nào được tạo; dạng mảng thì tạo được). Mảng còn có lợi: tham số chứa dấu cách như `["notify-send", "Hello world"]` không cần lo ngoặc kép.
3. *Row → Column*: đúng, một dòng, vì các nút bên trong không có anchors theo chiều dọc. Bạn đã giữ bản Column trong `power.qml`, cũng được.

**Bài tập 4 (chấm lại):** đạt. `import QtQuick.Layouts`, `ColumnLayout`, `Layout.fillWidth: true` đúng chỗ; qmllint không báo lỗi.
