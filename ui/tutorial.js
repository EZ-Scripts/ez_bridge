"use strict";
/* ez_bridge: what the hands-on tutorials of the admin panels share (README.md, "Tutorials"). On window.EzTutorial.
 * Load ui/ez.css, ui/ez.js and ui/walkthrough.css / .js with it. The lessons and the practice data are the script's own.
 * Only ever ADD here, like ez.js. */
window.EzTutorial = (() => {
    const PADDING = 0.8; // vh between a part and the frame round it
    const vh = () => window.innerHeight / 100;

    /** Every .scroll an element is in, the nearest first: a list can scroll inside an editor that scrolls too */
    function scrollersOf(el) {
        const found = [];
        for (let at = el?.closest(".scroll"); at; at = at.parentElement?.closest(".scroll")) found.push(at);
        return found;
    }

    /** The frame round these elements. Inside a list or editor (.scroll) only the part that is scrolled into view counts */
    function boxOf(...elements) {
        const shown = elements.filter((el) => el && el.getBoundingClientRect().height);
        if (!shown.length) return null;
        const rects = shown.map((el) => el.getBoundingClientRect());
        const pad = PADDING * vh();
        const left = Math.min(...rects.map((r) => r.left)) - pad, right = Math.max(...rects.map((r) => r.right)) + pad;
        let top = Math.min(...rects.map((r) => r.top)) - pad, bottom = Math.max(...rects.map((r) => r.bottom)) + pad;
        for (const scroller of scrollersOf(shown[0])) {
            const view = scroller.getBoundingClientRect();
            top = Math.max(top, view.top - pad);
            bottom = Math.min(bottom, view.bottom + pad);
        }
        return bottom > top ? { left, top, width: right - left, height: bottom - top } : null;
    }

    /** The open suggestion list */
    function openList() {
        const r = document.querySelector(".picker__list:not(.hidden)")?.getBoundingClientRect();
        return r && r.height ? { left: r.left, top: r.top, width: r.width, height: r.height } : null;
    }

    /** Scrolls their .scroll so these are in the middle, or start at the top when they are too tall */
    function reveal(...elements) {
        const found = elements.filter(Boolean);
        for (const scroller of scrollersOf(found[0])) {
            const rects = found.map((el) => el.getBoundingClientRect()); // again each time, scrolling moved them
            const view = scroller.getBoundingClientRect();
            const top = Math.min(...rects.map((r) => r.top)), bottom = Math.max(...rects.map((r) => r.bottom));
            scroller.scrollTop += top - view.top - Math.max(1.5 * vh(), (view.height - (bottom - top)) / 2);
        }
    }

    /**
     * A step about a part of the panel. find() gives its element or a list of them, looked up again each time because
     * panels redraw. The card goes to the left of it unless the step says otherwise (side)
     */
    function at(find, step) {
        const elements = () => [].concat(find());
        return {
            side: "left",
            box: () => boxOf(...elements()),
            more: openList,
            ...step,
            enter() {
                step.enter?.();
                reveal(...elements());
            },
        };
    }

    /** Sets a field the way typing or picking would */
    function fill(el, value) {
        if (!el) return;
        el.value = value;
        el.dispatchEvent(new Event("input", { bubbles: true }));
        el.dispatchEvent(new Event("change", { bubbles: true }));
    }

    /**
     * The Tutorial button, the window to pick a lesson, and starting and ending one. opts:
     *   button        the panel's own button, hidden until now
     *   lessons()     [{ key, title, text, setup?(), steps() }]
     *   canOpen(then) calls then() when the panel is free (nothing unsaved)
     *   enter()       the panel goes over to practice data
     *   leave()       and back. Called once, however the lesson ends
     *   render()      draws the panel, after enter() and the lesson's setup()
     * Returns { stop, pause }: stop() when the panel closes or loads again, pause(on) while a preview plays
     */
    function create(opts) {
        const finished = new Set(); // lessons done since the page was loaded
        let chooser = null;
        let isOn = false;

        function leave() {
            if (!isOn) return;
            isOn = false;
            opts.leave();
        }

        function begin(lesson) {
            closeChooser();
            isOn = true;
            opts.enter();
            lesson.setup?.();
            opts.render();
            EzWalkthrough.start({
                steps: lesson.steps().filter(Boolean),
                leaveLabel: "Leave",
                lastLabel: "Finish",
                confirmLeave: true,
                onFinish(isSkipped) {
                    leave();
                    if (isSkipped) return;
                    finished.add(lesson.key);
                    EZ.sound("selected", 0.3);
                    openChooser();
                },
                onClose: leave,
            });
        }

        function openChooser() {
            closeChooser();
            const lessons = opts.lessons();
            chooser = document.createElement("div");
            chooser.className = "modal";
            chooser.innerHTML = `<div class="modal__box">
                <h2>Tutorial</h2>
                <div class="modal__body">
                    <p class="muted">You use the real panel in practice mode. Nothing you do in here is saved.</p>
                    ${lessons.map((l) => {
                        const isDone = finished.has(l.key);
                        return `<div class="ez-lesson">
                            <div><b>${EZ.esc(l.title)}</b><small>${EZ.esc(l.text)}</small></div>
                            ${isDone ? '<span class="chip chip--gold">Done</span>' : ""}
                            <button class="btn btn--small ${isDone ? "" : "btn--primary"} framed" data-lesson="${EZ.esc(l.key)}">${isDone ? "Again" : "Start"}</button>
                        </div>`;
                    }).join("")}
                </div>
                <div class="modal__actions"><button class="btn framed" data-lesson="">Close</button></div>
            </div>`;
            chooser.addEventListener("click", (e) => {
                if (e.target === chooser) return closeChooser();
                const button = e.target.closest("[data-lesson]");
                if (!button) return;
                EZ.sound("button", 0.2);
                const lesson = lessons.find((l) => l.key === button.dataset.lesson);
                if (lesson) begin(lesson);
                else closeChooser();
            });
            (document.getElementById("app") || document.body).append(chooser);
        }

        function closeChooser() {
            chooser?.remove();
            chooser = null;
        }

        opts.button.classList.remove("hidden");
        opts.button.addEventListener("click", () => {
            opts.button.blur();
            if (isOn) return;
            opts.canOpen(() => {
                EZ.sound("button", 0.2);
                openChooser();
            });
        });
        window.addEventListener("keydown", (e) => {
            if (!chooser || e.key !== "Escape") return;
            e.preventDefault();
            e.stopImmediatePropagation();
            closeChooser();
        }, true);

        return {
            stop() {
                closeChooser();
                if (!isOn) return;
                EzWalkthrough.stop();
                leave();
            },
            pause(on) {
                if (isOn) EzWalkthrough.pause(on);
            },
        };
    }

    return { at, boxOf, openList, reveal, fill, create };
})();
