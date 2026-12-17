pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property date now: clock.date

    SystemClock {
        id: clock

        precision: SystemClock.Minutes  // wake up once a minute, not every second.
    }
}
