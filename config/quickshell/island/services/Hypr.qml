pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Small Hyprland helpers. Under the Lua config every dispatch is a Lua expression;
// HyprlandToplevel.address has no "0x" prefix while Hyprland selectors need one.
Singleton {
    id: h
    readonly property bool lua: Hyprland.usingLua

    function sel(t) {
        const a = String(t.address);
        return "address:0x" + (a.indexOf("0x") === 0 ? a.slice(2) : a);
    }
    // a Lua string literal (JSON strings are valid Lua strings for our inputs)
    function q(s) { return JSON.stringify(String(s)); }

    function focusWindow(t) {
        if (!t) return;
        Hyprland.dispatch(lua ? "hl.dsp.focus({ window = " + q(sel(t)) + " })" : "focuswindow " + sel(t));
    }
    function moveWindow(t, ws) {
        if (!t) return;
        Hyprland.dispatch(lua ? "hl.dsp.window.move({ window = " + q(sel(t)) + ", workspace = " + q(ws) + ", follow = false })"
                              : "movetoworkspacesilent " + ws + "," + sel(t));
    }
    function closeWindow(t) {
        if (!t) return;
        Hyprland.dispatch(lua ? "hl.dsp.window.close({ window = " + q(sel(t)) + " })" : "closewindow " + sel(t));
    }
    function focusWorkspace(id) {
        Hyprland.dispatch(lua ? "hl.dsp.focus({ workspace = " + q(id) + " })" : "workspace " + id);
    }
    function toggleSpecial(name) {
        Hyprland.dispatch(lua ? "hl.dsp.workspace.toggle_special(" + q(name) + ")" : "togglespecialworkspace " + name);
    }
}
