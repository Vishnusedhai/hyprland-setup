.pragma library
// Overview / switcher math (pure; tested by tests/unit.js).

// Fit n workspace tiles (aspect = monitor) into availW × availH with up to maxCols columns.
function grid(n, availW, availH, aspect, maxCols, gap) {
    n = Math.max(1, n);
    let best = null;
    for (let cols = 1; cols <= Math.min(n, maxCols); cols++) {
        const rows = Math.ceil(n / cols);
        const w = Math.min((availW - gap * (cols - 1)) / cols, ((availH - gap * (rows - 1)) / rows) * aspect);
        if (!best || w > best.tileW + 0.5) best = { cols: cols, rows: rows, tileW: w, tileH: w / aspect };
    }
    return best;
}

// A window's rectangle inside a tile. at/size in layout px; mon = { x, y, w, h } logical.
function windowRect(at, size, mon, tileW) {
    const s = tileW / Math.max(1, mon.w);
    return { x: (at[0] - mon.x) * s, y: (at[1] - mon.y) * s, w: Math.max(8, size[0] * s), h: Math.max(8, size[1] * s) };
}

// Which workspaces to show: the monitor's own normal workspaces + one empty "new" slot.
function workspaceIds(existing, active) {
    const ids = existing.filter(i => i > 0).sort((a, b) => a - b);
    if (active > 0 && ids.indexOf(active) < 0) ids.push(active);
    ids.sort((a, b) => a - b);
    let next = 1;
    while (ids.indexOf(next) >= 0) next++;
    if (ids.length < 10) ids.push(next);
    return ids.sort((a, b) => a - b);
}

// Most-recently-used order: windows in `mru` (newest first) come first, then the rest as given.
function mruSort(windows, mru, key) {
    const rank = {};
    mru.forEach((k, i) => { if (rank[k] === undefined) rank[k] = i; });
    return windows.slice().sort((a, b) => {
        const ra = rank[key(a)], rb = rank[key(b)];
        if (ra === undefined && rb === undefined) return 0;
        if (ra === undefined) return 1;
        if (rb === undefined) return -1;
        return ra - rb;
    });
}

// Keep an MRU list: move k to the front, drop gone keys, cap the length.
function mruPush(mru, k, alive, cap) {
    const out = [k].concat(mru.filter(x => x !== k && (!alive || alive.indexOf(x) >= 0)));
    return out.slice(0, cap || 64);
}

if (typeof module !== "undefined") module.exports = { grid, windowRect, workspaceIds, mruSort, mruPush };
