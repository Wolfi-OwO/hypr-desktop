//  The animation around the lock screen.
//
//  hyprlock's own fades stay off: they latched a desktop frame on the panel at
//  suspend (see the 2026-09-12 measurement). So the motion happens here, on an
//  ordinary overlay that shows the lock wallpaper. It is decoration only and
//  never what protects the session, which is why it takes no clicks. While fading in it swallows keys, nothing more.
//
//  ~/.local/bin/hypr-lock drives it:
//    cover true   fade the wallpaper in, then hyprlock starts over it (Super+L)
//    cover false  put it there at once, unseen behind the lock (idle, suspend)
//    open         hyprlock left: fade away
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

Scope {
    id: curtain

    readonly property real rest: 0.004
    property real amount: rest
    readonly property bool raised: pending || amount > rest
    // +1 while locking (content rises into place), -1 while leaving (it keeps rising)
    property int drift: 1
    property bool covered: false
    // Mapping two full-screen surfaces' textures blocks for ~100 ms. The window
    // is shown transparent first and the fade starts once frames are flowing.
    property bool pending: false
    // true while fading in for Super+L: keys are swallowed, so a password typed early cannot reach the app underneath.
    property bool animating: false
    property string artSource: artUrl
    readonly property string artUrl: "file://" + Quickshell.env("HOME") + "/.cache/hypr/lock-art.png"

    // The qs lock fades its own field out before unlocking; this one must not come back.
    property bool bareField: false

    function cover(animated) {
        bareField = false;
        openAnim.stop();
        covered = true;
        animating = animated;
        drift = 1;
        if (animated) { coverAnim.stop(); pending = true; amount = rest; }
        else { pending = false; coverAnim.stop(); amount = 1; }
        watchdog.restart();
    }

    function open() {
        if (!covered) return;
        covered = false;
        bareField = true;
        pending = false;
        animating = false;
        watchdog.stop();
        coverAnim.stop();
        drift = -1;
       
        openAnim.restart();
    }

    // Keeps the picture current so Super+L never waits for it to be drawn
    // (0.35 s). About a third of a second of one core per minute.
    SystemClock {
        precision: SystemClock.Minutes
        onDateChanged: draw.running = true
    }
    // Redraw, then load it here, ahead of time: decoding it at the key press
    // froze the fade for 100 ms.
    Process {
        id: draw
        command: [Quickshell.env("HOME") + "/.local/bin/hypr-lock-art"]
        onExited: { curtain.artSource = ""; curtain.artSource = curtain.artUrl; }
    }
    // hypr-appearance rewrites the lock colours a moment after the theme flips.
    Connections {
        target: Theme
        function onDarkChanged() { recolour.restart() }
    }
    Timer { id: recolour; interval: 1500; onTriggered: draw.running = true }

    IpcHandler {
        target: "lockfx"
        function cover(animated: bool): void { curtain.cover(animated) }
        function open(): void { curtain.open() }
        function bare(): void { curtain.bareField = true }
    }

    // If hypr-lock dies before it can call open, the wallpaper must not stay
    // over the desktop: whenever no hyprlock is running, leave.
    Timer {
        id: watchdog
        interval: 2000
        repeat: true
        onTriggered: probe.running = true
    }
    Process {
        id: probe
        command: ["sh", "-c", "pgrep -x hyprlock || pgrep -f 'quickshell-loc[k]'"]
        onExited: code => { if (code !== 0) curtain.open(); }
    }

    FrameAnimation {
        running: curtain.pending
        property int smooth: 0
        onRunningChanged: smooth = 0
        // two quick frames in a row mean the hitch is behind us (or give up after 15)
        onTriggered: {
            if (currentFrame > 1 && frameTime < 0.03) smooth++;
            if (smooth >= 2 || currentFrame > 15) { curtain.pending = false; coverAnim.restart(); }
        }
    }

    NumberAnimation {
        id: coverAnim
        target: curtain; property: "amount"
        to: 1; duration: 360; easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: openAnim
        target: curtain; property: "amount"
        to: curtain.rest; duration: 560; easing.type: Easing.InOutCubic
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: true
            color: "transparent"
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            // Bottom at rest: an overlay would sit on every fullscreen video and game
            WlrLayershell.layer: curtain.raised ? WlrLayer.Overlay : WlrLayer.Bottom
            WlrLayershell.namespace: "lock-curtain"
            WlrLayershell.keyboardFocus: curtain.animating ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region {}   // click-through

            Image {
                anchors.fill: parent
                opacity: curtain.amount
                fillMode: Image.PreserveAspectCrop
                source: "file://" + Quickshell.env("HOME") + "/.local/share/backgrounds/lock-"
                        + (Theme.dark ? "dark" : "light") + ".png"
            }
            // The same picture hyprlock shows, and its password field drawn to
            // match (600x100 physical px at 245 below centre), so nothing pops in.
            // It trails the wallpaper a little and drifts 18 px into place.
            Item {
                width: parent.width
                height: parent.height
                y: curtain.drift * (1 - curtain.amount) * 18
                opacity: Math.max(curtain.rest, (curtain.amount - 0.2) / 0.8)

                Image {
                    anchors.fill: parent
                    cache: false
                    source: curtain.artSource
                }
                Rectangle {
                    opacity: curtain.bareField ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                    width: 243; height: 43; radius: 10
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height / 2 + 98 - height / 2
                    color: Theme.dark ? "#b815111c" : "#b8ffffff"
                    border.width: 2
                    border.color: Theme.dark ? "#47fdf6fb" : "#59241c2e"
                    Text {
                        anchors.centerIn: parent
                        text: "Passwort"
                        font.family: "Adwaita Sans"
                        font.pixelSize: 14
                        color: Theme.dark ? "#d3c5dd" : "#55485f"
                    }
                }
            }
        }
    }
}
