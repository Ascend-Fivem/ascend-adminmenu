const panels = document.getElementById('panels');
const labels = document.getElementById('labels');
const crosshair = document.getElementById('crosshair');

/** @type {Map<string, HTMLElement>} */
const open = new Map();

/** A Lua table without anything in it can arrive as an object. */
const toList = (value) => (Array.isArray(value) ? value : []);

const make = (tag, text) => {
    const element = document.createElement(tag);
    if (text !== undefined) element.textContent = text;
    return element;
};

const showPanel = ({ id, title, lines, help }) => {
    let panel = open.get(id);

    if (!panel) {
        panel = make('section');
        panel.className = 'panel';
        panels.append(panel);
        open.set(id, panel);
    }

    const list = make('dl');
    for (const [name, value] of toList(lines)) list.append(make('dt', name), make('dd', value));

    panel.replaceChildren(make('h1', title), list);
    if (help) panel.append(make('p', help));
};

const hidePanel = ({ id }) => {
    open.get(id)?.remove();
    open.delete(id);
};

/** The same elements are used again: the texts move 30 times a second. */
const showLabels = (message) => {
    const list = toList(message.labels);

    while (labels.children.length < list.length) {
        const label = make('div');
        label.className = 'label';
        label.append(make('b'), make('span'));
        labels.append(label);
    }

    while (labels.children.length > list.length) labels.lastChild.remove();

    list.forEach(({ x, y, title, text }, i) => {
        const label = labels.children[i];
        const [name, details] = label.children;

        if (name.textContent !== title) name.textContent = title;
        if (details.textContent !== text) details.textContent = text;

        const left = x * window.innerWidth;
        const top = y * window.innerHeight;
        label.style.transform = `translate(${left}px, ${top}px) translate(-50%, -50%)`;
    });
};

const actions = {
    panel: showPanel,
    hidePanel,
    labels: showLabels,
    crosshair: ({ isShown }) => { crosshair.hidden = !isShown; },
};

window.addEventListener('message', ({ data }) => actions[data?.action]?.(data));
