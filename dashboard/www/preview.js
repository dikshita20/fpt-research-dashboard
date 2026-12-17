// Participant preview. Answers live only in the `a` object below: there is no
// storage, no network call and no Shiny input in this file.
(() => {
  const root = document.getElementById('preview'); if (!root) return;
  const blank = () => ({ ok: false, rain: 50, low: '', best: '', high: '', chips: [0, 0, 0] });
  let a = blank(), step = 0, back = false, moved = false;
  const el = (tag, props = {}, ...kids) => { const { aria, ...p } = props, e = Object.assign(document.createElement(tag), p); for (const k in aria) e.setAttribute('aria-' + k, aria[k]); e.append(...kids); return e; };
  const list = items => el('ul', {}, ...items.map(t => el('li', { textContent: t })));
  const para = t => el('p', { textContent: t });
  const left = () => 10 - a.chips.reduce((x, y) => x + y, 0);
  const SLEEP = ['Less than 6 hours', '6 to 8 hours', 'More than 8 hours'];

  const steps = [
    { title: 'Welcome to FPT', next: 'Start the preview', body: () => [para('How good are you at predicting what happens next? In a real study, you would answer short questions about future events. Later, we would compare your answers with what happened.'), para('This preview shows three practice questions and takes about two minutes.')] },
    { title: 'About the study', body: () => [para('Here is what taking part would involve:'), list(['Short surveys, spread over several weeks.', 'Questions about things like prices, weather and the news.', 'Some puzzles and thinking tasks.', 'No special knowledge. A thoughtful guess is fine.'])] },
    { title: 'Your choice to take part', body: () => {
        const box = el('input', { type: 'checkbox', checked: a.ok, onchange: e => { a.ok = e.target.checked; } });
        return [para('This is a placeholder. A real study would show an approved consent form here, covering:'), list(['What data is collected, and why.', 'How it is kept private, and for how long.', 'Your right to stop at any time.', 'Who to contact with questions.']), el('label', { className: 'pv-check' }, box, el('span', { textContent: 'I understand that this is only a preview.' }))]; },
      check: () => a.ok ? '' : 'Tick the box to continue.' },
    { title: 'How to answer', next: 'Go to the questions', body: () => [list(['There are no trick questions.', 'If you are unsure, say so with your numbers. A 50% chance means you think it could go either way.', 'Take your time. Nothing is timed here.', 'You can go back and change any answer.'])] },
    { q: 1, title: 'What is the chance that it will rain where you live tomorrow?', short: 'Chance of rain tomorrow', body: () => {
        const words = v => v === 0 ? 'It will not rain' : v < 25 ? 'Very unlikely' : v < 45 ? 'Unlikely' : v <= 55 ? 'Could go either way' : v <= 75 ? 'Likely' : v < 100 ? 'Very likely' : 'It will rain';
        const big = el('div', { className: 'pv-big', textContent: a.rain + '%' }), w = el('p', { textContent: words(a.rain), style: 'text-align:center' });
        const r = el('input', { type: 'range', min: 0, max: 100, value: a.rain, aria: { label: 'Chance of rain, in percent', valuetext: a.rain + '%, ' + words(a.rain) }, oninput: e => { a.rain = +e.target.value; big.textContent = a.rain + '%'; w.textContent = words(a.rain); r.setAttribute('aria-valuetext', a.rain + '%, ' + words(a.rain)); } });
        return [para('Move the slider to your answer.'), big, w, r, el('div', { className: 'pv-ends' }, el('span', { textContent: '0%: no chance' }), el('span', { textContent: '100%: certain' }))]; },
      answer: () => a.rain + '%' },
    { q: 2, title: 'How many minutes will your next phone call last?', short: 'Length of your next call', body: () => {
        const row = (k, label) => { const id = 'pv-' + k; return el('div', { className: 'pv-row' }, el('label', { htmlFor: id, textContent: label }), el('input', { id, type: 'number', min: 0, inputMode: 'decimal', value: a[k], oninput: e => { a[k] = e.target.value; } })); };
        return [para('Give your best guess, then a low and a high number that you would be surprised to go beyond.'), row('low', 'Low: it probably won’t be less than'), row('best', 'Best guess'), row('high', 'High: it probably won’t be more than')]; },
      check: () => { const v = [a.low, a.best, a.high]; if (v.some(x => x === '' || isNaN(x) || +x < 0)) return 'Fill in all three boxes with numbers of 0 or more.'; return +v[0] <= +v[1] && +v[1] <= +v[2] ? '' : 'Your best guess should be between the low and high numbers.'; },
      answer: () => `${a.best} minutes (between ${a.low} and ${a.high})` },
    { q: 3, title: 'How long will you sleep tonight?', short: 'Hours of sleep tonight', body: () => {
        const rows = SLEEP.map((t, i) => el('div', { className: 'pv-chips' }, el('span', { textContent: t }),
          el('div', { className: 'pv-step' }, el('button', { type: 'button', textContent: '−', id: `pv-m${i}`, disabled: !a.chips[i], aria: { label: 'Remove a chip from ' + t }, onclick: () => { a.chips[i]--; draw(`pv-m${i}`); } }), el('b', { textContent: a.chips[i] }), el('button', { type: 'button', textContent: '+', id: `pv-p${i}`, disabled: !left(), aria: { label: 'Add a chip to ' + t }, onclick: () => { a.chips[i]++; draw(`pv-p${i}`); } })),
          el('div', { className: 'pv-dots', aria: { hidden: 'true' } }, ...Array.from({ length: a.chips[i] }, () => el('i')))));
        return [para('You have 10 chips. Put more chips on the answers you think are more likely.'), ...rows, el('p', { textContent: left() ? `${left()} ${left() === 1 ? 'chip' : 'chips'} left` : 'All 10 chips placed', role: 'status', style: 'margin-top:12px;font-weight:600' })]; },
      check: () => left() ? 'Place all 10 chips to continue.' : '',
      answer: () => SLEEP.map((t, i) => a.chips[i] ? `${t}: ${a.chips[i] * 10}%` : '').filter(Boolean).join(', ') },
    { title: 'Check your answers', next: 'Finish', body: () => steps.map((s, i) => [s, i]).filter(([s]) => s.q).map(([s, i]) => el('div', { className: 'pv-rev' }, el('div', {}, el('strong', { textContent: s.short }), el('span', { textContent: s.answer() })), el('button', { type: 'button', className: 'btn-x', textContent: 'Change', aria: { label: 'Change ' + s.short }, onclick: () => { back = true; step = i; moved = true; draw(); } }))) },
    { title: 'That is the end of the preview', next: 'Start again', end: true, body: () => [para('Thank you for trying it. Your answers were not saved or sent anywhere, and they have now been cleared.'), para('In a real study, this page would say what happens next and when to expect the following survey.')] }
  ];

  function draw(keepFocus) {
    const s = steps[step], n = steps.filter(x => x.q).length;
    if (s.end) a = blank();
    const err = el('div', { role: 'alert' }), h = el('h2', { textContent: s.title, tabIndex: -1 });
    const next = el('button', { type: 'button', className: 'btn-x solid', textContent: back ? 'Back to review' : s.next || 'Continue', onclick: () => {
      const m = s.check ? s.check() : ''; err.className = m ? 'pv-err' : ''; err.textContent = m; if (m) return;
      moved = true; if (s.end) step = 0; else if (back) { step = steps.findIndex(x => x.title === 'Check your answers'); back = false; } else step++; draw();
    } });
    const prev = el('button', { type: 'button', className: 'btn-x', textContent: 'Back', onclick: () => { step--; moved = true; draw(); } });
    const nav = el('div', { className: 'pv-nav' }, step && !s.end && !back ? prev : el('span'), next);
    const prog = s.q ? el('div', { className: 'pv-prog' }, `Question ${s.q} of ${n}`, el('div', { className: 'pv-bar', role: 'progressbar', aria: { valuenow: s.q, valuemin: 0, valuemax: n, label: 'Survey progress' } }, el('i', { style: `width:${100 * s.q / n}%` }))) : '';
    root.replaceChildren(el('div', { className: 'pv' }, el('span', { className: 'pv-tag', textContent: 'Preview, not a real survey' }), prog, h, ...s.body(), err, nav));
    if (keepFocus) { const b = document.getElementById(keepFocus); (b && !b.disabled ? b : h).focus(); } else if (moved) h.focus({ preventScroll: true });
  }
  draw();
  addEventListener('hashchange', () => { if (location.hash !== '#participant') { a = blank(); step = 0; back = moved = false; draw(); } });
  const ph = document.getElementById('pv-phone');
  ph.onclick = () => { const on = document.getElementById('pv-frame').classList.toggle('phone'); ph.setAttribute('aria-pressed', on); ph.textContent = on ? 'Show at full size' : 'Show at phone size'; };
})();
