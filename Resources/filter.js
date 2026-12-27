// Runs inside each page before it loads. The app sets window.__sidedoorOptions first.
(function (root) {
  const onHost = (host, domain) => host === domain || host.endsWith('.' + domain);

  // Returns the URL to visit instead, or null if this page is fine.
  function redirectFor(href, o) {
    const url = new URL(href);
    const path = url.pathname.replace(/\/+$/, '') || '/';
    let target = null;

    if (onHost(url.hostname, 'instagram.com')) {
      const home = o.messagesOnly ? '/direct/inbox/' : '/';
      const reel = path.match(/^\/reels\/([^/]+)$/);
      if (o.hideShortVideos && reel && reel[1] !== 'audio') {
        target = '/p/' + reel[1] + '/'; // a reel someone sent you: show it alone, without the endless feed
      } else if (o.hideShortVideos && path === '/reels') {
        target = home;
      } else if (o.hideExplore && path === '/explore') {
        target = '/explore/search/'; // keep search, drop the grid
      } else if (o.messagesOnly && path === '/') {
        target = home;
      }
    } else if (onHost(url.hostname, 'youtube.com')) {
      const short = path.match(/^\/shorts\/([^/]+)$/);
      if (o.hideShortVideos && short) target = '/watch?v=' + encodeURIComponent(short[1]);
      else if (o.hideShortVideos && path === '/shorts') target = '/';
    }
    return target ? url.origin + target : null;
  }

  function cssFor(host, o) {
    const hide = [];
    if (onHost(host, 'instagram.com')) {
      if (o.hideShortVideos) hide.push('a[href="/reels/"]');
      if (o.hideSponsored) hide.push('article[data-sidedoor-hide]');
    } else if (onHost(host, 'youtube.com')) {
      if (o.hideShortVideos) {
        hide.push(
          'ytm-reel-shelf-renderer',
          'ytm-shorts-lockup-view-model',
          'ytm-rich-section-renderer:has(a[href^="/shorts"])',
          'grid-shelf-view-model:has(a[href^="/shorts"])',
          'ytm-pivot-bar-item-renderer:has(.pivot-shorts)',
          'ytm-video-with-context-renderer:has(a[href^="/shorts"])'
        );
      }
      if (o.hideSponsored) hide.push('ad-slot-renderer', 'ytm-promoted-video-renderer');
    }
    // One rule each, so a selector the browser rejects can't disable the others.
    return hide.map((s) => s + '{display:none!important}').join('\n');
  }

  if (typeof module !== 'undefined' && module.exports) {
    module.exports = { redirectFor, cssFor };
    return;
  }

  const options = root.__sidedoorOptions;
  if (!options) return;

  const check = () => {
    const target = redirectFor(location.href, options);
    if (target && target !== location.href) location.replace(target);
  };

  // These sites change pages without reloading, so watch their history calls too.
  for (const name of ['pushState', 'replaceState']) {
    const original = history[name];
    history[name] = function (...args) {
      const result = original.apply(this, args);
      check();
      return result;
    };
  }
  addEventListener('popstate', check);
  check();

  const sheet = new CSSStyleSheet();
  sheet.replaceSync(cssFor(location.hostname, options));
  document.adoptedStyleSheets = [...document.adoptedStyleSheets, sheet];

  if (options.hideSponsored && onHost(location.hostname, 'instagram.com')) {
    const labels = new Set(['Sponsored', 'Suggested for you']); // English interface only
    let queued = false;
    const scan = () => {
      queued = false;
      for (const article of document.querySelectorAll('article')) {
        const match = [...article.querySelectorAll('span')].some((s) => labels.has(s.textContent.trim()));
        article.toggleAttribute('data-sidedoor-hide', match);
      }
    };
    new MutationObserver(() => {
      if (!queued) {
        queued = true;
        requestAnimationFrame(scan);
      }
    }).observe(document, { childList: true, subtree: true });
  }
})(globalThis);
