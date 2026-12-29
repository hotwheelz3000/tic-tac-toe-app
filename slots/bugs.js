'use strict';
// The bug log. This loads first, so it can catch anything that goes wrong after it. Entries go to `bugs` in
// the database, which anyone can add to but only its owner can read. No names, words or links are saved.
const Bugs = (() => {
  const SAVED = 'slots-bugs', MOST = 5, told = new Set(), steps = [];
  const home = {'hotwheelz3000.github.io': 'https://tic-tac-toe-eb0f9-default-rtdb.firebaseio.com/bugs.json', localhost: '/bugs.json'}[location.hostname];
  let leaving = false, sending = false, last = '';
  addEventListener('pagehide', () => { leaving = true; });
  addEventListener('pageshow', () => { leaving = false; });
  const read = () => { try { return JSON.parse(localStorage.getItem(SAVED)) || []; } catch { return []; } };
  const write = list => { try { localStorage.setItem(SAVED, JSON.stringify(list.slice(-10))); } catch {} };
  /// Takes out addresses, so a game's link never ends up in here.
  const clean = (text, most) => String(text ?? '').replace(/#g=[^\s:)]*/g, '').replaceAll(location.origin, '').slice(0, most);
  /// Such as "iPhone, Safari 26.1, 402x740".
  function phone() {
    const ua = navigator.userAgent, kind = /iPhone|iPad|Android|Macintosh|Windows|CrOS|Linux/.exec(ua)?.[0] || 'Other';
    const os = /Android ([\d.]+)/.exec(ua)?.[1], app = /(CriOS|FxiOS|EdgiOS|SamsungBrowser|Firefox|Edg|Chrome)\/(\d+)/.exec(ua), safari = /Version\/([\d.]+).*Safari/.exec(ua);
    return `${kind}${os ? ' ' + os : ''}, ${app ? `${app[1]} ${app[2]}` : safari ? `Safari ${safari[1]}` : 'in an app'}, ${innerWidth}x${innerHeight}`;
  }
  /// The game fills this in: its version, and what's on the screen.
  let where = () => ({v: 0, s: 'loading'});
  const here = () => { try { return where(); } catch { return {v: 0, s: 'unknown'}; } };
  async function send() {
    if (sending || !home || !read().length) return;
    sending = true;
    try {
      for (let list; (list = read()).length;) {
        const r = await fetch(home, {method: 'POST', body: JSON.stringify({...list[0], t: {'.sv': 'timestamp'}}), keepalive: true});
        if (!r.ok) break; // It stays saved, and goes with the next visit.
        write(read().slice(1));
      }
    } catch {}
    sending = false;
  }
  /// Logs a problem. The same one counts once a visit.
  function log(kind, message, at = '') {
    const m = clean(message, 300) || 'Unknown', key = kind + m;
    if (leaving || told.has(key) || told.size >= MOST) return;
    told.add(key);
    last = m;
    const {v, s} = here();
    write([...read(), {k: kind, m, w: clean(at, 400), v, p: phone().slice(0, 120), s: clean(s, 120), l: clean(steps.join(' > '), 400), d: new Date().toISOString()}]);
    return send();
  }
  function step(text) {
    if (steps.at(-1) === text) return;
    steps.push(text);
    if (steps.length > 10) steps.shift();
  }
  /// The "Something went wrong" screen. It needs nothing else to have loaded.
  const shown = new Set();
  let up = false;
  function oops(message, start) {
    if (leaving || shown.has(message) || up) return;
    up = true;
    shown.add(message);
    const e = document.createElement('dialog');
    e.id = 'oops';
    e.setAttribute('aria-labelledby', 'oopsh');
    e.innerHTML = `<h2 id="oopsh">Something went wrong</h2><p>${start ? "The game didn't load all the way. Check your internet, then reload." : 'Reload to fix it. Games with a friend and the Daily Challenge pick up where you left off.'}</p>` +
      `<button class="done" data-do="reload">Reload</button>${start ? '' : '<button class="item" data-do="play">Keep playing</button><button class="item" data-do="tell">Send feedback</button>'}`;
    e.onclick = x => {
      const what = x.target.closest('button')?.dataset.do;
      if (!what) return;
      if (what === 'reload') return location.reload();
      e.close();
      if (what === 'tell') Bugs.tell?.();
    };
    e.onclose = () => { e.remove(); up = false; Bugs.cover?.(); };
    const show = () => { document.body.append(e); e.showModal(); Bugs.cover?.(); };
    if (document.body) show(); else addEventListener('DOMContentLoaded', show);
  }
  addEventListener('error', e => {
    if (e.target && e.target !== window) { // A file that didn't load.
      const url = e.target.src || e.target.href;
      if (!url || !url.startsWith(location.origin)) return;
      const script = e.target.tagName === 'SCRIPT';
      log('file', "Didn't load: " + url.replace(/\?.*/, ''));
      if (script) oops('script', true);
      return;
    }
    if (!e.filename?.startsWith(location.origin)) return; // Something the browser added, not the game.
    const bad = e.error;
    log('crash', e.message, `${e.filename.replace(/[?#].*/, '')}:${e.lineno}:${e.colno} ${bad?.stack || ''}`);
    oops(e.message, !Bugs.ready);
  }, true);
  addEventListener('unhandledrejection', e => {
    const x = e.reason;
    if (x?.name === 'AbortError' || x?.name === 'NotAllowedError') return;
    log('error', x?.message || x, x?.stack);
  });
  addEventListener('online', send);
  /// Opening the page with #testbug on the end sends a test entry and says whether it got there.
  if (location.hash === '#testbug') addEventListener('load', async () => {
    await log('test', 'Test bug');
    const e = document.createElement('dialog'), left = read().length;
    e.innerHTML = `<h2>${left ? "Test bug didn't send" : 'Test bug sent'}</h2><p>${left ? 'The database said no, or there was no internet.' : 'The bug log is working.'}</p><button class="done">OK</button>`;
    e.querySelector('button').onclick = () => { e.close(); e.remove(); };
    document.body.append(e);
    e.showModal();
  });
  addEventListener('load', () => setTimeout(send, 2000));
  return {log, step, phone, here, ready: false, get last() { return last; }, set where(f) { where = f; }};
})();
