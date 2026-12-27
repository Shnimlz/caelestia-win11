pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.Plugins
import Caelestia.Scheme
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.components.status

StyledRect {
    id: root

    required property Item bar
    required property var popouts

    property color colour: Colours.palette.secondary
    readonly property alias items: iconRow

    readonly property int spacing: Tokens.spacing.small

    readonly property int activeCount: {
        const values = model.values;
        let count = 0;
        for (let i = 0; i < values.length; i++) {
            if (!rawCollapsed(values[i]))
                count++;
        }
        return count;
    }

    readonly property int firstPresent: {
        const values = model.values;
        for (let i = 0; i < values.length; i++)
            if (!collapsedAt(i))
                return i;
        return -1;
    }
    readonly property int lastPresent: {
        const values = model.values;
        for (let i = values.length - 1; i >= 0; i--)
            if (!collapsedAt(i))
                return i;
        return -1;
    }

    function rawCollapsed(entry: var): bool {
        if (!entry)
            return true;
        if (entry.id === "lockStatus")
            return !Hypr.capsLock && !Hypr.numLock;
        return false;
    }

    function collapsedAt(index: int): bool {
        const values = model.values;
        if (index < 0 || index >= values.length)
            return true;
        if (rawCollapsed(values[index]))
            return true;
        // Always keep volume (audio) visible outside on the taskbar
        if (values[index].id === "audio")
            return false;
        // Count how many non-collapsed items exist at or after `index`
        let remainingActive = 0;
        for (let i = index; i < values.length; i++) {
            if (!rawCollapsed(values[i]))
                remainingActive++;
        }
        // Show the last 4 active icons (e.g. network, bluetooth, audio, battery) in normal bar state
        return remainingActive > 4;
    }

    function iconAtLocalX(localX: real): Item {
        const direct = iconRow.childAt(localX, iconRow.height / 2);
        if (direct && direct.visible && direct.name)
            return direct;

        let best = null;
        let bestDist = Infinity;
        for (let i = 0; i < iconRow.children.length; i++) {
            const c = iconRow.children[i];
            if (!c || !c.visible || !c.name || c.width <= 0)
                continue;
            const center = c.x + c.width / 2;
            const d = Math.abs(localX - center);
            if (d < bestDist) {
                bestDist = d;
                best = c;
            }
        }
        return best;
    }

    color: mouse.containsMouse ? Colours.tPalette.surfaceContainerHigh : Colours.tPalette.surfaceContainer
    radius: Tokens.rounding.small

    Behavior on color {
        CAnim {}
    }

    clip: true
    implicitWidth: iconRow.implicitWidth + Tokens.padding.medium * 2
    implicitHeight: 36

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: event => {
            if (!root.popouts || !root.bar)
                return;
            const st = ShellState.forActive();
            if (st)
                st.utilities = false;

            const localX = mapToItem(iconRow, event.x, 0).x;
            const icon = root.iconAtLocalX(localX);
            if (icon && icon.name) {
                if (event.button === Qt.MiddleButton && icon.name === "audio") {
                    Audio.muted = !Audio.muted;
                    return;
                }
                if (root.popouts.hasCurrent && root.popouts.currentName === icon.name) {
                    root.popouts.hasCurrent = false;
                } else {
                    root.popouts.currentName = icon.name;
                    root.popouts.currentCenter = Qt.binding(() => icon.mapToItem(root.bar, icon.implicitWidth / 2, 0).x);
                    root.popouts.hasCurrent = true;
                }
            }
        }
    }

    RowLayout {
        id: iconRow

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.leftMargin: Tokens.padding.medium

        spacing: 0

        Repeater {
            model: ScriptModel {
                id: model

                values: {
                    const list = root.Config.bar.statusIcons.values
                        .filter(e => e.enabled)
                        .map(e => ({ id: String(e.id), enabled: true }));
                    const audioIdx = list.findIndex(e => e.id === "audio");
                    if (audioIdx < 0) {
                        // Guarantee volume icon is always present right before battery (or at the end)
                        const battIdx = list.findIndex(e => e.id === "battery");
                        const entry = { id: "audio", enabled: true };
                        if (battIdx >= 0)
                            list.splice(battIdx, 0, entry);
                        else
                            list.push(entry);
                    }
                    return list;
                }
            }

            DelegateChooser {
                role: "id"

                DelegateChoice {
                    roleValue: "lockStatus"
                    delegate: EntryWrapper {
                        LockStatus {
                            colour: root.colour
                            parentSpacing: root.spacing
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "audio"
                    delegate: EntryWrapper {
                        margin: Tokens.spacing.small

                        MaterialIcon {
                            animate: true
                            text: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                            color: root.colour
                            fontStyle: Tokens.font.icon.medium
                            fill: 1
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "microphone"
                    delegate: EntryWrapper {
                        margin: Tokens.spacing.small
                        name: "audio"

                        MaterialIcon {
                            animate: true
                            text: Icons.getMicVolumeIcon(Audio.sourceVolume, Audio.sourceMuted)
                            color: root.colour
                            fontStyle: Tokens.font.icon.medium
                            fill: 1
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "kbLayout"
                    delegate: EntryWrapper {
                        StyledText {
                            animate: true
                            text: Hypr.kbLayout
                            color: root.colour
                            font: Tokens.font.mono.medium
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "network"
                    delegate: EntryWrapper {
                        MaterialIcon {
                            animate: true
                            text: Nmcli.activeEthernet ? "cable" : Nmcli.active ? Icons.getNetworkIcon(Nmcli.active.strength ?? 0) : "wifi_off"
                            color: root.colour
                            fontStyle: Tokens.font.icon.medium
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "bluetooth"
                    delegate: EntryWrapper {
                        BluetoothStatus {
                            colour: root.colour
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "battery"
                    delegate: EntryWrapper {
                        BatteryStatus {
                            colour: root.colour
                        }
                    }
                }
            }
        }
    }

    component EntryWrapper: Item {
        required property var modelData
        required property int index
        property int margin: root.spacing
        readonly property bool present: !root.collapsedAt(index)
        property real leftGap: present && index !== root.firstPresent ? margin : 0
        property real rightGap: present && index !== root.lastPresent ? margin : 0
        default property Item item
        property string name: modelData.id.toLowerCase()

        visible: present
        Layout.leftMargin: Math.round(leftGap)
        Layout.rightMargin: Math.round(rightGap)
        Layout.alignment: Qt.AlignVCenter

        implicitWidth: present ? (item?.implicitWidth ?? 0) : 0
        implicitHeight: present ? (item?.implicitHeight ?? 0) : 0

        children: item

        Behavior on leftGap {
            Anim {
                type: Anim.SlowEffects
            }
        }

        Behavior on rightGap {
            Anim {
                type: Anim.SlowEffects
            }
        }
    }
}
