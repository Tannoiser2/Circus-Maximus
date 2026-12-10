// La biga sul telefono: si entra con il QR code e da qui si decide (preparazione, velocità, frusta, passi,
// attacchi, difese). La pista, i dadi e le tabelle restano sulla TV.
import { creaRete, RADICE, unisci } from './rete.js';
import { sbloccaAudio, suona } from './suoni.js';

const q = new URLSearchParams(location.search);
const app = document.getElementById('app');
const FAZ = {
  russata: ['Russata', '#cc211c'], albata: ['Albata', '#ede9e0'], prasina: ['Prasina', '#1a8c40'], veneta: ['Veneta', '#1a4db3'],
  aurata: ['Aurata', '#edc71f'], purpurea: ['Purpurea', '#8c2e8c'], flammea: ['Flammea', '#ed801a'], caerulea: ['Caerulea', '#80bff2'],
};
const CHIARE = ['albata', 'aurata', 'caerulea'];
let rete = null;
let uid = '';
let codice = (q.get('s') || '').toUpperCase().slice(0, 4);
let nome = '';
try { nome = localStorage.getItem('cm_nome') || ''; } catch (e) { /* ok */ }
let stato = null;
let errore = '';
let inviata = '';      // chiave della richiesta a cui ho già risposto
let velocita = null;
let pp = null;
let frustaS = false;

function esc(s) { return String(s ?? '').replace(/[&<>"]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c])); }
function nomeF(f) { return FAZ[f] ? FAZ[f][0] : f; }
function colF(f) { return FAZ[f] ? FAZ[f][1] : '#888'; }
function testoSu(f) { return CHIARE.includes(f) ? '#2a1c10' : '#fbf3df'; }

// ------------------------------------------------------------------ ingresso
function ingresso() {
  app.innerHTML = `
    <h1>CIRCVS MAXIMVS</h1>
    <p class="sotto">La tua biga: la pista resta sulla TV</p>
    <div class="box">
      <label for="cod">Codice della stanza</label>
      <input id="cod" class="codice" maxlength="4" autocomplete="off" autocapitalize="characters" value="${esc(codice)}">
      <label for="nom" style="margin-top:10px">Il tuo nome di auriga</label>
      <input id="nom" maxlength="14" autocomplete="off" value="${esc(nome)}">
      <div class="errore">${esc(errore)}</div>
      <button id="entra" class="verde">ENTRA NEL CIRCO</button>
    </div>`;
  document.getElementById('entra').onclick = entra;
}

async function entra() {
  sbloccaAudio();
  codice = document.getElementById('cod').value.trim().toUpperCase();
  nome = document.getElementById('nom').value.trim().slice(0, 14);
  if (codice.length !== 4) { errore = 'Il codice ha 4 lettere'; ingresso(); return; }
  if (!nome) { errore = 'Scrivi il tuo nome'; ingresso(); return; }
  try { localStorage.setItem('cm_nome', nome); } catch (e) { /* ok */ }
  app.innerHTML = '<h1>CIRCVS MAXIMVS</h1><p class="sotto">Entro nel Circo...</p>';
  try {
    if (!rete) { rete = creaRete(); uid = await rete.init(); }
    const h = await rete.get(`${RADICE}/${codice}/host`);
    if (!h) { errore = `La stanza ${codice} non esiste`; ingresso(); return; }
    await rete.set(`${RADICE}/${codice}/seats/${uid}`, { uid, name: nome });
    rete.on(`${RADICE}/${codice}/game`, (v) => {
      const j = unisci(v);
      if (!j) return;
      try { stato = JSON.parse(j); } catch (e) { return; }
      if (stato.modo === 'online') {
        app.innerHTML = `<h1>CIRCVS MAXIMVS</h1><div class="box"><h2>Corsa online ${esc(codice)}</h2><p>Questa corsa si gioca dal computer:
          apri il gioco e scegli «Entra in una corsa online». Il telefono serve per la modalità TV e telefoni.</p></div>`;
        return;
      }
      suoniEventi(stato.ev || []);
      disegna();
    });
    try { if ('wakeLock' in navigator) await navigator.wakeLock.request('screen'); } catch (e) { /* ok */ }
    if (!stato) app.innerHTML = `<h1>CIRCVS MAXIMVS</h1><div class="box"><h2>Stanza ${esc(codice)}</h2><p>Sei dentro, ${esc(nome)}. Aspetta il via sulla TV.</p></div>`;
  } catch (e) {
    console.error(e);
    errore = 'Non riesco a collegarmi: ' + (e?.message || e);
    ingresso();
  }
}

function suoniEventi(ev) {
  const mia = miaFazione();
  for (const e of ev) {
    if (e.k === 'attiva' && e.f === mia) { suona('tocca'); try { navigator.vibrate?.(120); } catch (x) { /* ok */ } }
  }
}

function manda(r) {
  const f = miaFazione();
  inviata = chiave();
  rete.push(`${RADICE}/${codice}/acts`, { s: uid, k: 'r', v: JSON.stringify({ f, r }) });
  disegna();
}

function miaFazione() {
  if (!stato) return '';
  for (const [f, c] of Object.entries(stato.cfg || {})) if (c.uid === uid) return f;
  return '';
}
function biga(f) { return (stato?.st?.bighe || []).find((b) => b.f === f); }
function chiave() {
  const s = stato?.st;
  const f = miaFazione();
  const b = biga(f) || {};
  return `${s?.turno}|${s?.richiesta?.tipo}|${b.mf_usati}|${s?.attiva}|${(s?.cronaca || []).length}`;
}

// ------------------------------------------------------------------ disegno
function disegna() {
  const f = miaFazione();
  if (!f) {
    app.innerHTML = `<h1>CIRCVS MAXIMVS</h1><div class="box"><h2>Stanza ${esc(codice)}</h2>
      <p>Tutte le bighe da telefono sono già prese: guardi la corsa dalla TV.</p></div>`;
    return;
  }
  const s = stato.st;
  const b = biga(f);
  const sc = (stato.scelte || {})[f];
  let h = testa(f, b, s);
  const scegli = sc && chiave() !== inviata && !s.finita;
  if (s.finita) {
    h += `<div class="box"><h2>Fine della corsa</h2>${(s.classifica || []).map((x, i) => `<div>${i + 1}. ${esc(nomeF(x))}</div>`).join('')}</div>`;
  } else if (scegli) {
    h += `<div class="box tocca">${scelta(f, b, sc, s)}</div>`;
  } else {
    h += `<div class="box"><p>${attesa(s, f)}</p></div>`;
  }
  // durante una scelta il registro si riduce a una riga, così tutto sta nello schermo senza scorrere
  if (b && b.preparata !== false) h += scegli ? riassunto(b) : registro(b);
  h += `<div class="box cronaca">${(s.cronaca || []).slice(scegli ? -2 : -3).map((t) => `<div>${esc(t)}</div>`).join('')}</div>`;
  app.innerHTML = h;
  collega(f, b, sc);
}

function testa(f, b, s) {
  const ordine = (s.ordine || []).map((x, i) => {
    const cl = x === s.attiva ? 'ora' : (i < s.ordine_i - 1 ? 'fatto' : '');
    return `<b class="${cl}" style="background:${colF(x)};color:${testoSu(x)}">${nomeF(x).slice(0, 3)}</b>`;
  }).join('');
  return `<div class="testa" style="background:${colF(f)};color:${testoSu(f)}">
    <div class="nome">${esc(nomeF(f))}</div><div class="dati">${esc(b?.nome || '')}<br>turno ${s.turno}</div></div>
    <div class="box"><div class="riga"><span>Delfini ${s.segnalini?.delfini} · Uova ${s.segnalini?.uova}</span>
    <span>${s.turno_finale ? 'ULTIMO TURNO' : ''}</span></div><div class="ordine">${ordine}</div></div>`;
}

function attesa(s, f) {
  const att = s.richiesta?.attese || (s.richiesta?.f ? [s.richiesta.f] : []);
  if (att.includes(f)) return 'Ho inviato la tua scelta: un attimo...';
  if (att.length) return 'Decide: ' + att.map(nomeF).join(', ') + '.';
  if (s.attiva) return 'Muove ' + nomeF(s.attiva) + '.';
  return 'Guarda la TV.';
}

function caselle(tot, attive, perse, daDestra) {
  let h = '<span class="caselle">';
  for (let i = 0; i < tot; i++) {
    if (i >= attive) { h += '<i class="nero"></i>'; continue; }
    const x = daDestra ? i >= attive - perse : i < perse;
    h += `<i class="${x ? 'x' : ''}"></i>`;
  }
  return h + '</span>';
}

function registro(b) {
  const vsq = b.cavalli.reduce((t, c) => t + (c.morto || c.via ? 0 : Math.max(0, c.v - c.persi)), 0);
  let h = `<div class="box"><h2>Registro della corsa</h2>
    <div class="riga"><span>Modificatore</span><span>${b.dm >= 0 ? '+' : ''}${b.dm}${b.cdm !== b.dm ? ` (ora ${b.cdm >= 0 ? '+' : ''}${b.cdm})` : ''}</span></div>
    <div class="riga"><span>Ferite</span>${caselle(10, b.ferite_max, b.ferite, true)}</div>
    <div class="riga"><span>Carro ${['leggero', 'normale', 'pesante'][b.carro]}</span><span>Frusta: ${b.frusta ? 'sì' : 'persa'}</span></div>
    <div class="riga"><span>Ruota sinistra</span>${caselle(b.ruote_max[0], b.ruote_max[0], b.ruote[0], false)}</div>
    <div class="riga"><span>Ruota destra</span>${caselle(b.ruote_max[1], b.ruote_max[1], b.ruote[1], false)}</div>
    <div class="riga"><span>Cavalli</span><span>squadra ${vsq}</span></div>`;
  b.cavalli.forEach((c, i) => {
    h += `<div class="riga"><span>${i + 1}) ${c.v}</span>${c.morto || c.via ? '<span>morto</span>' : caselle(10, c.v, c.persi, true)}</div>`;
  });
  const fr = Math.max(0, Math.min(1, b.res / Math.max(1, b.res_max)));
  h += `<div class="riga"><span>Resistenza ${Math.max(0, b.res)}/${b.res_max}</span><span class="barra"><b style="width:${fr * 100}%"></b></span></div></div>`;
  return h;
}

function riassunto(b) {
  const vsq = b.cavalli.reduce((t, c) => t + (c.morto || c.via ? 0 : Math.max(0, c.v - c.persi)), 0);
  return `<div class="box"><div class="riga"><span>Squadra ${vsq} · mod. ${b.cdm >= 0 ? '+' : ''}${b.cdm}</span>
    <span>Resistenza ${Math.max(0, b.res)}/${b.res_max}</span></div></div>`;
}

const ATT = { frusta_cavalli: 'Frusta i cavalli di', frusta_auriga: "Frusta l'auriga di", sperona_cavalli: 'Sperona i cavalli di', sperona_carro: 'Sperona il carro di' };

function scelta(f, b, sc, s) {
  switch (sc.tipo) {
    case 'preparazione': {
      if (!pp) pp = { auriga: 1, carro: 1, velocita: 1, resistenza: 1 };
      const righe = [['auriga', 'Auriga', ['0', '+1', '+2']], ['carro', 'Carro', ['leggero', 'normale', 'pesante']],
        ['velocita', 'Velocità', ['lenti', 'normali', 'veloci']], ['resistenza', 'Resistenza', ['bassa', 'normale', 'alta']]];
      const tot = Object.values(pp).reduce((a, x) => a + x, 0);
      return `<h2>Prepara la biga</h2><p>4 punti da dividere (0-2 per categoria).</p>` + righe.map(([k, t, v]) =>
        `<label>${t}</label><div class="tre">${v.map((x, i) => `<button data-pp="${k}" data-v="${i}" class="${pp[k] === i ? 'scelto' : ''}">${x}</button>`).join('')}</div>`).join('')
        + `<p>Punti usati: ${tot} di 4</p><button id="ok" ${tot !== 4 ? 'disabled' : ''}>Conferma e tira i dadi</button>`;
    }
    case 'velocita': {
      if (velocita === null || velocita > sc.vmax) velocita = sc.vmax;
      let info = `Massima ${sc.vmax}. Resistenza ${sc.res}.`;
      if (sc.alla_curva > 0) info += ` Curva fra ${sc.alla_curva} caselle (sicura ${sc.sicura}).`;
      else info += ' Sei in curva.';
      return `<h2>Velocità del turno ${s.turno}</h2><p>${info}${s.turno === 1 ? ' Partenza da ferma: si toglie un dado.' : ''}</p>
        <div class="piu"><button id="meno">−</button><div class="numero" id="num">${velocita}</div><button id="piu">+</button></div>
        <input type="range" id="sl" min="0" max="${sc.vmax}" value="${velocita}">
        ${sc.sforzo_s ? `<label><input type="checkbox" id="ss" ${frustaS ? 'checked' : ''} style="width:auto"> S: frusterò i cavalli</label>` : ''}
        <button id="ok">Scrivi la velocità</button>`;
    }
    case 'sforzo':
      return `<h2>Frusti i cavalli?</h2><p>Hai scritto ${b.scritta}. Tiri un dado e aggiungi quei passi, pagando altrettanta resistenza (ora ${b.res}).</p>
        <button id="si">Frusta i cavalli</button><button id="no" class="porpora">Niente frusta</button>`;
    case 'passo': {
      const mosse = (sc.opz || []).map((o, i) => [o, i]).filter(([o]) => o.k !== 'attacco');
      const att = (sc.opz || []).map((o, i) => [o, i]).filter(([o]) => o.k === 'attacco');
      const rotte = (sc.rotte || []).map((t, i) => `<button data-r="${i}" class="rotta">${esc(t)}</button>`).join('');
      return `<h2>Muovi: ${sc.passi} passi di ${sc.tot}</h2>
        ${rotte ? `<p class="piccolo">Con un tocco, il più avanti possibile in una corsia:</p><div class="rotte">${rotte}</div><p class="piccolo">Oppure un passo alla volta:</p>` : ''}
        ${mosse.map(([o, i]) => `<button data-i="${i}">${esc(o.t)}</button>`).join('')}
        ${att.length ? '<h2 style="margin-top:10px">Attacchi</h2>' : ''}
        ${att.map(([o, i]) => `<button data-i="${i}" class="porpora" style="border-color:${colF(o.b)}">${esc(o.t)}</button>`).join('')}`;
    }
    case 'difesa': {
      const t = { tieni: 'Tieni la linea e subisci', frena: 'Frena (-2 resistenza, indietro di una casella)', scarta: 'Scarta di lato (costa passi al prossimo turno)' };
      return `<h2>Attacco!</h2><p>${esc(nomeF(sc.attaccante))}: ${esc(ATT[sc.attacco] || 'ti attacca')} te. Che cosa fai?</p>
        ${(sc.opzioni || ['tieni']).map((o) => `<button data-d="${o}">${t[o]}</button>`).join('')}`;
    }
    case 'extra':
      return `<h2>Passo in più?</h2><p>I tuoi cavalli, spaventati dalla frusta, ti offrono un passo in più al prossimo movimento.</p>
        <button id="si">Sì</button><button id="no" class="porpora">No</button>`;
    case 'relitto':
      return `<h2>Un relitto davanti!</h2><p>Rallenti per prepararti al salto (perdi resistenza pari a un dado ma rischi meno)?</p>
        <button id="si">Rallento</button><button id="no" class="porpora">Tiro dritto</button>`;
    default:
      return '<p>Guarda la TV.</p>';
  }
}

function collega(f, b, sc) {
  const $ = (id) => document.getElementById(id);
  if (!sc) return;
  document.querySelectorAll('[data-pp]').forEach((el) => { el.onclick = () => { pp[el.dataset.pp] = +el.dataset.v; disegna(); }; });
  document.querySelectorAll('[data-i]').forEach((el) => { el.onclick = () => manda({ i: +el.dataset.i }); });
  document.querySelectorAll('[data-r]').forEach((el) => { el.onclick = () => manda({ rotta: +el.dataset.r }); });
  document.querySelectorAll('[data-d]').forEach((el) => { el.onclick = () => manda({ r: el.dataset.d }); });
  if (sc.tipo === 'velocita') {
    const agg = () => { $('num').textContent = velocita; $('sl').value = velocita; };
    $('meno').onclick = () => { velocita = Math.max(0, velocita - 1); agg(); };
    $('piu').onclick = () => { velocita = Math.min(sc.vmax, velocita + 1); agg(); };
    $('sl').oninput = (e) => { velocita = +e.target.value; agg(); };
    if ($('ss')) $('ss').onchange = (e) => { frustaS = e.target.checked; };
    $('ok').onclick = () => { manda({ v: velocita, s: frustaS }); velocita = null; frustaS = false; };
  }
  if (sc.tipo === 'preparazione' && $('ok')) $('ok').onclick = () => { manda({ pp }); pp = null; };
  if ($('si')) $('si').onclick = () => manda({ si: true });
  if ($('no')) $('no').onclick = () => manda({ si: false });
}

if (codice && nome) entra(); else ingresso();
