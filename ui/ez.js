"use strict";
/* ez_bridge: shared helpers for every ez script's NUI page. Everything lives on window.EZ.
 *
 *   <link rel="stylesheet" href="nui://ez_bridge/ui/ez.css">
 *   <script src="nui://ez_bridge/ui/ez.js"></script>      (before the script's own app.js)
 *
 * Only ever ADD here. Changing what an existing helper does or takes changes it in every ez script.
 */
(function () {
  const IN_GAME = typeof GetParentResourceName === "function";
  const RESOURCE = IN_GAME ? GetParentResourceName() : (document.title || "ez_preview");

  // Where ez_bridge's own files are: nui://ez_bridge/ui/ in game, the relative folder in a browser preview.
  const BASE = (() => {
    const src = document.currentScript && document.currentScript.src;
    return src ? src.slice(0, src.lastIndexOf("/") + 1) : "nui://ez_bridge/ui/";
  })();

  const $ = (id) => document.getElementById(id);

  /** The root that ez.css styles buttons inside (#app), or body */
  const root = () => $("app") || document.body;

  // ------------------------------------------------------------ Text

  const ESC = { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" };
  /** Safe to put in innerHTML */
  function esc(text) {
    return String(text ?? "").replace(/[&<>"']/g, (c) => ESC[c]);
  }

  // ------------------------------------------------------------ NUI callbacks

  /**
   * POST to this resource's RegisterNUICallback(name). Always resolves, never throws.
   * opts.mock(name, data): answers in a browser preview (no game).
   * opts.error: the error text when the game doesn't answer.
   */
  function post(name, data, opts) {
    opts = opts || {};
    if (!IN_GAME) {
      try { return Promise.resolve(opts.mock ? opts.mock(name, data) : {}); }
      catch (e) { return Promise.resolve({ ok: false, error: String(e) }); }
    }
    return fetch(`https://${RESOURCE}/${name}`, {
      method: "POST",
      headers: { "Content-Type": "application/json; charset=UTF-8" },
      body: JSON.stringify(data ?? {}),
    })
      .then((r) => r.text())
      .then((t) => { try { return t ? JSON.parse(t) : {}; } catch (e) { return { ok: true, raw: t }; } })
      .catch(() => ({ ok: false, error: opts.error || "No answer" }));
  }

  /**
   * Route SendNUIMessage({ action = "open", data = ... }) to handlers.
   *   EZ.onMessage({ open: (data, msg) => ..., close: () => ... })
   */
  function onMessage(handlers) {
    window.addEventListener("message", (e) => {
      const msg = e.data || {};
      const fn = handlers[msg.action];
      if (fn) fn(msg.data, msg);
    });
  }

  // ------------------------------------------------------------ Toasts

  /** A short message at the bottom. bad = red. */
  function toast(text, bad, ms) {
    let box = document.querySelector(".toasts");
    if (!box) {
      box = document.createElement("div");
      box.className = "toasts";
      document.body.appendChild(box);
    }
    ms = ms || 3400;
    const el = document.createElement("div");
    el.className = `toast ${bad ? "toast--bad" : "toast--ok"}`;
    el.textContent = text;
    box.appendChild(el);
    setTimeout(() => el.classList.add("out"), ms);
    setTimeout(() => el.remove(), ms + 500);
    return el;
  }

  // ------------------------------------------------------------ Sounds

  const audio = {};
  /**
   * Play a sound. A bare name ("button", "menu_open", "menu_close", "selected", "coins") is one of ez_bridge's;
   * anything with a dot or slash is a path of the script's own ("assets/sounds/bell.mp3").
   */
  function sound(name, volume) {
    try {
      const url = /[./]/.test(name) ? name : `${BASE}sounds/${name}.mp3`;
      const a = audio[url] || (audio[url] = new Audio(url));
      a.volume = volume ?? 0.25;
      a.currentTime = 0;
      a.play().catch(() => {});
    } catch (e) {}
  }

  // ------------------------------------------------------------ Confirm

  let confirmDone = null;

  /**
   * Ask yes/no in an ez modal. Resolves true/false. Enter = yes, Escape = no.
   *   if (await EZ.confirm({ title: "Delete?", text: "Gone for good.", ok: "Delete", danger: true })) ...
   * text is plain text; html (trusted, already escaped) can be given instead.
   */
  function confirm(o) {
    o = typeof o === "string" ? { text: o } : (o || {});
    if (confirmDone) confirmDone(false);
    return new Promise((resolve) => {
      const wrap = document.createElement("div");
      wrap.className = "modal";
      wrap.innerHTML = `<div class="modal__box">
          ${o.title ? `<h2>${esc(o.title)}</h2>` : ""}
          <div class="modal__body">${o.html ?? (o.text ? `<p>${esc(o.text)}</p>` : "")}</div>
          <div class="modal__actions">
            <button class="btn framed" data-v="0">${esc(o.cancel || "Cancel")}</button>
            <button class="btn ${o.danger ? "btn--confirm" : "btn--primary"}" data-v="1">${esc(o.ok || "Confirm")}</button>
          </div></div>`;
      const done = (v) => {
        if (confirmDone !== done) return;
        confirmDone = null;
        wrap.remove();
        sound("button", 0.2);
        resolve(v);
      };
      confirmDone = done;
      wrap.addEventListener("click", (e) => {
        const b = e.target.closest("[data-v]");
        if (b) done(b.dataset.v === "1");
        else if (e.target === wrap) done(false);
      });
      root().appendChild(wrap);
      wrap.querySelector('[data-v="1"]').focus();
    });
  }

  // ------------------------------------------------------------ Type-to-filter picker (no <select>/<datalist> in RedM)

  const pickers = new Set();

  function closePickers() {
    let closed = false;
    pickers.forEach((p) => { if (p.isOpen()) { p.close(); closed = true; } });
    return closed;
  }

  /**
   * Suggestion list under a text input.
   *   EZ.picker(input, {
   *     options: () => [{ name, label, sub? }] or ["a", "b"],   // read fresh on every keystroke
   *     onPick: (opt) => ...,                                    // opt.name / opt.label
   *     max: 40,                                                 // rows shown
   *     fill: true,                                              // put the label in the input on pick
   *   })
   * The input is wrapped in a .picker element if it isn't in one already.
   */
  function picker(input, cfg) {
    cfg = Object.assign({ max: 40, fill: true }, cfg);
    let wrap = input.closest(".picker");
    if (!wrap) {
      wrap = document.createElement("div");
      wrap.className = "picker";
      input.parentNode.insertBefore(wrap, input);
      wrap.appendChild(input);
    }
    const list = document.createElement("div");
    list.className = "picker__list scroll hidden";
    wrap.appendChild(list);
    input.setAttribute("autocomplete", "off");
    input.setAttribute("spellcheck", "false");

    let shown = [];
    let active = -1;

    const norm = (o) => (typeof o === "object" ? { ...o, name: String(o.name), label: String(o.label ?? o.name) } : { name: String(o), label: String(o) });

    function filter(q) {
      q = q.trim().toLowerCase();
      const starts = [], contains = [];
      for (const raw of cfg.options() || []) {
        const o = norm(raw);
        const n = o.name.toLowerCase(), l = o.label.toLowerCase();
        if (!q || n.startsWith(q) || l.startsWith(q)) starts.push(o);
        else if (n.includes(q) || l.includes(q)) contains.push(o);
        if (starts.length >= cfg.max) break;
      }
      return starts.concat(contains).slice(0, cfg.max);
    }

    function draw() {
      list.innerHTML = shown.length
        ? shown.map((o, i) => `<button type="button" class="picker__opt${i === active ? " active" : ""}" data-i="${i}">
            <span>${esc(o.label)}</span>${o.sub || o.label !== o.name ? `<small>${esc(o.sub || o.name)}</small>` : ""}</button>`).join("")
        : `<div class="picker__opt dim">No match</div>`;
      const a = list.querySelector(".picker__opt.active");
      if (a) a.scrollIntoView({ block: "nearest" });
    }

    function open() {
      closePickers();
      shown = filter(input.value);
      active = shown.length ? 0 : -1;
      draw();
      list.classList.remove("hidden");
    }
    function close() { list.classList.add("hidden"); active = -1; }
    const isOpen = () => !list.classList.contains("hidden");

    function pick(i) {
      const o = shown[i];
      if (!o) return;
      if (cfg.fill) input.value = o.label;
      close();
      sound("selected", 0.2);
      if (cfg.onPick) cfg.onPick(o);
    }

    input.addEventListener("focus", open);
    input.addEventListener("input", open);
    input.addEventListener("blur", () => setTimeout(close, 120));
    input.addEventListener("keydown", (e) => {
      if (!isOpen()) { if (e.key === "ArrowDown") { open(); e.preventDefault(); } return; }
      if (e.key === "ArrowDown" || e.key === "ArrowUp") {
        e.preventDefault();
        if (!shown.length) return;
        active = (active + (e.key === "ArrowDown" ? 1 : -1) + shown.length) % shown.length;
        draw();
      } else if (e.key === "Enter" && active >= 0) {
        e.preventDefault();
        e.stopPropagation();
        pick(active);
      }
    });
    list.addEventListener("mousedown", (e) => {
      const b = e.target.closest("[data-i]");
      if (b) { e.preventDefault(); pick(Number(b.dataset.i)); }
    });

    const handle = { open, close, isOpen, refresh: () => { if (isOpen()) open(); } };
    pickers.add(handle);
    return handle;
  }

  // ------------------------------------------------------------ Inputs

  /** Only digits while typing (and one dot with up to `decimals` places, if decimals > 0). */
  function keepNumeric(input, decimals, maxLength) {
    decimals = decimals === true ? 2 : (decimals || 0);
    maxLength = maxLength || 10;
    input.addEventListener("input", () => {
      let v = input.value.replace(/[^\d.]/g, "");
      if (!decimals) v = v.replace(/\./g, "");
      const dot = v.indexOf(".");
      if (dot !== -1) v = v.slice(0, dot + 1) + v.slice(dot + 1).replace(/\./g, "").slice(0, decimals);
      if (v.length > maxLength) v = v.slice(0, maxLength);
      if (v !== input.value) input.value = v;
    });
  }

  // ------------------------------------------------------------ Escape

  /**
   * Escape closes an open picker first, then an open confirm, and only then calls fn
   * (usually the script's close). Runs before the script's own keydown listeners.
   */
  let escapeFn = null;
  function onEscape(fn) { escapeFn = fn; }

  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") {
      if (closePickers()) { e.stopImmediatePropagation(); return; }
      if (confirmDone) { confirmDone(false); e.stopImmediatePropagation(); return; }
      if (escapeFn) { escapeFn(e); e.stopImmediatePropagation(); }
    } else if (e.key === "Enter" && confirmDone) {
      e.preventDefault();
      e.stopImmediatePropagation();
      confirmDone(true);
    }
  }, true);

  // ------------------------------------------------------------ Font check

  // If the game ever refuses fonts from another resource, say so in F8 instead of failing quietly.
  // Only on pages that load ez.css: one with its own look (ez_pausemenu, ez_scene) has no Crock to check.
  const usesCrock = document.fonts && [...document.fonts].some((face) => face.family.replace(/["']/g, "") === "Crock");
  if (usesCrock) {
    document.fonts.load('1em Crock').then((faces) => {
      if (!faces.length) console.warn(`[ez_bridge] Crock font did not load in ${RESOURCE} (from ${BASE}fonts/)`);
    }).catch(() => console.warn(`[ez_bridge] Crock font failed in ${RESOURCE}`));
  }

  window.EZ = Object.freeze({
    version: "2.28.0",
    IN_GAME, RESOURCE, BASE,
    $, esc, post, onMessage,
    toast, sound, confirm,
    picker, closePickers,
    keepNumeric, onEscape,
  });

  // The player's theme on the window, for the pages listed there
  const looks = document.createElement("script");
  looks.src = `${BASE}looks.js`;
  document.head.appendChild(looks);
})();
