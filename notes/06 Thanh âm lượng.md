---
bài: 6
học: service, Pipewire, Slider tự viết, luồng dữ liệu một chiều
trạng thái: chưa làm
---

# Bài 6: Thanh âm lượng

← [[00 Kế hoạch|Kế hoạch]] · Bài sau: [[07 Công tắc Wi-Fi]]

> [!abstract] Mục tiêu
> Một bảng mới có dòng chữ "Volume 65%" và một thanh trượt. Kéo thanh thì âm lượng loa thay đổi thật. Bấm phím âm lượng trên bàn phím thì thanh cũng tự chạy theo.

> [!note] Bài 6, 7, 8 là **một mạch**
> Cả ba bài cùng xây **một bảng mới**: thư mục `src/modules/control/` (bảng điều khiển). Bài 6 thêm âm lượng, bài 7 thêm Wi-Fi, bài 8 thêm phím tắt và hiệu ứng. Các file cũ (`shell.qml`, `power.qml`) không bị sửa.

Thư mục sau bài này:
```
src/
├── shell.qml                    ← sửa: thêm ControlPanel
├── services/                    ← mới: thư mục "backend"
│   └── Audio.qml                ← mới
├── components/
│   └── Slider.qml               ← mới
└── modules/control/
    └── ControlPanel.qml         ← mới: cửa sổ bảng điều khiển
```

---

## 1. Khái niệm (đọc trước, 3 phút)

### Service là gì

Một file **chỉ lo dữ liệu**, không vẽ gì. Giao diện hỏi service "âm lượng bao nhiêu?", và bảo service "đặt âm lượng thành 40%". Giao diện không cần biết PipeWire là gì.

Web: giống một file `api.js` hoặc một store (Redux, Zustand). Component chỉ gọi, không tự `fetch`.

Service ở đây là **singleton**, giống `Theme` ở bài 3: cả chương trình dùng chung một bản.

### Luồng dữ liệu một chiều (quan trọng nhất bài này)

```mermaid
flowchart LR
    A["Audio.volume<br/>(hệ thống)"] -- "binding: value" --> S[Slider vẽ thanh]
    S -- "signal moved(v)" --> F["Audio.setVolume(v)"]
    F --> A
```

- Slider **không tự đổi** giá trị của nó. Khi bị kéo, nó chỉ **báo** "người dùng muốn v" qua signal `moved`.
- Bảng nhận báo, gọi `Audio.setVolume(v)`. Âm lượng hệ thống đổi → `Audio.volume` đổi → binding vẽ lại thanh.
- Web: đúng kiểu **controlled component** của React: `<Slider value={volume} onChange={setVolume} />`.

Vì sao không cho Slider tự đổi? Vì âm lượng còn đổi từ chỗ khác (phím bàn phím, app khác). Chỉ có **một nguồn sự thật** là hệ thống, nên thanh luôn đúng.

### `?.` và `??`: phòng khi chưa có dữ liệu

Khi vừa chạy, Quickshell cần khoảng nửa giây để kết nối PipeWire. Lúc đó `sink` còn là `null`, và `sink.audio` sẽ báo lỗi. JavaScript có hai ký hiệu cho việc này:

- `a?.b`: nếu `a` là `null` thì cho kết quả `undefined`, **không báo lỗi**.
- `x ?? 0`: nếu `x` là `null`/`undefined` thì dùng `0`.

Ghép lại: `sink?.audio?.volume ?? 0` = "âm lượng nếu đã có, chưa có thì 0".

---

## 2. Các bước

### Phần A: service Audio (backend)

- [ ] **Bước 1. Tạo thư mục và file.** Tạo `src/services/Audio.qml`. Đây là API mới nên mình cho sẵn code, bạn **gõ lại** (đừng copy) và đọc comment:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell
  import Quickshell.Services.Pipewire

  Singleton {
      id: root

      // The default output (speaker / headphones). null for ~0.5 s after start.
      readonly property PwNode sink: Pipewire.defaultAudioSink

      // 0.0 .. 1.0, and 0 while sink is not ready yet
      readonly property real volume: root.sink?.audio?.volume ?? 0
      readonly property bool muted: root.sink?.audio?.muted ?? false

      function setVolume(v: real): void {
          if (root.sink?.audio)
              root.sink.audio.volume = Math.max(0, Math.min(1, v))
      }

      // Without this, Pipewire does not send volume data for the sink
      PwObjectTracker {
          objects: [root.sink]
      }
  }
  ```
  - `Math.max(0, Math.min(1, v))`: ép `v` nằm trong 0..1, kéo quá tay cũng không vượt 100%.
  - `function ...(v: real): void`: hàm có kiểu cho tham số và kết quả, giống TypeScript.

- [ ] **Bước 2. Không cần `qmldir`.** Ở bài 3 bạn phải viết `qmldir` cho `Theme`. Từ khi dùng kiểu import `qs.`, Quickshell tự làm việc đó. Chỉ cần trong nvim chạy `:lsp restart` để qmlls thấy thư mục mới.

- [ ] **Bước 3. Tạo bảng `control`.**
  1. File bảng `src/modules/control/ControlPanel.qml`. Gốc của file là chính cái cửa sổ (mở `modules/power/PowerPanel.qml` xem mẫu). Tự gõ:
     - import: `QtQuick`, `Quickshell`, `qs.config`, `qs.components`, **thêm** `qs.services`
     - `PanelWindow` (`id: win`, nền trong suốt) → `Rectangle` nền (`Theme.bg`, `Theme.radius`) → một `Column` (`id: content`, `anchors.centerIn: parent`, `spacing: 12`). Cửa sổ ôm theo `content` + 48 như bài 5.
     - Trong Column một `Text` màu `Theme.text`:
       ```qml
       text: "Volume " + Math.round(Audio.volume * 100) + "%"
       ```
  2. Trong `src/shell.qml`: thêm `import qs.modules.control`; trong `ShellRoot` thêm `ControlPanel {}` và **comment** dòng `PowerPanel {}` lại (học bài nào hiện bảng đó).

  Chạy trong terminal thứ hai:
  ```
  qs -p ~/Documents/personal/orbit/src
  ```
  Thấy: lúc đầu "Volume 0%", nửa giây sau thành số thật (ví dụ "Volume 65%").

- [ ] **Bước 4. Thử chiều hệ thống → giao diện.** Bấm phím tăng/giảm âm lượng trên bàn phím. Số trên bảng **tự đổi theo**. Bạn chưa viết dòng code cập nhật nào: đó là binding.

### Phần C: component Slider

- [ ] **Bước 5. Tạo `src/components/Slider.qml`: phần vẽ.** Gồm hai hình chữ nhật lồng nhau: **rãnh** (cả thanh, màu tối) và **phần đã đầy** (màu `Theme.accent`, rộng theo giá trị). Gõ khung này:
  ```qml
  import QtQuick
  import "../config"

  // Slider: a horizontal bar. It never changes its own value:
  // it only reports where the user wants it (signal moved), the owner decides.
  Rectangle {
      id: root

      property real value: 0          // 0.0 .. 1.0, set by the owner
      signal moved(real value)        // "the user wants this value"

      implicitWidth: 240
      implicitHeight: 8
      radius: height / 2
      color: Qt.lighter(Theme.bg, 1.6)

      Rectangle {
          // the filled part
          width: root.width * root.value
          height: parent.height
          radius: parent.radius
          color: Theme.accent
      }
  }
  ```
  Trong `ControlPanel.qml`, dưới `Text`, thêm:
  ```qml
  Slider {
      value: Audio.volume
  }
  ```
  Lưu: thấy thanh hồng dài đúng bằng âm lượng. Bấm phím âm lượng: thanh dài ra, ngắn lại theo.

- [ ] **Bước 6. Cho Slider nhận chuột.** Trong `Slider.qml`, thêm một `MouseArea` phủ kín, có hai sự kiện: **nhấn xuống** (`onPressed`) và **kéo** (`onPositionChanged`). Cả hai làm cùng một việc: đổi vị trí chuột thành giá trị 0..1 rồi báo ra ngoài.
  ```qml
  MouseArea {
      anchors.fill: parent
      anchors.margins: -8      // a bigger grab area than the thin 8px bar

      function pick(x: real): void {
          // x counts from the grab area's edge, 8px left of the bar
          root.moved(Math.max(0, Math.min(1, (x - 8) / root.width)))
      }

      onPressed: mouse => pick(mouse.x)
      onPositionChanged: mouse => pick(mouse.x)
  }
  ```
  - `mouse => pick(mouse.x)`: hàm mũi tên như JS; `mouse` chứa vị trí chuột.
  - `anchors.margins: -8`: số **âm** làm vùng bắt chuột **to hơn** thanh 8px mỗi phía, dễ kéo hơn. Vì vùng chuột bắt đầu lệch trái 8px nên phải `x - 8`.

  Lưu. Kéo thử: **chưa có gì xảy ra**. Đúng như mong đợi: Slider đã báo `moved`, nhưng chưa ai nghe.

- [ ] **Bước 7. Nối dây.** Trong `ControlPanel.qml`, thêm vào `Slider`:
  ```qml
  onMoved: v => Audio.setVolume(v)
  ```
  Lưu, kéo thanh: âm lượng loa đổi thật, số % chạy theo. ✅
  > [!warning] Bật loa nhỏ trước khi thử
  > Kéo hết sang phải là 100%. Nếu đang đeo tai nghe, bỏ ra trước.

---

## 3. Bài tập

- [ ] **Bài tập 1. Hiện trạng thái tắt tiếng.** Khi loa bị tắt tiếng (mute), dòng chữ hiện `Volume 65% (muted)` và thanh đổi sang màu `Theme.textMuted`. Thử bằng phím mute trên bàn phím.
  *Gợi ý:* `Audio.muted` đã có sẵn. Dùng `? :` như bài 4. Màu thanh: Slider cần thêm một prop màu, hoặc một prop `dimmed`.

- [ ] **Bài tập 2. Bước nhảy 5%.** Khi kéo, âm lượng nhảy theo bước 5% (0, 5, 10…) thay vì lẻ như 63%.
  *Gợi ý:* sửa trong `onMoved` của `ControlPanel.qml`, **không** sửa Slider (Slider không cần biết chuyện này). `Math.round(v * 20) / 20`. Vì sao là 20?

---

## 4. Câu hỏi

1. Ở Bước 6, vì sao Slider **báo** `moved` thay vì tự viết `root.value = ...`? Điều gì sẽ hỏng khi bấm phím âm lượng sau khi đã kéo? (Thử: gán `root.value = ...` trong `pick`, kéo, rồi bấm phím âm lượng.)
2. Bỏ `PwObjectTracker` trong `Audio.qml` thì sao? Thử rồi ghi lại.
3. `services/` và `components/` khác nhau ở điểm nào? Mỗi thư mục được phép `import` cái gì?

---

## 5. Tự kiểm tra

- [ ] Bảng clock và power không bị sửa
- [ ] Số % khớp với `wpctl get-volume @DEFAULT_AUDIO_SINK@` (chạy trong terminal)
- [ ] Bấm phím âm lượng → thanh và số đổi; kéo thanh → loa đổi
- [ ] Không gạch đỏ trong nvim; terminal `qs` không có `WARN`/`ERROR` mới (trừ `atspi`)

---

## 6. Ghi chú của bạn

