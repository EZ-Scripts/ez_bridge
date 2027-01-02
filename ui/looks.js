"use strict";
/* ez_bridge: puts the player's theme on an ez script's window. Loaded by ez.js, nothing to add in the script.
 *
 * The theme comes from whoever calls the client export SetLook (client/looks.lua), on Bright Falls the satchel.
 * No theme, no answer or a page that isn't listed: the normal look.
 *
 * PAGES: the scripts whose window has been checked with every theme. Take one out to switch it off there.
 */
(function () {
  const PAGES = ["ez_banking", "ez_books", "ez_crafting", "ez_donations", "ez_fasttravel", "ez_society", "ez_stores"];
  /* the ones in looks.css; any other (the satchel's light paper "ledger") shows the normal look */
  const LOOKS = ["satchel", "saddle", "rail", "saloon", "marshal", "outlaw", "rose", "snow"];
  const ASK_AGAIN_MS = 3000;

  if (!window.EZ || !PAGES.includes(EZ.RESOURCE)) return;

  const NAME = /^[a-z]{1,20}$/;
  const COLOUR = /^\d{1,3}, ?\d{1,3}, ?\d{1,3}$/;
  let askedAt = 0;
  let hasCss = false;

  /** look = { look, bg, colour }; anything else is the normal look */
  function apply(look) {
    const body = document.body;
    const name = look && LOOKS.includes(look.look) ? look.look : "";
    if (!name) {
      body.removeAttribute("data-ez-look");
      body.removeAttribute("data-ez-bg");
    } else {
      if (!hasCss) {
        hasCss = true;
        const link = document.createElement("link");
        link.rel = "stylesheet";
        link.href = `${EZ.BASE}looks.css`;
        document.head.appendChild(link); // last, after the script's own css
      }
      body.setAttribute("data-ez-look", name);
      if (NAME.test(look.bg)) body.setAttribute("data-ez-bg", look.bg);
      else body.removeAttribute("data-ez-bg");
    }
    const colour = name && COLOUR.test(look.colour) ? look.colour : "";
    for (const [key, value] of [["--look-accent", colour], ["--look-hover", colour && `rgb(${colour})`]]) {
      if (value) body.style.setProperty(key, value);
      else body.style.removeProperty(key);
    }
  }

  function ask() {
    const now = Date.now();
    if (!EZ.IN_GAME || now - askedAt < ASK_AGAIN_MS) return;
    askedAt = now;
    fetch("https://ez_bridge/look", { method: "POST", body: "{}" }).then((r) => r.json()).then(apply).catch(() => {});
  }

  // at the start, and again when the game sends the page something (it's being opened)
  ask();
  window.addEventListener("message", ask);

  window.EZLooks = { apply }; // browser preview: EZLooks.apply({ look: "saloon", bg: "purple" })
})();
