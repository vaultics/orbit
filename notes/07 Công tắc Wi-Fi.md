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

- [ ] **Bước 1. Tạo `src/services/Network.qml`.** API mới nên có sẵn code, gõ lại và đọc comment:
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

- [ ] **Bước 2.** Không cần `qmldir` (Quickshell tự nhận singleton). Trong nvim chạy `:lsp restart`.

- [ ] **Bước 3. Hiện thử.** Trong `Column` của `ControlPanel.qml`, thêm tạm một `Text`:
  ```qml
  text: "Wi-Fi: " + (Network.wifiOn ? "on" : "off") + " · " + Network.ssid
  ```
  Lưu: thấy `Wi-Fi: on · <tên mạng nhà bạn>`.

### Phần B: component Toggle

- [ ] **Bước 4. Tạo `src/components/Toggle.qml`.** Một viên thuốc (rãnh) có một chấm tròn bên trong. Lần này **bạn tự viết**, theo mô tả từng dòng:
  - Gốc là `Rectangle` có `id: root`, cùng import như `Slider.qml`.
  - Prop: `property bool checked: false`. Signal: `signal toggled(bool checked)`.
  - Kích thước: `implicitWidth: 44`, `implicitHeight: 24`, `radius: height / 2` (thành viên thuốc).
  - Màu rãnh: bật thì `Theme.accent`, tắt thì `Qt.lighter(Theme.bg, 1.6)`. (Dùng `? :` với `root.checked`.)
  - Bên trong: một `Rectangle` là chấm tròn, `width: parent.height - 6`, `height: width`, `radius: width / 2`, `y: 3`, màu `Theme.text`.
  - Vị trí ngang của chấm: bật thì sát phải (`root.width - width - 3`), tắt thì sát trái (`3`). Viết bằng `x: ... ? ... : ...`.
  - Một `MouseArea` phủ kín, bấm thì `root.toggled(!root.checked)`. Chú ý: **không** đổi `checked`, chỉ báo.

  Lưu chưa thấy gì (chưa dùng).

### Phần C: lắp hàng Wi-Fi

- [ ] **Bước 5.** Xoá `Text` tạm ở Bước 3. Thay bằng một `Row` (`spacing: 12`) gồm: `Text` "Wi-Fi", `Text` hiện `Network.ssid` (màu `Theme.textMuted`), và:
  ```qml
  Toggle {
      checked: Network.wifiOn
      onToggled: c => Network.setWifi(c)
  }
  ```
  Lưu: hàng Wi-Fi nằm dưới thanh âm lượng, công tắc đang bật (màu hồng, chấm bên phải).

- [ ] **Bước 6. Thử thật** (đọc khung đỏ ở đầu bài trước). Gạt tắt: công tắc sang trái, tên mạng biến mất, biểu tượng Wi-Fi trên Waybar đổi. Gạt bật lại: vài giây sau tên mạng hiện lại.

- [ ] **Bước 7. Thử chiều ngược lại.** Trong terminal: `nmcli radio wifi off`, nhìn công tắc tự gạt sang trái; rồi `nmcli radio wifi on`.

---

## 3. Bài tập

- [ ] **Bài tập 1. Chữ trạng thái rõ ràng.** Thay `Text` tên mạng bằng một dòng có 3 trường hợp: tắt → `Off`; bật nhưng chưa kết nối → `Not connected`; đã kết nối → tên mạng. (Chuỗi `? :` lồng nhau như màu nút ở bài 4.)

- [ ] **Bài tập 2. Dùng lại Toggle cho Mute.** Thêm vào bảng một hàng "Mute" với một `Toggle` thứ hai, điều khiển tắt tiếng loa. Bạn cần thêm vào `Audio.qml` một hàm `setMuted(m: bool)` (giống `setVolume`, gán `root.sink.audio.muted = m`). Không cần sửa `Toggle.qml`: đó là lợi ích của component.

- [ ] **Bài tập 3 (khó hơn).** Hàng âm lượng và hàng Wi-Fi giờ trông lệch nhau (chữ dài ngắn khác nhau). Đổi `Column` của bảng thành `ColumnLayout` và các `Row` thành `RowLayout`, cho chữ tên bên trái, công tắc dạt sang mép phải. Cần `Layout.fillWidth: true` ở **hai** chỗ: mỗi `RowLayout` (để hàng rộng bằng cả cột) và `Text` ở giữa hàng (để nó chiếm hết chỗ trống, đẩy công tắc sang phải). Nhớ `import QtQuick.Layouts` (như bài tập 4 của bài 5).

---

## 4. Câu hỏi

1. Khi bạn gạt công tắc, giữa lúc bấm và lúc chấm tròn chạy sang có độ trễ nhỏ không? Giải thích bằng sơ đồ luồng một chiều của bài 6.
2. `Network.qml` có `import qs.config` không? Có nên không? Vì sao?

---

## 5. Tự kiểm tra

- [ ] Gạt công tắc → Wi-Fi tắt/bật thật; `nmcli radio wifi off/on` → công tắc tự gạt
- [ ] Wi-Fi đã bật lại sau khi thử
- [ ] Không gạch đỏ (gạch vàng `values` thì được); terminal `qs` không có `ERROR`
  (Dòng `WARN: Quickshell was built against Qt 6.12.0…` là do bản cập nhật hệ thống ngày 2026-12-02, không phải lỗi của bạn. Nó tự hết khi Arch đóng gói lại Quickshell.)

---

## 6. Ghi chú của bạn

