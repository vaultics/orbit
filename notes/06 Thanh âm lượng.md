---
bài: 6
học: service, Pipewire, Slider tự viết, luồng dữ liệu một chiều
trạng thái: xong
---

# Bài 6: Thanh âm lượng

← [[00 Kế hoạch|Kế hoạch]] · Bài sau: [[07 Công tắc Wi-Fi]]

> [!abstract] Mục tiêu
> Một bảng mới có dòng chữ "Volume 65%" và một thanh trượt. Kéo thanh thì âm lượng loa thay đổi thật. Bấm phím âm lượng trên bàn phím thì thanh cũng tự chạy theo.

> [!note] Bài 6, 7, 8 là **một mạch**
> Cả ba bài cùng xây **một bảng mới**: thư mục `src/modules/control/` (bảng điều khiển). Bài 6 thêm âm lượng, bài 7 thêm Wi-Fi, bài 8 thêm phím tắt và hiệu ứng. Các bảng cũ (`modules/clock/`, `modules/power/`) không bị sửa; `shell.qml` chỉ thêm một dòng `ControlPanel {}`.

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

- [x] **Bước 1. Tạo thư mục và file.** Tạo `src/services/Audio.qml`. Đây là API mới nên mình cho sẵn code, bạn **gõ lại** (đừng copy) và đọc comment:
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

- [x] **Bước 2. Không cần `qmldir`.** Ở bài 3 bạn phải viết `qmldir` cho `Theme`. Từ khi dùng kiểu import `qs.`, Quickshell tự làm việc đó. Chỉ cần trong nvim chạy `:lsp restart` để qmlls thấy thư mục mới.

- [x] **Bước 3. Tạo bảng `control`.**
  1. File bảng `src/modules/control/ControlPanel.qml`. Gốc của file là chính cái cửa sổ (mở `modules/power/PowerPanel.qml` xem mẫu). Tự gõ:
     - import: `QtQuick`, `Quickshell`, `qs.config`, `qs.components`, **thêm** `qs.services`
     - `PanelWindow` (`id: root`, nền trong suốt) → `Rectangle` nền (`Theme.bg`, `Theme.radius`) → một `Column` (`id: content`, `anchors.centerIn: parent`, `spacing: 12`). Cửa sổ ôm theo `content` + 48 như bài 5.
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

- [x] **Bước 4. Thử chiều hệ thống → giao diện.** Bấm phím tăng/giảm âm lượng trên bàn phím. Số trên bảng **tự đổi theo**. Bạn chưa viết dòng code cập nhật nào: đó là binding.

### Phần C: component Slider

- [x] **Bước 5. Tạo `src/components/Slider.qml`: phần vẽ.** Gồm hai hình chữ nhật lồng nhau: **rãnh** (cả thanh, màu tối) và **phần đã đầy** (màu `Theme.accent`, rộng theo giá trị). Gõ khung này:
  ```qml
  import QtQuick
  import qs.config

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

- [x] **Bước 6. Cho Slider nhận chuột.** Trong `Slider.qml`, thêm một `MouseArea` phủ kín, có hai sự kiện: **nhấn xuống** (`onPressed`) và **kéo** (`onPositionChanged`). Cả hai làm cùng một việc: đổi vị trí chuột thành giá trị 0..1 rồi báo ra ngoài.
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

- [x] **Bước 7. Nối dây.** Trong `ControlPanel.qml`, thêm vào `Slider`:
  ```qml
  onMoved: v => Audio.setVolume(v)
  ```
  Lưu, kéo thanh: âm lượng loa đổi thật, số % chạy theo. ✅
  > [!warning] Bật loa nhỏ trước khi thử
  > Kéo hết sang phải là 100%. Nếu đang đeo tai nghe, bỏ ra trước.

---

## 3. Bài tập

- [x] **Bài tập 1. Hiện trạng thái tắt tiếng.** Khi loa bị tắt tiếng (mute), dòng chữ hiện `Volume 65% (muted)` và thanh đổi sang màu `Theme.textMuted`. Thử bằng phím mute trên bàn phím.
  *Gợi ý:* `Audio.muted` đã có sẵn. Dùng `? :` như bài 4. Màu thanh: Slider cần thêm một prop màu, hoặc một prop `dimmed`.

- [x] **Bài tập 2. Bước nhảy 5%.** Khi kéo, âm lượng nhảy theo bước 5% (0, 5, 10…) thay vì lẻ như 63%.
  *Gợi ý:* sửa trong `onMoved` của `ControlPanel.qml`, **không** sửa Slider (Slider không cần biết chuyện này). `Math.round(v * 20) / 20`. Vì sao là 20?

- [x] **Bài tập 3 (làm thêm, không bắt buộc). Núm tròn.** Thêm một chấm tròn nằm ở đầu phần đã đầy, kéo thì chấm chạy theo. Chỉ sửa `Slider.qml`, theo 4 bước:
  1. Trong `Rectangle` gốc (`id: root`), **dưới** `Rectangle` phần đã đầy và **trên** `MouseArea`, thêm một `Rectangle` mới, đặt `id: knob`.
  2. Cho nó tròn: `width: 16`, `height: 16`, `radius: width / 2`, màu `Theme.text`.
  3. Căn giữa theo chiều dọc của thanh: `anchors.verticalCenter: parent.verticalCenter`. (Thanh cao 8, núm cao 16, nên núm thò ra trên dưới mỗi bên 4px.)
  4. Vị trí ngang: tâm núm phải nằm đúng ở cuối phần đã đầy. Cuối phần đầy là `root.width * root.value`; muốn **tâm** nằm đó thì lùi lại nửa núm: `x: root.width * root.value - width / 2`.

  Lưu: thấy chấm trắng ở đầu thanh hồng, kéo hoặc bấm phím âm lượng thì chấm chạy theo.
  *Gợi ý câu hỏi:* bỏ `- width / 2` thì núm lệch về phía nào? Núm không có `MouseArea` riêng, vậy bấm ngay lên núm có kéo được không? Vì sao?

---

## 4. Câu hỏi

1. Ở Bước 6, vì sao Slider **báo** `moved` thay vì tự viết `root.value = ...`? Điều gì sẽ hỏng khi bấm phím âm lượng sau khi đã kéo? (Thử: gán `root.value = ...` trong `pick`, kéo, rồi bấm phím âm lượng.)
	1. Vì báo moved cho phép Slider nhận được tín hiệu giá trị tham số được truyền vào và từ đó nó thực hiện function để thực hiện toán và thay đổi giá trị âm thanh và các tính năng liên quan, vậy khi sau khi chuyển thành root.value thì nó đang lấy giá trị mặc định được khai báo hoặc giá trị âm thanh hiện tại ví dụ 0.5 thì khi chạy có kéo thanh như thế nào thì giá trị âm thanh vẫn đứng yên.
2. Bỏ `PwObjectTracker` trong `Audio.qml` thì sao? Thử rồi ghi lại.
	1. Nếu bỏ đi thì Audio không lấy được dữ liệu âm thanh hiện tại của hệ thống.
3. `services/` và `components/` khác nhau ở điểm nào? Mỗi thư mục được phép `import` cái gì?
	1. services/ và components/ khác ở chỗ 1 cái thì xử lý dịch vụ dữ liệu và logic của chức năng liên quan còn 1 cái thì xử lý giao diện hiển thị lên màn hình và có hook những xử lý từ services/

---

## 5. Tự kiểm tra

- [x] Bảng clock và power không bị sửa
- [x] Số % khớp với `wpctl get-volume @DEFAULT_AUDIO_SINK@` (chạy trong terminal)
- [x] Bấm phím âm lượng → thanh và số đổi; kéo thanh → loa đổi
- [x] Không gạch đỏ trong nvim; terminal `qs` không có `WARN`/`ERROR` mới (trừ `atspi`)

---

## 6. Ghi chú của bạn

---

## 7. Chấm bài (2026-11-29)

> [!success] Đạt. Cả 7 bước và 3 bài tập chạy đúng; qmllint không báo lỗi.
> Câu hỏi 1–3: bạn trả lời sau.

**Bài tập:**
- Bài tập 1 (muted): đạt. Chữ `(muted)` ghép bằng `? :` gọn. Thanh đổi màu qua prop `dimmed`, đúng gợi ý.
- Bài tập 2 (bước 5%): đạt. Làm tròn đặt trong `onMoved` của `ControlPanel`, Slider không biết gì về "5%". Đúng chỗ.
- Bài tập 3 (núm tròn): đạt. `color: slide.color` cho núm đổi màu theo thanh mà không phải viết lại `? :`, ý hay.

**UX bạn tự thêm (ngoài đề):**
- `cursorShape: Qt.PointingHandCursor`: con trỏ thành bàn tay khi rê lên thanh, cho biết "kéo được". Tốt.
- Khoá kéo khi đang mute (`if (!root.dimmed)` trong `pick`): là một lựa chọn hợp lý. Lưu ý: GNOME/KDE làm ngược lại (kéo thì tự bỏ mute). Cả hai đều đúng, chọn một và giữ thống nhất.

**Góp ý (không bắt buộc sửa):**
- Mọi `Item` trong QML đã có sẵn thuộc tính `enabled`. Khi `enabled: false`, các `MouseArea` bên trong tự ngừng nhận chuột. Bạn có thể bỏ `if` trong `pick` và viết ở `ControlPanel`: `enabled: !Audio.muted`. Khi đó `dimmed` chỉ còn lo màu (hoặc dùng luôn `!root.enabled` để tô màu).
- Khi mute, rãnh và phần đầy cùng màu `textMuted` nên không còn thấy mức âm lượng, chỉ còn núm. Nếu muốn vẫn thấy mức: giữ màu rãnh như cũ, chỉ đổi phần đầy sang `textMuted`.
- `color: dimmed ? ...` ở rãnh: nên viết `root.dimmed` cho thống nhất với các dòng khác.
- Comment còn 2 lỗi nhỏ: `the user want` → `the user wants`; `"the user wants this value.` thiếu dấu `"` đóng.
- `shell.qml`: `//PowerPanel {}` nên có dấu cách `// PowerPanel {}` cho đều với dòng clock.


---

## 8. Phần còn nợ (2026-12-02)

Hai việc: trả lời 3 câu hỏi ở mục 4, rồi làm gọn phần UX bạn tự thêm theo góp ý ở mục 7.

### Phần A: trả lời câu hỏi

Trả lời ngắn câu 1, 2, 3 ở mục 4, mỗi câu 1–3 dòng, ghi vào mục 6 "Ghi chú của bạn" hoặc gửi trong chat. Câu 1 và 2 có phần "thử": làm thử thật rồi ghi lại điều bạn thấy, xong thì trả code về như cũ.

### Phần B: dùng `enabled` thay cho `dimmed`

Ý tưởng: QML đã có sẵn công tắc `enabled` cho mọi `Item`. Tắt nó thì mọi `MouseArea` bên trong tự ngừng nhận chuột, nên không cần tự viết `if` chặn kéo nữa.

- [x] **Bước 1.** Mở `src/modules/control/ControlPanel.qml`. Trong `Slider { }`, thay dòng `dimmed: Audio.muted` bằng `enabled: !Audio.muted`.
  Lưu: terminal `qs` báo lỗi vì Slider còn dùng `dimmed` ở chỗ khác. Bình thường, bước sau sửa tiếp.
- [x] **Bước 2.** Mở `src/components/Slider.qml`. Xoá dòng `property bool dimmed: false`.
- [x] **Bước 3.** Trong `pick`, bỏ khối `if (!root.dimmed) { ... }`, chỉ giữ lại dòng `root.moved(...)` bên trong.
- [x] **Bước 4.** Rãnh (thân `Rectangle` gốc) luôn giữ màu cũ: `color: Qt.lighter(Theme.bg, 1.6)`.
- [x] **Bước 5.** Phần đầy (`id: slide`) đổi màu theo `enabled`: `color: root.enabled ? Theme.accent : Theme.textMuted`.
  Lưu và bấm phím mute: phần đầy thành xám nhưng vẫn thấy dài bao nhiêu (mức âm lượng). Kéo thì không được, con trỏ không còn hình bàn tay. Bấm mute lần nữa: mọi thứ trở lại.
  *Câu hỏi:* vì sao con trỏ không còn hình bàn tay, dù bạn không sửa dòng `cursorShape`?

### Phần C: dọn chữ

- [x] **Bước 6.** Sửa comment trong `Slider.qml`: `the user want` → `the user wants`, và thêm dấu `"` đóng ở `"the user wants this value."`.
- [x] **Bước 7.** Trong `src/shell.qml`: `//PowerPanel {}` → `// PowerPanel {}`.

Xong thì chạy `qmllint` (hoặc xem nvim không có gạch đỏ) và báo để chấm.

---

## 9. Chấm phần còn nợ (2026-12-02)

> [!success] Đạt. Phần B và C đúng cả 7 bước, qmllint không báo gì. Câu hỏi: câu 2 đúng, câu 1 và 3 đúng một nửa, đọc phần sửa bên dưới.

**Câu 1: đúng một nửa.**
- Đúng: kéo thanh thì loa đứng yên, vì không còn ai báo cho `Audio`.
- Chưa đúng chiều: Slider không *nhận* tín hiệu, mà *phát* tín hiệu `moved`. Người *nhận* là chủ của nó (`ControlPanel`), và chủ quyết định gọi `Audio.setVolume`.
- Phần còn thiếu (chỗ "hỏng" mà câu hỏi muốn bạn thấy): `ControlPanel` viết `value: Audio.volume`, đó là một **binding**, một sợi dây nối. Lệnh gán `root.value = ...` **cắt đứt sợi dây đó**. Từ lúc ấy bấm phím âm lượng, `Audio.volume` đổi nhưng thanh **đứng im mãi**, vì không còn dây nối. Đây là lý do Slider chỉ được *báo*, không được tự gán: dữ liệu chỉ chảy một chiều, từ `Audio` xuống thanh.

**Câu 2: đúng.** Nói rõ hơn: Quickshell chỉ cập nhật âm lượng và mute của những node có người "theo dõi" bằng `PwObjectTracker`. Bỏ nó thì `sink.audio.volume` không có dữ liệu thật: thanh hiện 0% và không chạy theo phím.

**Câu 3: đúng phần vai trò, sai phần import.**
- Đúng: `services/` lo dữ liệu và logic, `components/` lo giao diện.
- Sai: `components/` **không** gắn với `services/`. `Slider.qml` không hề `import qs.services`, nó chỉ biết `value` mà chủ đưa vào. Việc nối hai bên là của `modules/`: `ControlPanel.qml` import cả hai rồi viết `value: Audio.volume`.
- Quy tắc import:
  - `services/` không import giao diện.
  - `components/` chỉ import `qs.config` (Theme).
  - `modules/` import cả `qs.services` và `qs.components`.
- Nhờ vậy, `Slider` dùng lại được cho độ sáng hay bất cứ thứ gì khác, không dính chặt vào âm thanh.

**Câu hỏi thêm ở Bước 5 (con trỏ):** bạn chưa trả lời. Đáp án: `enabled: false` truyền xuống mọi con, nên `MouseArea` cũng bị tắt. `MouseArea` tắt thì không nhận chuột rê qua, và `cursorShape` của nó không được áp dụng.

**Code:**
- Đúng hết: `enabled: !Audio.muted`, rãnh giữ màu, phần đầy đổi màu, bỏ `if`, sửa comment, căn đều các comment trong `shell.qml`.
- `Button.qml` (ngoài đề): đưa `baseColor` xuống dưới `signal` là gọn. Nhưng dòng `color` gộp 3 trường hợp `? :` vào một dòng thì khó đọc hơn bản cũ 3 dòng. Nếu do trình format tự gộp thì không sao, còn tự viết thì nên để mỗi trường hợp một dòng.

---

## 10. Bài tập 4: kéo thanh thì bỏ tắt tiếng (2026-12-02)

Mục tiêu: giống GNOME và KDE. Đang tắt tiếng mà kéo thanh thì loa tự bật lại, âm lượng theo chỗ bạn kéo. Thanh vẫn xám khi đang tắt tiếng, để bạn biết loa đang tắt.

Ý tưởng: `enabled: false` nghĩa là "không cho bấm". Giờ ta muốn **vẫn cho kéo**, chỉ **trông** khác đi. Vì vậy quay lại dùng một prop chỉ lo màu (`dimmed`), còn việc bật loa lại thì giao cho service `Audio`.

- [x] **Bước 1.** Mở `src/services/Audio.qml`. Trong `setVolume`, ngay dưới dòng `root.sink.audio.volume = ...` (vẫn bên trong `if`), thêm: `root.sink.audio.muted = false;`
  Comment gợi ý: `// changing the volume unmutes, like GNOME and KDE`
- [x] **Bước 2.** Mở `src/components/Slider.qml`. Dưới dòng `signal moved`, thêm lại: `property bool dimmed: false` kèm comment `// only the look: still draggable`.
- [x] **Bước 3.** Cũng trong `Slider.qml`, phần đầy (`id: slide`) đổi theo `dimmed` thay vì `enabled`: `color: root.dimmed ? Theme.textMuted : Theme.accent`.
- [x] **Bước 4.** Mở `src/modules/control/ControlPanel.qml`. Trong `Slider { }`, thay `enabled: !Audio.muted` bằng `dimmed: Audio.muted`.
  Lưu và thử:
  - Bấm phím mute: phần đầy thành xám, chữ có `(muted)`, con trỏ vẫn là bàn tay.
  - Kéo thanh: loa kêu lại, phần đầy về màu hồng, chữ `(muted)` biến mất.
  - Kiểm tra trong terminal: `wpctl get-volume @DEFAULT_AUDIO_SINK@` không còn chữ `[MUTED]`.

*Câu hỏi:*
1. Vì sao dòng bỏ tắt tiếng nằm trong `Audio.setVolume` mà không nằm trong `onMoved` của `ControlPanel`? Gợi ý: sau này còn ai khác gọi `setVolume`?
	   Nếu đặt nằm trong onMoved của ControlPanel thì nếu sau này cần dùng services này mà có hành vi mẫu yêu cầu tương tự thì buộc phải code thêm lại và lúc này code bị duplicate phình ra vô nghĩa.
2. Ở mục 8 ta bỏ `dimmed` để dùng `enabled`, giờ lại thêm `dimmed`. Mỗi cái dùng khi nào?
	1. nếu bỏ dimmed ra dùng enabled thì nó sẽ bật tắt vô hiệu hóa toàn bộ Slider mà không xử lý những tính năng đặc trưng riêng.