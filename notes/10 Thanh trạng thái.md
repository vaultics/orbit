---
bài: 10
học: Variants, default property, Process
trạng thái: chưa làm
---

# Bài 10: Thanh trạng thái

← [[09 Power menu|Bài 9]] · [[00 Kế hoạch|Kế hoạch]]

> [!abstract] Mục tiêu
> Làm một thanh bar trên mỗi màn hình: workspace ở giữa; Wi-Fi, pin, chuông, đồng hồ và nút nguồn bên phải. Thanh này chạy **cạnh** Waybar để so sánh. Việc thay hẳn Waybar làm sau bài này.

Ba khái niệm mới, mỗi phần một cái: ruột của component (Phần A), `Variants` (Phần B), `Process` (Phần D).

Thư mục sau bài này:
```
src/
├── config/Theme.qml             ← sửa: thêm cỡ chữ của thanh
├── components/
│   ├── BarText.qml              ← mới: chữ trên thanh
│   └── Pill.qml                 ← mới: ô bo tròn bấm được
├── services/
│   ├── Time.qml                 ← mới
│   ├── Battery.qml              ← mới
│   ├── Notifications.qml        ← mới
│   └── Network.qml              ← sửa: thêm độ mạnh sóng
└── modules/bar/
    ├── Bar.qml                  ← mới: cửa sổ
    └── Workspaces.qml           ← mới
```

> [!note] Hai thanh cùng lúc
> Waybar vẫn chạy, thanh của bạn nằm ngay dưới nó và đẩy các cửa sổ xuống thêm một chút. Làm xong một buổi mà muốn màn hình gọn lại thì comment dòng `Variants` trong `shell.qml`.

---

## Phần A. Hai component nhỏ

### Khái niệm: `default property alias`

Bạn muốn viết `Pill { BarText { … } }`, tức là đặt phần tử con **vào bên trong** component của mình. Web: đó là `children` trong React. Trong QML, dòng sau nói "con viết trong `Pill` thì bỏ vào `row`":
```qml
default property alias content: row.data
```

### Các bước

- [ ] **Bước 1. `BarText`.** Trong `Theme.qml`, phần Sizes, thêm `readonly property int sizeBar: 13` nếu chưa có. Tạo `components/BarText.qml`:
  ```qml
  import QtQuick
  import qs.config

  Text {
      color: Theme.text
      font.family: Theme.fontIcon
      font.pixelSize: Theme.sizeBar
  }
  ```
  Gốc là `Text`, nên `BarText` dùng được mọi property của `Text`, chỉ khác là có sẵn màu, font và cỡ chữ.

- [ ] **Bước 2. `Pill`.** Tạo `components/Pill.qml`:
  ```qml
  import QtQuick
  import qs.config

  Rectangle {
      id: root

      // Children written inside Pill { } go into the Row below
      default property alias content: row.data

      // Signal
      signal clicked

      // Styles
      implicitWidth: row.implicitWidth + 24
      implicitHeight: 28
      radius: 8
      color: Qt.alpha(mouse.containsMouse ? Qt.lighter(Theme.surface, 1.3) : Theme.surface, 0.8)

      MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.clicked()
      }

      Row {
          id: row
          anchors.centerIn: parent
          spacing: 8
      }
  }
  ```
  Lưu chưa thấy gì (chưa dùng).

---

## Phần B. Thanh trên mỗi màn hình

### Khái niệm: `Variants`

`Variants` giống `Repeater`, nhưng dùng để tạo **cửa sổ** (Repeater chỉ tạo được phần tử bên trong cửa sổ). Danh sách ở đây là `Quickshell.screens`: cắm thêm màn hình thì có thêm thanh, rút ra thì thanh mất.

### Các bước

- [ ] **Bước 3. Service giờ.** Tạo `services/Time.qml`:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell

  Singleton {
      id: root

      readonly property date now: clock.date

      SystemClock {
          id: clock
          precision: SystemClock.Minutes  // wake up once a minute, not every second
      }
  }
  ```
  Ở bài 2 bạn dùng `Timer` mỗi giây. Thanh chỉ hiện giờ và phút, nên `SystemClock` báo mỗi phút là đủ, đỡ tốn pin.

- [ ] **Bước 4. Cửa sổ.** Tạo `modules/bar/Bar.qml`:
  ```qml
  import QtQuick
  import Quickshell
  import Quickshell.Wayland
  import qs.config
  import qs.components
  import qs.services

  PanelWindow {
      id: root

      // Variants gives each copy its screen here
      required property var modelData
      screen: root.modelData

      readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

      color: "transparent"
      anchors.top: true
      margins.top: 5
      implicitWidth: Math.round(root.modelData.width * 0.77)
      implicitHeight: 38
      WlrLayershell.namespace: "orbit-bar"

      Rectangle {
          anchors.fill: parent
          color: Qt.alpha(Theme.bg, 0.82)
          radius: 8

          // Step 6: workspaces (center)

          Row {
              anchors.right: parent.right
              anchors.rightMargin: 6
              anchors.verticalCenter: parent.verticalCenter
              spacing: 6

              // Steps 8 and 10: more pills (right)

              Pill {
                  BarText {
                      text: Qt.formatDateTime(Time.now, "hh:mm AP")
                  }
              }
          }
      }
  }
  ```
  Cửa sổ chỉ neo vào cạnh trên và có bề rộng riêng (77% màn hình, như Waybar hiện tại), nên tự nằm giữa.

- [ ] **Bước 5. Nối vào shell.** Trong `shell.qml`, thêm `import qs.modules.bar`, rồi ngang hàng với các bảng khác:
  ```qml
  Variants {
      model: Quickshell.screens
      Bar {}
  }
  ```
  Lưu: mỗi màn hình có một thanh dưới Waybar, bên phải là đồng hồ.

---

## Phần C. Workspace, Wi-Fi và pin

- [ ] **Bước 6. Workspace.** Quickshell có sẵn service `Hyprland` với danh sách workspace. Tạo `modules/bar/Workspaces.qml`:
  ```qml
  import QtQuick
  import Quickshell.Hyprland
  import qs.config
  import qs.components

  Row {
      id: root

      // The screen of the bar that holds this row
      required property string screenName

      readonly property var numerals: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

      spacing: 4

      Repeater {
          model: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === root.screenName)

          Rectangle {
              id: slot
              required property var modelData

              implicitWidth: label.implicitWidth + 20
              implicitHeight: 28
              radius: 8
              color: slot.modelData.active ? Theme.accent : "transparent"

              BarText {
                  id: label
                  anchors.centerIn: parent
                  text: root.numerals[slot.modelData.id - 1] ?? slot.modelData.id
                  color: slot.modelData.active ? Theme.accentText : Theme.textMuted
              }

              MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: slot.modelData.activate()
              }
          }
      }
  }
  ```
  - `filter`: chỉ giữ workspace thuộc màn hình của thanh này. `id > 0` bỏ các workspace đặc biệt (Hyprland cho chúng số âm).
  - `active`: workspace đang hiện trên màn hình của nó.

  Trong `Bar.qml`, thay comment `Step 6` bằng:
  ```qml
  Workspaces {
      anchors.centerIn: parent
      screenName: root.modelData.name
  }
  ```
  Lưu. Bấm vào số: chuyển workspace. Bấm SUPER+số: ô sáng chạy theo.

- [ ] **Bước 7. Dữ liệu pin và sóng.** Tạo `services/Battery.qml`:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell
  import Quickshell.Services.UPower

  Singleton {
      id: root

      readonly property var device: UPower.displayDevice

      // false on a machine without a battery
      readonly property bool present: root.device?.isLaptopBattery ?? false

      // 0 .. 100
      readonly property int percent: Math.round((root.device?.percentage ?? 0) * 100)

      // Plugged in? (also true while the charge limit holds the battery)
      readonly property bool plugged: !UPower.onBattery
  }
  ```
  Trong `services/Network.qml`, dưới `connected`, thêm:
  ```qml
  // Signal of the connected network, 0.0 .. 1.0
  readonly property real strength: root.wifi?.networks.values.find(n => n.connected)?.signalStrength ?? 0
  ```

- [ ] **Bước 8. Ô trạng thái.** Trong `Bar.qml`, thêm hai danh sách biểu tượng dưới dòng `bin`:
  ```qml
  readonly property var wifiIcons: ["\u{f092f}", "\u{f091f}", "\u{f0922}", "\u{f0925}", "\u{f0928}"]
  readonly property var batteryIcons: ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"]
  ```
  Rồi đặt ô này **trước** ô đồng hồ:
  ```qml
  Pill {
      onClicked: Quickshell.execDetached([root.bin + "settings", "network"])
      BarText {
          text: !Network.connected ? "\u{f092e}" : root.wifiIcons[Math.min(4, Math.floor(Network.strength * 5))]
      }
      BarText {
          visible: Battery.present
          text: (Battery.plugged ? "\uf1e6" : root.batteryIcons[Math.min(4, Math.floor(Battery.percent / 20))]) + " " + Battery.percent + "%"
      }
  }
  ```
  Cách chọn biểu tượng: sóng 0.68 nhân 5 được 3.4, `Math.floor` làm tròn xuống còn 3, tức là phần tử số 3 trong danh sách. `Math.min(4, …)` giữ cho 100% không vượt quá phần tử cuối.

  Lưu: thấy biểu tượng Wi-Fi và phần trăm pin. Bấm vào mở Settings.

---

## Phần D. Chuông thông báo

### Khái niệm: `Process`

`execDetached` chạy lệnh rồi quên. `Process` chạy lệnh và **đọc được những gì nó in ra**. Lệnh `swaync-client -swb` không tự kết thúc: mỗi lần số thông báo thay đổi, nó in thêm một dòng JSON. `SplitParser` gọi `onRead` cho từng dòng.

Web: giống WebSocket, mỗi dòng là một message.

### Các bước

- [ ] **Bước 9. Service thông báo.** Tạo `services/Notifications.qml`:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell
  import Quickshell.Io

  Singleton {
      id: root

      property int count: 0
      property bool dnd: false        // Do Not Disturb

      // swaync-client -swb never ends: it prints one JSON line at every change.
      Process {
          command: ["swaync-client", "-swb"]
          running: true
          stdout: SplitParser {
              onRead: line => {
                  const data = JSON.parse(line);
                  root.count = parseInt(data.text);
                  root.dnd = data.alt.startsWith("dnd");
              }
          }
      }
  }
  ```

- [ ] **Bước 10. Ô chuông và nút nguồn.** Trong `Bar.qml`, đặt ô chuông giữa ô trạng thái và đồng hồ:
  ```qml
  Pill {
      onClicked: Quickshell.execDetached(["swaync-client", "-t", "-sw"])
      BarText {
          text: Notifications.dnd ? "\u{f009b}" : Notifications.count > 0 ? "\u{f116b}" : "\u{f009a}"
          color: Notifications.count > 0 && !Notifications.dnd ? Theme.accent : Theme.text
      }
  }
  ```
  Đặt nút nguồn sau đồng hồ:
  ```qml
  Pill {
      onClicked: Quickshell.execDetached([root.bin + "power-menu"])
      BarText {
          text: "\u23fb"
      }
  }
  ```
  Lưu. Chạy `notify-send Test` trong terminal: chuông đổi sang màu nhấn. Bấm chuông: bảng thông báo mở ra. Bấm nút nguồn: power menu của bài 9 hiện ra.

---

## Bài tập

- [ ] **Bài tập 1. Nút mở ứng dụng bên trái.**
  - **Đề.** Bên trái thanh đang trống. Thêm một ô có biểu tượng Arch, bấm vào thì mở trình chọn ứng dụng.
  - **Bạn cần biết.** Biểu tượng là `"\uf303"`, màu `Theme.accent`. Lệnh là `root.bin + "launcher"`. Bên trái cần một `Row` riêng, giống `Row` bên phải nhưng neo `left`.
  - **Kết quả đúng.** Ô nằm sát mép trái, cách 6 px; bấm vào thì trình chọn ứng dụng mở ra.

> [!success]- Đáp án (bấm để mở)
> ```qml
> Row {
>     anchors.left: parent.left
>     anchors.leftMargin: 6
>     anchors.verticalCenter: parent.verticalCenter
>     spacing: 6
>
>     Pill {
>         onClicked: Quickshell.execDetached([root.bin + "launcher"])
>         BarText {
>             text: "\uf303"
>             color: Theme.accent
>         }
>     }
> }
> ```

- [ ] **Bài tập 2. Bấm đồng hồ để xem ngày.**
  - **Đề.** Bấm vào đồng hồ thì chữ đổi thành ngày (`Sat 12/12/2026`), bấm lần nữa thì về giờ.
  - **Bạn cần biết.** Giống nút "Toggle date" ở bài 4: một property `bool`, bấm thì đảo. Định dạng ngày là `"ddd dd/MM/yyyy"`.
  - **Kết quả đúng.** Bấm đồng hồ ở màn hình này thì đồng hồ ở màn hình kia **không** đổi.

> [!tip]- Gợi ý (bấm để mở)
> Đặt `id: clock` cho `Pill`, rồi khai báo property `showDate` ngay trong nó.

> [!success]- Đáp án (bấm để mở)
> ```qml
> Pill {
>     id: clock
>     property bool showDate: false
>     onClicked: clock.showDate = !clock.showDate
>     BarText {
>         text: Qt.formatDateTime(Time.now, clock.showDate ? "ddd dd/MM/yyyy" : "hh:mm AP")
>     }
> }
> ```

- [ ] **Bài tập 3 (khó hơn). CPU và RAM.**
  - **Đề.** Thêm bên trái một ô hiện CPU và RAM, cập nhật 5 giây một lần, bấm vào thì mở `btop` (`["kitty", "btop"]`).
  - **Bạn cần biết.** Lệnh `~/.local/bin/sysinfo-bar` in **một** JSON rồi kết thúc, phần cần hiện nằm ở `text`. Khác với chuông ở hai điểm: phải có `Timer` (bài 2) chạy lại lệnh, và dùng `StdioCollector` (đọc hết rồi báo một lần bằng `onStreamFinished`) thay cho `SplitParser`. Chạy lại một `Process` bằng cách gán `running = true`.
  - **Kết quả đúng.** Ô hiện hai con số giống ô tương ứng trên Waybar.

> [!success]- Đáp án services/System.qml (bấm để mở)
> ```qml
> pragma Singleton
> import QtQuick
> import Quickshell
> import Quickshell.Io
>
> Singleton {
>     id: root
>
>     property string text: ""
>
>     // sysinfo-bar prints one JSON object, then ends
>     Process {
>         id: reader
>         command: [Quickshell.env("HOME") + "/.local/bin/sysinfo-bar"]
>         stdout: StdioCollector {
>             onStreamFinished: root.text = JSON.parse(this.text).text
>         }
>     }
>
>     Timer {
>         interval: 5000
>         running: true
>         repeat: true
>         triggeredOnStart: true
>         onTriggered: reader.running = true
>     }
> }
> ```

---

## Câu hỏi

Trả lời ngắn, bằng lời của bạn, ngay dưới mỗi câu.

1. **Vì sao dùng `Variants` mà không viết hai lần `Bar {}`?** Nghĩ tới lúc rút dây màn hình ngoài.

2. **`Process` khác `execDetached` ở điểm nào?** Vì sao chuông dùng `Process` còn nút nguồn dùng `execDetached`?
   - *Gợi ý:* cái nào cần đọc kết quả trả về?

3. **Hai màn hình có hai thanh. Vậy lệnh `swaync-client -swb` chạy mấy lần?** Vì sao?
   - *Gợi ý:* `Notifications.qml` có dòng `pragma Singleton`.

---

## Tự kiểm tra

- [ ] Mỗi màn hình có một thanh, chỉ hiện workspace của màn hình đó
- [ ] Đổi workspace bằng phím thì ô sáng chạy theo
- [ ] Wi-Fi, pin, chuông và giờ khớp với Waybar
- [ ] Không có `ERROR` trong `qs log -p ~/Documents/personal/orbit/src`

---

## Trước khi thay hẳn Waybar

Waybar của bạn còn những thứ bài này chưa có. Làm sau, khi bạn đã quen với thanh mới:

| Còn thiếu | Cách làm |
|---|---|
| Tên app đang mở | `Hyprland.activeToplevel` |
| Biểu tượng khay (KeePassXC, fcitx5…) | `Quickshell.Services.SystemTray` |
| Hẹn giờ, nút dừng quay màn hình | `Process` + `Timer`, như bài tập 3 |
| Nút Settings | một `Pill` nữa |
| Chữ giải thích khi rê chuột (tooltip) | `PopupWindow` |
| Chuột phải: bật/tắt Không làm phiền | thêm signal cho `Pill` |
| Làm mờ nền phía sau thanh | luật `orbit-bar` trong `windowrules.lua` |

---

## Ghi chú của bạn

