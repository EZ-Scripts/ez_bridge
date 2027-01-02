/* Walkthrough: a few tips, each pointing at a part of the screen (README.md, "Walkthrough").
 * A step can also be hands-on: the part in the frame can be clicked and typed in, everything else can't.
 * Load ui/walkthrough.css with it. The script that uses it gives and takes the NUI focus. */
window.EzWalkthrough = (() => {
    const vh = () => window.innerHeight / 100;
    const clamp = (value, low, high) => Math.max(low, Math.min(high, value));

    let root = null;
    let parts = {};
    let options = {};
    let index = 0;
    let active = false;
    let paused = false; // off the screen for a moment (a preview in game), pause()
    let isDone = false; // the task of this step
    let timer = null; // watches a hands-on step
    let nextTimer = null;
    let leaveTimer = null; // running = the next Skip or Escape really leaves

    const TICK = 120; // ms between looks at a hands-on step
    const NEXT_DELAY = 550; // ms the tick shows before a step with task.next moves on
    const LEAVE_TIME = 3000; // ms to confirm leaving (confirmLeave)
    const WAIT_MAX = 2000; // ms a task.auto with task.wait gets, for one that needs an answer first
    const COUNT_FROM = 9; // this many steps or more: "3 / 14" in place of the dots

    const step = () => options.steps[index];
    const isHandsOn = () => !!(step().task || step().free);

    function build() {
        root = document.createElement("div");
        root.className = "ez-walk";
        root.hidden = true;
        root.innerHTML = `
            <div class="ez-walk__spot"></div>
            <i class="ez-walk__wall"></i><i class="ez-walk__wall"></i><i class="ez-walk__wall"></i><i class="ez-walk__wall"></i>
            <div class="ez-walk__card">
                <i class="ez-walk__arrow"></i>
                <div class="ez-walk__title"></div>
                <div class="ez-walk__text"></div>
                <div class="ez-walk__task" hidden></div>
                <div class="ez-walk__foot">
                    <div class="ez-walk__dots"></div>
                    <button class="ez-walk__skip" type="button"></button>
                    <button class="ez-walk__btn ez-walk__btn--back" type="button">Back</button>
                    <button class="ez-walk__btn ez-walk__btn--next" type="button"></button>
                </div>
            </div>`;
        for (const name of ["spot", "card", "arrow", "title", "text", "task", "dots", "skip"]) parts[name] = root.querySelector(`.ez-walk__${name}`);
        parts.back = root.querySelector(".ez-walk__btn--back");
        parts.next = root.querySelector(".ez-walk__btn--next");
        parts.walls = [...root.querySelectorAll(".ez-walk__wall")];
        parts.skip.addEventListener("click", () => { if (mayLeave()) finish(true); });
        parts.back.addEventListener("click", () => go(-1));
        parts.next.addEventListener("click", next);
        root.addEventListener("contextmenu", (e) => e.preventDefault());
        document.body.append(root);
    }

    function setRect(el, rect) {
        for (const [name, value] of Object.entries(rect)) el.style[name] = `${value}px`;
    }

    /** Everything round the hole takes the clicks, so only what is in it can be used */
    function placeWalls(box) {
        const screenW = window.innerWidth, screenH = window.innerHeight;
        const right = box.left + box.width, bottom = box.top + box.height;
        const rects = [
            { left: 0, top: 0, width: screenW, height: Math.max(0, box.top) },
            { left: 0, top: bottom, width: screenW, height: Math.max(0, screenH - bottom) },
            { left: 0, top: box.top, width: Math.max(0, box.left), height: box.height },
            { left: right, top: box.top, width: Math.max(0, screenW - right), height: box.height },
        ];
        parts.walls.forEach((wall, i) => setRect(wall, rects[i]));
    }

    function union(a, b) {
        const left = Math.min(a.left, b.left), top = Math.min(a.top, b.top);
        return {
            left, top,
            width: Math.max(a.left + a.width, b.left + b.width) - left,
            height: Math.max(a.top + a.height, b.top + b.height) - top,
        };
    }

    /** Beside the box (step.side), or false when there is no room on either side */
    function placeBeside(box, width, height) {
        const gap = 2 * vh(), margin = 1.5 * vh();
        const lefts = { left: box.left - gap - width, right: box.left + box.width + gap };
        const fits = { left: lefts.left >= margin, right: lefts.right + width + margin <= window.innerWidth };
        const side = [step().side, step().side === "left" ? "right" : "left"].find((name) => fits[name]);
        if (!side) return false;
        const middle = box.top + box.height / 2;
        const top = clamp(middle - height / 2, margin, Math.max(margin, window.innerHeight - height - margin));
        parts.card.classList.add(`is-${side}`);
        setRect(parts.card, { left: lefts[side], top });
        parts.arrow.style.left = "";
        setRect(parts.arrow, { top: clamp(middle - top, gap, height - gap) });
        return true;
    }

    /** The hole over the box and the card above it, or below when there is no room. Without a box: card in the middle */
    function place() {
        if (!active) return;
        const { card, spot, arrow } = parts;
        const width = card.offsetWidth, height = card.offsetHeight;
        const screenW = window.innerWidth, screenH = window.innerHeight;
        const box = step().box?.();
        root.classList.toggle("is-centred", !box);
        root.classList.toggle("is-open", !!box && isHandsOn());
        if (!box) {
            setRect(spot, { left: screenW / 2, top: screenH / 2, width: 0, height: 0 }); // under the card
            setRect(card, { left: (screenW - width) / 2, top: (screenH - height) / 2 });
            return;
        }
        const more = step().more?.(); // opened by the box, such as a suggestion list: in the hole, but the card stays put
        const hole = more ? union(box, more) : box;
        setRect(spot, hole);
        if (isHandsOn()) placeWalls(hole);
        card.classList.remove("is-left", "is-right");
        arrow.style.top = "";
        if (step().side && placeBeside(box, width, height)) return card.classList.remove("is-above", "is-below");
        const gap = 2 * vh(), margin = 1.5 * vh();
        const middle = box.left + box.width / 2;
        const left = clamp(middle - width / 2, margin, screenW - width - margin);
        const isAbove = box.top - gap - height >= margin;
        const top = isAbove ? box.top - gap - height : Math.min(screenH - height - margin, box.top + box.height + gap);
        card.classList.toggle("is-above", isAbove);
        card.classList.toggle("is-below", !isAbove);
        setRect(card, { left, top });
        setRect(arrow, { left: clamp(middle - left, gap, width - gap) });
    }

    function drawTask() {
        const task = step().task;
        parts.task.hidden = !task;
        if (task) parts.task.innerHTML = `<i></i><span>${task.html}</span>`;
        parts.task.classList.toggle("is-done", isDone);
        const isWaiting = !!task && !isDone;
        const isLast = index === options.steps.length - 1;
        parts.next.classList.toggle("is-waiting", isWaiting);
        parts.next.textContent = isWaiting ? (task.auto ? "Do it for me" : "Skip this") : isLast ? (options.lastLabel || "Got it") : "Next";
    }

    function draw() {
        const isLast = index === options.steps.length - 1;
        const count = options.steps.length;
        stopTimers();
        if (isHandsOn()) document.activeElement?.blur?.();
        step().enter?.();
        isDone = !!step().task?.done();
        parts.title.textContent = step().title;
        parts.text.innerHTML = step().html;
        parts.dots.innerHTML = count >= COUNT_FROM
            ? `<span class="ez-walk__count">${index + 1} / ${count}</span>`
            : options.steps.map((_, i) => `<i class="${i === index ? "is-on" : ""}"></i>`).join("");
        drawSkip();
        parts.skip.hidden = isLast;
        parts.back.hidden = index === 0 || !!step().noBack;
        drawTask();
        place();
        if (isHandsOn()) timer = setInterval(tick, TICK);
    }

    /** The page moves under a hands-on step (scrolling, lists opening), and its task gets done there */
    function tick() {
        if (paused) return;
        const task = step().task;
        const done = !!task?.done();
        if (task && done !== isDone) {
            isDone = done;
            drawTask();
            clearTimeout(nextTimer);
            if (done && task.next) nextTimer = setTimeout(() => go(1), NEXT_DELAY);
        }
        place();
    }

    function stopTimers() {
        clearInterval(timer);
        clearTimeout(nextTimer);
        clearTimeout(leaveTimer);
        leaveTimer = null;
    }

    function drawSkip() {
        parts.skip.textContent = leaveTimer ? "Again to leave" : options.leaveLabel || (options.isReplay ? "Close" : "Skip");
    }

    /** With confirmLeave the first Skip or Escape only asks */
    function mayLeave() {
        if (!options.confirmLeave || leaveTimer || index === options.steps.length - 1) return true;
        leaveTimer = setTimeout(() => {
            leaveTimer = null;
            drawSkip();
        }, LEAVE_TIME);
        drawSkip();
        return false;
    }

    function stop() {
        if (!active) return;
        active = false;
        paused = false;
        stopTimers();
        root.hidden = true;
    }

    function finish(isSkipped = false) {
        stop();
        options.onFinish?.(isSkipped);
    }

    function go(by) {
        if (index + by >= options.steps.length) return finish();
        index = Math.max(0, index + by);
        draw();
    }

    /** The Next button: on a task that isn't done yet it does it (task.auto) or passes over it */
    function next() {
        const task = step().task;
        if (!task || isDone || !task.auto) return go(1);
        task.auto();
        if (!task.done()) { // couldn't: never leave anyone stuck on a step
            if (!task.wait) return go(1);
            clearTimeout(nextTimer);
            nextTimer = setTimeout(() => go(1), WAIT_MAX); // tick() drops this once it's done
            return;
        }
        tick();
    }

    function start(newOptions) {
        if (active || !newOptions.steps.length) return;
        if (!root) build();
        options = newOptions;
        index = 0;
        active = true;
        paused = false;
        root.hidden = false;
        draw();
    }

    /** Off the screen without ending, and back */
    function pause(on) {
        if (!active) return;
        paused = on;
        root.hidden = on;
        if (!on) place();
    }

    /** Typing in the part that is open goes to the page */
    function isTyping(e) {
        return isHandsOn() && !root.contains(e.target) && /^(INPUT|SELECT|TEXTAREA)$/.test(e.target.tagName)
            && e.key !== "Escape" && e.key !== "Tab";
    }

    window.addEventListener("keydown", (e) => {
        if (!active || paused || isTyping(e)) return;
        e.preventDefault();
        e.stopImmediatePropagation();
        if (e.repeat) return;
        const isWaiting = step().task && !isDone;
        if ((e.key === "ArrowRight" || e.key === "Enter") && !isWaiting) go(1);
        else if (e.key === "ArrowLeft" && !step().noBack) go(-1);
    }, true);
    // on key up, so the game doesn't see the same Escape and open its menu
    window.addEventListener("keyup", (e) => {
        if (!active || paused || e.key !== "Escape") return;
        e.stopImmediatePropagation();
        if (!mayLeave()) return;
        stop();
        options.onClose?.();
    }, true);
    window.addEventListener("resize", place);

    return { start, stop, place, pause, isActive: () => active, hasTasks: true };
})();
