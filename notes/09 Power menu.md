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
orbit/install.sh                 ← mới: bộ cài
orbit/hyprland.lua               ← mới: phím và luật blur của orbit
orbit/orbit.service              ← mới: tự chạy khi đăng nhập
src/
├── assets/sounds/               ← mới: file âm thanh
├── config/Theme.qml             ← sửa: màu lấy từ hình nền, font mới
├── config/Config.qml            ← mới: đường dẫn và công tắc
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

- [x] **Bước 6. Nội dung.** Thay dòng comment `Step 6` bằng:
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

- [x] **Bước 7. Nối vào shell.** Trong `shell.qml`:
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
  3. Trong `move`, thay **cả dòng** `root.current = (…) % count;` bằng `root.select((root.current + step + count) % count);`. Không giữ `root.current =` ở đầu: `select` tự gán `current` bên trong và không trả về gì.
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

## Phần F. Dùng thật và bộ cài

Cuối phần này, orbit cài được bằng một lệnh: `./install.sh` tự gắn SUPER+Esc, tự chạy khi đăng nhập, và gỡ được bằng `./install.sh --uninstall`. Power menu cũ của dotfiles đã bị xoá, orbit là power menu duy nhất.

- [x] **Bước 17. Bật lệnh thật.** Lưu hết việc đang làm. Trong `PowerMenu.qml`, đổi `dryRun` thành `false`. Mở bảng, chọn **Lock** (an toàn nhất): màn hình khoá hiện ra, không dính hình của bảng. Từ giờ bấm `s` **hai lần** khi bảng đang mở là tắt máy thật.

### Khái niệm: một chỗ cho mọi cấu hình

Đường dẫn và công tắc đang nằm rải rác: `Theme` tự ghép đường dẫn file màu, `Actions` tự ghép `~/.local/bin`, `PowerMenu` giữ `dryRun`, `Sound` giữ `enabled` và `volume`. Muốn đổi một thứ phải nhớ nó nằm ở file nào. `Config.qml` gom tất cả vào một singleton, giống `Theme.qml` gom màu. Web: giống file `config.ts` mà cả app import, thay vì mỗi component tự đọc `process.env`.

QML không tự đọc file `.env`. Biến môi trường cũng tuỳ vào nơi chạy orbit (terminal, Hyprland, systemd), nên chỉ dùng `Quickshell.env("HOME")`, thứ có ở mọi nơi.

- [x] **Bước 18. `Config.qml`.** Tạo `config/Config.qml`:
  ```qml
  pragma Singleton
  import QtQuick
  import Quickshell

  // Config: every path and switch of orbit in one place. Other files read Config.x
  // instead of building paths or keeping their own flags.
  Singleton {
      id: root

      readonly property string home: Quickshell.env("HOME")

      // qmlformat off
      // Paths
      readonly property string binDir:      root.home + "/.local/bin/"              // sleep-now, force-quit (dotfiles)
      readonly property string colorsFile:  root.home + "/.config/rofi/colors.rasi" // written by Matugen

      // Switches
      readonly property bool dryRun:        false   // true: the power menu only notifies, runs nothing
      readonly property bool sounds:        true
      readonly property real soundVolume:   0.5     // 0.0 .. 1.0, on top of the system volume
      // qmlformat on
  }
  ```
  Rồi cho từng file đọc từ đây:
  - `Theme.qml`: `path` của `FileView` thành `path: Config.colorsFile`. `Config` cùng thư mục `config/` nên không cần import.
  - `Actions.qml`: thêm `import qs.config`, rồi `bin` thành `readonly property string bin: Config.binDir`.
  - `PowerMenu.qml`: xoá dòng `readonly property bool dryRun`, và trong `onVisibleChanged` đổi `root.dryRun` thành `Config.dryRun`.
  - `Sound.qml`: thêm `import qs.config`, xoá hai property `enabled` và `volume`, đổi `!root.enabled` thành `!Config.sounds` và `root.volume` thành `Config.soundVolume`.

  Lưu: bảng vẫn mở được, có tiếng, màu vẫn theo hình nền. Thử đổi `sounds` thành `false`: mũi tên hết kêu. Đổi lại `true`.

### Khái niệm: cấu hình có tên

Quickshell tự tìm cấu hình trong `~/.config/quickshell/<tên>/`. Đặt orbit ở đó (bằng một liên kết tới `src/`) thì gọi bằng tên: `qs -c orbit` thay vì `qs -p ~/Documents/personal/orbit/src`. Mọi lệnh khác cũng vậy: `qs ipc -c orbit …`, `qs log -c orbit`. Liên kết chứ không chép, nên sửa code trong `src/` là orbit cập nhật ngay.

> [!warning] `-c` và `-p` không lẫn được
> Orbit chạy bằng `-c orbit` thì lệnh IPC cũng phải dùng `-c orbit`. Gọi bằng `-p …/src` sẽ báo không có bản nào đang chạy, vì Quickshell phân biệt theo đường dẫn.

### Khái niệm: nền và giao diện

Từ bài này máy bạn có hai lớp. **Nền** là `dotfiles-hyprland`: Hyprland, Waybar, các script trong `bin/`, chạy được một mình với giao diện tối giản. **Giao diện** là orbit, cài đè lên nền. Lớp nền không biết orbit là gì, chỉ chừa sẵn một chỗ: `hyprland.lua` nạp file `~/.config/orbit/hyprland.lua` **nếu nó có**. Orbit đặt phím và luật hiển thị của mình vào file đó. Gỡ orbit thì file biến mất, nền chạy lại như cũ.

Bộ cài chỉ tạo **liên kết** và **file mới của riêng orbit**, không sửa dòng nào trong file của người khác. Gặp chỗ đã có thứ khác, nó dừng lại chứ không ghi đè. Web: giống một plugin cài vào thư mục `plugins/` mà app tự quét, thay vì vá vào code của app.

Orbit tự khởi động bằng **systemd** (trình quản lý dịch vụ của Linux), giống `swaync`: chạy khi đăng nhập, tự bật lại nếu bị sập, tắt khi thoát phiên.

> [!note] Bộ cài đã được viết lại (2026-12-15, Claude làm, bạn review)
> Bước 19–20 dưới đây là bản đầu tiên, giữ lại để học. Bản đang dùng khác ở bốn chỗ:
> - `hyprland.lua` đổi thành `shell.lua`, nối vào Hyprland qua `~/.config/ricequark/shell.lua`, và gọi `hl.unbind("SUPER + Escape")` trước khi gán phím.
> - `install.sh` hỏi người dùng: **thêm vào** cấu hình Hyprland sẵn có (sao lưu, chèn một khối có dấu đánh dấu) hay **thay hẳn** bằng `ricequark/dotfiles`. `--uninstall` trả lại như cũ.
> - `sleep-now` và `force-quit` nằm trong `src/scripts/`; Force quit hỏi lại bằng ô của bảng, không dùng rofi.
> - Font Google Sans Flex nằm trong `src/assets/fonts/`, nạp bằng `FontLoader`.

- [x] **Bước 19. Ba file cho Hyprland, systemd và bộ cài.** Cả ba nằm ở **thư mục gốc** của orbit (cạnh `src/` và `notes/`, không nằm trong `src/`).
  1. `hyprland.lua`: phần của orbit trong cấu hình Hyprland.
     ```lua
     -- orbit's part of the Hyprland config. hyprland.lua loads it when it exists;
     -- orbit/install.sh links it to ~/.config/orbit/hyprland.lua.
     
     -- Power menu: SUPER+Escape opens it, again closes it
     hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs ipc -c orbit call power toggle"))
     
     -- Blur the desktop behind the power menu
     hl.layer_rule({ match = { namespace = "power-menu" }, blur = true })
     ```
     Luật blur cùng tên `power-menu` với `WlrLayershell.namespace` trong `PowerMenu.qml`.
  2. `orbit.service`: cách systemd chạy orbit.
     ```ini
     # orbit as a systemd user service: starts with the graphical session (Hyprland),
     # comes back by itself if it crashes. install.sh copies it to ~/.config/systemd/user/.
     # Log: journalctl --user -u orbit   (or: qs log -c orbit)
     [Unit]
     Description=orbit, my Quickshell desktop shell
     PartOf=graphical-session.target
     After=graphical-session.target
     ConditionEnvironment=WAYLAND_DISPLAY
     
     [Service]
     ExecStart=/usr/bin/qs -c orbit
     Restart=on-failure
     RestartSec=2
     
     [Install]
     WantedBy=graphical-session.target
     ```
     `PartOf` và `After`: chạy theo phiên Hyprland. `Restart=on-failure`: sập thì 2 giây sau tự bật lại. Không cần `-n`, vì systemd không bao giờ chạy hai bản của cùng một dịch vụ.
  3. `install.sh`: bộ cài.
     ```bash
     #!/usr/bin/env bash
     # install.sh: install orbit for this user, on top of the dotfiles-hyprland base.
     #   ./install.sh              check what orbit needs, then install or update it
     #   ./install.sh --uninstall  remove everything it installed
     # What it installs (nothing else is touched, and nothing is overwritten):
     #   ~/.config/quickshell/orbit      link to src/        -> `qs -c orbit` runs it
     #   ~/.config/orbit/hyprland.lua    link to hyprland.lua -> orbit's binds and layer rules
     #   ~/.config/systemd/user/orbit.service (a copy)        -> starts with every login
     # Safe to run again: it updates what is there.
     set -euo pipefail
     
     repo="$(cd "$(dirname "$0")" && pwd)"
     conf="${XDG_CONFIG_HOME:-$HOME/.config}"
     shell_link="$conf/quickshell/orbit"
     hypr_link="$conf/orbit/hyprland.lua"
     unit="$conf/systemd/user/orbit.service"
     hypr_main="$conf/hypr/hyprland.lua"
     
     # Link $1 -> $2, unless something else already sits at $1
     link() {
         if [ -L "$1" ] && [ "$(readlink -f "$1")" = "$(readlink -f "$2")" ]; then
             echo "  ok       $1"
         elif [ -e "$1" ] || [ -L "$1" ]; then
             echo "  stop     $1 exists and is not orbit's: move it away, then run again" >&2
             exit 1
         else
             mkdir -p "$(dirname "$1")"
             ln -s "$2" "$1"
             echo "  linked   $1"
         fi
     }
     
     # Reload Hyprland only when we run inside it
     reload_hyprland() {
         if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
             hyprctl reload >/dev/null && echo "  Hyprland reloaded"
         fi
     }
     
     if [ "${1:-}" = "--uninstall" ]; then
         echo "==> Removing orbit"
         systemctl --user disable --now orbit.service 2>/dev/null || true
         rm -f "$unit"
         systemctl --user daemon-reload
         for l in "$shell_link" "$hypr_link"; do
             if [ -L "$l" ]; then rm "$l"; echo "  removed  $l"; fi
         done
         reload_hyprland
         echo "Done. The source in $repo is left as it is."
         exit 0
     fi
     
     # ---- 1. What orbit needs: print the fix, install nothing ------------------------------
     missing=0
     ok()   { echo "  ok       $1"; }
     miss() { echo "  missing  $1  ->  $2"; missing=1; }
     need_cmd()    { if command -v "$1" >/dev/null; then ok "$1"; else miss "$1" "$2"; fi; }
     need_font()   { if fc-list -q "$1"; then ok "font $1"; else miss "font $1" "$2"; fi; }
     need_script() { if [ -x "$HOME/.local/bin/$1" ]; then ok "$HOME/.local/bin/$1"; else miss "$HOME/.local/bin/$1" "from dotfiles-hyprland/bin"; fi; }
     
     echo "==> What orbit needs"
     need_cmd qs        "sudo pacman -S quickshell"
     need_cmd pw-play   "sudo pacman -S pipewire-audio"
     need_cmd Hyprland  "sudo pacman -S hyprland"
     need_cmd matugen   "sudo pacman -S matugen"
     need_font "Google Sans Flex"   "copy GoogleSansFlex.ttf to ~/.local/share/fonts, then fc-cache -f"
     need_font "FiraCode Nerd Font" "sudo pacman -S ttf-firacode-nerd"
     need_script sleep-now
     need_script force-quit
     if [ "$missing" -ne 0 ]; then
         echo "Add what is missing, then run ./install.sh again."
         exit 1
     fi
     
     # ---- 2. Hyprland part: check it before Hyprland ever loads it -------------------------
     echo "==> Hyprland"
     if ! Hyprland --verify-config -c "$repo/hyprland.lua" >/dev/null 2>&1; then
         echo "  stop     hyprland.lua has an error: Hyprland --verify-config -c $repo/hyprland.lua" >&2
         exit 1
     fi
     link "$hypr_link" "$repo/hyprland.lua"
     if ! grep -qF "/.config/orbit/hyprland.lua" "$hypr_main" 2>/dev/null; then
         echo "  note     $hypr_main does not load orbit's file yet. Add before the end:"
         echo '             local ui = os.getenv("HOME") .. "/.config/orbit/hyprland.lua"'
         echo '             local u = io.open(ui)'
         echo '             if u then u:close(); pcall(dofile, ui) end'
     fi
     
     # ---- 3. The shell and its service ----------------------------------------------------
     echo "==> Shell"
     link "$shell_link" "$repo/src"
     mkdir -p "$(dirname "$unit")"
     cp "$repo/orbit.service" "$unit"
     systemctl --user daemon-reload
     systemctl --user enable orbit.service >/dev/null 2>&1
     qs kill -c orbit >/dev/null 2>&1 || true      # one started by hand would hold the IPC name
     systemctl --user restart orbit.service
     echo "  orbit.service enabled and running"
     
     reload_hyprland
     echo "Done: press SUPER+Escape. Remove with: ./install.sh --uninstall"
     ```
     Hàm `link` là trái tim của script: liên kết đã đúng thì báo `ok`, có thứ khác thì dừng, chưa có thì tạo. Nhờ vậy chạy lại bao nhiêu lần cũng được. `Hyprland --verify-config -c` kiểm tra file của orbit **trước** khi Hyprland nạp nó.

  Lưu cả ba, rồi kiểm tra trước khi chạy:
  ```
  cd ~/Documents/personal/orbit
  chmod +x install.sh
  shellcheck install.sh
  systemd-analyze --user verify orbit.service
  Hyprland --verify-config -c hyprland.lua
  ```
  Hai lệnh đầu không in gì là đúng. Lệnh cuối in `config ok`.

- [x] **Bước 20. Cài.**
  1. Tắt hết orbit đang chạy tay: bấm Ctrl+C ở terminal đang chạy `qs -p …` hoặc `qs -c orbit`. Kiểm tra bằng `qs list --all`: không còn bản nào có đường dẫn `orbit`.
  2. Chạy `./install.sh`. Thấy:
     - `==> What orbit needs`: mọi dòng là `ok`.
     - `==> Hyprland`: `linked …/.config/orbit/hyprland.lua`. Không có dòng `note`, vì nền đã có chỗ nạp file này.
     - `==> Shell`: `ok …/quickshell/orbit` (liên kết đã tạo ở lần cài trước), rồi `orbit.service enabled and running`.
     - `Hyprland reloaded` và `Done`.
  3. Bấm SUPER+Esc: bảng **của bạn** hiện ra. Bấm lần nữa thì đóng. Nút nguồn trên Waybar và trong Settings cũng mở bảng này.
  4. Chạy lại `./install.sh`: mọi dòng là `ok`, không tạo gì mới.
  5. Thử tự bật lại: `systemctl --user kill orbit` (giả làm orbit bị sập). Đợi 2 giây rồi bấm SUPER+Esc: bảng vẫn hiện.
  6. Trong nvim, gõ `:lsp restart`.

  Lần sau đăng nhập, orbit tự chạy. Gỡ hẳn: `./install.sh --uninstall`.

> [!warning] Từ giờ orbit chạy sẵn
> Đừng chạy thêm `qs -p …` hay `qs -c orbit` ở terminal: hai bản cùng giành phím và lệnh IPC. Sửa code rồi lưu thì bản đang chạy tự cập nhật. Xem lỗi: `qs log -f -c orbit` hoặc `journalctl --user -u orbit -f`. Khởi động lại: `systemctl --user restart orbit`.

---

## Bài tập

- [x] **Bài tập 1. Home và End.**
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

---

## Câu hỏi

Trả lời ngắn, bằng lời của bạn, ngay dưới mỗi câu.

1. **Vì sao đổi hình nền thì màu tự đổi?** Kể lần lượt từ lúc file `colors.rasi` được ghi lại đến lúc ô đổi màu.
   - *Gợi ý:* `watchChanges`, `reload`, rồi `file.text()` nằm ở đâu?
	   - Trả lời: Khi đổi hình nền thì màu tự đổi vì mutagen thực hiện lấy màu từ hình và ghi lại các mã màu vào config/color-rasi thì sau khi đổi màu mã màu luôn được cập nhật động trong hệ thống và trong Theme.qml đã khai báo FileView từ Quickshell.Io thực hiện đọc file từ hệ thống với sự kiện tự động triggered được khai báo rằng watchChanges: true với điều kiện kép mỗi lần file được tải lại thông qua id file.reload() để đọc lại giá trị một lần nữa
	   - Còn file.text() thì tôi vẫn chưa biết nó nằm ở đâu

2. **Vì sao không chạy lệnh ngay trong `run`?** Chuyện gì có thể xảy ra với Lock hoặc Suspend?
   - *Gợi ý:* bảng cần 120 ms để mờ hết.
	   - Trả lời: vẫn chưa rõ

3. **Đang hỏi "Shut down now?" mà bấm mũi tên thì câu hỏi biến mất. Hàm nào làm việc đó?**
   - *Gợi ý:* `move` gọi hàm nào, hàm đó gọi tiếp hàm nào?
	   - Trả lời: move() gọi select() và trong select() có gọi disarm() vì trong disarm() trả armed về giá trị -1 tương đương được khai báo là none và countdown.stop() animation ngắt hẳn duration 4 giây

---

## Tự kiểm tra

- [ ] SUPER+Esc mở bảng trên màn hình đang dùng, bấm lần nữa thì đóng
- [ ] Mũi tên, Enter, phím chữ, chuột và Esc đều chạy
- [ ] Logout, Reboot, Shutdown, BIOS phải bấm hai lần; chờ 4 giây thì tự huỷ
- [ ] Esc lúc đang hỏi chỉ huỷ câu hỏi, Esc lần nữa mới đóng bảng
- [ ] Có tiếng khi bấm mũi tên và khi hỏi lại, rê chuột thì im
- [ ] Lock khoá màn hình sau khi bảng đã mờ hết
- [ ] `./install.sh` chạy lại lần hai không lỗi, không đổi gì
- [ ] Orbit bị kill thì vài giây sau tự chạy lại
- [ ] `./install.sh --uninstall` gỡ sạch, Hyprland vẫn nạp được
- [ ] Tắt tiếng chỉ bằng một dòng trong `Config.qml`
- [ ] Đổi hình nền thì màu của bảng đổi theo

---

## Chấm bài (2026-12-15, đến Bước 16)

### Câu hỏi

**Câu 1. Đúng phần lớn, thiếu mắt xích cuối.** Đúng: Matugen ghi màu mới vào file (đường dẫn là `~/.config/rofi/colors.rasi`, và tên công cụ là Matugen, không phải "Mutagen"), `watchChanges` báo file đổi, `onFileChanged` gọi `file.reload()`. Phần còn thiếu là `file.text()` nằm ở đâu: nó nằm **trong hàm `pick`**, và `pick` được gọi ngay trong binding của từng màu (`bg: root.pick("bg", …)`). QML ghi nhớ binding nào đã đọc `file.text()`. Khi `reload()` làm nội dung file thay đổi, mọi binding đó tự tính lại, các màu đổi, và mọi chỗ dùng `Theme.accent`… cũng đổi theo. Chuỗi đầy đủ: file đổi → `fileChanged` → `reload()` → `text()` có nội dung mới → các binding gọi `pick` tính lại → màu mới hiện ra. Web: giống React render lại khi state đổi, chỉ khác là QML tự biết binding nào phụ thuộc vào gì.

**Câu 2. Chưa trả lời được, giải thích ở đây.** `execDetached` chạy lệnh **ngay lập tức**, không chờ gì. Nếu gọi nó trong `run`, lệnh bắt đầu khi bảng vẫn còn hiện và đang mờ dần trong 120 ms:
- **Lock:** màn hình khoá hiện lên trong lúc bảng vẫn còn. Power menu nằm ở lớp `Overlay` (cao nhất), nên có thể đè lên màn hình khoá, hoặc lọt vào ảnh nền mờ mà màn hình khoá chụp lại.
- **Suspend:** máy ngủ khi bảng mới mờ được một nửa. Lúc mở máy, cái bảng nửa trong suốt đó vẫn nằm trên màn hình.

Vì vậy `run` chỉ ghi nhớ ô được chọn (`chosen`) rồi đóng bảng. Đến khi bảng tắt hẳn (`visible` thành `false`), `onVisibleChanged` mới chạy lệnh. Web: giống chờ sự kiện `transitionend` rồi mới chuyển trang, thay vì chuyển trang ngay khi bấm.

**Câu 3. Đúng và đủ.** `move` → `select` → `disarm`: `armed` về `-1` và `countdown` dừng.

### Code cần sửa

1. **Phím End không chạy:** lại gõ nhầm `lenght` trong `Keys.onPressed`, đúng là `length`. Sai tên thì nhận `undefined`, phép trừ ra `NaN`, nên không ô nào sáng. Nhớ lỗi này: QML **không báo** khi đọc một thuộc tính không tồn tại.
2. **Chuột và Enter chưa chạy:** vẫn thiếu hai dòng của Bước 9: `onClicked: root.press(index)` trong `Tile` và `Keys.onReturnPressed: root.press(root.current)` trong `content`.
3. **Dòng nhắc ghi "Press s again"**: dùng `toUpperCase()` để khớp với chữ trên khung phím.
4. **Thiếu file giấy phép:** chưa có `assets/sounds/LICENSE` (Bước 13). Phải có file này trước khi commit, vì hai tiếng lấy từ Lucid theo giấy phép MIT.

Làm tốt: Bài tập 1 đặt đúng chỗ (trong `Keys.onPressed` đã có, không tạo cái thứ hai), vòng đếm ngược, tiêu đề, dòng nhắc tự viết và `Sound` đều đúng.

---

### Bước 17–20 (Claude làm nốt, 2026-12-15)

- **Lỗi trong `Config.qml` của bạn:** `binDir` thiếu dấu `/` cuối. `Actions` ghép `root.bin + "sleep-now"` nên thành `…/.local/binsleep-now`: Suspend và Force quit không chạy, mà không báo lỗi gì (`execDetached` không kiểm tra file có tồn tại không). Đã thêm `/` và ghi chú `ends with /` cạnh dòng đó.
- Dòng chú thích `// sleep now, force-quit` bị rớt xuống dòng riêng, đã đưa về cuối dòng `binDir`.
- `install.sh` cũ thay bằng bản mới; thêm `hyprland.lua` và `orbit.service`. Đã chạy cài: `orbit.service` enabled + active, SUPER+Esc trỏ tới orbit, chạy lại lần hai chỉ in `ok`.
- **Chưa thử:** Lock thật (Bước 17) và giả sập orbit (Bước 20, mục 5). Hai việc này đụng tới màn hình nên để bạn tự thử.

## Ghi chú của bạn
