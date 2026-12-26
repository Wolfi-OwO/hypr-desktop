// The volume and brightness bar at the bottom centre, shown by the hardware keys
// (hyprland.lua calls `qs ipc call osd volume|brightness` after changing the
// value). Keys only, like Windows: dragging a slider already shows the value.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import QtQuick

Scope {
    id: osd

    property string kind: "volume"
    property bool shown: false
    property int brightness: 0

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [osd.sink] }
    readonly property bool muted: kind === "volume" && (sink?.audio?.muted ?? false)
    readonly property int value: kind === "volume" ? Math.round((sink?.audio?.volume ?? 0) * 100) : brightness

    readonly property string icon: kind === "brightness" ? (value > 66 ? "󰃠" : value > 33 ? "󰃟" : "󰃞")
        : muted ? "󰝟" : value > 66 ? "󰕾" : value > 0 ? "󰖀" : "󰕿"
    readonly property color accent: muted ? Theme.surface2 : kind === "brightness" ? Theme.yellow : Theme.blue

    function show(what) {
        kind = what;
        shown = true;
        hide.restart();
    }

    // -e4 is the curve the keys step on, so one press is exactly 5 here.
    Process {
        id: read
        command: ["brightnessctl", "-e4", "-m", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                osd.brightness = parseInt(text.split(",")[3]) || 0;
                osd.show("brightness");
            }
        }
    }
    IpcHandler {
        target: "osd"
        function volume(): void { osd.show("volume") }
        function brightness(): void { read.running = true }
    }
    Timer { id: hide; interval: 1400; onTriggered: osd.shown = false }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: card.opacity > 0
            color: "transparent"
            anchors.bottom: true
            margins.bottom: 56
            implicitWidth: 320
            implicitHeight: 64
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-osd"
            mask: Region {}   // click-through

            Rectangle {
                id: card
                width: parent.width
                height: 52
                y: osd.shown ? 4 : 12
                radius: 16
                color: Theme.base
                border.width: 1
                border.color: Theme.surface0
                opacity: osd.shown ? 1 : 0
                // quick in, a little slower out
                Behavior on opacity { NumberAnimation { duration: osd.shown ? 120 : 220; easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                Text {
                    anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
                    width: 24
                    horizontalAlignment: Text.AlignHCenter
                    text: osd.icon
                    font.family: "FiraCode Nerd Font"; font.pixelSize: 21
                    color: osd.accent
                }
                Rectangle {
                    id: track
                    anchors { left: parent.left; leftMargin: 56; right: parent.right; rightMargin: 76; verticalCenter: parent.verticalCenter }
                    height: 8; radius: 4
                    color: Theme.surface0
                    Rectangle {
                        height: parent.height; radius: 4
                        width: Math.max(osd.value > 0 ? height : 0, track.width * Math.min(100, osd.value) / 100)
                        color: osd.accent
                        Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                    }
                }
                Text {
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    text: osd.muted ? "Stumm" : osd.value + " %"
                    font.family: "Adwaita Sans"; font.pixelSize: 14
                    font.features: { "tnum": 1 }
                    color: Theme.text
                }
            }
        }
    }
}
