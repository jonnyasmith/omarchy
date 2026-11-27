import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Writes "active" or "idle" to $XDG_RUNTIME_DIR/desktop-presence for
// ~/.ssh/1password/use-forwarded, which picks the 1Password agent whose approval
// dialog should appear: this desktop's while someone is using it, the forwarded
// one from a remote Herdr client once this desktop has gone idle.
//
// Its own IdleMonitor, not omarchy.idle's: that one is disabled whenever stay-
// awake is on (always, on a desktop that never sleeps), and it respects idle
// inhibitors. Here a playing video or stay-awake must not count as presence,
// so inhibitors are ignored.
Item {
  id: root

  // Injected by omarchy-shell (the service loader).
  property var shell: null

  // Seconds without keyboard or mouse input before this desktop counts as
  // unattended. Too short and git run by an agent while you read sends its
  // prompt away; too long and prompts stay here after you walk to the laptop.
  readonly property int idleSeconds: 120

  function write() {
    writer.command = ["sh", "-c",
      'd="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"; printf "%s\\n" "$1" > "$d/desktop-presence.tmp" && mv -f "$d/desktop-presence.tmp" "$d/desktop-presence"',
      "sh", monitor.isIdle ? "idle" : "active"]
    if (writer.running) pending = true
    else writer.running = true
  }

  property bool pending: false

  Component.onCompleted: write()

  IdleMonitor {
    id: monitor
    enabled: true
    timeout: root.idleSeconds
    respectInhibitors: false
    onIsIdleChanged: root.write()
  }

  Process {
    id: writer
    onExited: function() {
      if (root.pending) {
        root.pending = false
        Qt.callLater(root.write)
      }
    }
  }
}
