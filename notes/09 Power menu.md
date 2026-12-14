---
bài: 9
học: FileView, cửa sổ phủ màn hình, chạy lệnh sau hiệu ứng
trạng thái: chưa làm
---

# Bài 9: Power menu thật

← [[08 Phím tắt và hiệu ứng|Bài 8]] · [[00 Kế hoạch|Kế hoạch]] · Bài sau: [[10 Thanh trạng thái|Bài 10]]

> [!abstract] Mục tiêu
> Tự viết lại power menu bạn đang dùng (SUPER+Esc): 8 ô, 4 cột, phủ kín màn hình. Cuối bài, phím SUPER+Esc mở bản của bạn.

Đây là bài tổng kết, phần lớn là thứ đã học. Chỉ có hai khái niệm mới: `FileView` (Phần A) và cửa sổ phủ màn hình (Phần C).

Thư mục sau bài này:
```
src/
├── config/Theme.qml             ← sửa: màu lấy từ hình nền
└── modules/power/
    ├── Actions.qml              ← sửa: 8 việc, lệnh thật
    ├── Tile.qml                 ← mới: một ô
    ├── PowerMenu.qml            ← mới: cửa sổ
    └── PowerPanel.qml           ← xoá (bài 5, git vẫn giữ)
```

> [!danger] Lệnh thật: Shutdown, Reboot…
> Từ Bước 3, `Actions.qml` chứa lệnh **thật**. Cờ `dryRun: true` ở Bước 5 giúp bảng chỉ hiện thông báo chứ không chạy lệnh. Giữ cờ này đến Bước 10.

---

## Phần A. Màu theo hình nền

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
      readonly property color bg:         root.pick("bg", "#1e1e2e")
      readonly property color surface:    root.pick("surface", "#313244")
      readonly property color text:       root.pick("text", "white")
      readonly property color textMuted:  root.pick("text-muted", "gray")
      readonly property color accent:     root.pick("primary", "hotpink")
      readonly property color accentText: root.pick("on-primary", "#1e1e2e")

      // Sizes
      readonly property int sizeClock:    48
      readonly property int sizeSmall:    16
      readonly property int sizeBar:      13

      // Styles
      readonly property int radius:       16
      readonly property string fontIcon:  "FiraCode Nerd Font"

      // Find the line "name: #rrggbb" in the file and return its color.
      function pick(name: string, fallback: string): string {
          const found = file.text().match(new RegExp("^\\s*" + name + ":\\s*(#[0-9a-fA-F]{6})", "m"));
          return found ? found[1] : fallback;
      }

      FileView {
          id: file
          path: Quickshell.env("HOME") + "/.config/rofi/colors.rasi"
          blockLoading: true          // read the file before the first frame
          watchChanges: true          // tell us when the file changes...
          onFileChanged: file.reload()  // ...then read it again
      }
  }
  ```
  `file.text()` nằm trong binding, nên khi file được đọc lại thì mọi màu tự tính lại. Lưu: bảng điều khiển đổi sang màu của hình nền.

- [ ] **Bước 2. Chữ trên nền màu nhấn.** Màu nhấn giờ là màu nhạt, chữ sáng nằm trên đó sẽ khó đọc. `accentText` là màu chữ dành riêng cho nền màu nhấn.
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
      readonly property var list: [
          { label: "Lock",       glyph: "\uf023", key: "l", cmd: ["loginctl", "lock-session"] },
          { label: "Suspend",    glyph: "\uf186", key: "u", cmd: [root.bin + "sleep-now"] },
          { label: "Hibernate",  glyph: "\uf2dc", key: "h", cmd: ["systemctl", "hibernate"] },
          { label: "Shutdown",   glyph: "\uf011", key: "s", cmd: ["systemctl", "poweroff"] },
          { label: "Force quit", glyph: "\uf05e", key: "f", cmd: [root.bin + "force-quit"] },
          { label: "Logout",     glyph: "\uf2f5", key: "e", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
          { label: "Reboot",     glyph: "\uf01e", key: "r", cmd: ["systemctl", "reboot"] },
          { label: "BIOS",       glyph: "\uf2db", key: "b", cmd: ["systemctl", "reboot", "--firmware-setup"] }
      ]
  }
  ```
  `"\uf023"` là mã của một biểu tượng trong font FiraCode Nerd Font. Viết bằng mã thì không bị mất ký tự khi copy.

- [ ] **Bước 4. Component `Tile`.** Tạo `modules/power/Tile.qml`. Nó chỉ dùng cho power menu nên nằm ở đây, không nằm trong `components/`. **Bạn tự viết**, giống `Button` ở bài 4:
  - Gốc là `Rectangle`, `id: root`, cỡ 220 × 150, bo góc `Theme.radius`.
  - Property: `glyph`, `label`, `hotkey` (đều là `string`, mặc định `""`) và `active` (`bool`, mặc định `false`).
  - Signal: `hovered` và `clicked`.
  - Màu nền: `Qt.alpha(Theme.surface, root.active ? 0.95 : 0.6)`. `Qt.alpha(màu, độ đậm)` giống `rgba()` trong CSS.
  - Viền: `border.width` là 2 khi `active`, ngược lại là 0; `border.color: Theme.accent`.
  - Giữa ô là một `Column` (`spacing: 16`): biểu tượng (`font.family: Theme.fontIcon`, cỡ 44, màu `accent` khi `active`), bên dưới là `label`.
  - Góc trên phải: `hotkey` viết hoa (`root.hotkey.toUpperCase()`), cỡ 12, màu `textMuted`.
  - Một `MouseArea` phủ kín, có `hoverEnabled: true`: `onEntered` phát `hovered`, `onClicked` phát `clicked`.

> [!success]- Đáp án Tile.qml (bấm để mở)
> ```qml
> import QtQuick
> import qs.config
>
> Rectangle {
>     id: root
>
>     // Properties
>     property string glyph: ""
>     property string label: ""
>     property string hotkey: ""
>     property bool active: false
>
>     // Signals
>     signal hovered
>     signal clicked
>
>     // Styles
>     implicitWidth: 220
>     implicitHeight: 150
>     radius: Theme.radius
>     color: Qt.alpha(Theme.surface, root.active ? 0.95 : 0.6)
>     border.width: root.active ? 2 : 0
>     border.color: Theme.accent
>
>     Column {
>         anchors.centerIn: parent
>         spacing: 16
>
>         Text {
>             anchors.horizontalCenter: parent.horizontalCenter
>             text: root.glyph
>             color: root.active ? Theme.accent : Theme.text
>             font.family: Theme.fontIcon
>             font.pixelSize: 44
>         }
>
>         Text {
>             anchors.horizontalCenter: parent.horizontalCenter
>             text: root.label
>             color: Theme.text
>             font.pixelSize: Theme.sizeSmall
>         }
>     }
>
>     Text {
>         anchors.top: parent.top
>         anchors.right: parent.right
>         anchors.margins: 12
>         text: root.hotkey.toUpperCase()
>         color: Theme.textMuted
>         font.pixelSize: 12
>     }
>
>     MouseArea {
>         anchors.fill: parent
>         hoverEnabled: true
>         cursorShape: Qt.PointingHandCursor
>         onEntered: root.hovered()
>         onClicked: root.clicked()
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
          color: "#40000000"
      }
      MouseArea {
          anchors.fill: parent
          onClicked: root.close()
      }

      // The tiles
      Grid {
          anchors.centerIn: parent
          columns: root.columns
          spacing: 14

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
  }
  ```
  Rồi sửa dòng `visible` của cửa sổ để bảng mờ dần khi ẩn (cái bẫy ở Bước 8 bài 8): `visible: root.shown || content.opacity > 0`.

  `#40000000` là màu đen trong suốt: hai số đầu (`40`) là độ đậm.

- [ ] **Bước 7. Nối vào shell.** Trong `shell.qml`:
  - thêm `PowerMenu { id: power }`;
  - thêm một `IpcHandler` thứ hai, `target: "power"`, có hàm `toggle` gọi `power.toggle()`;
  - trong `ControlPanel.qml`, đổi `shown` mặc định thành `false`, để bảng điều khiển không tự hiện khi shell chạy.

  Lưu, rồi gọi:
  ```
  qs ipc -p ~/Documents/personal/orbit/src call power toggle
  ```
  8 ô hiện ở giữa màn hình. Rê chuột thì ô đó sáng lên. Esc hoặc bấm ra ngoài thì đóng.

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

> [!success]- Toàn bộ PowerMenu.qml để so (bấm để mở)
> ```qml
> import QtQuick
> import Quickshell
> import Quickshell.Wayland
> import Quickshell.Hyprland
> import qs.config
> import qs.modules.power // own folder: makes qmlls see Actions as a singleton
>
> PanelWindow {
>     id: root
>
>     // Properties
>     property bool shown: false
>     property int current: 0             // index of the highlighted tile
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
>     function move(step: int): void {
>         const count = Actions.list.length;
>         root.current = (root.current + step + count) % count;
>     }
>
>     function run(index: int): void {
>         if (!root.shown)
>             return;
>         root.chosen = index;
>         root.close();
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
>         anchors.fill: parent
>         opacity: root.shown ? 1 : 0
>         Behavior on opacity {
>             NumberAnimation {
>                 duration: 120
>             }
>         }
>
>         focus: true
>         Keys.onEscapePressed: root.close()
>         Keys.onLeftPressed: root.move(-1)
>         Keys.onRightPressed: root.move(1)
>         Keys.onUpPressed: root.move(-root.columns)
>         Keys.onDownPressed: root.move(root.columns)
>         Keys.onReturnPressed: root.run(root.current)
>         Keys.onPressed: event => {
>             const index = Actions.list.findIndex(a => a.key === event.text.toLowerCase());
>             if (index >= 0)
>                 root.run(index);
>         }
>
>         Rectangle {
>             anchors.fill: parent
>             color: "#40000000"
>         }
>
>         MouseArea {
>             anchors.fill: parent
>             onClicked: root.close()
>         }
>
>         Grid {
>             anchors.centerIn: parent
>             columns: root.columns
>             spacing: 14
>
>             Repeater {
>                 model: Actions.list
>
>                 Tile {
>                     required property var modelData
>                     required property int index
>                     glyph: modelData.glyph
>                     label: modelData.label
>                     hotkey: modelData.key
>                     active: root.current === index
>                     onHovered: root.current = index
>                     onClicked: root.run(index)
>                 }
>             }
>         }
>     }
> }
> ```

---

## Phần D. Dùng thật

Phần này đụng tới repo `dotfiles-hyprland`. Bản cũ vẫn được giữ làm dự phòng.

- [ ] **Bước 10. Bật lệnh thật.** Lưu hết việc đang làm. Đổi `dryRun` thành `false`. Mở bảng, chọn **Lock** (an toàn nhất): màn hình khoá hiện ra, không dính hình của bảng. Từ giờ bấm `s` khi bảng đang mở là **tắt máy ngay**.

- [ ] **Bước 11. Đổi SUPER+Esc.** Phím này chạy `dotfiles-hyprland/bin/power-menu`. Thêm ngay dưới dòng `set -euo pipefail`:
  ```bash
  # orbit shows the menu; the old panel below is the fallback when orbit is not running
  if qs ipc -p "$HOME/Documents/personal/orbit/src" call power toggle >/dev/null 2>&1; then
      exit 0
  fi
  ```
  Bấm SUPER+Esc: bảng **của bạn** hiện ra (góc bo tròn hơn bản cũ). Nút nguồn trên Waybar và trong Settings cũng dùng script này nên đổi theo.

- [ ] **Bước 12. Thử dự phòng.** Tắt orbit (Ctrl+C ở terminal 1) rồi bấm SUPER+Esc: bảng **cũ** hiện ra. Bấm Esc để đóng, rồi chạy lại `qs -p ~/Documents/personal/orbit/src`.

- [ ] **Bước 13. Chạy orbit khi đăng nhập.** Trong `dotfiles-hyprland/dotfiles/.config/hypr/conf/autostart.lua`, dưới dòng `waybar-launch` đầu tiên, thêm:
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
> Ô cuối có số thứ tự `Actions.list.length - 1`.

> [!success]- Đáp án (bấm để mở)
> Thêm vào đầu hàm trong `Keys.onPressed`:
> ```qml
> if (event.key === Qt.Key_Home)
>     root.current = 0;
> else if (event.key === Qt.Key_End)
>     root.current = Actions.list.length - 1;
> ```

---

## Câu hỏi

Trả lời ngắn, bằng lời của bạn, ngay dưới mỗi câu.

1. **Vì sao đổi hình nền thì màu tự đổi?** Kể lần lượt từ lúc file `colors.rasi` được ghi lại đến lúc ô đổi màu.
   - *Gợi ý:* `watchChanges`, `reload`, rồi `file.text()` nằm ở đâu?

2. **Vì sao không chạy lệnh ngay trong `run`?** Chuyện gì có thể xảy ra với Lock hoặc Suspend?
   - *Gợi ý:* bảng cần 120 ms để mờ hết.

3. **Vì sao `Tile.qml` nằm trong `modules/power/` mà không nằm trong `components/`?**
   - *Gợi ý:* so với `Toggle`, dùng ở cả hàng Mute lẫn hàng Wi-Fi.

---

## Tự kiểm tra

- [ ] SUPER+Esc mở bảng trên màn hình đang dùng, bấm lần nữa thì đóng
- [ ] Mũi tên, Enter, phím chữ, chuột và Esc đều chạy
- [ ] Lock khoá màn hình sau khi bảng đã mờ hết
- [ ] Tắt orbit thì SUPER+Esc mở bản cũ
- [ ] Đổi hình nền thì màu của bảng đổi theo

---

## Ghi chú của bạn

