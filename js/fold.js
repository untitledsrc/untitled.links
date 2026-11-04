(() => {
    const COLLAPSED = 190;
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    document.querySelectorAll('.code-collapse').forEach(box => {
        const inner = box.querySelector('.code-collapse-inner');
        const btn = box.querySelector('.code-expand');
        if (!inner || !btn) return;

        const closedLabel = btn.textContent;
        const openLabel = btn.dataset.openLabel || 'свернуть';

        const settle = () => {
            if (box.classList.contains('is-open')) inner.style.maxHeight = 'none';
        };

        inner.addEventListener('transitionend', e => {
            if (e.propertyName === 'max-height') settle();
        });

        const open = () => {
            box.classList.add('is-open');
            btn.setAttribute('aria-expanded', 'true');
            btn.textContent = openLabel;
            inner.style.maxHeight = inner.scrollHeight + 'px';
            if (reduced) settle();
        };

        const close = () => {
            inner.style.maxHeight = inner.scrollHeight + 'px';
            void inner.offsetHeight;
            box.classList.remove('is-open');
            btn.setAttribute('aria-expanded', 'false');
            btn.textContent = closedLabel;
            inner.style.maxHeight = COLLAPSED + 'px';
        };

        btn.addEventListener('click', () => {
            if (box.classList.contains('is-open')) close(); else open();
        });
    });
})();
