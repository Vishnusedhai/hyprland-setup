#!/usr/bin/env node
// Static checker for a Quickshell config, using an API database extracted from the
// Quickshell source (api.json) plus a hand-written table of the Qt types we use.
//
//  - parses every .qml file into an object tree
//  - JS syntax-checks every binding, handler and function (via V8)
//  - checks every object type resolves (Qt, Quickshell modules, local components)
//  - checks every assigned property / signal handler exists on the type
//  - checks members of singletons (local + Quickshell) and enums
//  - flags Qt 6.12 hazards: properties named on<Capital>, ids shadowing Item props,
//    property declarations that redeclare an inherited property (Item.x …: a load error)
//  - checks members accessed through ids
"use strict";
const fs = require("fs");
const path = require("path");

const ROOT = process.argv[2];
const API = JSON.parse(fs.readFileSync(process.argv[3], "utf8"));
// Members the source extractor misses (multi-line Q_PROPERTY with a class base it can't follow,
// `Q_INVOKABLE [[nodiscard]] static`): checked by hand against the 0.3.0 / 0.3.1 / master sources.
const API_FIX = {
  GlobalShortcut: { props: ["pressed", "appid", "name", "description", "triggerDescription"], signals: ["pressed", "released"] },
  DesktopEntries: { methods: ["byId", "heuristicLookup"] },
};
// the QML GlobalShortcut (global_shortcuts/qml.hpp) shares its C++ name with the protocol class
API.__QmlGlobalShortcut = { bases: ["QObject"], qml: "GlobalShortcut", module: "Quickshell.Hyprland", singleton: false, props: [], methods: [], signals: ["pressedChanged", "appidChanged", "nameChanged", "descriptionChanged", "triggerDescriptionChanged"], enums: {}, attached: null };
for (const [key, c] of Object.entries(API)) {
  const fix = (c.qml && API_FIX[c.qml]) || (key === "__QmlGlobalShortcut" ? API_FIX.GlobalShortcut : null) || (!c.qml && key !== "GlobalShortcut" ? API_FIX[key] : null);
  if (!fix) continue;
  for (const f of ["props", "methods", "signals"]) if (fix[f]) c[f] = Array.from(new Set((c[f] || []).concat(fix[f])));
}
const errors = [];
const warns = [];
function err(file, line, msg) { errors.push(`${path.relative(ROOT, file)}:${line}: ${msg}`); }
function warn(file, line, msg) { warns.push(`${path.relative(ROOT, file)}:${line}: ${msg}`); }

// ───────────────────────── Qt type table ─────────────────────────
const ITEM_P = "x y z width height implicitWidth implicitHeight anchors parent children data visible enabled opacity clip scale rotation transform transformOrigin focus activeFocus state states transitions layer childrenRect antialiasing baselineOffset objectName visibleChildren containmentMask resources smooth activeFocusOnTab".split(" ");
const ITEM_M = "mapToItem mapFromItem mapToGlobal mapFromGlobal forceActiveFocus childAt contains grabToImage left right top bottom horizontalCenter verticalCenter baseline".split(" ");
const ANIM_P = "target targets property properties from to duration easing running loops alwaysRunToEnd paused".split(" ");
const ANIM_M = "start stop restart pause resume complete".split(" ");
const POS_P = ["spacing", "padding", "leftPadding", "rightPadding", "topPadding", "bottomPadding", "layoutDirection", "add", "move", "populate", "effectiveLayoutDirection"];
const FLICK_P = "contentWidth contentHeight contentX contentY interactive boundsBehavior boundsMovement flickableDirection contentItem atXBeginning atXEnd atYBeginning atYEnd moving flicking dragging maximumFlickVelocity flickDeceleration pressDelay rebound originX originY visibleArea leftMargin rightMargin topMargin bottomMargin".split(" ");
const QT = {
  QtObject: { p: ["objectName"], s: [], m: [] },
  Item: { p: ITEM_P, s: [], m: ITEM_M },
  Rectangle: { base: "Item", p: ["color", "border", "radius", "gradient", "topLeftRadius", "topRightRadius", "bottomLeftRadius", "bottomRightRadius"], s: [] },
  Text: { base: "Item", p: "text font color horizontalAlignment verticalAlignment elide wrapMode maximumLineCount lineHeight lineHeightMode textFormat style styleColor padding leftPadding rightPadding topPadding bottomPadding contentWidth contentHeight lineCount truncated linkColor renderType fontSizeMode minimumPixelSize minimumPointSize hoveredLink effectiveHorizontalAlignment".split(" "), s: ["linkActivated", "linkHovered"] },
  TextInput: { base: "Item", p: "text font color echoMode passwordCharacter passwordMaskDelay verticalAlignment horizontalAlignment selectByMouse readOnly maximumLength inputMask validator cursorVisible cursorPosition selectionColor selectedTextColor padding leftPadding rightPadding topPadding bottomPadding displayText acceptableInput activeFocusOnPress wrapMode".split(" "), s: ["accepted", "editingFinished", "textEdited"], m: ["selectAll", "clear", "copy", "paste", "cut", "undo", "redo", "insert", "remove"] },
  Image: { base: "Item", p: "source fillMode sourceSize asynchronous cache status progress mipmap horizontalAlignment verticalAlignment paintedWidth paintedHeight mirror mirrorVertically autoTransform sourceClipRect currentFrame frameCount retainWhileLoading".split(" "), s: [] },
  MouseArea: { base: "Item", p: "acceptedButtons hoverEnabled containsMouse containsPress pressed pressedButtons cursorShape preventStealing propagateComposedEvents drag mouseX mouseY scrollGestureEnabled pressAndHoldInterval".split(" "), s: "clicked pressed released positionChanged wheel doubleClicked entered exited pressAndHold canceled".split(" ") },
  Row: { base: "Item", p: POS_P, s: [], m: ["forceLayout"] },
  Column: { base: "Item", p: POS_P, s: [], m: ["forceLayout"] },
  Grid: { base: "Item", p: POS_P.concat(["columns", "rows", "rowSpacing", "columnSpacing", "flow", "horizontalItemAlignment", "verticalItemAlignment"]), s: [], m: ["forceLayout"] },
  Flow: { base: "Item", p: POS_P.concat(["flow"]), s: [], m: ["forceLayout"] },
  Flickable: { base: "Item", p: FLICK_P, s: "movementStarted movementEnded flickStarted flickEnded dragStarted dragEnded".split(" "), m: ["returnToBounds", "flick", "cancelFlick"] },
  ListView: { base: "Flickable", p: "model delegate orientation spacing currentIndex currentItem count highlight highlightItem highlightFollowsCurrentItem highlightRangeMode preferredHighlightBegin preferredHighlightEnd highlightMoveDuration highlightMoveVelocity snapMode cacheBuffer add displaced remove move populate addDisplaced moveDisplaced removeDisplaced header footer section keyNavigationEnabled keyNavigationWraps verticalLayoutDirection layoutDirection reuseItems".split(" "), s: [], m: ["incrementCurrentIndex", "decrementCurrentIndex", "positionViewAtIndex", "positionViewAtBeginning", "positionViewAtEnd", "itemAtIndex", "indexAt", "itemAt", "forceLayout"], attached: ["isCurrentItem", "view", "delayRemove", "section", "previousSection", "nextSection"] },
  Repeater: { base: "Item", p: ["model", "delegate", "count"], s: ["itemAdded", "itemRemoved"], m: ["itemAt"] },
  Loader: { base: "Item", p: ["source", "sourceComponent", "active", "item", "status", "asynchronous", "progress"], s: ["loaded"], m: ["setSource"] },
  Timer: { p: ["interval", "running", "repeat", "triggeredOnStart"], s: ["triggered"], m: ["start", "stop", "restart"] },
  Canvas: { base: "Item", p: ["contextType", "context", "renderTarget", "renderStrategy", "available", "canvasSize", "canvasWindow", "tileSize"], s: ["paint", "painted", "imageLoaded"], m: ["getContext", "requestPaint", "markDirty", "save", "toDataURL", "loadImage", "isImageLoaded", "requestAnimationFrame"] },
  Behavior: { p: ["animation", "enabled", "targetValue", "targetProperty"], s: [] },
  PropertyAnimation: { p: ANIM_P, s: ["started", "stopped", "finished"], m: ANIM_M },
  NumberAnimation: { base: "PropertyAnimation", p: [], s: [] },
  ColorAnimation: { base: "PropertyAnimation", p: [], s: [] },
  RotationAnimation: { base: "PropertyAnimation", p: ["direction"], s: [] },
  SpringAnimation: { base: "PropertyAnimation", p: ["spring", "damping", "epsilon", "mass", "modulus", "velocity"], s: [] },
  SequentialAnimation: { p: ["animations", "running", "loops", "alwaysRunToEnd", "paused"], s: ["started", "stopped", "finished"], m: ANIM_M },
  ParallelAnimation: { p: ["animations", "running", "loops", "alwaysRunToEnd", "paused"], s: ["started", "stopped", "finished"], m: ANIM_M },
  PauseAnimation: { p: ["duration", "running"], s: [] },
  Transition: { p: ["from", "to", "reversible", "enabled", "running", "animations"], s: [] },
  Binding: { p: ["target", "property", "value", "when", "delayed", "restoreMode"], s: [] },
  Connections: { p: ["target", "enabled", "ignoreUnknownSignals"], s: [] },
  Component: { p: [], s: ["completed", "destruction"], m: ["createObject", "incubateObject"] },
  MultiEffect: { base: "Item", p: "source shadowEnabled shadowColor shadowBlur shadowHorizontalOffset shadowVerticalOffset shadowOpacity shadowScale blurEnabled blur blurMax blurMultiplier saturation brightness contrast colorization colorizationColor maskEnabled maskSource maskThresholdMin maskThresholdMax maskSpreadAtMin maskSpreadAtMax maskInverted autoPaddingEnabled paddingRect".split(" "), s: [] },
  DragHandler: { p: "target xAxis yAxis active dragThreshold enabled grabPermissions acceptedButtons acceptedDevices acceptedModifiers cursorShape persistentTranslation activeTranslation centroid snapMode margin parent".split(" "), s: ["translationChanged", "grabChanged", "canceled"] },
  HoverHandler: { p: ["hovered", "enabled", "cursorShape", "point", "acceptedDevices", "acceptedModifiers", "blocking", "parent", "target", "margin"], s: ["grabChanged"] },
  WheelHandler: { p: ["enabled", "target", "property", "rotation", "orientation", "acceptedDevices", "acceptedModifiers", "invertible", "rotationScale", "targetScaleMultiplier", "targetTransformAroundCursor", "active", "parent", "blocking"], s: ["wheel"] },
  Shape: { base: "Item", p: "rendererType preferredRendererType asynchronous vendorExtensionsEnabled status containsMode boundingRect fillMode horizontalAlignment verticalAlignment data".split(" "), s: [] },
  ShapePath: { p: "strokeColor strokeWidth fillColor fillRule joinStyle miterLimit capStyle strokeStyle dashOffset dashPattern fillGradient fillItem fillTransform scale startX startY pathElements pathHints".split(" "), s: [] },
  PathLine: { p: ["x", "y", "relativeX", "relativeY"], s: [] },
  PathAngleArc: { p: ["centerX", "centerY", "radiusX", "radiusY", "startAngle", "sweepAngle", "moveToStart"], s: [] },
  PathArc: { p: ["x", "y", "relativeX", "relativeY", "radiusX", "radiusY", "useLargeArc", "direction", "xAxisRotation"], s: [] },
  GridView: { base: "Flickable", p: "model delegate cellWidth cellHeight currentIndex currentItem count flow highlight highlightItem highlightFollowsCurrentItem highlightRangeMode highlightMoveDuration snapMode cacheBuffer keyNavigationEnabled keyNavigationWraps layoutDirection verticalLayoutDirection reuseItems header footer add displaced remove move populate".split(" "), s: [], m: ["positionViewAtIndex", "positionViewAtBeginning", "positionViewAtEnd", "itemAtIndex", "indexAt", "itemAt", "forceLayout", "moveCurrentIndexUp", "moveCurrentIndexDown", "moveCurrentIndexLeft", "moveCurrentIndexRight"], attached: ["isCurrentItem", "view", "delayRemove"] },
  Gradient: { p: ["orientation", "stops"], s: [] },
  GradientStop: { p: ["position", "color"], s: [] },
  Rotation: { p: ["origin", "axis", "angle"], s: [] },
  Translate: { p: ["x", "y"], s: [] },
  Scale: { p: ["origin", "xScale", "yScale"], s: [] },
};
const QT_ATTACHED = {
  Keys: ["enabled", "priority", "forwardTo", "onPressed", "onReleased", "onEscapePressed", "onReturnPressed", "onEnterPressed", "onLeftPressed", "onRightPressed", "onUpPressed", "onDownPressed", "onTabPressed", "onSpacePressed", "onBacktabPressed", "onDeletePressed"],
  KeyNavigation: ["tab", "backtab", "left", "right", "up", "down", "priority"],
  Component: ["onCompleted", "onDestruction"],
  ListView: QT.ListView.attached,
  Layout: ["fillWidth", "fillHeight", "preferredWidth", "preferredHeight", "alignment", "margins"],
};
// grouped sub-properties we accept without checking (font.x, anchors.x, border.x ...)
const GROUPED = new Set(["anchors", "font", "border", "layer", "margins", "sourceSize", "easing", "xAxis", "yAxis", "origin", "axis", "drag", "contentItem", "padding"]);
// Qt/JS globals that may appear as Upper.member in expressions
const QT_ENUM_HOSTS = new Set(["Qt", "Shape", "ShapePath", "Text", "TextInput", "Image", "Font", "Easing", "ListView", "Flickable", "PathView", "Animation", "Gradient", "Item", "Math", "JSON", "Date", "Number", "String", "Object", "Array", "Loader", "Component", "Canvas", "RotationAnimation", "Grid", "Flow", "Keys", "KeyNavigation", "console", "Infinity", "NaN", "Promise", "Symbol", "Boolean", "RegExp", "Error"]);

// ───────────────────────── Quickshell API ─────────────────────────
const qsByName = {};   // qml name -> [class keys]
for (const [k, c] of Object.entries(API)) if (c.qml) (qsByName[c.qml] = qsByName[c.qml] || []).push(k);
function qsMembers(key, seen = new Set()) {
  const c = API[key];
  const out = { p: new Set(), s: new Set(), m: new Set(), e: new Set() };
  if (!c || seen.has(key)) return out;
  seen.add(key);
  c.props.forEach(x => out.p.add(x)); c.signals.forEach(x => out.s.add(x)); c.methods.forEach(x => out.m.add(x));
  Object.values(c.enums || {}).forEach(v => v.forEach(x => out.e.add(x)));
  for (const b of c.bases) {
    // QQuickItem-based types (ScreencopyView …) have every Item member
    const bm = b === "QQuickItem" ? qtMembers("Item") : qsMembers(b, seen);
    for (const t of ["p", "s", "m", "e"]) bm[t].forEach(x => out[t].add(x));
  }
  return out;
}
// QML-defined Quickshell types
const QS_QML_TYPES = {
  "Quickshell.Io": { FileView: { from: "FileView", extra: { p: ["path", "preload", "blockLoading", "blockAllReads", "printErrors"], m: ["text", "data"] } } },
  "Quickshell.Widgets": {
    ClippingRectangle: { qt: "Rectangle", extra: { p: ["contentUnderBorder", "contentInsideBorder", "contentItem"] } },
    IconImage: { qt: "Item", extra: { p: ["source", "asynchronous", "status", "mipmap", "backer", "implicitSize", "actualSize"] } },
  },
};
function qsType(name, imports) {
  for (const mod of imports) {
    const q = QS_QML_TYPES[mod] && QS_QML_TYPES[mod][name];
    if (q) {
      const t = q.from ? qsMembers(q.from) : { p: new Set(), s: new Set(), m: new Set(), e: new Set() };
      if (q.qt) { const qt = qtMembers(q.qt); qt.p.forEach(x => t.p.add(x)); qt.s.forEach(x => t.s.add(x)); qt.m.forEach(x => t.m.add(x)); }
      (q.extra.p || []).forEach(x => t.p.add(x)); (q.extra.m || []).forEach(x => t.m.add(x));
      return { kind: "qs", name, members: t };
    }
  }
  for (const key of qsByName[name] || []) {
    const c = API[key];
    if (c.module && imports.includes(c.module)) return { kind: "qs", name, key, singleton: c.singleton, members: qsMembers(key), attached: c.attached };
  }
  return null;
}
function qtMembers(name) {
  const out = { p: new Set(), s: new Set(), m: new Set(), e: new Set() };
  let t = name;
  while (t && QT[t]) {
    QT[t].p.forEach(x => out.p.add(x)); (QT[t].s || []).forEach(x => out.s.add(x)); (QT[t].m || []).forEach(x => out.m.add(x));
    t = QT[t].base;
  }
  return out;
}

// ───────────────────────── JS syntax check ─────────────────────────
function stripQmlTypes(src) {
  // function f(a: int, b: string): void {  →  function f(a, b) {
  return src.replace(/function\s+(\w+)\s*\(([^)]*)\)\s*(:\s*[\w<>]+)?\s*\{/g, (m, n, args) =>
    `function ${n}(${args.split(",").map(a => a.split(":")[0].trim()).filter(Boolean).join(", ")}) {`);
}
function jsOk(code) {
  const c = stripQmlTypes(code);
  // QML reads a binding that starts with "{" as a code block, never an object literal:
  // `font.features: { "tnum": 1 }` is a syntax error in Qt (write `({ ... })`)
  if (/^\s*\{/.test(c)) {
    try { new Function(c); return null; } catch (e) { return e.message + " (a binding starting with { is a code block; wrap object literals in parentheses)"; }
  }
  try { new Function("return (" + c + "\n);"); return null; } catch (e1) {
    try { new Function(c); return null; } catch (e2) { return e2.message; }
  }
}

// ───────────────────────── QML parser ─────────────────────────
class P {
  constructor(file, src) { this.f = file; this.s = src; this.i = 0; }
  line(at = this.i) { return this.s.slice(0, at).split("\n").length; }
  ws(stopAtNewline = false) {
    for (;;) {
      const c = this.s[this.i];
      if (c === undefined) return;
      if (c === "\n" && stopAtNewline) return;
      if (/\s/.test(c)) { this.i++; continue; }
      if (this.s.startsWith("//", this.i)) { while (this.i < this.s.length && this.s[this.i] !== "\n") this.i++; continue; }
      if (this.s.startsWith("/*", this.i)) { const j = this.s.indexOf("*/", this.i + 2); this.i = j < 0 ? this.s.length : j + 2; continue; }
      return;
    }
  }
  ident() { const m = /^[A-Za-z_$][\w$]*(?:\.[A-Za-z_$][\w$]*)*/.exec(this.s.slice(this.i)); if (!m) return null; this.i += m[0].length; return m[0]; }
  expect(ch) { this.ws(); if (this.s[this.i] !== ch) throw new Error(`line ${this.line()}: expected '${ch}' got '${(this.s.slice(this.i, this.i + 20))}'`); this.i++; }
  // Skip a balanced JS chunk from i; returns end index (exclusive) at depth-0 terminator
  scanJs(start, stopChars) {
    let i = start, depth = 0;
    const s = this.s;
    while (i < s.length) {
      const c = s[i];
      if (c === '"' || c === "'" || c === "`") { const q = c; i++; while (i < s.length && s[i] !== q) { if (s[i] === "\\") i++; i++; } i++; continue; }
      if (s.startsWith("//", i)) { while (i < s.length && s[i] !== "\n") i++; continue; }
      if (s.startsWith("/*", i)) { i = s.indexOf("*/", i + 2) + 2; continue; }
      if ("([{".includes(c)) depth++;
      else if (")]}".includes(c)) { if (depth === 0) return i; depth--; }
      else if (depth === 0 && stopChars.includes(c)) return i;
      i++;
    }
    return i;
  }
  // A binding value: object, list of objects, or JS (possibly spanning lines)
  value() {
    this.ws();
    const rest = this.s.slice(this.i);
    if (/^[A-Z][\w.]*\s*\{/.test(rest)) return { kind: "object", obj: this.object() };
    if (/^\[\s*[A-Z][\w.]*\s*\{/.test(rest)) {
      this.i++; const objs = [];
      for (;;) { this.ws(); if (this.s[this.i] === "]") { this.i++; break; } objs.push(this.object()); this.ws(); if (this.s[this.i] === ",") this.i++; }
      return { kind: "list", objs };
    }
    // JS: grow line by line until it parses
    const start = this.i, line = this.line();
    let end = this.scanJs(start, ";\n");
    for (;;) {
      const code = this.s.slice(start, end);
      if (end >= this.s.length || this.s[end] === "}") break;
      if (!jsOk(code)) {
        // complete — but does the next line continue it? (".filter(...)", "? a : b", "&& x" ...)
        const after = this.s.slice(end + 1);
        if (!/^\s*(\.|\?|:|&&|\|\||\+|-|\*|\/(?!\/)|,|===|!==|==|!=|<|>)/.test(after)) break;
      }
      const next = this.scanJs(end + 1, ";\n");
      if (next === end + 1 && this.s[end] !== "\n" && this.s[end] !== ";") break;
      end = next;
    }
    const code = this.s.slice(start, end).trim();
    this.i = end; if (this.s[this.i] === ";") this.i++;
    return { kind: "js", code, line };
  }
  object() {
    this.ws();
    const line = this.line();
    const type = this.ident();
    if (!type) throw new Error(`line ${line}: expected type name near '${this.s.slice(this.i, this.i + 30)}'`);
    let onProp = null;
    this.ws();
    if (this.s.startsWith("on ", this.i) || this.s.startsWith("on\t", this.i)) { this.i += 2; this.ws(); onProp = this.ident(); }
    this.expect("{");
    const obj = { type, line, onProp, id: null, members: [], children: [], decls: [], funcs: [], signals: [] };
    this.members(obj);
    return obj;
  }
  members(obj) {
    for (;;) {
      this.ws();
      if (this.i >= this.s.length) throw new Error("unexpected EOF");
      if (this.s[this.i] === "}") { this.i++; return; }
      if (this.s[this.i] === ";") { this.i++; continue; }
      const line = this.line();
      const save = this.i;
      const word = this.ident();
      if (word === null) throw new Error(`line ${line}: unexpected '${this.s.slice(this.i, this.i + 30)}'`);
      const nextCh = (() => { let j = this.i; while (/\s/.test(this.s[j] || "") && this.s[j] !== "\n") j++; return this.s[j]; })();
      if (["readonly", "required", "default", "property"].includes(word) && nextCh !== ":") {
        this.i = save;
        const m = /^((?:readonly|required|default)\s+)*property\s+([\w<>.]+)\s+(\w+)/.exec(this.s.slice(this.i));
        if (!m) {
          // required property without "property"? e.g. "required modelData"
          const r = /^required\s+(\w+)/.exec(this.s.slice(this.i));
          if (r) { this.i += r[0].length; obj.decls.push({ name: r[1], type: "var", line }); continue; }
          throw new Error(`line ${line}: bad property declaration`);
        }
        this.i += m[0].length;
        const decl = { name: m[3], type: m[2], line, required: /required/.test(m[1] || ""), readonly: /readonly/.test(m[1] || "") };
        obj.decls.push(decl);
        this.ws(true);
        if (this.s[this.i] === ":") { this.i++; decl.value = this.value(); }
        continue;
      }
      if (word === "signal") { this.ws(); const n = this.ident(); obj.signals.push(n); this.ws(true); if (this.s[this.i] === "(") this.i = this.scanJs(this.i + 1, "") + 1; continue; }
      if (word === "function") {
        this.ws(); const n = this.ident(); this.ws();
        const start = save;
        const pe = this.scanJs(this.i + 1, ""); this.i = pe + 1; this.ws();
        if (this.s[this.i] === ":") { this.i++; this.ws(); this.ident(); this.ws(); }
        const be = this.scanJs(this.i + 1, ""); this.i = be + 1;
        obj.funcs.push({ name: n, code: this.s.slice(start, this.i), line });
        continue;
      }
      if (word === "enum") { this.ws(); this.ident(); this.ws(); this.i = this.scanJs(this.i + 1, "") + 1; continue; }
      this.ws(true);
      const c = this.s[this.i];
      if (c === ":") {
        this.i++;
        if (word === "id") { this.ws(); obj.id = this.ident(); obj.idLine = line; continue; }
        obj.members.push({ name: word, line, value: this.value() });
        continue;
      }
      if (c === "{" || (this.s.startsWith("on", this.i) && /^on\s/.test(this.s.slice(this.i)))) {
        this.i = save;
        if (/^[A-Z]/.test(word.split(".").pop()) || /^[A-Z]/.test(word)) { obj.children.push(this.object()); continue; }
        // grouped: anchors { top: true }
        this.ident(); this.expect("{");
        const g = { type: "__group__", line, members: [], children: [], decls: [], funcs: [], signals: [] };
        this.members(g);
        g.members.forEach(m => obj.members.push({ name: word + "." + m.name, line: m.line, value: m.value }));
        continue;
      }
      throw new Error(`line ${line}: unexpected token after '${word}': '${this.s.slice(this.i, this.i + 20)}'`);
    }
  }
  file() {
    const imports = [], qualifiers = [];
    let singleton = false;
    for (;;) {
      this.ws();
      const rest = this.s.slice(this.i);
      let m;
      if ((m = /^pragma\s+(\w+)[^\n]*/.exec(rest))) { if (m[1] === "Singleton") singleton = true; this.i += m[0].length; continue; }
      if ((m = /^import\s+([^\s\n]+)(?:\s+[\d.]+)?(?:\s+as\s+(\w+))?[^\n]*/.exec(rest))) {
        imports.push(m[1].replace(/"/g, ""));
        if (m[2]) {
          qualifiers.push(m[2]);
          // a JS library import must exist next to the file
          if (/\.js"?$/.test(m[1]) && this.f && !fs.existsSync(path.join(path.dirname(this.f), m[1].replace(/"/g, ""))))
            err(this.f, 1, `imported JS file not found: ${m[1]}`);
        }
        this.i += m[0].length; continue;
      }
      break;
    }
    const root = this.object();
    return { imports, singleton, root, qualifiers };
  }
}

// ───────────────────────── load project ─────────────────────────
const files = [];
(function walk(d) { for (const f of fs.readdirSync(d)) { const p = path.join(d, f); if (fs.statSync(p).isDirectory()) walk(p); else if (f.endsWith(".qml")) files.push(p); } })(ROOT);
const parsed = {};
for (const f of files) {
  try { parsed[f] = new P(f, fs.readFileSync(f, "utf8")).file(); }
  catch (e) { err(f, 0, "PARSE: " + e.message); }
}
// local component index: dir -> name -> file
const localByDir = {};
for (const f of Object.keys(parsed)) { const d = path.dirname(f); (localByDir[d] = localByDir[d] || {})[path.basename(f, ".qml")] = f; }

function localDirsFor(file) {
  const dirs = [path.dirname(file)];
  for (const imp of parsed[file].imports) if (imp === "qs") dirs.push(ROOT); else if (imp.startsWith("qs.")) dirs.push(path.join(ROOT, ...imp.slice(3).split(".")));
  return dirs;
}
const memberCache = {};
// members of a local component (declared + root type's members)
function localMembers(f, depth = 0) {
  if (memberCache[f]) return memberCache[f];
  const pf = parsed[f];
  const out = { p: new Set(), s: new Set(), m: new Set(), e: new Set(), ro: new Set() };
  if (!pf || depth > 10) return out;
  pf.root.decls.forEach(d => { out.p.add(d.name); if (d.readonly) out.ro.add(d.name); });
  pf.root.signals.forEach(s => out.s.add(s));
  pf.root.funcs.forEach(fn => out.m.add(fn.name));
  const base = resolveType(pf.root.type, f, depth + 1);
  if (base) for (const t of ["p", "s", "m", "e", "ro"]) if (base.members[t]) base.members[t].forEach(x => out[t].add(x));
  memberCache[f] = out;
  return out;
}
function resolveType(name, file, depth = 0) {
  const pf = parsed[file];
  if (!pf) return null;
  for (const d of localDirsFor(file)) {
    const lf = localByDir[d] && localByDir[d][name];
    if (lf && lf !== file) return { kind: "local", name, file: lf, singleton: parsed[lf] && parsed[lf].singleton, members: localMembers(lf, depth) };
  }
  const qs = qsType(name, pf.imports);
  if (qs) return qs;
  if (QT[name]) return { kind: "qt", name, members: qtMembers(name) };
  return null;
}

// ───────────────────────── checks ─────────────────────────
const ITEM_PROPS = new Set(ITEM_P.concat(["text", "color", "font", "model", "delegate", "source", "radius", "border"]));
function check(file) {
  const pf = parsed[file];
  // Loader / LazyLoader { source: "x.qml" }: the file must exist next to this one
  {
    const src = fs.readFileSync(file, "utf8");
    for (const m of src.matchAll(/\bsource:\s*"([^"]+\.qml)"/g)) {
      if (!fs.existsSync(path.join(path.dirname(file), m[1])))
        err(file, src.slice(0, m.index).split("\n").length, `loaded file not found: ${m[1]}`);
    }
  }
  const ids = {};
  (function collect(o) {
    if (o.id) { if (ids[o.id]) err(file, o.idLine || o.line, `duplicate id '${o.id}'`); ids[o.id] = o; }
    const seenDecl = new Set();
    for (const d of o.decls) { if (seenDecl.has(d.name)) err(file, d.line, `property '${d.name}' declared twice`); seenDecl.add(d.name); }
    o.children.forEach(collect); o.members.forEach(m => { if (m.value.kind === "object") collect(m.value.obj); if (m.value.kind === "list") m.value.objs.forEach(collect); }); })(pf.root);

  function typeOf(o) { return o.type === "__group__" ? null : resolveType(o.type, file); }

  function checkJs(code, line, what) {
    const e = jsOk(code);
    if (e) err(file, line, `JS syntax in ${what}: ${e}\n      ${code.split("\n")[0].slice(0, 120)}`);
    // singleton / enum / id member access
    const re = /(?<![\w.$])([A-Za-z_$][\w$]*)\.([A-Za-z_$][\w$]*)/g;
    let m;
    const stripped = code.replace(/"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|`(?:[^`\\]|\\.)*`/g, '""');
    while ((m = re.exec(stripped))) {
      const [_, host, mem] = m;
      if (QT_ENUM_HOSTS.has(host)) continue;
      if (pf.qualifiers && pf.qualifiers.includes(host)) continue;   // import "x.js" as Host
      if (ids[host]) {
        const t = typeOf(ids[host]);
        if (t) {
          const mm = t.members;
          const o = ids[host];
          const own = new Set(o.decls.map(d => d.name).concat(o.funcs.map(f => f.name)).concat(o.signals));
          if (!mm.p.has(mem) && !mm.m.has(mem) && !mm.s.has(mem) && !own.has(mem) && !(mem.endsWith("Changed")) && !["parent", "toString", "destroy"].includes(mem))
            err(file, line, `'${host}.${mem}': ${o.type} (id ${host}) has no member '${mem}'`);
        }
        continue;
      }
      if (/^[A-Z]/.test(host)) {
        const t = resolveType(host, file);
        if (!t) { if (!["Theme"].includes(host)) warn(file, line, `unknown name '${host}' (in ${host}.${mem})`); continue; }
        const mm = t.members;
        if (!mm.p.has(mem) && !mm.m.has(mem) && !mm.s.has(mem) && !mm.e.has(mem))
          err(file, line, `'${host}.${mem}': ${t.kind} type ${host} has no member/enum '${mem}'`);
      }
    }
  }

  function checkObj(o, inheritedFor) {
    const t = o.type === "__group__" ? null : typeOf(o);
    if (!t) err(file, o.line, `unknown type '${o.type}' (imports: ${pf.imports.join(", ")})`);
    if (o.id && ITEM_PROPS.has(o.id)) err(file, o.idLine || o.line, `id '${o.id}' shadows an Item property name; bindings in child objects will resolve '${o.id}' to their own property`);
    for (const d of o.decls) {
      if (/^on[A-Z]/.test(d.name)) err(file, d.line, `property '${d.name}' starts with on+Capital: Qt 6.12 treats it as a signal handler`);
      // redeclaring an inherited property: a hard load error for FINAL ones (Item.x, width, data …), confusing otherwise
      if (t && t.members.p.has(d.name)) err(file, d.line, `property '${d.name}' redeclares a property ${o.type} already has (Qt: "Cannot override FINAL property"); rename it`);
      if (d.value && d.value.kind === "js") checkJs(d.value.code, d.value.line, `property ${d.name}`);
      if (d.value && d.value.kind === "object") checkObj(d.value.obj);
    }
    for (const fn of o.funcs) checkJs(fn.code, fn.line, `function ${fn.name}`);
    const own = new Set(o.decls.map(d => d.name));
    for (const m of o.members) {
      const parts = m.name.split(".");
      if (m.value.kind === "js") checkJs(m.value.code, m.value.line, `binding ${m.name}`);
      if (m.value.kind === "object") checkObj(m.value.obj);
      if (m.value.kind === "list") m.value.objs.forEach(x => checkObj(x));
      if (!t) continue;
      const mm = t.members;
      // Attached: Upper.prop
      if (/^[A-Z]/.test(parts[0])) {
        const att = QT_ATTACHED[parts[0]];
        if (att) { if (!att.includes(parts[1])) err(file, m.line, `attached ${parts[0]} has no '${parts[1]}'`); continue; }
        const at = qsType(parts[0], pf.imports);
        if (at) { if (!at.members.p.has(parts[1])) err(file, m.line, `attached ${parts[0]} has no property '${parts[1]}'`); continue; }
        err(file, m.line, `unknown attached object '${parts[0]}'`);
        continue;
      }
      const name = parts[0];
      if (/^on[A-Z]/.test(name)) {
        const sig = name[2].toLowerCase() + name.slice(3);
        const prop = sig.endsWith("Changed") ? sig.slice(0, -7) : null;
        const ok = mm.s.has(sig) || own.has(prop) || (prop && (mm.p.has(prop) || own.has(prop))) || o.signals.includes(sig);
        if (!ok) err(file, m.line, `${o.type} has no signal '${sig}' (handler ${name})`);
        continue;
      }
      if (!mm.p.has(name) && !own.has(name)) err(file, m.line, `${o.type} has no property '${name}'`);
      else if (mm.ro && mm.ro.has(name) && !own.has(name)) err(file, m.line, `'${name}' is readonly in ${o.type}: assigning it is a load error`);
      else if (parts.length > 1 && !GROUPED.has(name) && t.kind !== "local") warn(file, m.line, `grouped '${m.name}' not verified`);
    }
    // child objects
    for (const c of o.children) checkObj(c);
    // "on" property animations: Behavior on x / NumberAnimation on phase → property must exist on parent
  }
  checkObj(pf.root);
  // Behavior on / Animation on targets
  (function walk(o, parentType) {
    const t = o.type === "__group__" ? null : resolveType(o.type, file);
    for (const c of o.children) {
      if (c.onProp && t) {
        const own = new Set(o.decls.map(d => d.name));
        const p = c.onProp.split(".")[0];
        if (!t.members.p.has(p) && !own.has(p)) err(file, c.line, `'${c.type} on ${c.onProp}': ${o.type} has no property '${p}'`);
      }
      walk(c, t);
    }
    o.members.forEach(m => { if (m.value.kind === "object") walk(m.value.obj, t); if (m.value.kind === "list") m.value.objs.forEach(x => walk(x, t)); });
  })(pf.root);
}

for (const f of Object.keys(parsed)) check(f);

// ───────────────────────── report ─────────────────────────
console.log(`checked ${files.length} QML files`);
for (const w of warns) console.log("  warn  " + w);
for (const e of errors) console.log("  ERROR " + e);
console.log(errors.length ? `\n${errors.length} error(s)` : "\nno errors");
process.exit(errors.length ? 1 : 0);
