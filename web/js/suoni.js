// Effetti sonori sintetizzati (niente file audio): dadi, frusta, zoccoli, urti di legno, schianti, tromba e folla.
// Si spengono con «Suoni: no» (cm_suoni = 'no').
let ctx = null;
let uscita = null;
let attivi = true;
try { attivi = localStorage.getItem('cm_suoni') !== 'no'; } catch (e) { /* ok */ }

export function sbloccaAudio() {
  try {
    if (!ctx) {
      ctx = new (window.AudioContext || window.webkitAudioContext)();
      // un compressore leggero: tanti suoni insieme non saturano
      const comp = ctx.createDynamicsCompressor();
      comp.threshold.value = -18; comp.ratio.value = 4;
      uscita = ctx.createGain();
      uscita.gain.value = attivi ? 0.9 : 0;
      uscita.connect(comp).connect(ctx.destination);
    }
    if (ctx.state === 'suspended') ctx.resume();
  } catch (e) { /* ok */ }
}

// Il browser fa partire l'audio solo dopo un gesto: ogni tocco o tasto lo sblocca (o lo riprende se il
// sistema l'ha sospeso, come fa iPad quando si cambia app). Sta qui, nello stesso modulo che suona.
for (const ev of ['pointerdown', 'touchend', 'click', 'keydown']) {
  document.addEventListener(ev, sbloccaAudio, { capture: true, passive: true });
}
let suonati = 0;
export function statoAudio() { return `${ctx ? ctx.state : 'spento'}, suoni fatti ${suonati}`; }

export function attivaSuoni(si) {
  attivi = !!si;
  try { localStorage.setItem('cm_suoni', attivi ? 'si' : 'no'); } catch (e) { /* ok */ }
  if (uscita) uscita.gain.setTargetAtTime(attivi ? 0.9 : 0, ctx.currentTime, 0.05);
}
export function suoniAttivi() { return attivi; }

// ---------------------------------------------------------------- mattoni

function inviluppo(g, t, attacco, tenuta, rilascio, vol) {
  g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(vol, t + attacco);
  g.gain.setValueAtTime(vol, t + attacco + tenuta);
  g.gain.exponentialRampToValueAtTime(0.0001, t + attacco + tenuta + rilascio);
}

function nota(freq, dur, tipo = 'sine', vol = 0.15, quando = 0, fine = null) {
  const t = ctx.currentTime + quando;
  const o = ctx.createOscillator();
  const g = ctx.createGain();
  o.type = tipo;
  o.frequency.setValueAtTime(freq, t);
  if (fine) o.frequency.exponentialRampToValueAtTime(fine, t + dur);
  inviluppo(g, t, 0.005, 0, dur, vol);
  o.connect(g).connect(uscita);
  o.start(t);
  o.stop(t + dur + 0.05);
}

let bufRumore = null;
function sorgenteRumore(t, dur) {
  if (!bufRumore) {
    const n = ctx.sampleRate * 2;
    bufRumore = ctx.createBuffer(1, n, ctx.sampleRate);
    const d = bufRumore.getChannelData(0);
    for (let i = 0; i < n; i++) d[i] = Math.random() * 2 - 1;
  }
  const s = ctx.createBufferSource();
  s.buffer = bufRumore;
  s.loop = true;
  s.start(t, Math.random() * 1.5);
  s.stop(t + dur + 0.1);
  return s;
}

// rumore filtrato: tipo del filtro, frequenza (o [da, a] per farla scorrere), Q, inviluppo
function rumore(dur, vol, quando = 0, filtro = 'lowpass', freq = 1200, q = 0.7, attacco = 0.005) {
  const t = ctx.currentTime + quando;
  const s = sorgenteRumore(t, dur);
  const f = ctx.createBiquadFilter();
  f.type = filtro;
  f.Q.value = q;
  if (Array.isArray(freq)) {
    f.frequency.setValueAtTime(freq[0], t);
    f.frequency.exponentialRampToValueAtTime(freq[1], t + dur);
  } else f.frequency.value = freq;
  const g = ctx.createGain();
  inviluppo(g, t, attacco, 0, dur, vol);
  s.connect(f).connect(g).connect(uscita);
  return f;
}

let curvaDist = null;
function distorsione() {
  if (!curvaDist) {
    curvaDist = new Float32Array(1024);
    for (let i = 0; i < 1024; i++) { const x = i / 512 - 1; curvaDist[i] = Math.tanh(x * 3); }
  }
  const w = ctx.createWaveShaper();
  w.curve = curvaDist;
  return w;
}

// ---------------------------------------------------------------- effetti

// Il rombo: tre denti di sega un po' stonati, distorti e filtrati, con il «battito» dei cilindri.
// Sale di giri durante la mossa; con la frenata scala alla fine.
function folla() {
  rumore(2.4, 0.18, 0, 'bandpass', 1000, 0.6, 0.6);
  rumore(2.4, 0.09, 0.1, 'bandpass', 2300, 0.8, 0.8);
}
function tromba() {
  // squillo di buccina: quinte sovrapposte con un po' di vibrato
  [[392, 0], [392, 0.22], [523, 0.44], [659, 0.7]].forEach(([f, t]) => {
    nota(f, 0.32, 'sawtooth', 0.06, t);
    nota(f * 2, 0.32, 'square', 0.02, t);
  });
}
function frusta() {
  rumore(0.05, 0.9, 0, 'highpass', 3500, 0.7, 0.001);
  rumore(0.03, 0.5, 0.05, 'bandpass', 2000, 2, 0.001);
}
function zoccoli(n = 8) {
  for (let i = 0; i < n; i++) {
    const t = i * 0.11 + (i % 4) * 0.012;
    rumore(0.05, 0.35, t, 'lowpass', 500, 1.2, 0.002);
  }
}
function legno(forte) {
  rumore(0.15, forte ? 0.8 : 0.5, 0, 'bandpass', 700, 3, 0.002);
  nota(140, 0.18, 'square', forte ? 0.12 : 0.07);
}
function schianto() {
  legno(true);
  rumore(0.9, 0.5, 0.05, 'lowpass', 1400, 0.5, 0.01);
  for (let i = 0; i < 6; i++) rumore(0.06, 0.3, 0.1 + i * 0.09 + Math.random() * 0.05, 'bandpass', 900 + Math.random() * 1500, 3);
  rumore(1.6, 0.12, 0.3, 'bandpass', 1100, 0.6, 0.3);
}

export function suona(n, o = {}) {
  if (!ctx || !attivi) return;
  suonati++;
  try {
    switch (n) {
      case 'dado': for (let i = 0; i < 5; i++) rumore(0.04, 0.7, i * 0.08 + Math.random() * 0.02, 'bandpass', 2500 + Math.random() * 1500, 2); break;
      case 'frusta': frusta(); break;
      case 'zoccoli': zoccoli(o.n || 8); break;
      case 'urto': legno(false); break;
      case 'schianto': schianto(); break;
      case 'tromba': tromba(); break;
      case 'turno': nota(523, 0.12, 'triangle', 0.08); break;
      case 'arrivo': folla(); tromba(); break;
      case 'folla': folla(); break;
      case 'tocca': nota(660, 0.15, 'triangle', 0.18); nota(880, 0.25, 'triangle', 0.18, 0.16); break;
      default: nota(440, 0.1);
    }
  } catch (e) { console.warn('suono', e); }
}

// Per le prove: registra una sequenza di suoni senza altoparlanti e ritorna i campioni (mono, 44100 Hz).
export async function registra(sequenza, durata) {
  const vecchio = [ctx, uscita, attivi];
  const off = new OfflineAudioContext(1, Math.ceil(44100 * durata), 44100);
  ctx = off;
  uscita = off.createGain();
  uscita.gain.value = 0.9;
  const comp = off.createDynamicsCompressor();
  comp.threshold.value = -18; comp.ratio.value = 4;
  uscita.connect(comp).connect(off.destination);
  attivi = true;
  bufRumore = null;
  // ogni suono parte al suo tempo: si sposta l'origine dei tempi con un contesto «finto»
  for (const [quando, n, o] of sequenza) {
    const vero = ctx;
    ctx = new Proxy(vero, { get: (t, k) => (k === 'currentTime' ? quando : (typeof t[k] === 'function' ? t[k].bind(t) : t[k])) });
    suona(n, o);
    ctx = vero;
  }
  const buf = await off.startRendering();
  [ctx, uscita, attivi] = vecchio;
  bufRumore = null;
  return Array.from(buf.getChannelData(0));
}
