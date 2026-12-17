// Navigation, search and connection handling. Page addresses live in the URL
// hash, so the browser's back button, bookmarks and reloads all work.
(() => {
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  let first = true;

  function show() {
    const id = (location.hash || '#home').slice(1).split('?')[0];
    if (id === 'main') { $('#main .page.on')?.focus(); return; }
    const page = document.getElementById('page-' + id) || document.getElementById('page-404');
    $$('.page').forEach(p => p.classList.toggle('on', p === page));
    const pid = page.id.slice(5), title = page.dataset.title;
    $$('.side a[data-go]').forEach(a => {
      const on = a.dataset.go === pid && !a.classList.contains('brand') && !(a.classList.contains('nav-main') && a.nextElementSibling);
      a.classList.toggle('on', on); on ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current');
    });
    let section = null;
    $$('.nav-top > li').forEach(li => { const on = $$('a', li).some(a => a.dataset.go === pid); li.classList.toggle('on', on); if (on) section = li; });
    crumbs(section, pid, title);
    document.title = pid === 'home' ? 'FPT Research' : title + ' | FPT Research';
    document.body.classList.remove('menu'); $('#menu').setAttribute('aria-expanded', 'false');
    if (!first) { window.scrollTo(0, 0); page.focus({ preventScroll: true }); }
    first = false;
    // Tell Shiny which outputs are now visible, then let charts and tables take their real width.
    window.jQuery(page).trigger('shown');
    setTimeout(() => { window.dispatchEvent(new Event('resize')); }, 60);
  }

  function crumbs(section, pid, title) {
    const nav = $('#crumbs'); nav.replaceChildren();
    const add = (text, href) => { if (nav.childNodes.length) nav.append(Object.assign(document.createElement('span'), { textContent: '/', ariaHidden: 'true' })); const e = document.createElement(href ? 'a' : 'span'); e.textContent = text; if (href) e.href = href; else e.setAttribute('aria-current', 'page'); nav.append(e); };
    if (pid === 'home') return add('Home');
    add('Home', '#home');
    if (section && $('.nav-sub', section)) { const m = $('.nav-main', section); add($('span', m).textContent, '#' + m.dataset.go); }
    add(title);
  }

  // Search
  const items = JSON.parse($('#search-data').textContent), dlg = $('#search'), q = $('#q'), hits = $('#hits');
  let cur = 0;
  function render() {
    const words = q.value.toLowerCase().split(/\s+/).filter(Boolean);
    const found = items.filter(i => words.every(w => (i.t + ' ' + i.k).toLowerCase().includes(w))).slice(0, words.length ? 12 : 8);
    hits.replaceChildren(...found.map((i, n) => {
      const li = document.createElement('li'), b = document.createElement('button'), s = document.createElement('span'), k = document.createElement('small');
      b.type = 'button'; s.textContent = i.t; k.textContent = i.k; b.append(s, k); b.onclick = () => open(i); if (n === cur) b.className = 'on'; li.append(b); return li;
    }));
    if (!found.length) { const li = document.createElement('li'); li.className = 'none'; li.textContent = 'No matches. Try a topic such as inflation, or a code such as G1948.'; hits.append(li); }
  }
  function open(i) { dlg.close(); if (i.item || i.measure || i.set) Shiny.setInputValue('hit', i, { priority: 'event' }); location.hash = i.go; }
  const openSearch = () => { if (dlg.open) return; q.value = ''; cur = 0; render(); dlg.showModal(); q.focus(); };
  q.addEventListener('input', () => { cur = 0; render(); });
  q.addEventListener('keydown', e => {
    const n = $$('button', hits).length;
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { e.preventDefault(); if (n) { cur = (cur + (e.key === 'ArrowDown' ? 1 : n - 1)) % n; render(); $('.on', hits)?.scrollIntoView({ block: 'nearest' }); } }
    if (e.key === 'Enter') { e.preventDefault(); $('button.on', hits)?.click(); }
  });
  dlg.addEventListener('click', e => { if (e.target === dlg) dlg.close(); });
  $('#open-search').onclick = openSearch;
  addEventListener('keydown', e => { if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === 'k') { e.preventDefault(); openSearch(); } if (e.key === 'Escape') closeMenu(); });

  // Menu on small screens
  const closeMenu = () => { document.body.classList.remove('menu'); $('#menu').setAttribute('aria-expanded', 'false'); };
  $('#menu').onclick = () => { const o = document.body.classList.toggle('menu'); $('#menu').setAttribute('aria-expanded', o); if (o) $('.side a').focus(); };
  $('#scrim').onclick = closeMenu;

  $('.skip').onclick = e => { e.preventDefault(); $('.page.on').focus(); };
  addEventListener('hashchange', show);
  window.jQuery(document).on('shiny:connected', () => { document.body.classList.remove('lost'); Shiny.addCustomMessageHandler('go', id => { if (location.hash === '#' + id) show(); else location.hash = id; }); show(); });
  window.jQuery(document).on('shiny:disconnected', () => document.body.classList.add('lost'));
  show();
})();
