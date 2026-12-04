import QtQuick
import qs.services
import qs.components

// Session actions. Restart / power off / log out ask for a second click.
PanelBase {
    id: pp
    title: "Power"
    property string confirm: ""

    Timer { id: resetConfirm; interval: 3000; onTriggered: pp.confirm = "" }

    Repeater {
        model: [
            { id: "lock", label: "Lock", cp: Theme.ic.lock, ask: false },
            { id: "suspend", label: "Sleep", cp: Theme.ic.sleep, ask: false },
            { id: "logout", label: "Log out", cp: Theme.ic.logout, ask: true },
            { id: "reboot", label: "Restart", cp: Theme.ic.restart, ask: true },
            { id: "poweroff", label: "Power off", cp: Theme.ic.power, ask: true }
        ]
        delegate: PanelRow {
            required property var modelData
            width: parent ? parent.width : 280
            cp: modelData.cp
            title: pp.confirm === modelData.id ? "Click again to " + modelData.label.toLowerCase() : modelData.label
            active: pp.confirm === modelData.id
            onClicked: {
                if (modelData.ask && pp.confirm !== modelData.id) { pp.confirm = modelData.id; resetConfirm.restart(); return; }
                Shell.closeAll();
                Shell.script("session-action.sh", [modelData.id]);
            }
        }
    }
}
