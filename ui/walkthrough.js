/* Walkthrough: a few tips, each pointing at a part of the screen (README.md, "Walkthrough").
 * Load ui/walkthrough.css with it. The script that uses it gives and takes the NUI focus. */
window.EzWalkthrough = (() => {
    const vh = () => window.innerHeight / 100;
    const clamp = (value, low, high) => Math.max(low, Math.min(high, value));

    let root = null;
    let parts = {};
    let options = {};
    let index = 0;
    let active = false;

    function build() {
        root = document.createElement("div");
        root.className = "ez-walk";
        root.hidden = true;
        root.innerHTML = `
            <div class="ez-walk__spot"></div>
            <div class="ez-walk__card">
                <i class="ez-walk__arrow"></i>
                <div class="ez-walk__title"></div>
                <div class="ez-walk__text"></div>
                <div class="ez-walk__foot">
                    <div class="ez-walk__dots"></div>
                    <button class="ez-walk__skip" type="button"></button>
                    <button class="ez-walk__btn ez-walk__btn--back" type="button">Back</button>
                    <button class="ez-walk__btn ez-walk__btn--next" type="button"></button>
                </div>
            </div>`;
        for (const name of ["spot", "card", "arrow", "title", "text", "dots", "skip"]) parts[name] = root.querySelector(`.ez-walk__${name}`);
        parts.back = root.querySelector(".ez-walk__btn--back");
        parts.next = root.querySelector(".ez-walk__btn--next");
        parts.skip.addEventListener("click", finish);
        parts.back.addEventListener("click", () => go(-1));
        parts.next.addEventListener("click", () => go(1));
        root.addEventListener("contextmenu", (e) => e.preventDefault());
        document.body.append(root);
    }

    function setRect(el, rect) {
        for (const [name, value] of Object.entries(rect)) el.style[name] = `${value}px`;
    }

    /** The hole over the box and the card above it, or below when there is no room. Without a box: card in the middle */
    function place() {
        if (!active) return;
        const { card, spot, arrow } = parts;
        const width = card.offsetWidth, height = card.offsetHeight;
        const screenW = window.innerWidth, screenH = window.innerHeight;
        const box = options.steps[index].box?.();
        root.classList.toggle("is-centred", !box);
        if (!box) {
            setRect(spot, { left: screenW / 2, top: screenH / 2, width: 0, height: 0 }); // under the card
            setRect(card, { left: (screenW - width) / 2, top: (screenH - height) / 2 });
            return;
        }
        setRect(spot, box);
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

    function draw() {
        const step = options.steps[index];
        const isLast = index === options.steps.length - 1;
        parts.title.textContent = step.title;
        parts.text.innerHTML = step.html;
        parts.dots.innerHTML = options.steps.map((_, i) => `<i class="${i === index ? "is-on" : ""}"></i>`).join("");
        parts.skip.textContent = options.isReplay ? "Close" : "Skip";
        parts.skip.hidden = isLast;
        parts.back.hidden = index === 0;
        parts.next.textContent = isLast ? "Got it" : "Next";
        place();
    }

    function stop() {
        if (!active) return;
        active = false;
        root.hidden = true;
    }

    function finish() {
        stop();
        options.onFinish?.();
    }

    function go(by) {
        if (index + by >= options.steps.length) return finish();
        index = Math.max(0, index + by);
        draw();
    }

    function start(newOptions) {
        if (active || !newOptions.steps.length) return;
        if (!root) build();
        options = newOptions;
        index = 0;
        active = true;
        root.hidden = false;
        draw();
    }

    window.addEventListener("keydown", (e) => {
        if (!active) return;
        e.preventDefault();
        e.stopImmediatePropagation();
        if (e.repeat) return;
        if (e.key === "ArrowRight" || e.key === "Enter") go(1);
        else if (e.key === "ArrowLeft") go(-1);
    }, true);
    // on key up, so the game doesn't see the same Escape and open its menu
    window.addEventListener("keyup", (e) => {
        if (!active || e.key !== "Escape") return;
        e.stopImmediatePropagation();
        stop();
        options.onClose?.();
    }, true);
    window.addEventListener("resize", place);

    return { start, stop, place, isActive: () => active };
})();
