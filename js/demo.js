(function () {
    const videos = document.querySelectorAll('.demo-screen video');
    if (!videos.length) return;

    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

    videos.forEach(video => {
        if (reduced) {
            video.removeAttribute('autoplay');
            video.pause();
            video.controls = true;
            return;
        }
        if (!('IntersectionObserver' in window)) return;
        new IntersectionObserver(entries => {
            const visible = entries[entries.length - 1].isIntersecting;
            if (visible) {
                const p = video.play();
                if (p && p.catch) p.catch(() => {});
            } else {
                video.pause();
            }
        }, { threshold: 0.25 }).observe(video);
    });
})();
