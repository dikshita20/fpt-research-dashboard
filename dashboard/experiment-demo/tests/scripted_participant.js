/* Test-only. Injected before the page loads; never part of the experiment itself.
 * 1. Seeds Math.random, so two versions make the same random draws.
 * 2. Runs timers and clocks SPEED times faster.
 * 3. Answers every trial through the real page controls, using its own separate
 *    random stream keyed by trial number, so both versions get the same actions.
 */
(() => {
  const C = window.__cfg = Object.assign({seed: 1, speed: 8, drive: true, visit: false, skipRate: 0.06, timeoutRate: 0.04, freezeOn: null}, window.__cfgIn || {});
  const prng = a => () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
  const main = prng(C.seed); let calls = 0;
  Math.random = () => { calls++; return main(); };
  const nST = window.setTimeout.bind(window), nSI = window.setInterval.bind(window), nNow = performance.now.bind(performance);
  if (C.speed !== 1) {
    window.setTimeout = (f, t = 0, ...a) => nST(f, t / C.speed, ...a);
    window.setInterval = (f, t = 0, ...a) => nSI(f, t / C.speed, ...a);
    performance.now = () => nNow() * C.speed;
    const D0 = Date.now(), n0 = nNow(), RD = Date;
    window.Date = class extends RD { constructor(...a) { a.length ? super(...a) : super(RD.now()); } static now() { return D0 + (nNow() - n0) * C.speed; } };
    RD.now = window.Date.now;
  }
  const T = window.__t = {jp: null, done: false, geom: [], screens: [], waiting: null, seen: {}, calls: () => calls, trialErrors: []};
  let real; Object.defineProperty(window, 'initJsPsych', {configurable: true, get: () => real && (o => (T.jp = real(o))), set: v => { real = v; }});
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const rect = s => { const e = typeof s === 'string' ? $(s) : s; if (!e) return null; const b = e.getBoundingClientRect(); return [b.x, b.y, b.width, b.height].map(v => Math.round(v * 100) / 100); };
  const key = k => { for (const t of ['keydown', 'keyup']) T.jp.getDisplayContainerElement().dispatchEvent(new KeyboardEvent(t, {key: k, bubbles: true})); };
  const fire = (e, n) => e.dispatchEvent(new Event(n, {bubbles: true}));
  const slide = (e, r) => { const lo = +e.min, hi = +e.max; e.value = lo + Math.floor(r() * (hi - lo + 1)); fire(e, 'input'); fire(e, 'change'); };
  T.key = () => { const t = T.jp.getCurrentTrial(); return t.type.info.name + '|' + ($('#jspsych-content')?.innerText || '').replace(/\d+/g, '#').replace(/\s+/g, ' ').slice(0, 90); };
  const measure = (i, n) => {
    const g = {i, n, content: rect('#jspsych-content')};
    for (const s of ['#myChart', '#black_box', '#left_box', '#right_box', '#curr_draw_balls', '#past_draw_balls', '#lottery_left', '#lottery_right', '#lotteries_container', '#stimulus img', '#answers img', '#labels img', 'input[type=range]', '#leapfrog_options_container'])
      if ($(s)) g[s] = rect(s);
    if ($('#jspsych-content').classList.contains('jspsych-content') && $$('.coin').length) { const c = $$('.coin'); g.coins = [c.length, rect(c[0]), rect(c[c.length - 1])]; }
    T.geom.push(g);
  };
  let lastClick = 0, ys = null, cur = -1, step = 0, tries = 0, r = null, plan = null, measured = -1;
  T.resume = () => { T.waiting = null; };
  function tick() {
    const jp = T.jp; if (!jp || T.done || T.waiting) return;
    let t; try { t = jp.getCurrentTrial(); } catch { return; } if (!t || !t.type?.info) return;
    const gi = jp.getProgress().current_trial_global, n = t.type.info.name, c = $('#jspsych-content'); if (!c) return;
    if (gi !== cur) { cur = gi; step = 0; tries = 0; ys = null; lastClick = 0; r = prng(C.seed * 7919 + gi * 104729 + 17); plan = r(); return; }
    if ($('#exit_button')) { if (!C.visit || T.seen.exit) { T.done = true; } else { T.seen.exit = 1; T.waiting = 'debrief'; } return; }
    if (n === 'call-function') return;
    if (measured !== gi && c.children.length) { measured = gi; nST(() => { try { if (jp.getProgress().current_trial_global === gi) measure(gi, n); } catch {} }, 0); }
    if (C.visit && c.innerText.trim()) { const k = T.key(); if (!T.seen[k]) { T.seen[k] = 1; T.waiting = k; return; } }
    if (!C.drive) return;
    // at this speed a page could be answered before the task's stylesheet has arrived
    if ($$('link[rel=stylesheet]').some(l => !l.sheet)) return;
    tries++;
    const submit = () => { const b = $('input[type=submit]', c) || $('button.jspsych-btn', c) || $('#jspsych-survey-multi-select-next'); if (b && !b.disabled) { b.click(); return true; } };
    if (n === 'instructions') {
      const b = $('#jspsych-instructions-next'); if (tries % 2) return;
      if (b) b.click(); else key(t.key_forward);
    } else if (n === 'html-keyboard-response') {
      if (t.choices === 'NO_KEYS' || step) return;
      const ch = t.choices; step = 1;
      if (ch.includes('arrowleft')) { if (plan < C.skipRate) return; key(r() < .5 ? 'arrowleft' : 'arrowright'); } else key(ch[0]);
    } else if (n === 'html-button-response') {
      if ($('#myChart')) {
        const ch = window.Chart?.getChart?.($('#myChart')); if (!ch || step === 9) return;
        if (plan < C.timeoutRate) { step = 9; return; }
        const L = ch.data.labels.length, b = ch.canvas.getBoundingClientRect();
        // one click at a time, repeated until the chart has registered it (Chart.js handles one per frame)
        if (step < 6) {
          if (nNow() - lastClick < 40) return;
          const at = L - 6 + step; if (ch.data.datasets[0].data[at] !== undefined) { step++; lastClick = 0; return; }
          ys ??= Array.from({length: 6}, () => .1 + .8 * r()); lastClick = nNow();
          ch.canvas.dispatchEvent(new MouseEvent('click', {clientX: b.left + Math.round(ch.scales.x.getPixelForValue(at)), clientY: b.top + Math.round(ch.chartArea.top + ys[step] * ch.chartArea.height), bubbles: true, view: window})); return;
        }
        if ($('.jspsych-btn').style.visibility === 'visible') { step = 9; $('.jspsych-btn').click(); }
      } else if ($('#response_slider')) {
        const s = $('#response_slider'); if (s.disabled || step) return; if (plan < C.timeoutRate) { step = 1; return; }
        slide(s, r); step = 1; $('.jspsych-btn').click();
      } else {
        if (step) return; const a = $('#task_feedback'); if (a && plan < .4) { a.value = 'test comment, with "quotes" and commas'; fire(a, 'input'); } step = 1; $('.jspsych-btn', c).click();
      }
    } else if (['survey-html-form', 'survey-text', 'survey-multi-choice', 'survey-multi-select'].includes(n)) {
      if (step === 9) return;
      if (!step) {
        if (plan < C.timeoutRate) { step = 9; return; }
        const names = [...new Set($$('input[type=radio]', c).map(e => e.name))];
        names.forEach(m => { const o = $$('input[type=radio]', c).filter(e => e.name === m), p = o[Math.floor(r() * o.length)]; p.click(); });
        $$('input[type=checkbox]', c).forEach(e => { if (r() < .35) e.click(); });
        $$('input[type=range]', c).forEach(e => { if (!e.disabled) slide(e, r); });
        $$('input[type=text]', c).forEach(e => { e.value = /\//.test(c.innerText) && n === 'survey-text' ? '3/7' : String(Math.floor(r() * 99)); fire(e, 'input'); });
        step = 1; return;
      }
      if (submit()) step = 9;
    } else if (n === 'html-slider-response') {
      if (step) return; step = 1; if (plan < C.timeoutRate) return;
      slide($('#jspsych-html-slider-response-response'), r); $('#jspsych-html-slider-response-next').click();
    } else if (n === 'fullscreen') { if (!step) { step = 1; T.needGesture = true; } }
  }
  nSI(() => { try { tick(); } catch (e) { T.trialErrors.push(String(e.stack || e).slice(0, 300)); } }, 6);
})();
