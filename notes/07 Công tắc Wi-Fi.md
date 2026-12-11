---
bài: 7
học: service thứ hai, Toggle tự viết, dùng lại khuôn controlled
trạng thái: đang làm
---

# Bài 7: Công tắc Wi-Fi

← [[06 Thanh âm lượng|Bài 6]] · [[00 Kế hoạch|Kế hoạch]] · Bài sau: [[08 Phím tắt và hiệu ứng]]

> [!abstract] Mục tiêu
> Thêm vào `ControlPanel.qml` (của bài 6) một hàng: chữ "Wi-Fi", tên mạng đang kết nối, và một công tắc bật/tắt. Gạt công tắc thì Wi-Fi tắt/bật thật.

Bài này **ít khái niệm mới**: lặp lại đúng khuôn của bài 6 (service + component + nối dây) với dữ liệu khác. Mục đích là để khuôn đó thành phản xạ.

Thư mục sau bài này:
```
src/
├── services/
│   ├── Audio.qml
│   └── Network.qml              ← mới
├── components/
│   ├── Slider.qml
│   └── Toggle.qml               ← mới
└── modules/control/
    └── ControlPanel.qml         ← sửa: thêm hàng Wi-Fi
```

> [!danger] Tắt Wi-Fi là mất mạng
> Khi gạt tắt, máy mất Internet: trình duyệt, Claude Code (cả cuộc trò chuyện này) sẽ báo lỗi mạng cho đến khi bật lại. Thử xong **bật lại ngay**. Nếu bảng bị lỗi không bật lại được: chạy `nmcli radio wifi on` trong terminal.

---

## 1. Khái niệm

### Khuôn "controlled" lần hai

Toggle giống hệt Slider ở bài 6:

| | Slider (bài 6) | Toggle (bài 7) |
|---|---|---|
| Giá trị chủ nhân giao vào | `value: Audio.volume` | `checked: Network.wifiOn` |
| Báo người dùng muốn gì | `signal moved(real value)` | `signal toggled(bool checked)` |
| Chủ nhân quyết định | `onMoved: v => Audio.setVolume(v)` | `onToggled: c => Network.setWifi(c)` |

Toggle **không tự gạt**. Nó báo "người dùng muốn bật", service bật Wi-Fi thật, hệ thống báo lại "đã bật", binding gạt công tắc. Nếu Wi-Fi bị tắt từ chỗ khác (Settings, `nmcli`), công tắc cũng tự gạt theo.

### Tìm một phần tử trong danh sách: `find`

Máy có nhiều thiết bị mạng (Wi-Fi, dây LAN…). Muốn lấy cái Wi-Fi:
```js
devices.find(d => d.type === DeviceType.Wifi)
```
Giống `Array.find` của JS: trả về phần tử **đầu tiên** thoả điều kiện, không có thì `undefined`.

---

## 2. Các bước

### Phần A: service Network

- [x] **Bước 1. Tạo `src/services/Network.qml`.** API mới nên có sẵn code, gõ lại và đọc comment:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell
  import Quickshell.Networking

  Singleton {
      id: root

      // Is the Wi-Fi radio on? (false for ~0.5 s after start)
      readonly property bool wifiOn: Networking.wifiEnabled

      // The Wi-Fi card, or null (no card / not ready yet)
      readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null

      // Name of the connected network, "" when not connected
      readonly property string ssid: root.wifi?.networks.values.find(n => n.connected)?.name ?? ""

      function setWifi(on: bool): void {
          Networking.wifiEnabled = on
      }
  }
  ```
> [!info] Gạch vàng ở `.values` là báo nhầm
> qmlls sẽ gạch dòng `Networking.devices.values` với `Member "values" not found`. Code vẫn chạy đúng (mình đã thử; Settings của bạn cũng dùng y như vậy). Đây là chỗ qmlls chưa hiểu kiểu của Quickshell. Cứ để đó.

- [x] **Bước 2.** Không cần `qmldir` (Quickshell tự nhận singleton). Trong nvim chạy `:lsp restart`.

- [x] **Bước 3. Hiện thử.** Trong `Column` của `ControlPanel.qml`, thêm tạm một `Text`:
  ```qml
  text: "Wi-Fi: " + (Network.wifiOn ? "on" : "off") + " · " + Network.ssid
  ```
  Lưu: thấy `Wi-Fi: on · <tên mạng nhà bạn>`.

### Phần B: component Toggle

- [x] **Bước 4. Tạo `src/components/Toggle.qml`.** Một viên thuốc (rãnh) có một chấm tròn bên trong. Lần này **bạn tự viết**, theo mô tả từng dòng:
  - Gốc là `Rectangle` có `id: root`, cùng import như `Slider.qml`.
  - Prop: `property bool checked: false`. Signal: `signal toggled(bool checked)`.
  - Kích thước: `implicitWidth: 44`, `implicitHeight: 24`, `radius: height / 2` (thành viên thuốc).
  - Màu rãnh: bật thì `Theme.accent`, tắt thì `Qt.lighter(Theme.bg, 1.6)`. (Dùng `? :` với `root.checked`.)
  - Bên trong: một `Rectangle` là chấm tròn, `width: parent.height - 6`, `height: width`, `radius: width / 2`, `y: 3`, màu `Theme.text`.
  - Vị trí ngang của chấm: bật thì sát phải (`root.width - width - 3`), tắt thì sát trái (`3`). Viết bằng `x: ... ? ... : ...`.
  - Một `MouseArea` phủ kín, bấm thì `root.toggled(!root.checked)`. Chú ý: **không** đổi `checked`, chỉ báo.

  Lưu chưa thấy gì (chưa dùng).

### Phần C: lắp hàng Wi-Fi

- [x] **Bước 5.** Xoá `Text` tạm ở Bước 3. Thay bằng một `Row` (`spacing: 12`) gồm: `Text` "Wi-Fi", `Text` hiện `Network.ssid` (màu `Theme.textMuted`), và:
  ```qml
  Toggle {
      checked: Network.wifiOn
      onToggled: c => Network.setWifi(c)
  }
  ```
  Lưu: hàng Wi-Fi nằm dưới thanh âm lượng, công tắc đang bật (màu hồng, chấm bên phải).

- [x] **Bước 6. Thử thật** (đọc khung đỏ ở đầu bài trước). Gạt tắt: công tắc sang trái, tên mạng biến mất, biểu tượng Wi-Fi trên Waybar đổi. Gạt bật lại: vài giây sau tên mạng hiện lại.

- [x] **Bước 7. Thử chiều ngược lại.** Trong terminal: `nmcli radio wifi off`, nhìn công tắc tự gạt sang trái; rồi `nmcli radio wifi on`.

---

## 3. Bài tập

- [x] **Bài tập 1. Chữ trạng thái rõ ràng.** Thay `Text` tên mạng bằng một dòng có 3 trường hợp: tắt → `Off`; bật nhưng chưa kết nối → `Not connected`; đã kết nối → tên mạng. (Chuỗi `? :` lồng nhau như màu nút ở bài 4.)

- [x] **Bài tập 2. Dùng lại Toggle cho Mute.** Thêm vào bảng một hàng "Mute" với một `Toggle` thứ hai, điều khiển tắt tiếng loa. Bạn cần thêm vào `Audio.qml` một hàm `setMuted(m: bool)` (giống `setVolume`, gán `root.sink.audio.muted = m`). Không cần sửa `Toggle.qml`: đó là lợi ích của component.

- [x] **Bài tập 3. Công tắc thẳng hàng ở mép phải.**
  - **Đề.** Bảng đang dùng `Column` và `Row`, nên mỗi hàng chỉ dài bằng nội dung của nó: công tắc Mute và công tắc Wi-Fi nằm lệch nhau. Hãy sửa để mỗi hàng có chữ ở bên trái và công tắc ở mép phải, hai công tắc thẳng một cột dọc.
  - **Bạn cần biết.** `ColumnLayout` và `RowLayout` (trong `import QtQuick.Layouts`) giống `display: flex` của CSS: chúng tự chia chỗ cho các con. Muốn một con giãn ra chiếm hết chỗ trống (như `flex: 1`), ghi vào con đó `Layout.fillWidth: true`. Cột luôn rộng bằng hàng dài nhất.
  - **Kết quả đúng.** Hai công tắc thẳng một cột ở mép phải; ở hàng âm lượng, thanh trượt nằm ngay trước công tắc Mute.

> [!tip]- Gợi ý (bấm để mở)
> Hỏi mình: trong mỗi hàng, phần tử nào nên "giãn ra" để đẩy công tắc sang phải? Chỉ cần ghi `Layout.fillWidth` cho đúng phần tử đó.

> [!success]- Đáp án (bấm để mở)
> Đổi `Column` → `ColumnLayout`, `Row` → `RowLayout`, thêm `import QtQuick.Layouts`, rồi trong **mỗi** hàng ghi `Layout.fillWidth: true` vào `Text` đầu hàng:
> ```qml
> RowLayout {
>     Text {
>         Layout.fillWidth: true
>         text: "Wi-Fi"
>     }
>     Toggle { }
> }
> ```
> Không cần ghi `Layout.fillWidth` cho `RowLayout`: một hàng tự giãn khi bên trong nó có con giãn được. Ngược lại, nếu chỉ ghi cho `RowLayout` mà không có con nào giãn thì vô tác dụng, hàng vẫn co lại (đã đo thử: hàng Wi-Fi rộng 146 thay vì 374).

---

## 4. Câu hỏi

Trả lời ngắn, bằng lời của bạn, ngay dưới mỗi câu.

1. **Vì sao công tắc gạt hơi trễ?** Khi bấm công tắc Wi-Fi, chấm tròn không chạy sang ngay mà trễ một chút. Hãy kể lần lượt chuyện gì xảy ra từ lúc bấm đến lúc chấm tròn chạy, theo đúng thứ tự các file: `Toggle.qml` → `ControlPanel.qml` → `Network.qml` → hệ thống → quay lại. Bước nào gây ra độ trễ?
   - *Gợi ý:* trong `Toggle.qml`, lúc bấm có dòng nào gán `checked` không?
   - Lần lượt khi nhấn vào Toggle đã được khởi tạo ở ControlPanel thì lúc này nó sẽ gọi về services để kiểm tra dịch vụ để bật/tắt wifi. Và độ trễ gây ra ở cấp hệ thống vì services cần chờ hệ thống phản hồi lúc này giao diện gọi đến services mới có thông tin để xử lý giao diện tiếp tục

1. **Vì sao service không dùng Theme?** `Network.qml` không có dòng `import qs.config`, nên nó không biết gì về `Theme` (màu, cỡ chữ). Như vậy là đúng hay thiếu? Giải thích bằng sự khác nhau giữa `services/` và `components/` (backend và frontend).
	1. => Ở Network chỉ chuyên xử lý những dịch vụ logic, xử lý luồng dữ liệu thì không cần nó biết gì về Theme đã định dạng và việc đó nên đẩy về shell giao diện đang sử dụng services đó quyết định styles màu chữ như thế nào
	   Còn services khác biệt giữa với components đó là components xử lý giao diện dùng chung mà chúng ta đã thiết kế và nó có thể dùng cho nhiều trường hợp giao diện chứ không không cố định xử lý cho một vấn đề.

---

## 5. Tự kiểm tra

- [x] Gạt công tắc → Wi-Fi tắt/bật thật; `nmcli radio wifi off/on` → công tắc tự gạt
- [x] Wi-Fi đã bật lại sau khi thử
- [x] Không gạch đỏ (gạch vàng `values` thì được); terminal `qs` không có `ERROR`
  (Dòng `WARN: Quickshell was built against Qt 6.12.0…` là do bản cập nhật hệ thống ngày 2026-12-02, không phải lỗi của bạn. Nó tự hết khi Arch đóng gói lại Quickshell.)

---

## 6. Ghi chú của bạn


---

## 7. Chấm bài (2026-12-11)

**Câu 1: đúng ý chính, thiếu hai mắt xích.** Bạn chỉ đúng chỗ gây trễ: phải chờ hệ thống (NetworkManager) bật/tắt card Wi-Fi thật rồi báo lại. Cần sửa hai điểm:
- Service không "kiểm tra" gì cả, nó **ra lệnh**: `Networking.wifiEnabled = on`.
- Thiếu mắt xích quan trọng nhất: `Toggle` **không tự đổi** `checked`, nó chỉ báo "người dùng muốn tắt". Chính vì vậy chấm tròn phải đứng yên chờ. Nếu `Toggle` tự gán `checked` thì chấm chạy ngay, không trễ.

Đáp án đủ, theo thứ tự:
1. `Toggle.qml`: bấm → `MouseArea` phát `root.toggle(!root.checked)`. Không đổi `checked`.
2. `ControlPanel.qml`: `onToggle: c => Network.setWifi(c)` nhận tin, gọi service.
3. `Network.qml`: `setWifi` gán `Networking.wifiEnabled = on` → gửi lệnh cho NetworkManager.
4. Hệ thống: NetworkManager tắt/bật card thật (**độ trễ nằm ở đây**), rồi báo lại trạng thái mới.
5. Quay lại: `Network.wifiOn` đổi → binding `checked: Network.wifiOn` ở `ControlPanel` đổi → `x` của chấm tròn đổi → chấm chạy sang.

**Câu 2: đúng.** Service là backend: chỉ lo dữ liệu và ra lệnh cho hệ thống, không biết màu sắc, nên không `import qs.config` là đúng. Phần so sánh với `components/` bạn nói đúng (giao diện dùng chung, không gắn với một việc). Bổ sung thêm một chiều: components cũng **không** import services; chúng chỉ nhận dữ liệu qua property và báo ra ngoài qua signal. Người nối hai bên là panel (`ControlPanel`):

```mermaid
flowchart LR
    S[services/ dữ liệu] -->|property| P[ControlPanel]
    P -->|property| C[components/ vẽ]
    C -->|signal| P
    P -->|gọi hàm| S
```

**Còn sót:** Bài tập 1 cần 3 trường hợp, code hiện có 2 (`Off` / tên mạng). Khi Wi-Fi bật mà chưa vào mạng nào thì chữ đang trống, chưa hiện `Not connected`.
