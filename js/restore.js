(() => {
    const sync = () => {
        const h = window.innerHeight;
        document.querySelectorAll('.reveal:not(.in-view)').forEach(el => {
            const r = el.getBoundingClientRect();
            if (r.bottom > 0 && r.top < h * 0.92) el.classList.add('in-view');
        });
    };

    const later = () => {
        sync();
        setTimeout(sync, 150);
        setTimeout(sync, 600);
    };

    window.addEventListener('pageshow', later);
    window.addEventListener('load', later);
    window.addEventListener('hashchange', () => setTimeout(sync, 100));
})();
