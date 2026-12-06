if (location.pathname.replace(/\/$/, '') === '/admin/preview' && window.parent !== window) {
  window.addEventListener('message', event => {
    if (event.origin !== location.origin || event.source !== window.parent || event.data?.type !== 'portfolio-draft') return;
    window.dispatchEvent(new CustomEvent('portfolio-preview', { detail: JSON.stringify(event.data.content) }));
  });
}
