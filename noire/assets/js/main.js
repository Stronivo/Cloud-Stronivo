const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => [...r.querySelectorAll(s)];
const root = document.documentElement;
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const mouse = matchMedia('(hover: hover) and (pointer: fine)').matches;
const wide = matchMedia('(min-width: 900px)');
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));

/* ── Nagłówek hero: rozbicie na litery (ten sam rytm w obu warstwach) ── */
$$('[data-split]').forEach((el) => {
  let i = 0;
  $$('b', el).forEach((word) => {
    word.replaceChildren(...[...word.textContent].map((c) => {
      const s = document.createElement('span');
      s.className = 'ch'; s.textContent = c; s.style.setProperty('--i', i++);
      return s;
    }));
  });
});

/* ── Zdanie „O nas”: słowa zapalają się wraz z przewijaniem ── */
const words = $$('[data-words]').flatMap((el) => {
  const parts = el.textContent.split(/( )/);
  el.replaceChildren(...parts.map((w) => {
    if (w === ' ') return w;
    const s = document.createElement('span');
    s.className = 'w'; s.textContent = w;
    return s;
  }));
  return $$('.w', el);
});

/* ── Odsłanianie ── */
// Bez IntersectionObserver: elementy przycięte clip-path do zera nie zgłaszają przecięcia
let hiddenYet = $$('[data-reveal]');
const revealVisible = (vh) => {
  hiddenYet = hiddenYet.filter((el) => {
    if (el.getBoundingClientRect().top > vh * 0.86) return true;
    el.classList.add('is-in');
    return false;
  });
};
$$('.card').forEach((c, i) => c.style.setProperty('--r', ['-1.5deg', '4deg', '-3deg', '3deg'][i % 4]));

/* ── Struny: separatory, które drgają od przewijania i od kursora ── */
const strings = $$('[data-string]').map((el) => {
  const path = $('path', el);
  const s = { el, path, amp: 0, vel: 0, x: 0.5, live: false };
  const flat = () => path.setAttribute('d', `M0 60 L${el.clientWidth} 60`);
  flat(); addEventListener('resize', flat);
  if (!calm) {
    new IntersectionObserver(([e]) => { s.live = e.isIntersecting; tick(); }).observe(el);
    if (mouse) el.addEventListener('pointermove', (e) => {
      s.x = clamp(e.offsetX / el.clientWidth, 0.08, 0.92);
      s.vel += e.movementY * 0.35; tick();
    });
  }
  return s;
});

/* ── Jedna pętla dla wszystkiego, co zależy od przewijania ── */
const hero = $('.hero');
const nav = $('[data-nav]');
const tones = $$('[data-tone-set]');
const drifts = $$('[data-drift]').map((el) => ({ el, k: +el.dataset.drift, box: el.closest('figure') }));
const poem = $('.poem');
const slides = $$('[data-slide]').map((el) => ({ el, k: +el.dataset.slide }));
const poemGold = $('.poem__gold');
const gallery = $('[data-gallery]');
const track = $('[data-track]');
const bar = $('[data-bar]');
const navLinks = $$('.nav__links a,.nav__cta').map((a) => ({ a, s: $(a.getAttribute('href')) }));
const pinned = () => mouse && !calm && wide.matches;

let y = scrollY, eased = y, raf = 0, travel = 0;
const measure = () => {
  travel = 0;
  track.style.transform = '';
  if (pinned()) {
    travel = track.scrollWidth - innerWidth;
    gallery.style.setProperty('--gh', `${travel + innerHeight}px`);
  }
  tick();
};

function frame() {
  raf = 0;
  const vh = innerHeight;
  const delta = scrollY - y;
  y = scrollY;
  eased += (y - eased) * (calm ? 1 : 0.14);
  if (Math.abs(y - eased) < 0.3) eased = y;
  const lag = eased - y; // korekta pozycji względem prawdziwego przewinięcia

  if (hiddenYet.length) revealVisible(vh);
  nav.classList.toggle('is-stuck', y > 40);

  let tone = 'cream', active = null;
  for (const s of tones) { const b = s.getBoundingClientRect(); if (b.top <= vh * 0.55) tone = s.dataset.toneSet; }
  if (root.dataset.tone !== tone) root.dataset.tone = tone;
  let near = -Infinity;
  for (const l of navLinks) { const t = l.s.getBoundingClientRect().top; if (t <= vh * 0.5 && t > near) { near = t; active = l; } }
  for (const l of navLinks) l === active ? l.a.setAttribute('aria-current', 'true') : l.a.removeAttribute('aria-current');

  // Zdanie zapala się także przy ograniczonych animacjach, bo nie jest ruchem
  if (words.length) {
    const b = words[0].parentElement.getBoundingClientRect();
    if (b.bottom > -200 && b.top < vh + 200) {
      const p = calm ? 1 : clamp((vh * 0.86 - b.top) / (b.height + vh * 0.3));
      words.forEach((w, i) => w.style.setProperty('--o', clamp(p * (words.length + 5) - i, 0, 5) / 5));
    }
  }

  if (!calm) {
    if (eased < vh * 1.2) hero.style.setProperty('--open', clamp(eased / (vh * 0.8)).toFixed(4));
    for (const d of drifts) {
      const b = d.box.getBoundingClientRect();
      if (b.bottom < -100 || b.top > vh + 100) continue;
      const p = (b.top - lag + b.height / 2 - vh / 2) / vh;
      d.el.style.transform = `translate3d(0,${(p * d.k).toFixed(2)}%,0)`;
    }
    const pb = poem.getBoundingClientRect();
    if (pb.top < vh && pb.bottom > 0) {
      const p = (vh - pb.top + lag) / (pb.height + vh);
      for (const s of slides) s.el.style.transform = `translate3d(${((0.5 - p) * s.k * (wide.matches ? -2 : -0.9)).toFixed(2)}vw,0,0)`;
      poemGold.dataset.progress = p.toFixed(3);
    }
    if (travel) {
      const g = gallery.getBoundingClientRect();
      const p = clamp((-g.top + lag) / travel);
      track.style.transform = `translate3d(${(-p * travel).toFixed(1)}px,0,0)`;
      bar.style.setProperty('--p', p.toFixed(4));
    }
  }

  let ringing = false;
  for (const s of strings) {
    if (!s.live) continue;
    s.vel += clamp(delta * 0.14, -7, 7);
    s.vel += -s.amp * 0.09; s.vel *= 0.93; s.amp = clamp(s.amp + s.vel, -56, 56);
    if (Math.abs(s.amp) + Math.abs(s.vel) < 0.08) s.amp = s.vel = 0; else ringing = true;
    const w = s.el.clientWidth, c = w * s.x;
    s.path.setAttribute('d', `M0 60 C${c * 0.5} 60 ${c * 0.72} ${60 + s.amp} ${c} ${60 + s.amp} S${c + (w - c) * 0.5} 60 ${w} 60`);
  }
  if (eased !== y || ringing || delta) tick();
}
function tick() { if (!raf) raf = requestAnimationFrame(frame); }
addEventListener('scroll', tick, { passive: true });
addEventListener('resize', measure);
addEventListener('load', measure);
document.fonts?.ready.then(measure);
measure();

// Galeria na dotyku: pasek postępu z natywnego przewijania
track.addEventListener('scroll', () => bar.style.setProperty('--p', clamp(track.scrollLeft / (track.scrollWidth - track.clientWidth))), { passive: true });
// Klawiatura: fokus na zdjęciu przewija stronę do właściwego miejsca
track.addEventListener('focusin', (e) => {
  if (!travel || !e.target.matches(':focus-visible')) return;
  const b = e.target.getBoundingClientRect(), t = track.getBoundingClientRect();
  const x = clamp(b.left - t.left - (innerWidth - b.width) / 2, 0, travel);
  track.parentElement.scrollLeft = 0;
  scrollTo({ top: gallery.offsetTop + x, behavior: 'instant' });
});

/* ── Usługi: podmiana zdjęcia ── */
const plates = $$('.services__frame figure');
const serviceWatch = new IntersectionObserver((es) => es.forEach((e) => {
  if (!e.isIntersecting) return;
  const n = +e.target.dataset.service;
  plates.forEach((p, i) => { p.classList.toggle('is-on', i === n); p.classList.toggle('is-past', i < n); });
}), { rootMargin: '-50% 0px -49% 0px' });
$$('[data-service]').forEach((s) => serviceWatch.observe(s));

/* ── Produkty: zbliżenie na wybrany kosmetyk ── */
const zoom = $('[data-zoom]');
const goods = $$('[data-focus]');
const focusOn = (btn) => {
  goods.forEach((g) => g.setAttribute('aria-pressed', g === btn));
  zoom.classList.toggle('is-zoomed', !!btn);
  if (btn) { const [x, yy] = btn.dataset.focus.split(' '); zoom.style.setProperty('--fx', `${x}%`); zoom.style.setProperty('--fy', `${yy}%`); }
};
goods.forEach((b) => {
  b.setAttribute('aria-pressed', 'false');
  b.addEventListener('click', () => focusOn(!mouse && b.getAttribute('aria-pressed') === 'true' ? null : b));
  if (mouse) b.addEventListener('pointerenter', () => focusOn(b));
});
if (mouse) $('.products__list').addEventListener('pointerleave', () => focusOn(null));

/* ── Okna: menu i powiększenie zdjęć ── */
const menu = $('#menu'), burger = $('.nav__burger');
burger.addEventListener('click', () => { menu.showModal(); burger.setAttribute('aria-expanded', 'true'); });
menu.addEventListener('close', () => burger.setAttribute('aria-expanded', 'false'));
menu.addEventListener('click', (e) => { if (e.target.closest('a,[data-close]')) menu.close(); });
wide.addEventListener('change', () => { if (menu.open) menu.close(); measure(); });

const box = $('[data-lightbox]'), shots = $$('.g');
let shot = 0;
const show = (n) => {
  shot = (n + shots.length) % shots.length;
  const src = $('img', shots[shot]), old = $('img', box), img = old.cloneNode();
  img.src = shots[shot].dataset.full; img.alt = src.alt;
  old.replaceWith(img);
  $('figcaption', box).textContent = src.alt;
};
shots.forEach((g, i) => g.addEventListener('click', () => { show(i); box.showModal(); }));
box.addEventListener('click', (e) => {
  if (e.target.closest('[data-prev]')) show(shot - 1);
  else if (e.target.closest('[data-next]')) show(shot + 1);
  else if (!e.target.closest('img')) box.close();
});
box.addEventListener('keydown', (e) => { if (e.key === 'ArrowLeft') show(shot - 1); if (e.key === 'ArrowRight') show(shot + 1); });

/* ── Przyciski: kolor rozlewa się od miejsca wejścia kursora ── */
$$('.btn').forEach((b) => b.addEventListener('pointerenter', (e) => {
  const r = b.getBoundingClientRect();
  b.style.setProperty('--x', `${e.clientX - r.left}px`); b.style.setProperty('--y', `${e.clientY - r.top}px`);
}));

/* ── Kursor: obrączka podąża za zwykłym kursorem, nigdy go nie zastępuje ── */
if (mouse && !calm) {
  const c = $('[data-cursor-el]'), label = $('span', c);
  let cx = 0, cy = 0, px = 0, py = 0, on = 0;
  const move = () => {
    cx += (px - cx) * 0.2; cy += (py - cy) * 0.2;
    c.style.transform = `translate3d(${cx.toFixed(1)}px,${cy.toFixed(1)}px,0)`;
    on = Math.abs(px - cx) + Math.abs(py - cy) > 0.2 ? requestAnimationFrame(move) : 0;
  };
  addEventListener('pointermove', (e) => {
    px = e.clientX; py = e.clientY;
    if (!c.classList.contains('is-on')) { cx = px; cy = py; c.classList.add('is-on'); }
    const t = e.target;
    const img = t.closest?.('.g');
    c.classList.toggle('is-label', !!img);
    if (img) label.textContent = 'Powiększ';
    c.classList.toggle('is-text', !!t.closest?.('input,textarea,select,dialog,iframe,.btn'));
    c.classList.toggle('is-link', !img && !!t.closest?.('a,button,label'));
    if (!on) on = requestAnimationFrame(move);
  }, { passive: true });
  root.addEventListener('pointerleave', () => c.classList.remove('is-on'));
}

/* ── Rezerwacja ── */
const PRICES = {
  twarz: ['Zabiegi na twarz', ['Rytuał NOIRÉ', 390], ['Masaż kobido', 320], ['Oczyszczanie wodorowe', 290]],
  skora: ['Pielęgnacja skóry', ['Mezoterapia bezigłowa', 340], ['Peeling kwasowy', 250], ['Konsultacja i plan pielęgnacji', 150]],
  brwi: ['Brwi i rzęsy', ['Lifting rzęs z farbowaniem', 210], ['Laminacja brwi', 180], ['Geometria i henna pudrowa', 160]],
  regeneracja: ['Regeneracja', ['Regeneracja całego ciała', 370], ['Masaż ciepłym olejem', 260], ['Terapia światłem LED', 140]],
};
const form = $('[data-form]'), ticket = $('[data-ticket]'), done = $('[data-done]');
const select = $('#zabieg'), treatment = $('[data-treatment]');
const long = new Intl.DateTimeFormat('pl-PL', { weekday: 'long', day: 'numeric', month: 'long' });
const wd = new Intl.DateTimeFormat('pl-PL', { weekday: 'short' }), mo = new Intl.DateTimeFormat('pl-PL', { month: 'short' });

const days = $('[data-days]');
days.replaceChildren();
for (let i = 1, n = 0; n < 12; i++) {
  const d = new Date(); d.setHours(12, 0, 0, 0); d.setDate(d.getDate() + i);
  if (d.getDay() === 0) continue; // w niedzielę zamknięte
  n++;
  const l = document.createElement('label');
  l.innerHTML = `<input type="radio" name="dzien" value="${long.format(d)}" data-day="${d.getDay()}" aria-label="${long.format(d)}" required><span>${wd.format(d)}<b>${d.getDate()}</b>${mo.format(d)}</span>`;
  days.append(l);
}

const put = (key, text) => {
  const el = $(`[data-t=${key}]`, ticket);
  if (el.textContent === text) return;
  el.textContent = text; el.classList.remove('is-new'); void el.offsetWidth; el.classList.add('is-new');
};
const fillTreatments = (key) => {
  select.replaceChildren(...PRICES[key].slice(1).map(([n, p]) => new Option(`${n}, ${p} zł`, n)));
  treatment.hidden = false;
};
const refresh = () => {
  const d = new FormData(form), key = d.get('usluga');
  if (key) {
    const [name, price] = PRICES[key].slice(1).find(([n]) => n === select.value) || PRICES[key][1];
    put('usluga', name); put('cena', `${price} zł`);
  }
  const day = $('[name=dzien]:checked', form), late = $('[value=wieczorem]', form);
  late.disabled = day?.dataset.day === '6'; // w sobotę pracujemy do 15
  if (late.disabled && late.checked) late.checked = false;
  put('dzien', day ? day.value : 'Do wyboru');
  put('pora', $('[name=pora]:checked', form)?.value ?? 'Do wyboru');
};
form.addEventListener('change', (e) => {
  if (e.target.name === 'usluga') fillTreatments(e.target.value);
  refresh();
  const err = { usluga: 'usluga', dzien: 'termin', pora: 'termin' }[e.target.name];
  if (err === 'usluga' || (err && form.elements.dzien.value && form.elements.pora.value)) $(`#err-${err}`).hidden = true;
});
$$('[data-pick]').forEach((a) => a.addEventListener('click', () => {
  const r = $(`[name=usluga][value=${a.dataset.pick}]`, form);
  r.checked = true; r.dispatchEvent(new Event('change', { bubbles: true }));
}));

const RULES = {
  imie: (v) => v.trim().length > 1,
  telefon: (v) => v.replace(/\D/g, '').replace(/^(00)?48(?=\d{9}$)/, '').length === 9,
  email: (v) => /^\S+@\S+\.\S{2,}$/.test(v.trim()),
  zgoda: (_, el) => el.checked,
};
const check = (name) => {
  const el = form.elements[name], ok = RULES[name](el.value, el);
  $(`#err-${name}`).hidden = ok; el.setAttribute('aria-invalid', String(!ok));
  return ok ? null : el;
};
Object.keys(RULES).forEach((n) => {
  const el = form.elements[n];
  el.addEventListener('blur', () => { if (el.value && el.type !== 'checkbox') check(n); });
  el.addEventListener('input', () => { if (el.getAttribute('aria-invalid') === 'true') check(n); });
});
const submit = () => {
  const f = form.elements, bad = [];
  if (!f.usluga.value) { $('#err-usluga').hidden = false; bad.push(f.usluga[0]); }
  if (!f.dzien.value || !f.pora.value) { $('#err-termin').hidden = false; bad.push(f.dzien.value ? f.pora[0] : f.dzien[0]); }
  Object.keys(RULES).forEach((n) => { const b = check(n); if (b) bad.push(b); });
  if (bad.length) { bad[0].focus({ preventScroll: true }); bad[0].closest('fieldset,.field').scrollIntoView({ block: 'center', behavior: calm ? 'auto' : 'smooth' }); return; }
  $('[data-done-text]').textContent = `${select.value}, ${f.dzien.value}, ${f.pora.value}. To wersja demonstracyjna, więc nic nie zostało wysłane. W działającym salonie właśnie byśmy oddzwaniały.`;
  done.hidden = false; done.focus({ preventScroll: true });
  ticket.scrollIntoView({ block: 'center', behavior: calm ? 'auto' : 'smooth' });
};
$('[data-submit]').addEventListener('click', submit);
form.addEventListener('submit', (e) => { e.preventDefault(); submit(); });
form.addEventListener('keydown', (e) => { if (e.key === 'Enter' && e.target.matches('input:not([type=radio],[type=checkbox])')) { e.preventDefault(); submit(); } });
$('[data-again]').addEventListener('click', () => {
  form.reset(); treatment.hidden = true; done.hidden = true;
  put('usluga', 'Do wyboru'); put('cena', 'Zależnie od zabiegu'); refresh();
  form.elements.usluga[0].focus();
});

/* ── Kontakt ── */
$(`[data-hours] [data-d="${new Date().getDay()}"]`).classList.add('is-today');
$('[data-map-load]')?.addEventListener('click', (e) => {
  const f = document.createElement('iframe');
  f.title = 'Mapa Google: centrum Katowic'; f.referrerPolicy = 'no-referrer-when-downgrade';
  f.src = 'https://www.google.com/maps?q=Rynek,+Katowice&z=16&hl=pl&output=embed';
  $('[data-map] svg').replaceWith(f);
  e.currentTarget.remove();
});

/* ── Złoto: dopiero gdy strona jest gotowa ── */
const startGold = () => import('./gold.js').then(({ mountGold }) => {
  mountGold($('.hero__gold'), { still: calm });
  const later = new IntersectionObserver(([e]) => { if (e.isIntersecting) { later.disconnect(); mountGold(poemGold, { still: calm }); } }, { rootMargin: '100% 0px' });
  later.observe(poemGold);
});
addEventListener('load', () => ('requestIdleCallback' in window ? requestIdleCallback(startGold, { timeout: 1200 }) : setTimeout(startGold, 300)));
