---
bài: 9
học: FileView, cửa sổ phủ màn hình, hỏi lại trước khi chạy, âm thanh
trạng thái: chưa làm
---

# Bài 9: Power menu thật

← [[08 Phím tắt và hiệu ứng|Bài 8]] · [[00 Kế hoạch|Kế hoạch]] · Bài sau: [[10 Thanh trạng thái|Bài 10]]

> [!abstract] Mục tiêu
> Tự viết lại power menu bạn đang dùng (SUPER+Esc) theo thiết kế đã chốt: 8 ô tròn, phủ kín màn hình, hỏi lại trước khi tắt máy, có tiếng. Cuối bài, phím SUPER+Esc mở bản của bạn.

Thiết kế: [Figma, trang "Orbit design"](https://www.figma.com/design/9btMTzRblKS0tng8DpKFuz). Ba quy tắc:
- **Tròn** là bình thường, **vuông bo góc màu nhấn** là đang chọn, **vuông bo góc màu đỏ nhạt** là đang hỏi lại.
- Hàng trên giữ phiên làm việc. Hàng dưới kết thúc phiên nên phải bấm **hai lần** trong 4 giây.
- Chỉ kêu khi bạn bấm phím hoặc khi cần chú ý. Rê chuột thì không kêu.

Bài này dài, chia làm 6 phần. Xong phần nào nghỉ ở đó cũng được, vì cuối mỗi phần shell vẫn chạy.

Thư mục sau bài này:
```
src/
├── assets/sounds/               ← mới: file âm thanh
├── config/Theme.qml             ← sửa: màu lấy từ hình nền, font mới
├── services/Sound.qml           ← mới: phát âm thanh
└── modules/power/
    ├── Actions.qml              ← sửa: 8 việc, lệnh thật
    ├── Tile.qml                 ← mới: một ô
    ├── PowerMenu.qml            ← mới: cửa sổ
    └── PowerPanel.qml           ← xoá (bài 5, git vẫn giữ)
```

> [!danger] Lệnh thật: Shutdown, Reboot…
> Từ Bước 3, `Actions.qml` chứa lệnh **thật**. Cờ `dryRun: true` ở Bước 5 giúp bảng chỉ hiện thông báo chứ không chạy lệnh. Giữ cờ này đến Bước 17.

---

## Phần A. Màu và font

### Khái niệm: `FileView`

Mỗi lần đổi hình nền, Matugen ghi bộ màu mới vào `~/.config/rofi/colors.rasi`, mỗi dòng một màu: `primary: #a3c9ffff;`. `FileView` đọc file đó và báo khi file thay đổi.

Web: giống `fs.readFile` cộng `fs.watch`.

### Các bước

- [ ] **Bước 1. Cho Theme đọc file.** Sửa `config/Theme.qml` thành như sau. Hàm `pick` có sẵn, chỉ cần hiểu nó làm gì: tìm dòng có tên màu và trả về mã màu, không thấy thì trả về màu dự phòng.
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell
  import Quickshell.Io

  Singleton {
      id: root

      // Colors: from the wallpaper (Matugen). The second value is used when the file is missing.
      readonly property color bg:         root.pick("bg", "#111318")
      readonly property color surface:    root.pick("surface", "#272a2f")
      readonly property color text:       root.pick("text", "#e1e2e9")
      readonly property color textMuted:  root.pick("text-muted", "#c3c6cf")
      readonly property color accent:     root.pick("primary", "#a4c9fe")
      readonly property color accentText: root.pick("on-primary", "#00315c")
      readonly property color danger:     root.pick("urgent", "#ffb4ab")
      readonly property color dangerText: root.pick("on-urgent", "#690005")
      readonly property color divider:    root.pick("divider", "#43474e")
      readonly property color scrim:      Qt.alpha(root.bg, 0.5) // the veil behind a fullscreen panel

      // Sizes
      readonly property int sizeClock:    48
      readonly property int sizeDisplay:  40
      readonly property int sizeTitle:    18
      readonly property int sizeSmall:    16
      readonly property int sizeBody:     14
      readonly property int sizeBar:      13

      // Styles
      readonly property int radius:       16
      readonly property int radiusLg:     28
      readonly property string fontText:  "Google Sans Flex"
      readonly property string fontIcon:  "FiraCode Nerd Font"

      // Find the line "name: #rrggbb" in the file and return its color.
      function pick(name: string, fallback: string): string {
          const found = file.text().match(new RegExp("^\\s*" + name + ":\\s*(#[0-9a-fA-F]{6})", "m"));
          return found ? found[1] : fallback;
      }

      FileView {
          id: file
          path: Quickshell.env("HOME") + "/.config/rofi/colors.rasi"
          blockLoading: true            // read the file before the first frame
          watchChanges: true            // tell us when the file changes...
          onFileChanged: file.reload()  // ...then read it again
      }
  }
  ```
  `file.text()` nằm trong binding, nên khi file được đọc lại thì mọi màu tự tính lại. Lưu: bảng điều khiển đổi sang màu của hình nền. Màu `Theme.tile` trong Figma ở đây tên là `Theme.surface`.

  Mọi màu đều lấy từ Matugen, nên sau này Matugen tạo bộ màu sáng (bài 11) thì orbit tự đổi theo. Quy tắc từ giờ: **không viết mã màu** ở file nào ngoài `Theme.qml`.

- [x] **Bước 2. Chữ trên nền màu nhấn.** Màu nhấn giờ là màu nhạt, chữ sáng nằm trên đó sẽ khó đọc. `accentText` là màu chữ dành riêng cho nền màu nhấn.
  - `Button.qml`: `color` của `label` thành `root.primary ? Theme.accentText : Theme.text`.
  - `Toggle.qml`: `color` của `knob` thành `root.checked ? Theme.accentText : Theme.text`.

  Lưu: công tắc đang bật có chấm tròn màu đậm.

---

## Phần B. Dữ liệu và một ô

- [ ] **Bước 3. Danh sách 8 việc.** Xoá `modules/power/PowerPanel.qml`, và xoá dòng `// PowerPanel {}` trong `shell.qml`. Rồi sửa `Actions.qml`:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell

  Singleton {
      id: root

      readonly property string bin: Quickshell.env("HOME") + "/.local/bin/"

      // glyph: Nerd Font icon. key: the letter that runs the tile.
      // ask: the question shown first; a tile without it runs at once.
      readonly property var list: [
          { label: "Lock",       glyph: "\u{f033e}", key: "l", ask: "", cmd: ["loginctl", "lock-session"] },
          { label: "Suspend",    glyph: "\u{f0f65}", key: "u", ask: "", cmd: [root.bin + "sleep-now"] },
          { label: "Hibernate",  glyph: "\u{f0717}", key: "h", ask: "", cmd: ["systemctl", "hibernate"] },
          { label: "Force quit", glyph: "\u{f015c}", key: "f", ask: "", cmd: [root.bin + "force-quit"] },
          { label: "Logout",     glyph: "\u{f0343}", key: "e", ask: "Log out now?", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
          { label: "Reboot",     glyph: "\u{f0709}", key: "r", ask: "Reboot now?", cmd: ["systemctl", "reboot"] },
          { label: "Shutdown",   glyph: "\u{f0425}", key: "s", ask: "Shut down now?", cmd: ["systemctl", "poweroff"] },
          { label: "BIOS",       glyph: "\u{f061a}", key: "b", ask: "Reboot into BIOS?", cmd: ["systemctl", "reboot", "--firmware-setup"] }
      ]
  }
  ```
  `"\u{f033e}"` là mã của một biểu tượng trong font FiraCode Nerd Font. Viết bằng mã thì không bị mất ký tự khi copy. `ask` là câu hỏi lại, sẽ dùng ở Phần D.

- [ ] **Bước 4. Component `Tile`.** Tạo `modules/power/Tile.qml`. Nó chỉ dùng cho power menu nên nằm ở đây, không nằm trong `components/`. **Bạn tự viết**, dùng những thứ đã học từ bài 4 đến bài 8:
  - Gốc là `Column`, `id: root`, `width: 120`, `spacing: 12`.
  - Property: `glyph`, `label`, `hotkey` (`string`, mặc định `""`), `active` và `armed` (`bool`, mặc định `false`). `armed` nghĩa là "đang hỏi lại".
  - Signal: `hovered` và `clicked`.
  - Phần trên: `Rectangle`, `id: button`, 104 × 104, nằm giữa theo chiều ngang.
    - `radius`: `Theme.radiusLg` khi `active` hoặc `armed`, ngược lại là `width / 2` (hình tròn).
    - `color`: `Theme.danger` khi `armed`, `Theme.accent` khi `active`, còn lại `Theme.surface`.
    - `Behavior` 120 ms cho cả `radius` và `color`.
    - Ở giữa là biểu tượng: `Theme.fontIcon`, cỡ 40, màu chữ đi theo màu nền (`dangerText`, `accentText`, `text`).
    - Một `MouseArea` phủ kín, có `hoverEnabled: true`: `onEntered` phát `hovered`, `onClicked` phát `clicked`.
  - Phần dưới: một `Column` nữa, `spacing: 6`, nằm giữa theo chiều ngang:
    - `label`: `Theme.fontText`, cỡ `Theme.sizeTitle`, `font.weight: Font.DemiBold`.
    - Khung phím: `Rectangle` 26 × 26, `radius: 7`, màu `surface`, viền 1 px màu `divider`. Ở giữa là `root.hotkey.toUpperCase()`, cỡ `Theme.sizeBody`.

> [!success]- Đáp án Tile.qml (bấm để mở)
> ```qml
> import QtQuick
> import qs.config
>
> Column {
>     id: root
>
>     // Properties
>     property string glyph: ""
>     property string label: ""
>     property string hotkey: ""
>     property bool active: false
>     property bool armed: false
>
>     // Signals
>     signal hovered
>     signal clicked
>
>     // Styles
>     width: 120
>     spacing: 12
>
>     Rectangle {
>         id: button
>         anchors.horizontalCenter: parent.horizontalCenter
>         width: 104
>         height: 104
>         radius: root.active || root.armed ? Theme.radiusLg : width / 2
>         color: root.armed ? Theme.danger : root.active ? Theme.accent : Theme.surface
>
>         Behavior on radius {
>             NumberAnimation {
>                 duration: 120
>             }
>         }
>         Behavior on color {
>             ColorAnimation {
>                 duration: 120
>             }
>         }
>
>         Text {
>             anchors.centerIn: parent
>             text: root.glyph
>             color: root.armed ? Theme.dangerText : root.active ? Theme.accentText : Theme.text
>             font.family: Theme.fontIcon
>             font.pixelSize: 40
>         }
>
>         MouseArea {
>             anchors.fill: parent
>             hoverEnabled: true
>             cursorShape: Qt.PointingHandCursor
>             onEntered: root.hovered()
>             onClicked: root.clicked()
>         }
>     }
>
>     Column {
>         anchors.horizontalCenter: parent.horizontalCenter
>         spacing: 6
>
>         Text {
>             anchors.horizontalCenter: parent.horizontalCenter
>             text: root.label
>             color: Theme.text
>             font.family: Theme.fontText
>             font.pixelSize: Theme.sizeTitle
>             font.weight: Font.DemiBold
>         }
>
>         // The key cap
>         Rectangle {
>             anchors.horizontalCenter: parent.horizontalCenter
>             width: 26
>             height: 26
>             radius: 7
>             color: Theme.surface
>             border.width: 1
>             border.color: Theme.divider
>
>             Text {
>                 anchors.centerIn: parent
>                 text: root.hotkey.toUpperCase()
>                 color: Theme.text
>                 font.family: Theme.fontText
>                 font.pixelSize: Theme.sizeBody
>                 font.weight: Font.Medium
>             }
>         }
>     }
> }
> ```

---

## Phần C. Cửa sổ phủ màn hình

### Khái niệm

- **Phủ kín:** neo cửa sổ vào cả 4 cạnh màn hình. Web: `position: fixed; inset: 0`.
- **Nằm trên cùng:** `WlrLayer.Overlay`, giống `z-index` cao nhất.
- **Đè lên cả thanh bar:** `ExclusionMode.Ignore`. Bình thường cửa sổ tự né chỗ của Waybar.
- **Giành bàn phím:** `Exclusive`, bạn đã trả lời ở câu 2 bài 8.

### Các bước

- [ ] **Bước 5. Khung cửa sổ.** Tạo `modules/power/PowerMenu.qml`:
  ```qml
  import QtQuick
  import Quickshell
  import Quickshell.Wayland
  import Quickshell.Hyprland
  import qs.config
  import qs.modules.power // own folder: makes qmlls see Actions as a singleton

  PanelWindow {
      id: root

      // Properties
      property bool shown: false
      property int current: 0             // index of the highlighted tile
      property int chosen: -1             // index to run after the fade, -1 = none
      readonly property bool dryRun: true // true: only notify, never run the real command
      readonly property int columns: 4
      readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""

      visible: root.shown

      // Window: cover the whole screen, above everything
      color: "transparent"
      anchors.top: true
      anchors.bottom: true
      anchors.left: true
      anchors.right: true
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.namespace: "power-menu"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

      function open(): void {
          root.screen = Quickshell.screens.find(s => s.name === root.focusedName) ?? Quickshell.screens[0];
          root.current = 0;
          root.chosen = -1;
          root.shown = true;
      }

      function close(): void {
          root.shown = false;
      }

      function toggle(): void {
          if (root.shown)
              root.close();
          else
              root.open();
      }

      // Step 6: content goes here
  }
  ```
  `open` chọn màn hình đang dùng rồi mới hiện bảng, vì máy bạn có nhiều màn hình. `focusedName` phải là một property: Quickshell chỉ bắt đầu hỏi Hyprland khi có ai đó đọc, nên đọc sẵn từ đầu thì lúc mở đã có kết quả.

- [ ] **Bước 6. Nội dung.** Thay dòng comment `Step 6` bằng:
  ```qml
  Item {
      id: content
      anchors.fill: parent
      opacity: root.shown ? 1 : 0
      Behavior on opacity {
          NumberAnimation {
              duration: 120
          }
      }

      focus: true
      Keys.onEscapePressed: root.close()

      // Dim the desktop; a click outside the tiles closes the menu
      Rectangle {
          anchors.fill: parent
          color: Theme.scrim
      }
      MouseArea {
          anchors.fill: parent
          onClicked: root.close()
      }

      Column {
          anchors.centerIn: parent
          spacing: 48

          // Step 12: the heading goes here

          Grid {
              anchors.horizontalCenter: parent.horizontalCenter
              columns: root.columns
              spacing: 24

              Repeater {
                  model: Actions.list

                  Tile {
                      required property var modelData
                      required property int index
                      glyph: modelData.glyph
                      label: modelData.label
                      hotkey: modelData.key
                      active: root.current === index
                      onHovered: root.current = index
                  }
              }
          }

          // Step 12: the hint line goes here
      }
  }
  ```
  Rồi sửa dòng `visible` của cửa sổ để bảng mờ dần khi ẩn (cái bẫy ở Bước 8 bài 8): `visible: root.shown || content.opacity > 0`.

  `Theme.scrim` là màu nền trong suốt một nửa, không phải màu đen cố định. Nhờ vậy sau này chuyển sang nền sáng, chữ tối vẫn đọc được. Phần nhoè phía sau do Hyprland lo, vì cửa sổ mang tên `power-menu` và tên này đã có luật blur trong dotfiles.

- [ ] **Bước 7. Nối vào shell.** Trong `shell.qml`:
  - thêm `PowerMenu { id: power }`;
  - thêm một `IpcHandler` thứ hai, `target: "power"`, có hàm `toggle` gọi `power.toggle()`;
  - trong `ControlPanel.qml`, đổi `shown` mặc định thành `false`, để bảng điều khiển không tự hiện khi shell chạy.

  Lưu, rồi gọi:
  ```
  qs ipc -p ~/Documents/personal/orbit/src call power toggle
  ```
  8 ô hiện ở giữa màn hình. Rê chuột thì ô đó đổi từ tròn sang vuông bo góc và sáng màu nhấn. Esc hoặc bấm ra ngoài thì đóng.

- [ ] **Bước 8. Mũi tên.** Thêm hàm vào `PowerMenu`, dưới `toggle`:
  ```qml
  function move(step: int): void {
      const count = Actions.list.length;
      root.current = (root.current + step + count) % count;
  }
  ```
  Rồi thêm vào `content`, cạnh `Keys.onEscapePressed`:
  ```qml
  Keys.onLeftPressed: root.move(-1)
  Keys.onRightPressed: root.move(1)
  Keys.onUpPressed: root.move(-root.columns)
  Keys.onDownPressed: root.move(root.columns)
  ```
  Các ô đánh số 0 đến 7. Sang phải là +1, xuống một hàng là +4 (số cột). `% count` (chia lấy dư) làm số quay vòng: ô 7 sang phải thành 8, 8 chia 8 dư 0, về ô đầu. Phần `+ count` để số không bị âm khi đi lùi từ ô 0.

- [ ] **Bước 9. Chạy lệnh sau khi mờ hết.** Nếu chạy ngay lúc bấm, màn hình khoá có thể hiện khi bảng còn đang mờ dần. Nên `run` chỉ **ghi nhớ** ô được chọn rồi đóng bảng; khi cửa sổ tắt hẳn mới chạy lệnh.
  ```qml
  function run(index: int): void {
      if (!root.shown)
          return;
      root.chosen = index;
      root.close();
  }

  // The fade is over: now run the chosen command
  onVisibleChanged: {
      if (root.visible || root.chosen < 0)
          return;
      const action = Actions.list[root.chosen];
      root.chosen = -1;
      Quickshell.execDetached(root.dryRun ? ["notify-send", "Power menu", action.label] : action.cmd);
  }
  ```
  Nối vào ba chỗ:
  - `Tile`: `onClicked: root.run(index)`
  - `content`: `Keys.onReturnPressed: root.run(root.current)`
  - `content`, phím chữ:
    ```qml
    Keys.onPressed: event => {
        const index = Actions.list.findIndex(a => a.key === event.text.toLowerCase());
        if (index >= 0)
            root.run(index);
    }
    ```

  Lưu, mở bảng, thử Enter, bấm chuột và phím `r`: bảng mờ đi rồi hiện thông báo tên việc. Máy **không** khởi động lại vì `dryRun` đang là `true`.

---

## Phần D. Hỏi lại trước khi tắt máy

### Khái niệm: `armed`

`armed` là số thứ tự của ô **đang chờ bấm lần hai**, `-1` là không có ô nào. Cả giao diện chỉ nhìn vào số này: ô nào đỏ, tiêu đề ghi gì, vòng đếm chạy hay không. Web: giống một biến `useState`, mọi thứ khác tính ra từ nó.

### Các bước

- [ ] **Bước 10. Bấm hai lần.** Trong `PowerMenu`:
  1. Thêm property dưới `current`: `property int armed: -1              // index waiting for the second press, -1 = none`
  2. Trong `open()`, thêm `root.disarm();` trước dòng `root.shown = true;`.
  3. Trong `move`, đổi `root.current = (…) % count` thành `root.select((root.current + step + count) % count);`.
  4. Thêm bốn hàm, trên `run`:
     ```qml
     // Highlight a tile; leaving the armed one cancels its question
     function select(index: int): void {
         if (index === root.current)
             return;
         root.current = index;
         root.disarm();
     }

     // First press on a tile with a question: ask. Otherwise: run.
     function press(index: int): void {
         root.select(index);
         if (Actions.list[index].ask !== "" && root.armed !== index)
             root.arm(index);
         else
             root.run(index);
     }

     function arm(index: int): void {
         root.armed = index;
     }

     function disarm(): void {
         root.armed = -1;
     }
     ```
  5. Ở ba chỗ đã nối trong Bước 9 (chuột, Enter, phím chữ), đổi `root.run` thành `root.press`. Riêng phím chữ, đổi điều kiện thành `if (index >= 0 && !event.isAutoRepeat)`: giữ phím `s` không được tính là bấm hai lần.
  6. `Tile`: thêm `armed: root.armed === index`, và đổi `onHovered` thành `root.select(index)`.
  7. Esc giờ lùi từng bước: `Keys.onEscapePressed: root.armed >= 0 ? root.disarm() : root.close()`

  Lưu, mở bảng, bấm `s`: ô Shutdown chuyển đỏ. Bấm mũi tên: hết đỏ. Bấm `s` hai lần: bảng đóng và hiện thông báo "Shutdown". Bấm `l`: chạy ngay, không hỏi.

- [ ] **Bước 11. Đếm ngược 4 giây.** `NumberAnimation` không chỉ để di chuyển hình. Ở đây nó đưa số `timeLeft` từ 1 về 0 trong 4 giây, và báo khi xong.
  1. Trong `content`, dưới `id`, thêm: `property real timeLeft: 1       // 1 -> 0 while a question waits`
  2. Trong `PowerMenu`, trên `onVisibleChanged`, thêm:
     ```qml
     // 4 seconds to answer, then the question goes away
     NumberAnimation {
         id: countdown
         target: content
         property: "timeLeft"
         from: 1
         to: 0
         duration: 4000
         onFinished: root.disarm()
     }
     ```
  3. `arm`: thêm `countdown.restart();`. `disarm`: thêm `countdown.stop();` ở dòng đầu. `run`: thêm `countdown.stop();` trước `root.chosen = index;`.
  4. `Tile` trong `PowerMenu`: thêm `timeLeft: content.timeLeft`.
  5. `Tile.qml`: thêm `import QtQuick.Shapes`, thêm `property real timeLeft: 1   // 1.0 .. 0.0, how much of the ring is left`, rồi thêm cái vòng vào **trong** `button`, dưới `MouseArea`:
     ```qml
     // The countdown: a line around the button, 4 px away from it
     Shape {
         anchors.centerIn: parent
         width: 118
         height: 118
         visible: root.armed
         preferredRendererType: Shape.CurveRenderer

         ShapePath {
             strokeColor: Theme.danger
             strokeWidth: 3
             fillColor: "transparent"
             capStyle: ShapePath.RoundCap
             trim.end: root.timeLeft

             // A rounded square, drawn clockwise from the top centre
             PathSvg {
                 path: "M 59 1.5 H 83 A 33.5 33.5 0 0 1 116.5 35 V 83 A 33.5 33.5 0 0 1 83 116.5 H 35 A 33.5 33.5 0 0 1 1.5 83 V 35 A 33.5 33.5 0 0 1 35 1.5 Z"
             }
         }
     }
     ```
  `Shape` là SVG của QML, chuỗi `path` viết y như thuộc tính `d` của `<path>`: `M` là đặt bút, `H`/`V` là kẻ ngang/dọc, `A` là vẽ cung tròn. `trim.end` là "chỉ vẽ đến bao nhiêu phần của đường", nên `timeLeft` giảm thì vòng ngắn lại.

  Lưu, bấm `s` rồi chờ: vòng ngắn dần quanh ô đỏ, sau 4 giây thì ô trở lại bình thường.

- [ ] **Bước 12. Tiêu đề và dòng nhắc.** Thời gian máy đã chạy nằm trong file `/proc/uptime` (số giây), đọc bằng `FileView` như Bước 1.
  1. Thêm `import Quickshell.Io` ở đầu `PowerMenu.qml`.
  2. Dưới hàm `run`, thêm:
     ```qml
     // "Up 1 h 22 min", from the seconds in /proc/uptime
     function uptime(): string {
         const minutes = Math.floor(parseFloat(uptimeFile.text()) / 60);
         const hours = Math.floor(minutes / 60);
         return hours > 0 ? "Up %1 h %2 min".arg(hours).arg(minutes % 60) : "Up %1 min".arg(minutes);
     }

     FileView {
         id: uptimeFile
         path: "/proc/uptime"
         blockLoading: true
     }
     ```
  3. Trong `open()`, thêm `uptimeFile.reload();` trước `root.shown = true;`, để mỗi lần mở là số mới.
  4. Thay comment `Step 12: the heading` bằng:
     ```qml
     // The heading: always 80 px high, so the tiles never jump
     Item {
         anchors.horizontalCenter: parent.horizontalCenter
         width: 552
         height: 80

         Text {
             anchors.top: parent.top
             anchors.horizontalCenter: parent.horizontalCenter
             text: root.armed >= 0 ? Actions.list[root.armed].ask : ""
             color: Theme.text
             font.family: Theme.fontText
             font.pixelSize: Theme.sizeDisplay
             font.weight: Font.DemiBold
         }

         Text {
             anchors.bottom: parent.bottom
             anchors.horizontalCenter: parent.horizontalCenter
             text: root.armed >= 0 ? "Press %1 again to go ahead".arg(Actions.list[root.armed].key.toUpperCase()) : root.uptime()
             color: Theme.textMuted
             font.family: Theme.fontText
             font.pixelSize: Theme.sizeTitle
             font.weight: Font.DemiBold
         }
     }
     ```
     `%1` là chỗ trống, `.arg(...)` điền vào. Viết nguyên câu như vậy thay vì ghép từng mảnh, để sau này dịch được (bài 12): mỗi ngôn ngữ có thứ tự từ khác nhau.
  5. Thay comment `Step 12: the hint line` bằng một `Text` nằm giữa theo chiều ngang: khi `root.armed >= 0` thì ghi `"Esc to stay"`, ngược lại ghi `"Arrows to choose  ·  Enter to run  ·  Esc to close"`. Màu `textMuted`, font `fontText`, cỡ `sizeBody`. **Bạn tự viết.**

  Lưu: lúc mở có "Up 1 h 22 min". Bấm `s`: chữ lớn "Shut down now?" hiện ra và các ô **không nhảy chỗ**, vì khung tiêu đề luôn cao 80.

---

## Phần E. Âm thanh

Hai tiếng, lấy từ bộ của [Lucid](https://github.com/Sn3akyy1/lucid) (giấy phép MIT, nên phải giữ kèm file LICENSE):

| Tên | Khi nào |
|---|---|
| `move` | bấm mũi tên |
| `ask` | hiện câu hỏi lại |

- [ ] **Bước 13. Lấy file.** Chạy:
  ```
  mkdir -p ~/Documents/personal/orbit/src/assets/sounds
  cd ~/Documents/personal/orbit/src/assets/sounds
  cp ~/Documents/personal/lucid/assets/sounds/volume.oga move.oga
  cp ~/Documents/personal/lucid/assets/sounds/pulse.oga ask.oga
  cp ~/Documents/personal/lucid/LICENSE LICENSE
  ```

- [ ] **Bước 14. Nghe thử.** Chạy `pw-play move.oga`, rồi `pw-play ask.oga`. Không thích thì nghe các tiếng khác trong `~/Documents/personal/lucid/assets/sounds/` (ví dụ `tap`, `glint`, `alert`, `halo`) và chép đè lên `move.oga` hoặc `ask.oga`. Code không phải sửa, vì nó chỉ biết tên `move` và `ask`.

- [ ] **Bước 15. Service `Sound`.** Tạo `services/Sound.qml`:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell

  Singleton {
      id: root

      property bool enabled: true
      property real volume: 0.5       // 0.0 .. 1.0, on top of the system volume
      property real lastTime: 0

      // name: a file in assets/sounds, without ".oga"
      function play(name: string): void {
          const now = Date.now();
          if (!root.enabled || now - root.lastTime < 60)
              return;                 // holding a key must not pile up sounds
          root.lastTime = now;
          Quickshell.execDetached(["pw-play", "--volume=" + root.volume, Quickshell.shellPath("assets/sounds/" + name + ".oga")]);
      }
  }
  ```
  Mỗi tiếng là một lần chạy `pw-play`. `Quickshell.shellPath` trả về đường dẫn tính từ thư mục `src/`. Muốn tắt hết tiếng thì đổi `enabled` thành `false`.

- [ ] **Bước 16. Gọi tiếng.** Trong `PowerMenu.qml`, thêm `import qs.services`, rồi:
  - cuối hàm `move`: `Sound.play("move");`
  - cuối hàm `arm`: `Sound.play("ask");`

  Lưu, mở bảng: bấm mũi tên có tiếng tách nhẹ, bấm `s` có tiếng báo, rê chuột thì im lặng.

> [!success]- Toàn bộ PowerMenu.qml để so (bấm để mở)
> ```qml
> import QtQuick
> import Quickshell
> import Quickshell.Io
> import Quickshell.Wayland
> import Quickshell.Hyprland
> import qs.config
> import qs.services
> import qs.modules.power // own folder: makes qmlls see Actions as a singleton
>
> PanelWindow {
>     id: root
>
>     // Properties
>     property bool shown: false
>     property int current: 0             // index of the highlighted tile
>     property int armed: -1              // index waiting for the second press, -1 = none
>     property int chosen: -1             // index to run after the fade, -1 = none
>     readonly property bool dryRun: true // true: only notify, never run the real command
>     readonly property int columns: 4
>     readonly property string focusedName: Hyprland.focusedMonitor?.name ?? ""
>
>     visible: root.shown || content.opacity > 0
>
>     // Window: cover the whole screen, above everything
>     color: "transparent"
>     anchors.top: true
>     anchors.bottom: true
>     anchors.left: true
>     anchors.right: true
>     exclusionMode: ExclusionMode.Ignore
>     WlrLayershell.layer: WlrLayer.Overlay
>     WlrLayershell.namespace: "power-menu"
>     WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
>
>     function open(): void {
>         root.screen = Quickshell.screens.find(s => s.name === root.focusedName) ?? Quickshell.screens[0];
>         root.current = 0;
>         root.chosen = -1;
>         root.disarm();
>         uptimeFile.reload();
>         root.shown = true;
>     }
>
>     function close(): void {
>         root.shown = false;
>     }
>
>     function toggle(): void {
>         if (root.shown)
>             root.close();
>         else
>             root.open();
>     }
>
>     // Highlight a tile; leaving the armed one cancels its question
>     function select(index: int): void {
>         if (index === root.current)
>             return;
>         root.current = index;
>         root.disarm();
>     }
>
>     function move(step: int): void {
>         const count = Actions.list.length;
>         root.select((root.current + step + count) % count);
>         Sound.play("move");
>     }
>
>     // First press on a tile with a question: ask. Otherwise: run.
>     function press(index: int): void {
>         root.select(index);
>         if (Actions.list[index].ask !== "" && root.armed !== index)
>             root.arm(index);
>         else
>             root.run(index);
>     }
>
>     function arm(index: int): void {
>         root.armed = index;
>         countdown.restart();
>         Sound.play("ask");
>     }
>
>     function disarm(): void {
>         countdown.stop();
>         root.armed = -1;
>     }
>
>     function run(index: int): void {
>         if (!root.shown)
>             return;
>         countdown.stop();
>         root.chosen = index;
>         root.close();
>     }
>
>     // "Up 1 h 22 min", from the seconds in /proc/uptime
>     function uptime(): string {
>         const minutes = Math.floor(parseFloat(uptimeFile.text()) / 60);
>         const hours = Math.floor(minutes / 60);
>         return hours > 0 ? "Up %1 h %2 min".arg(hours).arg(minutes % 60) : "Up %1 min".arg(minutes);
>     }
>
>     FileView {
>         id: uptimeFile
>         path: "/proc/uptime"
>         blockLoading: true
>     }
>
>     // 4 seconds to answer, then the question goes away
>     NumberAnimation {
>         id: countdown
>         target: content
>         property: "timeLeft"
>         from: 1
>         to: 0
>         duration: 4000
>         onFinished: root.disarm()
>     }
>
>     // The fade is over: now run the chosen command
>     onVisibleChanged: {
>         if (root.visible || root.chosen < 0)
>             return;
>         const action = Actions.list[root.chosen];
>         root.chosen = -1;
>         Quickshell.execDetached(root.dryRun ? ["notify-send", "Power menu", action.label] : action.cmd);
>     }
>
>     Item {
>         id: content
>         property real timeLeft: 1       // 1 -> 0 while a question waits
>         anchors.fill: parent
>         opacity: root.shown ? 1 : 0
>         Behavior on opacity {
>             NumberAnimation {
>                 duration: 120
>             }
>         }
>
>         focus: true
>         Keys.onEscapePressed: root.armed >= 0 ? root.disarm() : root.close()
>         Keys.onLeftPressed: root.move(-1)
>         Keys.onRightPressed: root.move(1)
>         Keys.onUpPressed: root.move(-root.columns)
>         Keys.onDownPressed: root.move(root.columns)
>         Keys.onReturnPressed: root.press(root.current)
>         Keys.onPressed: event => {
>             const index = Actions.list.findIndex(a => a.key === event.text.toLowerCase());
>             if (index >= 0 && !event.isAutoRepeat)
>                 root.press(index);
>         }
>
>         // Dim the desktop; a click outside the tiles closes the menu
>         Rectangle {
>             anchors.fill: parent
>             color: Theme.scrim
>         }
>         MouseArea {
>             anchors.fill: parent
>             onClicked: root.close()
>         }
>
>         Column {
>             anchors.centerIn: parent
>             spacing: 48
>
>             // The heading: always 80 px high, so the tiles never jump
>             Item {
>                 anchors.horizontalCenter: parent.horizontalCenter
>                 width: 552
>                 height: 80
>
>                 Text {
>                     anchors.top: parent.top
>                     anchors.horizontalCenter: parent.horizontalCenter
>                     text: root.armed >= 0 ? Actions.list[root.armed].ask : ""
>                     color: Theme.text
>                     font.family: Theme.fontText
>                     font.pixelSize: Theme.sizeDisplay
>                     font.weight: Font.DemiBold
>                 }
>
>                 Text {
>                     anchors.bottom: parent.bottom
>                     anchors.horizontalCenter: parent.horizontalCenter
>                     text: root.armed >= 0 ? "Press %1 again to go ahead".arg(Actions.list[root.armed].key.toUpperCase()) : root.uptime()
>                     color: Theme.textMuted
>                     font.family: Theme.fontText
>                     font.pixelSize: Theme.sizeTitle
>                     font.weight: Font.DemiBold
>                 }
>             }
>
>             Grid {
>                 anchors.horizontalCenter: parent.horizontalCenter
>                 columns: root.columns
>                 spacing: 24
>
>                 Repeater {
>                     model: Actions.list
>
>                     Tile {
>                         required property var modelData
>                         required property int index
>                         glyph: modelData.glyph
>                         label: modelData.label
>                         hotkey: modelData.key
>                         active: root.current === index
>                         armed: root.armed === index
>                         timeLeft: content.timeLeft
>                         onHovered: root.select(index)
>                         onClicked: root.press(index)
>                     }
>                 }
>             }
>
>             Text {
>                 anchors.horizontalCenter: parent.horizontalCenter
>                 text: root.armed >= 0 ? "Esc to stay" : "Arrows to choose  ·  Enter to run  ·  Esc to close"
>                 color: Theme.textMuted
>                 font.family: Theme.fontText
>                 font.pixelSize: Theme.sizeBody
>                 font.weight: Font.Medium
>             }
>         }
>     }
> }
> ```

> [!success]- Toàn bộ Tile.qml để so (bấm để mở)
> ```qml
> import QtQuick
> import QtQuick.Shapes
> import qs.config
>
> Column {
>     id: root
>
>     // Properties
>     property string glyph: ""
>     property string label: ""
>     property string hotkey: ""
>     property bool active: false
>     property bool armed: false
>     property real timeLeft: 1   // 1.0 .. 0.0, how much of the ring is left
>
>     // Signals
>     signal hovered
>     signal clicked
>
>     // Styles
>     width: 120
>     spacing: 12
>
>     Rectangle {
>         id: button
>         anchors.horizontalCenter: parent.horizontalCenter
>         width: 104
>         height: 104
>         radius: root.active || root.armed ? Theme.radiusLg : width / 2
>         color: root.armed ? Theme.danger : root.active ? Theme.accent : Theme.surface
>
>         Behavior on radius {
>             NumberAnimation {
>                 duration: 120
>             }
>         }
>         Behavior on color {
>             ColorAnimation {
>                 duration: 120
>             }
>         }
>
>         Text {
>             anchors.centerIn: parent
>             text: root.glyph
>             color: root.armed ? Theme.dangerText : root.active ? Theme.accentText : Theme.text
>             font.family: Theme.fontIcon
>             font.pixelSize: 40
>         }
>
>         MouseArea {
>             anchors.fill: parent
>             hoverEnabled: true
>             cursorShape: Qt.PointingHandCursor
>             onEntered: root.hovered()
>             onClicked: root.clicked()
>         }
>
>         // The countdown: a line around the button, 4 px away from it
>         Shape {
>             anchors.centerIn: parent
>             width: 118
>             height: 118
>             visible: root.armed
>             preferredRendererType: Shape.CurveRenderer
>
>             ShapePath {
>                 strokeColor: Theme.danger
>                 strokeWidth: 3
>                 fillColor: "transparent"
>                 capStyle: ShapePath.RoundCap
>                 trim.end: root.timeLeft
>
>                 // A rounded square, drawn clockwise from the top centre
>                 PathSvg {
>                     path: "M 59 1.5 H 83 A 33.5 33.5 0 0 1 116.5 35 V 83 A 33.5 33.5 0 0 1 83 116.5 H 35 A 33.5 33.5 0 0 1 1.5 83 V 35 A 33.5 33.5 0 0 1 35 1.5 Z"
>                 }
>             }
>         }
>     }
>
>     Column {
>         anchors.horizontalCenter: parent.horizontalCenter
>         spacing: 6
>
>         Text {
>             anchors.horizontalCenter: parent.horizontalCenter
>             text: root.label
>             color: Theme.text
>             font.family: Theme.fontText
>             font.pixelSize: Theme.sizeTitle
>             font.weight: Font.DemiBold
>         }
>
>         // The key cap
>         Rectangle {
>             anchors.horizontalCenter: parent.horizontalCenter
>             width: 26
>             height: 26
>             radius: 7
>             color: Theme.surface
>             border.width: 1
>             border.color: Theme.divider
>
>             Text {
>                 anchors.centerIn: parent
>                 text: root.hotkey.toUpperCase()
>                 color: Theme.text
>                 font.family: Theme.fontText
>                 font.pixelSize: Theme.sizeBody
>                 font.weight: Font.Medium
>             }
>         }
>     }
> }
> ```

---

## Phần F. Dùng thật

Phần này đụng tới repo `dotfiles-hyprland`. Bản cũ vẫn được giữ làm dự phòng.

- [ ] **Bước 17. Bật lệnh thật.** Lưu hết việc đang làm. Đổi `dryRun` thành `false`. Mở bảng, chọn **Lock** (an toàn nhất): màn hình khoá hiện ra, không dính hình của bảng. Từ giờ bấm `s` **hai lần** khi bảng đang mở là tắt máy thật.

- [ ] **Bước 18. Đổi SUPER+Esc.** Phím này chạy `dotfiles-hyprland/bin/power-menu`. Thêm ngay dưới dòng `set -euo pipefail`:
  ```bash
  # orbit shows the menu; the old panel below is the fallback when orbit is not running
  if qs ipc -p "$HOME/Documents/personal/orbit/src" call power toggle >/dev/null 2>&1; then
      exit 0
  fi
  ```
  Bấm SUPER+Esc: bảng **của bạn** hiện ra (các ô hình tròn). Nút nguồn trên Waybar và trong Settings cũng dùng script này nên đổi theo.

- [ ] **Bước 19. Thử dự phòng.** Tắt orbit (Ctrl+C ở terminal 1) rồi bấm SUPER+Esc: bảng **cũ** hiện ra. Bấm Esc để đóng, rồi chạy lại `qs -p ~/Documents/personal/orbit/src`.

- [ ] **Bước 20. Chạy orbit khi đăng nhập.** Trong `dotfiles-hyprland/dotfiles/.config/hypr/conf/autostart.lua`, dưới dòng `waybar-launch` đầu tiên, thêm:
  ```lua
  -- orbit: my own shell (power menu, control panel); log: qs log -p ~/Documents/personal/orbit/src
  hl.exec_cmd("qs -n -p ~/Documents/personal/orbit/src")
  ```
  `-n`: nếu orbit đang chạy rồi thì không mở thêm. Có hiệu lực từ lần đăng nhập sau.

> [!warning] Từ giờ orbit chạy sẵn
> Đừng mở thêm bằng `qs -p …` ở terminal, vì hai bản cùng chạy thì không biết lệnh IPC vào bản nào. Sửa code rồi lưu thì bản đang chạy tự cập nhật. Muốn xem lỗi: `qs log -f -p ~/Documents/personal/orbit/src`.

Dùng ổn vài ngày thì gỡ bản cũ (`quickshell/power`) khỏi dotfiles.

---

## Bài tập

- [ ] **Bài tập 1. Home và End.**
  - **Đề.** Khi bảng đang mở, phím Home nhảy tới ô đầu, phím End nhảy tới ô cuối.
  - **Bạn cần biết.** Không có `Keys.onHomePressed`. Dùng `Keys.onPressed` và so `event.key` với `Qt.Key_Home`, `Qt.Key_End`, như phím M ở bài 8. Một phần tử chỉ có **một** `Keys.onPressed`, nên viết thêm vào cái đã có.
  - **Kết quả đúng.** Bấm End: ô BIOS sáng. Bấm Home: ô Lock sáng. Các phím chữ vẫn chạy.

> [!tip]- Gợi ý (bấm để mở)
> Ô cuối có số thứ tự `Actions.list.length - 1`. Dùng `root.select(...)` thay vì gán `root.current`, để câu hỏi đang chờ (nếu có) được huỷ.

> [!success]- Đáp án (bấm để mở)
> Thêm vào đầu hàm trong `Keys.onPressed`:
> ```qml
> if (event.key === Qt.Key_Home)
>     root.select(0);
> else if (event.key === Qt.Key_End)
>     root.select(Actions.list.length - 1);
> ```

- [ ] **Bài tập 2. Tiếng công tắc.**
  - **Đề.** Bật hoặc tắt công tắc Wi-Fi và Mute trong bảng điều khiển thì có tiếng "tạch".
  - **Bạn cần biết.** Lấy file: `cp ~/Documents/personal/lucid/support/sounds/kenney/toggle_001.ogg ~/Documents/personal/orbit/src/assets/sounds/toggle.oga` (cùng định dạng, chỉ khác đuôi). `Toggle.qml` nằm trong `components/`, chỉ lo vẽ, nên **không** gọi `Sound` ở đó.
  - **Kết quả đúng.** Bấm công tắc nào cũng có một tiếng. `Toggle.qml` không đổi dòng nào.

> [!tip]- Gợi ý (bấm để mở)
> Nơi nghe signal `toggle` là `ControlPanel.qml`. Một handler chạy được nhiều lệnh nếu đặt trong `{ }`.

> [!success]- Đáp án (bấm để mở)
> Trong `ControlPanel.qml` (đã có sẵn `import qs.services`):
> ```qml
> onToggle: m => {
>     Audio.setMuted(m);
>     Sound.play("toggle");
> }
> ```
> ```qml
> onToggle: c => {
>     Network.setWifi(c);
>     Sound.play("toggle");
> }
> ```

---

## Câu hỏi

Trả lời ngắn, bằng lời của bạn, ngay dưới mỗi câu.

1. **Vì sao đổi hình nền thì màu tự đổi?** Kể lần lượt từ lúc file `colors.rasi` được ghi lại đến lúc ô đổi màu.
   - *Gợi ý:* `watchChanges`, `reload`, rồi `file.text()` nằm ở đâu?

2. **Vì sao không chạy lệnh ngay trong `run`?** Chuyện gì có thể xảy ra với Lock hoặc Suspend?
   - *Gợi ý:* bảng cần 120 ms để mờ hết.

3. **Đang hỏi "Shut down now?" mà bấm mũi tên thì câu hỏi biến mất. Hàm nào làm việc đó?**
   - *Gợi ý:* `move` gọi hàm nào, hàm đó gọi tiếp hàm nào?

---

## Tự kiểm tra

- [ ] SUPER+Esc mở bảng trên màn hình đang dùng, bấm lần nữa thì đóng
- [ ] Mũi tên, Enter, phím chữ, chuột và Esc đều chạy
- [ ] Logout, Reboot, Shutdown, BIOS phải bấm hai lần; chờ 4 giây thì tự huỷ
- [ ] Esc lúc đang hỏi chỉ huỷ câu hỏi, Esc lần nữa mới đóng bảng
- [ ] Có tiếng khi bấm mũi tên và khi hỏi lại, rê chuột thì im
- [ ] Lock khoá màn hình sau khi bảng đã mờ hết
- [ ] Tắt orbit thì SUPER+Esc mở bản cũ
- [ ] Đổi hình nền thì màu của bảng đổi theo

---

## Ghi chú của bạn
