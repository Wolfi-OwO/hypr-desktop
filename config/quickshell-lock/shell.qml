// The Super+L lock screen. Its own process (qs -p this folder), started by
// hypr-lock, which falls back to hyprlock if this never locks or dies before
// unlocking. hyprlock could not do this: it empties the field on Enter and
// cannot draw a spinner.
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import QtQuick
import QtQuick.Shapes

ShellRoot {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string run: Quickshell.env("XDG_RUNTIME_DIR")

    property string password: ""
    // typing -> checking -> (accepted -> leaving) | typing with an error
    property string phase: "typing"
    property string error: ""
    property bool accepted: false
    property int shake: 0
    property real started: 0

    // How long the spinner stays at least, even though PAM answers in ~80 ms.
    readonly property int holdRight: 550
    readonly property int holdWrong: 450

    function submit() {
        if (phase !== "typing" || password === "") return;
        error = "";
        phase = "checking";
        started = Date.now();
        if (!pam.start()) fallback();
    }
    // Leaving without the ok marker makes hypr-lock start hyprlock on the
    // still-locked session.
    function fallback() { Qt.exit(1); }

    PamContext {
        id: pam
        config: "hyprlock"
        onResponseRequiredChanged: if (responseRequired) respond(root.password)
        onCompleted: result => {
            root.accepted = result === PamResult.Success;
            verdict.interval = Math.max(1, (root.accepted ? root.holdRight : root.holdWrong) - (Date.now() - root.started));
            verdict.restart();
        }
        onError: root.fallback()
    }
    Timer {
        id: verdict
        onTriggered: {
            if (root.accepted) { root.phase = "accepted"; leave.restart(); return; }
            root.password = "";
            root.error = "Passwort ist falsch";
            root.phase = "typing";
            root.shake++;
            status.running = true;
        }
    }
    // Field becomes a circle, a checkmark draws, everything fades, then the session unlocks over the curtain, which
    // shows the same picture and dissolves it into the desktop.
    SequentialAnimation {
        id: leave
        PauseAnimation { duration: 750 }
        ScriptAction { script: { root.phase = "leaving"; place.running = true; } }
        PauseAnimation { duration: 260 }
        ScriptAction { script: done.running = true }
    }
    Process { id: place; command: ["sh", "-c", "q() { timeout 0.5 qs -c \"$HOME/.config/quickshell\" ipc call lockfx \"$@\"; }; q cover false"] }
    Process {
        id: done
        command: ["touch", root.run + "/qs-lock.ok"]
        onExited: { lock.locked = false; quit.start(); }
    }
    Timer { id: quit; interval: 120; onTriggered: Qt.quit() }

    // Colours and wallpaper: the block hypr-appearance already maintains.
    property var theme: ({})
    function css(v) {
        const m = v.match(/^rgba?\(([^)]*)\)$/);
        if (!m) return v;
        const p = m[1].split(",");
        if (p.length === 1) return "#" + p[0].trim();
        return Qt.rgba(p[0] / 255, p[1] / 255, p[2] / 255, p.length > 3 ? Number(p[3]) : 1);
    }
    FileView {
        path: root.home + "/.config/hypr/hyprlock.conf"
        blockLoading: true
        onLoaded: {
            const t = {};
            for (const line of text().split("\n")) {
                const m = line.match(/^\$(\w+)\s*=\s*(.+?)\s*$/);
                if (m) t[m[1]] = m[1] === "wallpaper" ? m[2] : root.css(m[2]);
            }
            root.theme = t;
        }
    }

    // The clock and avatar picture, redrawn each minute by the shell.
    property int artVersion: 0
    FileView {
        path: root.home + "/.cache/hypr/lock-art.png.key"
        watchChanges: true
        onFileChanged: root.artVersion++
    }

    property string info: ""
    property string battery: ""
    property string layout: "Deutsch"
    Process {
        id: status
        command: [root.home + "/.local/bin/hypr-lock-status"]
        stdout: StdioCollector {
            onStreamFinished: root.info = text.trim()
                .replace(/<span font_family="([^"]+)">([^<]*)<\/span>/g, '<font face="$1">$2</font>')
                .replace(/<span foreground="([^"]+)">/g, '<font color="$1">')
                .replace(/<\/span>/g, "</font>").replace(/\n/g, "<br>")
        }
    }
    Process {
        id: power
        command: [root.home + "/.local/bin/hypr-lock-battery"]
        stdout: StdioCollector { onStreamFinished: root.battery = text.trim() }
    }
    Process {
        id: keymap
        command: ["sh", "-c", "hyprctl devices -j | jq -r '[.keyboards[]|select(.main)][0].active_keymap // \"German\"'"]
        stdout: StdioCollector { onStreamFinished: root.layout = text.trim().replace(/^German.*/, "Deutsch") }
    }
    Timer { interval: 300; repeat: true; running: true; triggeredOnStart: true; onTriggered: status.running = true }
    Timer { interval: 3000; repeat: true; running: true; triggeredOnStart: true; onTriggered: { power.running = true; keymap.running = true; } }

    Process { id: locked; command: ["sh", "-c", "touch \"$XDG_RUNTIME_DIR/qs-lock.locked\"; timeout 0.5 qs -c \"$HOME/.config/quickshell\" ipc call lockfx bare"] }

    WlSessionLock {
        id: lock
        locked: true
        onSecureStateChanged: if (secure) locked.running = true

        WlSessionLockSurface {
            id: surface
            color: "black"

            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: root.theme.wallpaper ? "file://" + root.theme.wallpaper : ""
            }
            Image {
                anchors.fill: parent
                cache: false
                source: "file://" + root.home + "/.cache/hypr/lock-art.png?" + root.artVersion
            }

            Item {
                anchors.fill: parent
                opacity: root.phase === "leaving" ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

                Rectangle {
                    id: field
                    property real nudge: 0
                    readonly property bool done: root.phase === "accepted" || root.phase === "leaving"
                    width: done ? height : 243; height: 43; radius: done ? height / 2 : 10
                    Behavior on width { NumberAnimation { duration: 340; easing.type: Easing.InOutCubic } }
                    Behavior on radius { NumberAnimation { duration: 340; easing.type: Easing.InOutCubic } }
                    x: (parent.width - width) / 2 + nudge
                    y: parent.height / 2 + 98 - height / 2
                    color: root.theme.inner || "#c0241d2f"
                    border.width: 2
                    border.color: root.phase === "accepted" || root.phase === "leaving" ? root.theme.blue || "#5bcefa"
                                : root.error !== "" ? (root.theme.red || "#ff8fa8") : (root.theme.line || "#47fdf6fb")
                    Behavior on border.color { ColorAnimation { duration: 200 } }

                    SequentialAnimation {
                        id: wrong
                        NumberAnimation { target: field; property: "nudge"; to: -10; duration: 50; easing.type: Easing.OutQuad }
                        NumberAnimation { target: field; property: "nudge"; to: 8; duration: 80; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: field; property: "nudge"; to: -5; duration: 70; easing.type: Easing.InOutQuad }
                        NumberAnimation { target: field; property: "nudge"; to: 0; duration: 90; easing.type: Easing.OutQuad }
                    }
                    Connections { target: root; function onShakeChanged() { wrong.restart() } }

                    // Holds the real text (dead keys and compose work); never drawn.
                    TextInput {
                        id: input
                        opacity: 0
                        focus: true
                        echoMode: TextInput.Password
                        readOnly: root.phase !== "typing"
                        onTextChanged: if (root.password !== text) { root.password = text; if (text !== "") root.error = ""; }
                        onAccepted: root.submit()
                        Keys.onEscapePressed: if (!readOnly) clear()
                        Component.onCompleted: forceActiveFocus()
                        Connections {
                            target: root
                            function onPasswordChanged() { if (input.text !== root.password) input.text = root.password }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Passwort"
                        opacity: root.password === "" ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 120 } }
                        font.family: "Adwaita Sans"; font.pixelSize: 14
                        color: root.theme.subtext || "#d3c5dd"
                    }

                    // The dots stay while the password is checked. Room is kept
                    // on both sides so they stay centred beside the spinner.
                    Item {
                        anchors.fill: parent
                        anchors.leftMargin: 38; anchors.rightMargin: 38
                        clip: true
                        opacity: field.done ? 0 : root.phase === "typing" ? 1 : 0.6
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                        Row {
                            id: dots
                            spacing: 5
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.min((parent.width - width) / 2, parent.width - width)
                            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            Repeater {
                                model: root.password.length
                                Rectangle {
                                    width: 8; height: 8; radius: 4
                                    color: root.theme.text || "white"
                                    NumberAnimation on scale { from: 0.4; to: 1; duration: 140; easing.type: Easing.OutCubic }
                                }
                            }
                        }
                    }

                    // Drawn stroke by stroke once the circle has formed.
                    Shape {
                        id: check
                        anchors.centerIn: parent
                        width: 22; height: 22
                        preferredRendererType: Shape.CurveRenderer
                        property real drawn: 0
                        visible: drawn > 0
                        states: State { when: field.done; PropertyChanges { check.drawn: 1 } }
                        transitions: Transition {
                            to: "*"
                            SequentialAnimation {
                                PauseAnimation { duration: 240 }
                                NumberAnimation { property: "drawn"; duration: 280; easing.type: Easing.OutCubic }
                            }
                        }
                        ShapePath {
                            strokeColor: root.theme.blue || "#5bcefa"
                            strokeWidth: 3
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            startX: 4; startY: 11.5
                            PathLine {
                                x: 4 + 5 * Math.min(1, check.drawn / 0.35)
                                y: 11.5 + 5 * Math.min(1, check.drawn / 0.35)
                            }
                            PathLine {
                                x: check.drawn < 0.35 ? 4 + 5 * check.drawn / 0.35 : 9 + 9.5 * (check.drawn - 0.35) / 0.65
                                y: check.drawn < 0.35 ? 11.5 + 5 * check.drawn / 0.35 : 16.5 - 10.5 * (check.drawn - 0.35) / 0.65
                            }
                        }
                    }

                    Item {
                        id: spinner
                        width: 20; height: 20
                        anchors.right: parent.right; anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        readonly property bool shown: root.phase === "checking"
                        visible: opacity > 0
                        opacity: shown ? 1 : 0
                        scale: shown ? 1 : 0.6
                        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        RotationAnimator on rotation { from: 0; to: 360; duration: 750; loops: Animation.Infinite; running: spinner.visible }
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: root.theme.blue || "#5bcefa"
                                strokeWidth: 2.5
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                PathAngleArc {
                                    centerX: 10; centerY: 10; radiusX: 8; radiusY: 8
                                    startAngle: -90
                                    sweepAngle: 100
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height / 2 + 145 - 9
                    horizontalAlignment: Text.AlignHCenter
                    textFormat: Text.RichText
                    text: (root.error !== "" ? "<font color='" + root.theme.red + "'>" + root.error + "</font>" + (root.info ? "<br>" : "") : "") + root.info
                    font.family: "Adwaita Sans"; font.pixelSize: 14
                    color: root.theme.text || "white"
                }
            }

            Text {
                anchors { left: parent.left; bottom: parent.bottom; leftMargin: 28; bottomMargin: 24 }
                text: root.battery
                font.family: "FiraCode Nerd Font"; font.pixelSize: 14
                color: root.theme.subtext || "#d3c5dd"
            }
            Text {
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 28; bottomMargin: 24 }
                text: root.layout
                font.family: "Adwaita Sans"; font.pixelSize: 14
                color: root.theme.subtext || "#d3c5dd"
            }
        }
    }
}
