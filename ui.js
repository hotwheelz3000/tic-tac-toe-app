'use strict';
// What both games share: light and dark mode, the menus, player cards, scores and confetti.
const $ = id => document.getElementById(id);
function stored(key) { try { return JSON.parse(localStorage.getItem(key)); } catch { return null; } }
function store(key, value) { try { localStorage.setItem(key, JSON.stringify(value)); } catch {} }

const PATHS = {
  back: '<path d="M15 5l-7 7 7 7"/>', undo: '<path d="M8 4L4 8.5 8 13M4.5 8.5H14a5.5 5.5 0 010 11H8"/>',
  more: '<path d="M5 12h.01M12 12h.01M19 12h.01" stroke-width="4"/>',
  moon: '<path d="M20 14.5A8.5 8.5 0 119.5 4a7 7 0 0010.5 10.5z"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4"/>',
  colors: '<circle cx="12" cy="12" r="8.5"/><path d="M8.5 10h.01M12 7.5h.01M15.5 10h.01" stroke-width="3.4"/>',
  photo: '<rect x="3.5" y="7" width="17" height="12" rx="3"/><circle cx="12" cy="13" r="3"/>',
};
const icon = name => `<svg class="i" viewBox="0 0 24 24" aria-hidden="true">${PATHS[name]}</svg>`;

// ---- Light and dark. It follows the phone until someone taps the button.
const phoneDark = matchMedia('(prefers-color-scheme: dark)');
const isDark = () => document.documentElement.dataset.theme === 'dark';
let themed = () => {}; // The game sets this, to redraw its board.
function applyTheme() {
  document.documentElement.dataset.theme = stored('theme') || (phoneDark.matches ? 'dark' : 'light');
  document.querySelector('meta[name=theme-color]').content = isDark() ? '#17181a' : '#ececeb';
  if ($('theme')) {
    $('theme').innerHTML = icon(isDark() ? 'sun' : 'moon');
    $('theme').setAttribute('aria-label', isDark() ? 'Switch to light mode' : 'Switch to dark mode');
  }
  themed();
}
phoneDark.addEventListener('change', applyTheme);
applyTheme();

// ---- Colors
const rgb = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
/// Black or white, whichever shows up on this color.
const inkOn = h => { const [r, g, b] = rgb(h).map(v => (v / 255) ** 2.2); return .21 * r + .72 * g + .07 * b > .3 ? '#111' : '#fff'; };

// ---- Scores. Wins ride along in the round number, so the database rules needn't change:
// rounds, plus 10,000 for each X win and 100,000,000 for each O win.
const POINT = {x: 1e4, o: 1e8};
const winsIn = (n, m) => m === 'x' ? Math.floor((n || 0) / 1e4) % 1e4 : Math.floor((n || 0) / 1e8);

function wireUI() {
  document.querySelectorAll('[data-icon]').forEach(e => e.insertAdjacentHTML('afterbegin', icon(e.dataset.icon)));
  applyTheme();
  $('theme').onclick = () => { store('theme', isDark() ? 'light' : 'dark'); applyTheme(); };
  $('more').onclick = () => $('menu').showModal();
  $('colors').onclick = () => { $('palette').querySelector('.note').textContent = ''; $('palette').showModal(); };
  document.querySelectorAll('dialog').forEach(d => d.addEventListener('click', e => {
    if (e.target === d || e.target.closest('.done') || d.id === 'menu' && e.target.closest('button')) d.close();
  }));
}

let timer;
/// A short message, in place of the main button (or in the color menu, when that's open).
function say(text) {
  if ($('palette').open) { $('palette').querySelector('.note').textContent = text; return; }
  $('msg').textContent = text;
  $('msg').classList.add('on');
  clearTimeout(timer);
  timer = setTimeout(() => $('msg').classList.remove('on'), Math.max(2000, text.length * 60));
}
function title(main, small) {
  $('title').textContent = main;
  if (small) $('title').insertAdjacentHTML('beforeend', `<small>${small}</small>`);
}
function card(m, {art, name, sub, score, on, first}) {
  const e = $('c' + m);
  e.innerHTML = `${art}<span>${name}<small>${sub}</small></span><b aria-label="${score} wins">${score}</b>`;
  e.classList.toggle('on', on);
  e.style.order = first ? 0 : 1;
}

let burst = 0;
function confetti(colors) {
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  document.getElementById('confetti')?.remove();
  const c = document.createElement('canvas'), k = c.getContext('2d'), mine = ++burst;
  c.id = 'confetti';
  const w = c.width = innerWidth, h = c.height = innerHeight;
  document.body.append(c);
  const bits = Array.from({length: 110}, (_, i) => ({
    x: w / 2 + (Math.random() - .5) * w * .5, y: h * .42, vx: (Math.random() - .5) * 13, vy: -5 - Math.random() * 11,
    a: Math.random() * 6, va: (Math.random() - .5) * .35, c: colors[i % colors.length],
  }));
  let last = performance.now();
  const start = last;
  const step = now => {
    if (mine !== burst) return;
    const t = Math.min(3, (now - last) / 16.7);
    last = now;
    k.clearRect(0, 0, w, h);
    k.globalAlpha = Math.max(0, Math.min(1, (2600 - (now - start)) / 600));
    for (const b of bits) {
      b.vy += .32 * t; b.vx *= .99; b.x += b.vx * t; b.y += b.vy * t; b.a += b.va * t;
      k.save(); k.translate(b.x, b.y); k.rotate(b.a);
      k.fillStyle = '#fff'; k.fillRect(-6, -4, 12, 8);
      k.fillStyle = b.c; k.fillRect(-5, -3, 10, 6);
      k.restore();
    }
    if (now - start < 2600) requestAnimationFrame(step); else c.remove();
  };
  requestAnimationFrame(step);
}
let cheered = null;
/// Confetti once for each win. `key` names the win, or is null when nobody has won.
function cheer(key, colors, wait) {
  if (key === cheered || document.hidden) return;
  cheered = key;
  if (key) setTimeout(() => { if (cheered === key) confetti(colors); }, wait);
}
document.addEventListener('visibilitychange', () => { if (!document.hidden) themed(); });
