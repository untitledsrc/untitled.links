(() => {
    const sections = Array.from(document.querySelectorAll('.content-section'));
    if (!sections.length) return;
    let current = null;
    let ticking = false;

    const pick = () => {
        ticking = false;
        const line = window.innerHeight * 0.45;
        let best = null;
        let bestDist = Infinity;
        sections.forEach(s => {
            const r = s.getBoundingClientRect();
            const d = line < r.top ? r.top - line : line > r.bottom ? line - r.bottom : 0;
            if (d < bestDist) { bestDist = d; best = s; }
        });
        if (best === current) return;
        current = best;
        sections.forEach(s => s.classList.toggle('is-away', s !== current));
    };

    const request = () => {
        if (ticking) return;
        ticking = true;
        requestAnimationFrame(pick);
    };

    window.addEventListener('scroll', request, { passive: true });
    window.addEventListener('resize', request);
    pick();
})();
