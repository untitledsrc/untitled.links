(() => {
    const KEY = 'untitled.links:collapsed';
    const heads = Array.from(document.querySelectorAll('#soft > h2.sub-heading[id]'));
    if (!heads.length) return;

    const load = () => {
        try { return JSON.parse(localStorage.getItem(KEY)) || []; } catch (e) { return []; }
    };
    const save = list => {
        try { localStorage.setItem(KEY, JSON.stringify(list)); } catch (e) {}
    };

    const gridOf = head => {
        const next = head.nextElementSibling;
        return next && next.classList.contains('software-grid') ? next : null;
    };

    const set = (head, collapsed) => {
        const grid = gridOf(head);
        if (!grid) return;
        grid.classList.toggle('is-collapsed', collapsed);
        head.setAttribute('aria-expanded', String(!collapsed));
        const mark = head.querySelector('.fold-mark');
        if (mark) mark.textContent = collapsed ? '[+]' : '[−]';
    };

    const stored = load();

    heads.forEach(head => {
        const grid = gridOf(head);
        if (!grid) return;
        if (!grid.id) grid.id = head.id + '-grid';
        const mark = document.createElement('span');
        mark.className = 'fold-mark';
        mark.setAttribute('aria-hidden', 'true');
        head.appendChild(mark);
        head.setAttribute('role', 'button');
        head.setAttribute('tabindex', '0');
        head.setAttribute('aria-controls', grid.id);
        set(head, stored.includes(head.id));

        const toggle = () => {
            const collapsed = !grid.classList.contains('is-collapsed');
            set(head, collapsed);
            const list = heads.filter(h => gridOf(h) && gridOf(h).classList.contains('is-collapsed')).map(h => h.id);
            save(list);
        };

        head.addEventListener('click', toggle);
        head.addEventListener('keydown', e => {
            if (e.key === 'Enter' || e.key === ' ') {
                e.preventDefault();
                toggle();
            }
        });
    });

    const reveal = () => {
        const head = heads.find(h => '#' + h.id === location.hash);
        if (head) set(head, false);
    };
    window.addEventListener('hashchange', reveal);
    reveal();
})();
