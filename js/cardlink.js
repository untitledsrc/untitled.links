document.addEventListener('click', e => {
    if (e.defaultPrevented || e.button !== 0) return;
    const card = e.target.closest('.card-link');
    if (!card || e.target.closest('a')) return;
    const link = card.querySelector('a[href]');
    if (link) window.open(link.href, '_blank', 'noopener');
});
