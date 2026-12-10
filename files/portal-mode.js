/* Campo de Portais v39 — arena 3D de arremesso.
   Cartas Portal no campo, esferas que rolam até elas (mira, tipo de arremesso, medidor de força
   e tempo de abertura) e batalha de Poder com habilidades. Quem captura 3 portais vence. */
(function () {
  'use strict';

  /* ============ utilidades ============ */
  const DH = () => window.__DH || {};
  const $ = s => document.querySelector(s);
  const EN = () => window.DH_LANG === 'en';
  const L = (pt, en) => (EN() && en != null ? en : pt);
  const esc = t => String(t == null ? '' : t).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
  const CARD = () => DH().CARD || {};
  const CRI = () => DH().CRI || [];
  const spd = () => { try { return DH().getSPD ? DH().getSPD() || 1 : 1; } catch (e) { return 1; } };
  const wait = ms => new Promise(r => setTimeout(r, ms * spd()));
  const src = p => (window.DH_SRC ? window.DH_SRC(p) : p);
  const kSrc = id => src('art/k/' + id + '.webp');
  const pSrc = id => src('p/' + id + '.webp');
  const dSrc = id => src('art/d_' + id + '.webp');
  const rnd = a => a[Math.floor(Math.random() * a.length)];
  function shuffle(a) { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
  function sfx(k) { try { if (DH().sfx) DH().sfx(k); } catch (e) {} }
  function toast(t) {
    if ($('#pxArena') && P3.on) { hudMsg(t); return; }
    const el = $('#toast'); if (!el) return;
    el.textContent = t; el.classList.add('on');
    clearTimeout(toast._h); toast._h = setTimeout(() => el.classList.remove('on'), 2200);
  }
  const wrapA = a => { while (a > Math.PI) a -= 2 * Math.PI; while (a < -Math.PI) a += 2 * Math.PI; return a; };

  /* ============ dados do modo ============ */
  const ELC = { fogo: '#ff5a36', agua: '#3b9dff', ar: '#d8f6ff', terra: '#d0954f' };
  const ELN = { fogo: ['Fogo', 'Fire'], agua: ['Água', 'Water'], ar: ['Ar', 'Air'], terra: ['Terra', 'Earth'] };
  const TRC = { vale: '#74e08f', sombra: '#b98cff', dunas: '#ffb547', abismo: '#33d6cb', neutra: '#cfdbe6' };
  const TRN = { vale: ['Guardiões do Vale', 'Vale Guardians'], sombra: ['Legião das Sombras', 'Shadow Legion'], dunas: ['Nômades das Dunas', 'Dune Nomads'], abismo: ['Clã das Profundezas', 'Deep Clan'], neutra: ['Neutra', 'Neutral'] };
  const elN = e => L(...(ELN[e] || [e, e]));
  const trN = t => L(...(TRN[t] || [t, t]));

  /* Cartas Portal: cada Local do jogo vira um portal com efeito de Poder */
  const GATES = {
    l1: { en: 'Valley of a Thousand Roots', fx: 'el', el: 'terra', v: 100 },
    l2: { en: 'Crimson Crater', fx: 'el', el: 'fogo', v: 100 },
    l3: { en: 'Coral Garden', fx: 'el', el: 'agua', v: 100 },
    l4: { en: 'Windy Peak', fx: 'el', el: 'ar', v: 100 },
    l5: { en: 'Shadow Citadel', fx: 'tr', tr: 'sombra', v: 100 },
    l6: { en: 'Forgotten Oasis', fx: 'tr', tr: 'dunas', v: 100 },
    l7: { en: 'Moss Sanctuary', fx: 'tr', tr: 'vale', v: 100 },
    l8: { en: 'Abyssal Trench', fx: 'tr', tr: 'abismo', v: 100 },
    l9: { en: 'Floating Market', fx: 'swap' },
    l10: { en: 'Broken Arena', fx: 'owner', v: 80 },
    l11: { en: 'Chamber of Silence', fx: 'silence' },
    l12: { en: 'Stormy Ruins', fx: 'under', v: 120 },
  };
  const gateName = id => (EN() ? GATES[id].en : (CARD()[id] && CARD()[id].n) || id);
  function gateText(id) {
    const g = GATES[id]; if (!g) return '';
    if (g.fx === 'el') return L('Criaturas de ' + elN(g.el) + ' +' + g.v, elN(g.el) + ' creatures +' + g.v);
    if (g.fx === 'tr') return L(trN(g.tr) + ' +' + g.v, trN(g.tr) + ' +' + g.v);
    if (g.fx === 'swap') return L('Troca o Poder das duas criaturas', 'Swaps both creatures\' Power');
    if (g.fx === 'owner') return L('Dono do portal +' + g.v, 'Portal owner +' + g.v);
    if (g.fx === 'silence') return L('Ninguém usa habilidades aqui', 'No abilities can be used here');
    if (g.fx === 'under') return L('Quem tem menos Poder base +' + g.v, 'Lower base Power +' + g.v);
    return '';
  }
  function gateShort(id) {
    const g = GATES[id]; if (!g) return '';
    if (g.fx === 'el') return elN(g.el) + ' +' + g.v;
    if (g.fx === 'tr') return trN(g.tr).split(' ').pop() + ' +' + g.v;
    if (g.fx === 'swap') return L('Troca', 'Swap');
    if (g.fx === 'owner') return L('Dono', 'Owner') + ' +' + g.v;
    if (g.fx === 'silence') return L('Silêncio', 'Silence');
    if (g.fx === 'under') return L('Azarão', 'Underdog') + ' +' + g.v;
    return '';
  }
  function gateColor(id) {
    const g = GATES[id] || {};
    if (g.fx === 'el') return ELC[g.el];
    if (g.fx === 'tr') return TRC[g.tr];
    return { swap: '#ffd166', owner: '#ff8a5c', silence: '#9aa7ff', under: '#ff6fb1' }[g.fx] || '#9ef';
  }

  /* Habilidades: ataques do jogo viram cartas de habilidade (uso único na partida) */
  const HABS = {
    a11: { en: 'Eruption', fx: 'elb', el: 'fogo' },
    a12: { en: 'Tsunami', fx: 'elb', el: 'agua' },
    a13: { en: 'Avalanche', fx: 'elb', el: 'terra' },
    a10: { en: 'Cyclone', fx: 'elb', el: 'ar' },
    a16: { en: 'Intimidating Roar', fx: 'deb', v: 100 },
    a15: { en: 'Draining Touch', fx: 'drain', v: 60 },
    a6: { en: 'Fierce Charge', fx: 'charge' },
    a17: { en: 'Mind Maze', fx: 'cancel' },
    a19: { en: 'Phantom Blade', fx: 'nogate' },
    a20: { en: 'Convergence', fx: 'swap' },
  };
  const habName = id => (EN() ? HABS[id].en : (CARD()[id] && CARD()[id].n) || id);
  function habText(id) {
    const h = HABS[id]; if (!h) return '';
    if (h.fx === 'elb') return L('+100 se a criatura for de ' + elN(h.el) + ' (senão +40)', '+100 if the creature is ' + elN(h.el) + ' (else +40)');
    if (h.fx === 'deb') return L('Rival −100', 'Rival −100');
    if (h.fx === 'drain') return L('Rouba 60 de Poder do rival', 'Steals 60 Power from the rival');
    if (h.fx === 'charge') return L('+60, ou +120 se foi você quem arremessou', '+60, or +120 if you threw last');
    if (h.fx === 'cancel') return L('Anula a habilidade do rival (sem ela: rival −50)', 'Cancels the rival\'s ability (if none: rival −50)');
    if (h.fx === 'nogate') return L('Anula o efeito do portal e +30', 'Cancels the portal effect and +30');
    if (h.fx === 'swap') return L('Troca o Poder atual das duas criaturas', 'Swaps both creatures\' current Power');
    return '';
  }
  const habColor = id => { const h = HABS[id] || {}; return h.fx === 'elb' ? ELC[h.el] : { deb: '#ff6f8a', drain: '#b98cff', charge: '#ffb547', cancel: '#9aa7ff', nogate: '#7dffd6', swap: '#ffd166' }[h.fx] || '#9ef'; };

  /* Tipos de arremesso */
  const SHOTS = [
    { id: 'normal', n: ['Normal', 'Normal'], d: ['Equilibrado e fácil de acertar', 'Balanced and easy to land'], per: 1.75, zw: 0.065, vm: 1, dk: 1, curve: 0 },
    { id: 'forte', n: ['Forte', 'Power'], d: ['Medidor rápido; ao abrir ganha Poder extra', 'Fast meter; bonus Power when it opens'], per: 1.05, zw: 0.05, vm: 1.14, dk: 1.3, curve: 0, impact: 1 },
    { id: 'curvaE', n: ['Curva ←', 'Curve ←'], d: ['Faz a curva para a esquerda e desvia de criaturas', 'Bends left around creatures'], per: 1.5, zw: 0.06, vm: 1, dk: 1, curve: -1 },
    { id: 'curvaD', n: ['Curva →', 'Curve →'], d: ['Faz a curva para a direita e desvia de criaturas', 'Bends right around creatures'], per: 1.5, zw: 0.06, vm: 1, dk: 1, curve: 1 },
  ];

  function gPow(cid) {
    const c = CARD()[cid]; if (!c) return 300;
    const s = c.pod * 1.5 + c.cor + c.sab * 0.5 + c.vel * 0.5 + c.e;
    return Math.round((s * 1.6 - 30) / 10) * 10;
  }
  function bStats(cid) {
    const c = CARD()[cid] || { vel: 50, cor: 50, pod: 50, e: 50, sab: 50 };
    const q = v => clamp(Math.round((v - 20) / 15), 1, 5);
    return { vel: q(c.vel), def: q(c.cor), ctl: q(c.pod), res: q(c.e + 15), pre: q(c.sab) };
  }
  const STAT_N = { vel: ['Velocidade', 'Speed'], def: ['Defesa', 'Defense'], ctl: ['Controle', 'Control'], res: ['Resistência', 'Endurance'], pre: ['Precisão', 'Precision'] };
  const STAT_D = {
    vel: ['Poder extra no arremesso Forte', 'Bonus Power on Power shots'],
    def: ['Perde menos força ao bater', 'Loses less speed on bumps'],
    ctl: ['Faixa verde do medidor maior', 'Wider green zone on the meter'],
    res: ['Rola mais longe com menos força', 'Rolls farther with less power'],
    pre: ['Janela maior para abrir no tempo certo', 'Bigger timing window to open'],
  };

  /* ============ geometria da arena ============ */
  const RA = 12.5;                         // raio do octógono
  const WALL = RA * Math.cos(Math.PI / 8) - 0.55;
  const BR = 0.34;                         // raio da esfera
  const CW = 2.7, CD = 3.4;                // tamanho da carta portal
  const SLOTS = [];
  for (let r = 0; r < 3; r++) for (let c = 0; c < 3; c++) SLOTS.push({ x: (c - 1) * 4.1, z: (r - 1) * 4.2 });
  const DUEL = { p: { x: -0.9, z: 12.6 }, a: { x: 0.9, z: -12.6 } };
  const START = { p: { x: -0.6, z: 10.5 }, a: { x: 0.6, z: -10.5 } };
  const BASE_DEC = 3.1, DMAX = 24, CURV = 1.9;
  const CARD_H = 1.4, CARD_W = 1.8;          // tamanho máximo da criatura em cima da carta

  /* ============ estado ============ */
  const PORT = {
    phase: 'pick', team: [], aiTeam: [], gatesSel: [], habsSel: [],
    units: { p: [], a: [] }, hand: { p: [], a: [] }, habs: { p: [], a: [] },
    field: Array(9).fill(null), caps: { p: [], a: [] },
    turn: 'p', gateUsed: false, sel: 0, shot: 0, aim: { x: 0, z: 0 }, lock: -1,
    meter: 0, meterT: 0, sol: null, msg: '', busy: false, lastThrow: null, winner: null,
    heroes: { p: 'rafa', a: 'dante' }, gateSlot: -1, round: 0, custom: null,
  };
  const P3 = {
    on: false, r: null, sc: null, cam: null, host: null, ro: null, view: null, tex: [],
    look: null, camMode: 'aim', camAt: null, t: 0, cards: [], mons: new Set(), hum: {},
    ball: null, roll: null, ring: null, ringT: null, reticle: null, path: null, parts: null,
    vortex: null, clouds: [], tws: [], keys: {}, battleC: null, ctr: null,
  };

  /* ============ tweens próprios (rodam no laço da arena) ============ */
  function tw(ms, fn, ease) {
    return new Promise(res => {
      if (!P3.on) { try { fn(1); } catch (e) {} res(); return; }
      P3.tws.push({ t: 0, d: Math.max(1, ms * spd()), fn, ease: ease || (p => p), res });
      kick();
    });
  }
  const eo = p => 1 - Math.pow(1 - p, 3);
  const eio = p => (p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2);
  const back = p => { const c = 1.7; return 1 + (c + 1) * Math.pow(p - 1, 3) + c * Math.pow(p - 1, 2); };
  function kick() { try { if (DH().kick) DH().kick(); } catch (e) {} }

  /* ============ física da esfera ============ */
  function kin(cid, shot) {
    const st = bStats(cid);
    const dec = BASE_DEC * (1.12 - 0.04 * st.res) * shot.dk;
    return { dec, vmax: Math.sqrt(2 * dec * DMAX) * shot.vm, curve: shot.curve, bounce: 0.78 - 0.07 * st.def, st };
  }
  function obstacles(exceptBall) {
    const o = [];
    for (const s of ['p', 'a']) for (const u of PORT.units[s]) if (u.state === 'field' && u.pos) o.push({ x: u.pos.x, z: u.pos.z, r: 0.55 * (u.scale || 1) });
    return o;
  }
  function stepBall(b, dt, obs) {
    let sp = Math.hypot(b.vx, b.vz);
    if (sp < 0.04) { b.vx = b.vz = 0; b.stop = true; return; }
    if (b.k.curve) {
      const w = Math.min(2.4, CURV / Math.max(sp, 0.45)) * b.k.curve * dt;
      const c = Math.cos(w), s = Math.sin(w);
      const vx = b.vx * c - b.vz * s, vz = b.vx * s + b.vz * c;
      b.vx = vx; b.vz = vz;
    }
    const ns = Math.max(0, sp - b.k.dec * dt);
    b.vx *= ns / sp; b.vz *= ns / sp;
    b.x += b.vx * dt; b.z += b.vz * dt;
    const r = Math.hypot(b.x, b.z);
    if (r > WALL) {
      const nx = b.x / r, nz = b.z / r, d = b.vx * nx + b.vz * nz;
      if (d > 0) { b.vx -= 2 * d * nx; b.vz -= 2 * d * nz; b.vx *= 0.55; b.vz *= 0.55; b.hit = (b.hit || 0) + 1; }
      b.x = nx * WALL; b.z = nz * WALL;
    }
    if (obs) for (const o of obs) {
      const dx = b.x - o.x, dz = b.z - o.z, d = Math.hypot(dx, dz), mn = o.r + BR;
      if (d < mn && d > 1e-4) {
        const nx = dx / d, nz = dz / d;
        b.x = o.x + nx * mn; b.z = o.z + nz * mn;
        const vn = b.vx * nx + b.vz * nz;
        if (vn < 0) { b.vx -= (1 + b.k.bounce) * vn * nx; b.vz -= (1 + b.k.bounce) * vn * nz; b.vx *= 0.85; b.vz *= 0.85; b.hit = (b.hit || 0) + 1; }
      }
    }
  }
  function mkBallState(k, start, th, v) { return { x: start.x, z: start.z, vx: Math.sin(th) * v, vz: Math.cos(th) * v, k, stop: false }; }
  function simulate(k, start, th, v, obs, pts) {
    const b = mkBallState(k, start, th, v);
    for (let i = 0; i < 1400 && !b.stop; i++) {
      stepBall(b, 1 / 90, obs);
      if (pts && i % 4 === 0) pts.push(b.x, b.z);
    }
    if (pts) pts.push(b.x, b.z);
    return b;
  }
  function solve(cid, shot, start, target) {
    const k = kin(cid, shot);
    const ta = Math.atan2(target.x - start.x, target.z - start.z);
    const dist = Math.hypot(target.x - start.x, target.z - start.z);
    let th = ta, v = Math.sqrt(2 * k.dec * dist);
    if (k.curve) {
      th = ta - k.curve * 0.35;
      for (let i = 0; i < 12; i++) {
        const e = simulate(k, start, th, v, null);
        const ea = Math.atan2(e.x - start.x, e.z - start.z);
        th += wrapA(ta - ea) * 0.9;
        const de = Math.hypot(e.x - start.x, e.z - start.z);
        v *= Math.pow(dist / Math.max(0.2, de), 0.6);
      }
    }
    return { th, p: clamp(v / k.vmax, 0.05, 1), k };
  }

  /* ============ regras ============ */
  const other = s => (s === 'p' ? 'a' : 'p');
  const tray = s => PORT.units[s].filter(u => u.state === 'tray');
  const alive = s => PORT.units[s].filter(u => u.state !== 'out');
  const onSlot = (slot, s) => PORT.units[s].filter(u => u.state === 'field' && u.slot === slot);
  const fieldSlots = () => PORT.field.map((f, i) => (f ? i : -1)).filter(i => i >= 0);
  const emptySlots = () => PORT.field.map((f, i) => (f ? -1 : i)).filter(i => i >= 0);
  const uG = u => gPow(u.cid) + (u.bonus || 0) + (u.extra || 0);
  function slotAt(x, z, pad) {
    pad = pad == null ? 0.15 : pad;
    let best = -1, bd = 1e9;
    SLOTS.forEach((s, i) => {
      if (!PORT.field[i]) return;
      const dx = Math.abs(x - s.x), dz = Math.abs(z - s.z);
      if (dx <= CW / 2 + pad && dz <= CD / 2 + pad) { const d = dx + dz; if (d < bd) { bd = d; best = i; } }
    });
    return best;
  }

  /* Poder na batalha: base + bônus, portal, habilidades em ordem */
  function totals(B, extra) {
    const acts = extra ? B.acts.concat([extra]) : B.acts;
    const base = { p: 0, a: 0 }, g = { p: 0, a: 0 };
    for (const s of ['p', 'a']) for (const u of B.u[s]) { base[s] += gPow(u.cid); g[s] += uG(u); }
    const gateOff = acts.some(a => !a.x && HABS[a.id].fx === 'nogate');
    const G = GATES[B.gate.gid] || {};
    const gl = { p: 0, a: 0 };
    if (!gateOff) {
      if (G.fx === 'el') for (const s of ['p', 'a']) for (const u of B.u[s]) if ((CARD()[u.cid].el || []).includes(G.el)) gl[s] += G.v;
      if (G.fx === 'tr') for (const s of ['p', 'a']) for (const u of B.u[s]) if (CARD()[u.cid].tr === G.tr) gl[s] += G.v;
      if (G.fx === 'owner') gl[B.gate.owner] += G.v;
      if (G.fx === 'under') { if (base.p < base.a) gl.p += G.v; else if (base.a < base.p) gl.a += G.v; }
      g.p += gl.p; g.a += gl.a;
      if (G.fx === 'swap') { const t = g.p; g.p = g.a; g.a = t; }
    }
    for (const a of acts) {
      if (a.x) continue;
      const h = HABS[a.id], s = a.s, o = other(s);
      if (h.fx === 'elb') g[s] += B.u[s].some(u => (CARD()[u.cid].el || []).includes(h.el)) ? 100 : 40;
      else if (h.fx === 'deb') g[o] -= h.v;
      else if (h.fx === 'drain') { g[s] += h.v; g[o] -= h.v; }
      else if (h.fx === 'charge') g[s] += B.att === s ? 120 : 60;
      else if (h.fx === 'cancel') { if (a.fb) g[o] -= 50; }
      else if (h.fx === 'nogate') g[s] += 30;
      else if (h.fx === 'swap') { const t = g.p; g.p = g.a; g.a = t; }
      g.p = Math.max(0, g.p); g.a = Math.max(0, g.a);
    }
    g.p = Math.max(0, g.p); g.a = Math.max(0, g.a);
    return { g, gl, gateOff };
  }
  function applyHab(B, s, id) {
    const a = { s, id };
    if (HABS[id].fx === 'cancel') {
      const prev = B.acts.slice().reverse().find(x => x.s !== s && !x.x);
      if (prev) { prev.x = true; a.hit = prev.id; } else a.fb = true;
    }
    B.acts.push(a);
    const h = PORT.habs[s].find(x => x.id === id && !x.used);
    if (h) h.used = true;
    return a;
  }

  /* ============ telas de preparação ============ */
  function openPortalMode() {
    p3dispose();
    Object.assign(PORT, { phase: 'pick', team: PORT.team.length === 3 ? PORT.team : [], msg: '', busy: false, winner: null });
    portalShow('portal');
    sfx('click');
  }
  function portalShow(scr) {
    const ids = ['menu', 'build', 'hero', 'setup', 'game', 'online', 'col', 'pass', 'tower', 'shop', 'portal', 'story'];
    for (const id of ids) { const el = $('#s-' + id); if (el) el.hidden = id !== scr; }
    try { document.body.dataset.scr = scr; if (DH().S) DH().S.screen = scr; } catch (e) {}
    window.scrollTo(0, 0);
    if (scr === 'portal') { try { if (DH().music) DH().music('board'); } catch (e) {} renderPortal(); } else p3dispose();
  }

  function suggestGates(team) {
    const sc = {};
    for (const id of Object.keys(GATES)) {
      const g = GATES[id]; let v = 0;
      for (const cid of team) {
        const c = CARD()[cid]; if (!c) continue;
        if (g.fx === 'el' && (c.el || []).includes(g.el)) v += 3;
        if (g.fx === 'tr' && c.tr === g.tr) v += 3;
      }
      if (g.fx === 'owner') v += 2.5;
      if (g.fx === 'under') v += 1;
      sc[id] = v + Math.random() * 0.8;
    }
    return Object.keys(sc).sort((a, b) => sc[b] - sc[a]).slice(0, 3);
  }
  function suggestHabs(team) {
    const sc = {};
    for (const id of Object.keys(HABS)) {
      const h = HABS[id]; let v = 1;
      if (h.fx === 'elb') v = team.some(cid => (CARD()[cid].el || []).includes(h.el)) ? 3.2 : 0.2;
      if (h.fx === 'deb') v = 2.6; if (h.fx === 'drain') v = 2.4; if (h.fx === 'charge') v = 2.2;
      if (h.fx === 'cancel') v = 1.6; if (h.fx === 'swap') v = 1.2; if (h.fx === 'nogate') v = 1.4;
      sc[id] = v + Math.random() * 0.8;
    }
    return Object.keys(sc).sort((a, b) => sc[b] - sc[a]).slice(0, 3);
  }

  function monChip(cid, on) {
    const c = CARD()[cid]; if (!c) return '';
    const els = (c.el || []).map(e => `<i style="--ec:${ELC[e] || '#fff'}" title="${esc(elN(e))}"></i>`).join('');
    return `<button type="button" class="pf-mon ${on ? 'on' : ''}" data-pxa="pick" data-v="${cid}">
      <span class="pf-pic"><img src="${kSrc(cid)}" alt="" loading="lazy" onerror="this.src='${pSrc(cid)}'"></span>
      <span class="pf-mn">${esc(c.n)}</span>
      <span class="px-gp">${gPow(cid)} <small>${L('Poder', 'Power')}</small></span>
      <span class="pf-els">${els}</span>
    </button>`;
  }

  function renderPortal() {
    const root = $('#pfRoot'); if (!root) return;
    injectCSS();
    if (PORT.phase === 'pick') {
      root.innerHTML = `<div class="pf-pick">
        <div class="bhead"><h2>${L('Campo de Portais', 'Portal Field')}</h2><button class="btn" data-a="menu">Menu</button></div>
        <p class="pf-lead">${L('Escolha <b>3 criaturas</b>. Na arena você joga Cartas Portal no campo e arremessa as esferas das criaturas até elas. Duas criaturas rivais no mesmo portal = batalha de Poder. Capture <b>3 portais</b> para vencer.',
          'Pick <b>3 creatures</b>. In the arena you place Portal Cards on the field and throw your creatures\' spheres onto them. Two rival creatures on the same portal = Power battle. Capture <b>3 portals</b> to win.')}</p>
        <div class="pf-sel">${L('Selecionadas', 'Selected')}: <b>${PORT.team.length}/3</b></div>
        <div class="pf-grid pick">${CRI().map(c => monChip(c.id, PORT.team.includes(c.id))).join('')}</div>
        <div class="pf-actions"><button class="btn pri big" data-pxa="tocards" ${PORT.team.length === 3 ? '' : 'disabled'}>${L('Escolher cartas', 'Choose cards')}</button></div>
      </div>`;
      return;
    }
    if (PORT.phase === 'cards') {
      const gt = Object.keys(GATES).map(id => `<button type="button" class="px-cc ${PORT.gatesSel.includes(id) ? 'on' : ''}" style="--cc:${gateColor(id)}" data-pxa="gsel" data-v="${id}">
          <em>${L('PORTAL', 'PORTAL')}</em><b>${esc(gateName(id))}</b><small>${esc(gateText(id))}</small></button>`).join('');
      const hb = Object.keys(HABS).map(id => `<button type="button" class="px-cc hab ${PORT.habsSel.includes(id) ? 'on' : ''}" style="--cc:${habColor(id)}" data-pxa="hsel" data-v="${id}">
          <em>${L('HABILIDADE', 'ABILITY')}</em><b>${esc(habName(id))}</b><small>${esc(habText(id))}</small></button>`).join('');
      const team = PORT.team.map(cid => {
        const st = bStats(cid);
        return `<div class="px-tm"><img src="${kSrc(cid)}" alt="" onerror="this.src='${pSrc(cid)}'"><div><b>${esc(CARD()[cid].n)}</b><span>${gPow(cid)} ${L('Poder', 'Power')}</span>
          <div class="px-mst">${Object.keys(STAT_N).map(k => `<i title="${esc(L(...STAT_N[k]) + ': ' + L(...STAT_D[k]))}"><u>${esc(L(...STAT_N[k]).slice(0, 3))}</u>${'▮'.repeat(st[k])}${'▯'.repeat(5 - st[k])}</i>`).join('')}</div></div></div>`;
      }).join('');
      root.innerHTML = `<div class="pf-pick px-cards">
        <div class="bhead"><h2>${L('Cartas da partida', 'Match cards')}</h2><button class="btn" data-pxa="topick">${L('Voltar', 'Back')}</button><button class="btn" data-a="menu">Menu</button></div>
        <div class="px-team">${team}</div>
        <div class="px-rules">
          <b>${L('Como jogar', 'How to play')}</b>
          <ol>
            <li>${L('Jogue uma <b>Carta Portal</b> no campo (uma por turno). Ela fica virada para baixo.', 'Place a <b>Portal Card</b> on the field (one per turn). It stays face down.')}</li>
            <li>${L('Mire, escolha a esfera e o tipo de arremesso, e pare o <b>medidor de força</b> na faixa verde.', 'Aim, choose a sphere and shot type, and stop the <b>power meter</b> in the green zone.')}</li>
            <li>${L('Quando o anel encolher até a esfera, toque para <b>abrir no tempo certo</b> (+Poder).', 'When the ring shrinks onto the sphere, tap to <b>open on time</b> (+Power).')}</li>
            <li>${L('Rivais no mesmo portal: ele se abre e o efeito vale. Use uma <b>habilidade</b>. Mais Poder vence, captura o portal e a criatura derrotada sai da partida.', 'Rivals on the same portal: it opens and its effect applies. Use an <b>ability</b>. Higher Power wins and captures the portal; the loser leaves the match.')}</li>
          </ol>
        </div>
        <div class="pf-sel">${L('Cartas Portal', 'Portal Cards')}: <b>${PORT.gatesSel.length}/3</b> <button class="btn sm" data-pxa="gauto">${L('Sugerir', 'Suggest')}</button></div>
        <div class="px-cgrid">${gt}</div>
        <div class="pf-sel">${L('Habilidades (uso único)', 'Abilities (single use)')}: <b>${PORT.habsSel.length}/3</b> <button class="btn sm" data-pxa="hauto">${L('Sugerir', 'Suggest')}</button></div>
        <div class="px-cgrid">${hb}</div>
        <div class="pf-actions"><button class="btn pri big" data-pxa="start" ${PORT.gatesSel.length === 3 && PORT.habsSel.length === 3 ? '' : 'disabled'}>${L('Entrar na arena', 'Enter the arena')}</button></div>
      </div>`;
      return;
    }
    if (!$('#pxArena')) buildArenaDOM(root);
    document.body.classList.add('px-live');
    hudAll();
  }

  function togglePick(cid) {
    const i = PORT.team.indexOf(cid);
    if (i >= 0) PORT.team.splice(i, 1);
    else if (PORT.team.length < 3) PORT.team.push(cid);
    else { toast(L('Já escolheu 3 criaturas.', 'You already picked 3 creatures.')); sfx('deny'); return; }
    sfx('click'); renderPortal();
  }
  function toggleSel(list, id) {
    const i = list.indexOf(id);
    if (i >= 0) list.splice(i, 1);
    else if (list.length < 3) list.push(id);
    else { sfx('deny'); toast(L('Máximo de 3.', 'Up to 3.')); return; }
    sfx('click'); renderPortal();
  }

  /* ============ início da partida ============ */
  async function startMatch() {
    const C = PORT.custom;
    if (!C && (PORT.team.length !== 3 || PORT.gatesSel.length !== 3 || PORT.habsSel.length !== 3)) return;
    if (C) PORT.aiTeam = C.aiTeam.slice(0, 3);
    else PORT.aiTeam = shuffle(CRI().map(c => c.id).filter(id => !PORT.team.includes(id))).slice(0, 3);
    const mkU = (side, cid, i) => ({ side, cid, i, state: 'tray', slot: -1, pos: null, md: null, label: null, bonus: 0,
      extra: C ? (side === 'p' ? C.extra || 0 : C.aiExtra || 0) : 0,
      scale: C && side === 'a' && C.aiScale && i === (C.bossIdx || 0) ? C.aiScale : 1 });
    PORT.units = { p: PORT.team.map((c, i) => mkU('p', c, i)), a: PORT.aiTeam.map((c, i) => mkU('a', c, i)) };
    PORT.hand = { p: PORT.gatesSel.slice(), a: C && C.aiGates ? C.aiGates.slice(0, 3) : suggestGates(PORT.aiTeam) };
    PORT.habs = { p: PORT.habsSel.map(id => ({ id, used: false })), a: (C && C.aiHabs ? C.aiHabs.slice(0, 3) : suggestHabs(PORT.aiTeam)).map(id => ({ id, used: false })) };
    PORT.field = Array(9).fill(null);
    PORT.caps = { p: [], a: [] };
    PORT.turn = 'p'; PORT.gateUsed = false; PORT.sel = 0; PORT.shot = 0; PORT.lock = -1;
    PORT.aim = { x: 0, z: 0 }; PORT.winner = null; PORT.round = 0; PORT.busy = true;
    const S = DH().S || {};
    PORT.heroes.p = (C && C.hero) || (S.hero && S.hero.av) || 'rafa';
    const avs = (DH().AVS || []).map(a => a.id).filter(id => id !== PORT.heroes.p);
    PORT.heroes.a = C ? C.aiHero || null : avs.length ? rnd(avs) : 'dante';
    PORT.phase = 'load';
    PORT.msg = L('Preparando a arena…', 'Preparing the arena…');
    renderPortal();
    sfx('scan');
    const ok = await p3build();
    if (!ok) return;
    PORT.busy = false;
    banner(C && C.title ? C.title : L('DUELO DE PORTAIS!', 'PORTAL DUEL!'), 'big');
    await wait(900);
    if (P3.on) await startTurn('p');
  }

  /* ============ DOM da arena / HUD ============ */
  function buildArenaDOM(root) {
    root.innerHTML = `<div class="px-arena" id="pxArena">
      <div class="px-stage" id="pfStage"></div>
      <div class="px-hud">
        <div class="px-top">
          <div class="px-pl p" id="pxPlP"></div>
          <div class="px-turn" id="pxTurn"></div>
          <div class="px-pl a" id="pxPlA"></div>
        </div>
        <button class="px-quit" data-pxa="quit" title="${L('Sair', 'Quit')}">✕</button>
        <div class="px-msg" id="pxMsg"></div>
        <div class="px-tgt" id="pxTgt" hidden></div>
        <div class="px-battle" id="pxBattle" hidden></div>
        <div class="px-banner" id="pxBanner"></div>
        <div class="px-pop" id="pxPop"></div>
        <div class="px-bot" id="pxBot">
          <div class="px-left"><button class="px-gbtn" id="pxGate" data-pxa="gate"></button></div>
          <div class="px-mid"><div class="px-tray" id="pxTray"></div><div class="px-shot" id="pxShot"></div></div>
          <div class="px-right"><div class="px-gauge" id="pxGauge"></div><button class="px-act" id="pxAct" data-pxa="act"></button></div>
        </div>
        <div class="px-keys" id="pxKeys"></div>
        <div class="px-modal" id="pxModal" hidden></div>
      </div>
    </div>`;
    document.body.classList.add('px-live');
  }
  function hudAll() { hudTop(); hudMsg(); hudBot(); hudKeys(); }
  function plHTML(s) {
    const caps = PORT.caps[s];
    const nm = s === 'p' ? L('Você', 'You') : PORT.custom && PORT.custom.aiName ? esc(PORT.custom.aiName) : L('Rival', 'Rival');
    const al = alive(s).length;
    const img = PORT.heroes[s] ? dSrc(PORT.heroes[s]) : kSrc(PORT.aiTeam[0]);
    return `<span class="px-av"><img src="${img}" alt="" onerror="this.style.visibility='hidden'"></span>
      <span class="px-pi"><b>${nm}</b><span class="px-caps">${[0, 1, 2].map(i => `<i class="${caps[i] ? 'on' : ''}" style="${caps[i] ? '--cc:' + gateColor(caps[i]) : ''}"></i>`).join('')}</span>
      <small>${al} ${L(al === 1 ? 'criatura' : 'criaturas', al === 1 ? 'creature' : 'creatures')}</small></span>`;
  }
  function hudTop() {
    const p = $('#pxPlP'), a = $('#pxPlA'), t = $('#pxTurn');
    if (p) p.innerHTML = plHTML('p');
    if (a) a.innerHTML = plHTML('a');
    if (t) t.innerHTML = PORT.phase === 'load' ? '' : `<span class="${PORT.turn}">${PORT.turn === 'p' ? L('SUA VEZ', 'YOUR TURN') : L('VEZ DO RIVAL', 'RIVAL\'S TURN')}</span>`;
  }
  function hudMsg(t) {
    if (t != null) PORT.msg = t;
    const m = $('#pxMsg'); if (!m) return;
    m.textContent = PORT.msg || '';
    m.hidden = !PORT.msg;
  }
  const myAim = () => PORT.turn === 'p' && ['aim', 'power', 'gate'].includes(PORT.phase);
  function hudBot() {
    const bot = $('#pxBot'); if (!bot) return;
    const mine = PORT.turn === 'p' && ['aim', 'power', 'roll', 'gate'].includes(PORT.phase);
    bot.classList.toggle('off', !mine);
    bot.classList.toggle('gating', PORT.phase === 'gate');
    const g = $('#pxGate');
    if (g) {
      const can = PORT.phase === 'aim' && !PORT.gateUsed && PORT.hand.p.length && emptySlots().length;
      g.disabled = !can && PORT.phase !== 'gate';
      g.classList.toggle('need', PORT.phase === 'aim' && !fieldSlots().length && !!can);
      g.classList.toggle('on', PORT.phase === 'gate');
      g.innerHTML = `<span class="px-gi"></span><b>${PORT.phase === 'gate' ? L('Cancelar', 'Cancel') : L('Carta Portal', 'Portal Card')}</b><small>${PORT.hand.p.length}</small>`;
    }
    const tr = $('#pxTray');
    if (tr) tr.innerHTML = PORT.units.p.map((u, i) => {
      const c = CARD()[u.cid], col = ELC[(c.el || [])[0]] || '#9ef';
      const st = u.state === 'out' ? L('Fora', 'Out') : u.state === 'field' ? L('No campo', 'On field') : '';
      return `<button class="px-ball ${PORT.sel === i ? 'on' : ''} ${u.state}" style="--ec:${col}" data-pxa="ball" data-v="${i}" ${u.state === 'tray' && PORT.phase === 'aim' ? '' : 'disabled'}>
        <span><img src="${kSrc(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'"></span><b>${gPow(u.cid)}</b>${st ? `<em>${st}</em>` : `<kbd>${i + 1}</kbd>`}</button>`;
    }).join('');
    const sh = $('#pxShot'), S = SHOTS[PORT.shot];
    if (sh) sh.innerHTML = `<button data-pxa="shot" data-v="-1" ${PORT.phase === 'aim' ? '' : 'disabled'}>◀</button><span><b>${esc(L(...S.n))}</b><small>${esc(L(...S.d))}</small></span><button data-pxa="shot" data-v="1" ${PORT.phase === 'aim' ? '' : 'disabled'}>▶</button>`;
    const act = $('#pxAct');
    if (act) {
      let t = '', dis = false, cls = '';
      if (PORT.phase === 'aim') { t = L('Arremessar', 'Throw'); dis = !fieldSlots().length || !tray('p').length; }
      else if (PORT.phase === 'power') { t = L('Soltar!', 'Release!'); cls = 'hot'; }
      else if (PORT.phase === 'roll') { t = L('Abrir!', 'Open!'); cls = 'hot'; dis = !!(P3.roll && P3.roll.pressed); }
      else if (PORT.phase === 'gate') { t = L('Jogar carta', 'Place card'); dis = true; }
      else { t = '…'; dis = true; }
      act.textContent = t; act.disabled = dis || PORT.turn !== 'p'; act.className = 'px-act ' + cls;
    }
    hudGauge();
  }
  function arcPath(cx, cy, r, a0, a1) {
    const p = a => [cx + Math.cos(a) * r, cy - Math.sin(a) * r];
    const [x0, y0] = p(a0), [x1, y1] = p(a1);
    return `M${x0.toFixed(1)} ${y0.toFixed(1)} A${r} ${r} 0 ${Math.abs(a1 - a0) > Math.PI ? 1 : 0} ${a1 < a0 ? 1 : 0} ${x1.toFixed(1)} ${y1.toFixed(1)}`;
  }
  function hudGauge() {
    const el = $('#pxGauge'); if (!el) return;
    const show = PORT.turn === 'p' && (PORT.phase === 'aim' || PORT.phase === 'power');
    el.classList.toggle('vis', show);
    if (!show) return;
    const A = m => Math.PI - m * Math.PI;
    const sol = PORT.sol, S = SHOTS[PORT.shot];
    let zone = '';
    if (sol) {
      const zw = S.zw * (0.8 + 0.08 * bStats(PORT.units.p[PORT.sel].cid).ctl);
      const z0 = clamp(sol.p - zw, 0, 1), z1 = clamp(sol.p + zw, 0, 1);
      zone = `<path d="${arcPath(60, 58, 44, A(z0), A(z1))}" class="z"/>`;
    }
    const m = PORT.phase === 'power' ? PORT.meter : 0;
    const segs = [];
    for (let i = 0; i < 16; i++) { const a0 = A(i / 16 + 0.006), a1 = A((i + 1) / 16 - 0.006); segs.push(`<path d="${arcPath(60, 58, 44, a0, a1)}" class="s ${m >= (i + 1) / 16 ? 'f' : ''}"/>`); }
    el.innerHTML = `<svg viewBox="0 0 120 70">${segs.join('')}${zone}<path d="${arcPath(60, 58, 44, Math.PI, A(Math.max(0.001, m)))}" class="m"/>
      <line x1="60" y1="58" x2="${60 + Math.cos(A(m)) * 50}" y2="${58 - Math.sin(A(m)) * 50}" class="n"/></svg>
      <span>${PORT.phase === 'power' ? Math.round(m * 100) + '%' : L('Força', 'Power')}</span>`;
  }
  function hudKeys() {
    const k = $('#pxKeys'); if (!k) return;
    const t = {
      aim: L('Arraste ou ←↑→↓ mirar · Toque num portal para travar · 1-3 esfera · Q/E arremesso · G carta · Espaço arremessar', 'Drag or ←↑→↓ aim · Tap a portal to lock · 1-3 sphere · Q/E shot · G card · Space throw'),
      power: L('Espaço / toque: soltar na faixa verde · Esc: voltar', 'Space / tap: release in the green zone · Esc: back'),
      roll: L('Espaço / toque quando o anel encostar na esfera', 'Space / tap when the ring meets the sphere'),
      gate: L('Toque numa casa livre e depois numa carta da mão · Esc: cancelar', 'Tap a free spot, then a card in your hand · Esc: cancel'),
    }[PORT.phase];
    k.textContent = PORT.turn === 'p' && t ? t : '';
  }
  function hudTarget() {
    const el = $('#pxTgt'); if (!el) return;
    const slot = PORT.lock;
    if (!myAim() || slot < 0) { el.hidden = true; return; }
    const foes = onSlot(slot, 'a'), mine = onSlot(slot, 'p'), f = PORT.field[slot];
    const u = foes[0] || mine[0];
    let gateLine = '';
    if (f) gateLine = f.owner === 'p' || f.open ? `<div class="px-tg-g" style="--cc:${gateColor(f.gid)}"><b>${esc(gateName(f.gid))}</b><small>${esc(gateText(f.gid))}</small></div>`
      : `<div class="px-tg-g q"><b>${L('Portal do rival', 'Rival portal')}</b><small>${L('Efeito escondido', 'Hidden effect')}</small></div>`;
    if (!u) { el.innerHTML = gateLine; el.className = 'px-tgt only'; el.hidden = !gateLine; return; }
    const c = CARD()[u.cid], st = bStats(u.cid);
    el.className = 'px-tgt ' + u.side;
    el.innerHTML = `<div class="px-tg-h"><b>${esc(c.n)}</b><span>${u.side === 'a' ? L('RIVAL', 'RIVAL') : L('SUA', 'YOURS')}</span></div>
      <div class="px-tg-m"><img src="${kSrc(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'"><strong>${uG(u)}</strong></div>
      ${Object.keys(STAT_N).map(k => `<div class="px-tg-s"><span>${esc(L(...STAT_N[k]))}</span><i><u style="width:${st[k] * 20}%"></u></i><b>${st[k]}</b></div>`).join('')}
      ${(foes.length + mine.length > 1) ? `<div class="px-tg-x">+${foes.length + mine.length - 1} ${L('no portal', 'on portal')}</div>` : ''}
      ${gateLine}`;
    el.hidden = false;
  }
  function banner(t, cls, col) {
    const b = $('#pxBanner'); if (!b) return;
    b.innerHTML = `<span style="${col ? '--bc:' + col : ''}">${esc(t)}</span>`;
    b.className = 'px-banner on ' + (cls || '');
    clearTimeout(banner._h);
    banner._h = setTimeout(() => { b.className = 'px-banner'; }, cls === 'big' ? 1600 : 1400);
  }
  function pop(t, x, y, cls) {
    const host = $('#pxPop'); if (!host) return;
    const d = document.createElement('div');
    d.className = 'px-p ' + (cls || '');
    d.textContent = t; d.style.left = x + 'px'; d.style.top = y + 'px';
    host.appendChild(d);
    setTimeout(() => d.remove(), 1300);
  }
  function popAt(t, v3, cls) {
    if (!P3.cam || !P3.host) return;
    const p = v3.clone().project(P3.cam);
    const w = P3.host.clientWidth, h = P3.host.clientHeight;
    pop(t, (p.x * 0.5 + 0.5) * w, (-p.y * 0.5 + 0.5) * h, cls);
  }
  function modal(html) {
    const m = $('#pxModal'); if (!m) return;
    if (!html) { m.hidden = true; m.innerHTML = ''; return; }
    m.innerHTML = html; m.hidden = false;
  }

  /* ============ cena 3D ============ */
  function has3() { try { return !!(DH().HAS3 && DH().HAS3() && window.THREE); } catch (e) { return false; } }
  function canvasTex(w, h, draw) {
    const T = window.THREE, c = document.createElement('canvas');
    c.width = w; c.height = h; draw(c.getContext('2d'), w, h);
    const t = new T.CanvasTexture(c);
    t.anisotropy = 4;
    P3.tex.push(t);
    return t;
  }
  function rune(x, cx, cy, s, seed) {
    let r = seed;
    const R = () => (r = (r * 16807) % 2147483647) / 2147483647;
    x.beginPath();
    const n = 2 + Math.floor(R() * 3);
    for (let i = 0; i < n; i++) {
      const t = Math.floor(R() * 4);
      if (t === 0) { x.moveTo(cx + s * (R() - 0.5), cy - s * 0.5); x.lineTo(cx + s * (R() - 0.5), cy + s * 0.5); }
      else if (t === 1) { x.moveTo(cx - s * 0.5, cy + s * (R() - 0.5)); x.lineTo(cx + s * 0.5, cy + s * (R() - 0.5)); }
      else if (t === 2) { x.moveTo(cx + s * 0.32, cy); x.arc(cx, cy, s * 0.32, 0, Math.PI * (1 + R())); }
      else { x.moveTo(cx - s * 0.4, cy + s * 0.4); x.lineTo(cx, cy - s * 0.45); x.lineTo(cx + s * 0.4, cy + s * 0.4); }
    }
    x.stroke();
  }
  function elIcon(x, el, cx, cy, s) {
    x.beginPath();
    if (el === 'fogo') { x.moveTo(cx, cy - s); x.bezierCurveTo(cx + s * 0.9, cy - s * 0.2, cx + s * 0.7, cy + s * 0.8, cx, cy + s * 0.8); x.bezierCurveTo(cx - s * 0.7, cy + s * 0.8, cx - s * 0.9, cy - s * 0.1, cx - s * 0.2, cy - s * 0.5); x.bezierCurveTo(cx - s * 0.15, cy - s * 0.1, cx + s * 0.1, cy - s * 0.3, cx, cy - s); }
    else if (el === 'agua') { x.moveTo(cx, cy - s); x.bezierCurveTo(cx + s * 0.2, cy - s * 0.5, cx + s * 0.75, cy, cx + s * 0.7, cy + s * 0.35); x.arc(cx, cy + s * 0.35, s * 0.7, 0, Math.PI); x.bezierCurveTo(cx - s * 0.75, cy, cx - s * 0.2, cy - s * 0.5, cx, cy - s); }
    else if (el === 'ar') { for (let i = 0; i < 3; i++) { const yy = cy - s * 0.5 + i * s * 0.5; x.moveTo(cx - s * 0.8, yy); x.bezierCurveTo(cx - s * 0.2, yy - s * 0.35, cx + s * 0.3, yy + s * 0.35, cx + s * 0.8, yy - s * 0.1); } x.lineWidth = s * 0.16; x.stroke(); return; }
    else { x.moveTo(cx - s, cy + s * 0.7); x.lineTo(cx - s * 0.3, cy - s * 0.5); x.lineTo(cx, cy - s * 0.05); x.lineTo(cx + s * 0.35, cy - s * 0.8); x.lineTo(cx + s, cy + s * 0.7); x.closePath(); }
    x.fill();
  }
  function floorTex() {
    const N = /Android|iPhone|iPad/i.test(navigator.userAgent) ? 1024 : 2048;
    return canvasTex(N, N, (x, w) => {
      const c = w / 2;
      const g = x.createRadialGradient(c, c, 0, c, c, c);
      g.addColorStop(0, '#2a2836'); g.addColorStop(0.7, '#1b1a25'); g.addColorStop(1, '#121119');
      x.fillStyle = g; x.fillRect(0, 0, w, w);
      x.strokeStyle = 'rgba(120,140,190,.10)'; x.lineWidth = w / 700;
      for (let i = 0; i < 16; i++) { const a = i / 16 * Math.PI * 2; x.beginPath(); x.moveTo(c + Math.cos(a) * c * 0.1, c + Math.sin(a) * c * 0.1); x.lineTo(c + Math.cos(a) * c, c + Math.sin(a) * c); x.stroke(); }
      for (const [r, col, lw] of [[0.97, 'rgba(90,240,255,.55)', 5], [0.80, 'rgba(90,240,255,.45)', 4], [0.62, 'rgba(255,255,255,.08)', 3], [0.15, 'rgba(90,240,255,.25)', 3]]) {
        x.strokeStyle = col; x.lineWidth = w / 1000 * lw; x.beginPath(); x.arc(c, c, c * r, 0, Math.PI * 2); x.stroke();
      }
      const cols = ['#ffb04a', '#5ef0ff', '#ffffff', '#ff6fb1', '#c3ff6a'];
      x.lineCap = 'round';
      for (let i = 0; i < 56; i++) {
        const a = i / 56 * Math.PI * 2, rr = c * 0.885;
        x.save(); x.translate(c + Math.cos(a) * rr, c + Math.sin(a) * rr); x.rotate(a + Math.PI / 2);
        x.strokeStyle = cols[i % cols.length]; x.shadowColor = x.strokeStyle; x.shadowBlur = w / 160; x.lineWidth = w / 330;
        rune(x, 0, 0, w * 0.042, 1000 + i * 7919);
        x.restore();
      }
      const els = ['fogo', 'agua', 'ar', 'terra'];
      els.forEach((e, i) => {
        const a = Math.PI / 4 + i * Math.PI / 2, rr = c * 0.7, cx = c + Math.cos(a) * rr, cy = c + Math.sin(a) * rr, s = c * 0.085;
        x.save();
        x.shadowColor = ELC[e]; x.shadowBlur = w / 40;
        x.fillStyle = ELC[e]; x.globalAlpha = 0.85;
        x.beginPath(); x.arc(cx, cy, s * 1.25, 0, Math.PI * 2); x.fill();
        x.globalAlpha = 1; x.fillStyle = '#16151e'; x.beginPath(); x.arc(cx, cy, s * 1.02, 0, Math.PI * 2); x.fill();
        x.fillStyle = ELC[e]; x.strokeStyle = ELC[e]; elIcon(x, e, cx, cy, s * 0.6);
        x.restore();
      });
      // marcas de lançamento
      for (const sgn of [1, -1]) {
        x.strokeStyle = sgn > 0 ? 'rgba(90,240,255,.7)' : 'rgba(255,92,138,.7)'; x.lineWidth = w / 400;
        x.beginPath(); x.arc(c, c + sgn * c * 0.84, c * 0.05, 0, Math.PI * 2); x.stroke();
      }
    });
  }
  function cardBackTex() {
    return canvasTex(256, 334, (x, w, h) => {
      const g = x.createLinearGradient(0, 0, w, h);
      g.addColorStop(0, '#5ef0ff'); g.addColorStop(0.5, '#b98cff'); g.addColorStop(1, '#ff6fb1');
      x.fillStyle = g; x.fillRect(0, 0, w, h);
      x.fillStyle = '#10142a'; x.fillRect(10, 10, w - 20, h - 20);
      x.strokeStyle = 'rgba(94,240,255,.35)'; x.lineWidth = 2;
      for (let i = -h; i < w + h; i += 22) { x.beginPath(); x.moveTo(i, 10); x.lineTo(i + h, h - 10); x.stroke(); }
      const cx = w / 2, cy = h / 2;
      x.fillStyle = '#10142a'; x.beginPath();
      for (let i = 0; i < 6; i++) { const a = Math.PI / 6 + i * Math.PI / 3; x.lineTo(cx + Math.cos(a) * 78, cy + Math.sin(a) * 78); }
      x.closePath(); x.fill();
      x.strokeStyle = g; x.lineWidth = 6; x.stroke();
      x.fillStyle = g; x.font = '900 72px "Chakra Petch",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle';
      x.fillText('H', cx, cy + 3);
      x.font = '700 22px "Chakra Petch",sans-serif'; x.fillText('PORTAL', cx, h - 34);
    });
  }
  function wrapText(x, t, cx, y, maxW, lh) {
    const words = String(t).split(' '); let line = '', lines = [];
    for (const w of words) { const tt = line ? line + ' ' + w : w; if (x.measureText(tt).width > maxW && line) { lines.push(line); line = w; } else line = tt; }
    if (line) lines.push(line);
    lines.forEach((l, i) => x.fillText(l, cx, y + i * lh));
    return lines.length;
  }
  function cardFrontTex(gid) {
    const col = gateColor(gid), G = GATES[gid];
    return canvasTex(256, 334, (x, w, h) => {
      x.fillStyle = col; x.fillRect(0, 0, w, h);
      const g = x.createLinearGradient(0, 0, 0, h); g.addColorStop(0, '#1b1f3a'); g.addColorStop(1, '#0c0f1f');
      x.fillStyle = g; x.fillRect(10, 10, w - 20, h - 20);
      x.fillStyle = col; x.globalAlpha = 0.18; x.beginPath(); x.arc(w / 2, 150, 90, 0, Math.PI * 2); x.fill(); x.globalAlpha = 1;
      x.fillStyle = col; x.strokeStyle = col;
      if (G.fx === 'el') elIcon(x, G.el, w / 2, 150, 48);
      else { x.font = '900 70px "Chakra Petch",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText({ tr: '✦', swap: '⇄', owner: '♛', silence: '∅', under: '▲' }[G.fx] || '?', w / 2, 152); }
      x.textAlign = 'center'; x.textBaseline = 'alphabetic';
      x.fillStyle = '#fff'; x.font = '700 24px "Chakra Petch",sans-serif';
      wrapText(x, gateName(gid), w / 2, 46, w - 36, 26);
      x.fillStyle = col; x.font = '800 30px "Chakra Petch",sans-serif';
      x.fillText(gateShort(gid), w / 2, 268);
      x.fillStyle = 'rgba(255,255,255,.8)'; x.font = '600 15px "Chakra Petch",sans-serif';
      wrapText(x, gateText(gid), w / 2, 292, w - 40, 17);
    });
  }
  function vortexTex() {
    return canvasTex(512, 512, (x, w) => {
      const c = w / 2;
      x.translate(c, c);
      for (let arm = 0; arm < 5; arm++) {
        for (let i = 0; i < 220; i++) {
          const t = i / 220, a = arm * Math.PI * 2 / 5 + t * Math.PI * 3.2, r = 12 + t * c * 0.92;
          const hue = 280 - t * 60 + arm * 6;
          x.fillStyle = `hsla(${hue},90%,${70 - t * 18}%,${0.10 * (1 - t) + 0.02})`;
          x.beginPath(); x.arc(Math.cos(a) * r, Math.sin(a) * r, 6 + t * 26, 0, Math.PI * 2); x.fill();
        }
      }
      const g = x.createRadialGradient(0, 0, 0, 0, 0, c);
      g.addColorStop(0, 'rgba(255,255,255,.9)'); g.addColorStop(0.08, 'rgba(255,200,255,.5)'); g.addColorStop(0.3, 'rgba(160,90,255,.12)'); g.addColorStop(1, 'rgba(0,0,0,0)');
      x.fillStyle = g; x.fillRect(-c, -c, w, w);
    });
  }
  function cloudTex() {
    return canvasTex(256, 128, (x, w, h) => {
      for (let i = 0; i < 14; i++) {
        const cx = 40 + Math.random() * (w - 80), cy = h * 0.55 + (Math.random() - 0.5) * 30, r = 22 + Math.random() * 34;
        const g = x.createRadialGradient(cx, cy, 0, cx, cy, r);
        g.addColorStop(0, 'rgba(255,255,255,.55)'); g.addColorStop(1, 'rgba(255,255,255,0)');
        x.fillStyle = g; x.beginPath(); x.arc(cx, cy, r, 0, Math.PI * 2); x.fill();
      }
    });
  }
  function labelTex(u) {
    const c = CARD()[u.cid], col = u.side === 'p' ? '#5ef0ff' : '#ff5c8a';
    return canvasTex(256, 80, (x, w, h) => {
      x.fillStyle = 'rgba(8,12,28,.78)';
      x.beginPath(); x.moveTo(14, 6); x.lineTo(w - 6, 6); x.lineTo(w - 14, h - 6); x.lineTo(6, h - 6); x.closePath(); x.fill();
      x.strokeStyle = col; x.lineWidth = 3; x.stroke();
      x.fillStyle = col; x.font = '700 22px "Chakra Petch",sans-serif'; x.textAlign = 'left'; x.textBaseline = 'middle';
      x.fillText((u.side === 'p' ? L('VOCÊ', 'YOU') : L('RIVAL', 'RIVAL')) + ' · ' + c.n, 22, 26);
      x.fillStyle = '#fff'; x.font = '800 28px "Chakra Petch",sans-serif';
      x.fillText(String(uG(u)), 22, 56);
      if (u.bonus) { x.fillStyle = '#7dffa8'; x.font = '700 18px "Chakra Petch",sans-serif'; x.fillText('+' + u.bonus, 22 + x.measureText(String(uG(u))).width * 1.6, 57); }
    });
  }

  async function p3build() {
    const host = $('#pfStage');
    if (!host) return false;
    if (!has3()) {
      modal(`<div class="px-box"><h3>${L('3D indisponível', '3D unavailable')}</h3><p>${L('O Campo de Portais precisa de gráficos 3D (WebGL) neste aparelho.', 'Portal Field needs 3D graphics (WebGL) on this device.')}</p><div class="row"><button class="btn pri" data-a="menu">Menu</button></div></div>`);
      return false;
    }
    p3dispose(true);
    const T = window.THREE, dh = DH();
    try {
      const mm = dh.MON_MDL || {}, hm = dh.HERO_MDL || {};
      const names = [...PORT.team, ...PORT.aiTeam].map(id => mm[id]).concat([hm[PORT.heroes.p], hm[PORT.heroes.a]]).filter(Boolean);
      if (dh.need) await dh.need(names, 9000, (d, n) => hudMsg(L('Carregando modelos 3D… ', 'Loading 3D models… ') + d + '/' + n));
    } catch (e) {}
    if (PORT.phase !== 'load') return false;
    P3.host = host;
    P3.r = dh.mkRenderer ? dh.mkRenderer() : new T.WebGLRenderer({ antialias: true });
    P3.r.setClearColor(0xcfd3f6, 1);
    P3.r.domElement.className = 'px-canvas';
    host.appendChild(P3.r.domElement);
    const sc = P3.sc = new T.Scene();
    sc.fog = new T.Fog(0xd6d4f4, 34, 110);

    // céu
    const sky = new T.Mesh(new T.SphereGeometry(120, 32, 16), new T.ShaderMaterial({
      side: T.BackSide, depthWrite: false, fog: false,
      uniforms: { a: { value: new T.Color('#3c47b8') }, b: { value: new T.Color('#efeaff') }, c: { value: new T.Color('#9a8cf0') } },
      vertexShader: 'varying vec3 vp;void main(){vp=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
      fragmentShader: 'uniform vec3 a;uniform vec3 b;uniform vec3 c;varying vec3 vp;void main(){float h=clamp(vp.y*1.4+.05,0.,1.);vec3 col=mix(b,c,smoothstep(0.,.35,h));col=mix(col,a,smoothstep(.35,1.,h));gl_FragColor=vec4(col,1.);}',
    }));
    sc.add(sky);
    const vt = vortexTex();
    const vortex = new T.Mesh(new T.PlaneGeometry(110, 110), new T.MeshBasicMaterial({ map: vt, transparent: true, depthWrite: false, blending: T.AdditiveBlending, fog: false }));
    vortex.position.set(26, 20, -80); vortex.lookAt(0, 4, 12);
    sc.add(vortex); P3.vortex = vortex;
    const ct = cloudTex();
    P3.clouds = [];
    for (let i = 0; i < 16; i++) {
      const s = new T.Sprite(new T.SpriteMaterial({ map: ct, transparent: true, depthWrite: false, opacity: 0.75, fog: false }));
      const a = i / 16 * Math.PI * 2 + Math.random() * 0.3, r = 60 + Math.random() * 25;
      s.position.set(Math.cos(a) * r, -4 + Math.random() * 14, Math.sin(a) * r);
      s.scale.set(40 + Math.random() * 30, 16 + Math.random() * 10, 1);
      s.userData.a = a; s.userData.r = r;
      sc.add(s); P3.clouds.push(s);
    }

    // luzes
    sc.add(new T.HemisphereLight(0xe4e8ff, 0x2a2440, 0.95));
    const sun = new T.DirectionalLight(0xffffff, 0.95);
    sun.position.set(7, 16, 9); sun.castShadow = true;
    const shm = (DH().GFX && DH().GFX.shm) || 1024;
    sun.shadow.mapSize.set(shm, shm);
    Object.assign(sun.shadow.camera, { left: -15, right: 15, top: 15, bottom: -15, near: 1, far: 50 });
    sc.add(sun);

    // plataforma octogonal
    const base = new T.Mesh(new T.CylinderGeometry(RA, RA + 0.6, 1.6, 8), new T.MeshStandardMaterial({ color: 0x1c1b26, roughness: 0.7, metalness: 0.2 }));
    base.rotation.y = Math.PI / 8; base.position.y = -0.81; base.receiveShadow = true;
    sc.add(base);
    const under = new T.Mesh(new T.CylinderGeometry(RA + 0.6, 4, 6, 8), new T.MeshStandardMaterial({ color: 0x2a2738, roughness: 0.8 }));
    under.rotation.y = Math.PI / 8; under.position.y = -4.6; sc.add(under);
    const ft = floorTex();
    const floor = new T.Mesh(new T.CircleGeometry(RA - 0.02, 8, Math.PI / 8), new T.MeshStandardMaterial({ map: ft, roughness: 0.55, metalness: 0.15 }));
    floor.rotation.x = -Math.PI / 2; floor.position.y = 0.005; floor.receiveShadow = true;
    sc.add(floor);
    P3.floor = floor;
    // grades vermelhas (abertas nas pontas onde ficam os duelistas)
    const railM = new T.MeshStandardMaterial({ color: 0xd2142a, roughness: 0.4, metalness: 0.3, emissive: 0x3a0008 });
    const side = 2 * RA * Math.sin(Math.PI / 8), ap = RA * Math.cos(Math.PI / 8);
    for (let i = 0; i < 8; i++) {
      const a = i * Math.PI / 4;
      if (i === 0 || i === 4) continue;
      const rail = new T.Mesh(new T.BoxGeometry(side * 0.98, 0.7, 0.55), railM);
      rail.position.set(Math.sin(a) * (ap + 0.05), 0.35, Math.cos(a) * (ap + 0.05));
      rail.rotation.y = a; rail.castShadow = true; rail.receiveShadow = true;
      sc.add(rail);
    }
    // varandas dos duelistas
    const balcM = new T.MeshStandardMaterial({ color: 0x34313f, roughness: 0.6, metalness: 0.3 });
    for (const s of ['p', 'a']) {
      const z = DUEL[s].z, sg = Math.sign(z);
      const bal = new T.Mesh(new T.BoxGeometry(6, 0.4, 3.2), balcM);
      bal.position.set(0, -0.2, z + sg * 0.3); bal.receiveShadow = true; sc.add(bal);
      const glow = new T.Mesh(new T.BoxGeometry(5.6, 0.05, 0.12), new T.MeshBasicMaterial({ color: s === 'p' ? 0x5ef0ff : 0xff5c8a }));
      glow.position.set(0, 0.02, z - sg * 1.3); sc.add(glow);
    }
    // torres de plateia
    const towM = new T.MeshStandardMaterial({ color: 0x5a5868, roughness: 0.7, metalness: 0.2 });
    for (const [x, z] of [[-19, -11], [19, -11], [0, -24], [-24, 4], [24, 4]]) {
      const g = new T.Group();
      const c1 = new T.Mesh(new T.CylinderGeometry(2.2, 2.6, 4, 10), towM); c1.position.y = 0; g.add(c1);
      const c2 = new T.Mesh(new T.CylinderGeometry(3, 3, 0.4, 16), towM); c2.position.y = 2.2; g.add(c2);
      const rl = new T.Mesh(new T.TorusGeometry(2.9, 0.08, 6, 24), railM); rl.rotation.x = Math.PI / 2; rl.position.y = 3.1; g.add(rl);
      for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2; const pst = new T.Mesh(new T.CylinderGeometry(0.06, 0.06, 0.9, 5), railM); pst.position.set(Math.cos(a) * 2.9, 2.7, Math.sin(a) * 2.9); g.add(pst); }
      g.position.set(x, -0.4, z); sc.add(g);
    }

    // retícula de mira
    const ret = new T.Group();
    const r1 = new T.Mesh(new T.RingGeometry(0.62, 0.76, 40), new T.MeshBasicMaterial({ color: 0x5ef0ff, transparent: true, opacity: 0.9, side: T.DoubleSide, depthWrite: false }));
    r1.rotation.x = -Math.PI / 2;
    const r2 = new T.Mesh(new T.RingGeometry(0.95, 1.02, 4, 1, 0, Math.PI * 2), new T.MeshBasicMaterial({ color: 0x5ef0ff, transparent: true, opacity: 0.7, side: T.DoubleSide, depthWrite: false }));
    r2.rotation.x = -Math.PI / 2;
    const beam = new T.Mesh(new T.CylinderGeometry(0.03, 0.03, 3, 6), new T.MeshBasicMaterial({ color: 0x5ef0ff, transparent: true, opacity: 0.35, depthWrite: false }));
    beam.position.y = 1.5;
    ret.add(r1, r2, beam); ret.position.y = 0.04; ret.renderOrder = 3;
    sc.add(ret); P3.reticle = { g: ret, r1, r2, beam, x: 0, z: 0 };
    // trajetória prevista
    const pathM = new T.LineDashedMaterial({ color: 0x5ef0ff, dashSize: 0.28, gapSize: 0.2, transparent: true, opacity: 0.85, depthWrite: false });
    P3.path = new T.Line(new T.BufferGeometry(), pathM);
    P3.path.visible = false; P3.path.renderOrder = 2; sc.add(P3.path);
    // anel de tempo
    const ring = new T.Group();
    const rr = new T.Mesh(new T.RingGeometry(0.9, 1, 48), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.95, side: T.DoubleSide, depthTest: false, depthWrite: false }));
    const rt = new T.Mesh(new T.RingGeometry(0.97, 1.02, 48), new T.MeshBasicMaterial({ color: 0x7dffa8, transparent: true, opacity: 0.55, side: T.DoubleSide, depthTest: false, depthWrite: false }));
    ring.add(rr, rt); ring.visible = false; ring.renderOrder = 10;
    sc.add(ring); P3.ring = { g: ring, rr, rt };
    // partículas
    P3.parts = mkParts(sc);

    // câmera
    P3.cam = new T.PerspectiveCamera(50, 1, 0.1, 400);
    P3.cam.position.set(0, 7, 18);
    P3.look = new T.Vector3(0, 0, 0);
    P3.camAt = { p: new T.Vector3(0, 7, 18), l: new T.Vector3(0, 0, 0) };

    // duelistas
    for (const s of ['p', 'a']) {
      if (!PORT.heroes[s]) continue; // criatura selvagem: sem duelista
      const av = (dh.AVS || []).find(a => a.id === PORT.heroes[s]) || (dh.AVS || [])[0];
      let md = null;
      try { if (av && dh.mkHuman) md = dh.mkHuman(av, null, 1, s === 'p' && dh.hsCur ? (dh.hsCur(av.id) || '') : ''); } catch (e) { console.warn('duelista', e); }
      if (!md) { const m = new T.Mesh(new T.CapsuleGeometry(0.35, 1.1, 4, 8), new T.MeshStandardMaterial({ color: s === 'p' ? 0x5ef0ff : 0xff5c8a })); m.position.y = 0.9; md = { root: new T.Group() }; md.root.add(m); }
      md.root.position.set(DUEL[s].x, 0, DUEL[s].z);
      md.root.rotation.y = s === 'p' ? Math.PI : 0;
      md.root.traverse(o => { if (o.isMesh) o.castShadow = true; });
      sc.add(md.root); P3.hum[s] = md;
    }

    const fit = () => {
      if (!P3.r || !P3.host) return;
      const w = P3.host.clientWidth || innerWidth, h = P3.host.clientHeight || innerHeight;
      P3.r.setSize(w, h, false);
      P3.cam.aspect = w / Math.max(1, h);
      P3.cam.fov = P3.cam.aspect < 0.8 ? 68 : 50;
      P3.cam.updateProjectionMatrix();
    };
    fit();
    // cria as criaturas uma vez e compila os materiais agora (evita travadas no meio da partida)
    P3.glowTex = canvasTex(64, 64, (x) => { const g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(0.35, 'rgba(255,255,255,.55)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); });
    try {
      const warm = [];
      for (const s of ['p', 'a']) for (const u of PORT.units[s]) { const md = monFor(u); md.root.position.set(0, 0, 0); sc.add(md.root); warm.push(md.root); }
      for (const s of ['p', 'a']) { const b = mkSphere(PORT.units[s][0].cid, s); sc.add(b); warm.push(b); }
      const gl = mkGlow('#ffffff'); sc.add(gl); warm.push(gl);
      P3.r.compile(sc, P3.cam);
      P3.r.render(sc, P3.cam);
      for (const o of warm) sc.remove(o);
    } catch (e) { console.warn('portal warm', e); }
    P3.ro = new ResizeObserver(fit); P3.ro.observe(host);
    P3.view = { frame: frame };
    P3.on = true;
    if (dh.VIEWS) dh.VIEWS.add(P3.view);
    kick();
    bindStage();
    PORT.phase = 'wait';
    hudAll();
    return true;
  }

  function mkParts(sc) {
    const T = window.THREE, N = 500;
    const pos = new Float32Array(N * 3), col = new Float32Array(N * 3), geo = new T.BufferGeometry();
    for (let i = 0; i < N; i++) pos[i * 3 + 1] = -999;
    geo.setAttribute('position', new T.BufferAttribute(pos, 3));
    geo.setAttribute('color', new T.BufferAttribute(col, 3));
    const dot = canvasTex(64, 64, (x) => { const g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(0.4, 'rgba(255,255,255,.6)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); });
    const pts = new T.Points(geo, new T.PointsMaterial({ size: 0.28, map: dot, vertexColors: true, transparent: true, depthWrite: false, blending: T.AdditiveBlending }));
    pts.frustumCulled = false; sc.add(pts);
    const P = Array.from({ length: N }, () => ({ l: 0 })); let nx = 0; const tc = new T.Color();
    return {
      emit(at, color, n, sp, up) {
        tc.set(color);
        for (let j = 0; j < n; j++) {
          const p = P[nx]; nx = (nx + 1) % N;
          const a = Math.random() * Math.PI * 2, b = Math.random() * Math.PI - Math.PI / 2, s = (0.5 + Math.random()) * (sp || 3);
          Object.assign(p, { x: at.x, y: at.y, z: at.z, vx: Math.cos(a) * Math.cos(b) * s, vy: Math.abs(Math.sin(b)) * s * (up || 1), vz: Math.sin(a) * Math.cos(b) * s, l: 1, d: 0.7 + Math.random() * 0.8, r: tc.r, g: tc.g, b: tc.b });
        }
      },
      update(dt) {
        for (let i = 0; i < N; i++) {
          const p = P[i];
          if (p.l <= 0) { pos[i * 3 + 1] = -999; continue; }
          p.l -= dt * p.d; p.vy -= 4 * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.vx *= 0.98; p.vz *= 0.98;
          if (p.y < 0.05) { p.y = 0.05; p.vy *= -0.4; }
          const l = Math.max(0, p.l);
          pos[i * 3] = p.x; pos[i * 3 + 1] = p.y; pos[i * 3 + 2] = p.z;
          col[i * 3] = p.r * l; col[i * 3 + 1] = p.g * l; col[i * 3 + 2] = p.b * l;
        }
        geo.attributes.position.needsUpdate = true; geo.attributes.color.needsUpdate = true;
      },
    };
  }

  function p3dispose(keepDom) {
    P3.on = false;
    for (const t of P3.tws.splice(0)) { try { t.fn(1); } catch (e) {} t.res(); }
    if (P3.roll && P3.roll.res) { const r = P3.roll.res; P3.roll = null; r(null); }
    P3.meterRes = null; P3.backTex = null;
    if (P3.choiceRes) { const r = P3.choiceRes; P3.choiceRes = null; r(null); }
    if (P3.ro) { try { P3.ro.disconnect(); } catch (e) {} P3.ro = null; }
    if (P3.view && DH().VIEWS) DH().VIEWS.delete(P3.view);
    for (const t of P3.tex.splice(0)) { try { t.dispose(); } catch (e) {} }
    if (P3.r) {
      try { P3.r.dispose(); P3.r.forceContextLoss(); } catch (e) {}
      if (P3.r.domElement && P3.r.domElement.parentNode) P3.r.domElement.parentNode.removeChild(P3.r.domElement);
    }
    Object.assign(P3, { r: null, sc: null, cam: null, host: null, view: null, cards: [], ball: null, roll: null, reticle: null, path: null, ring: null, parts: null, vortex: null, clouds: [], hum: {} });
    P3.mons = new Set();
    for (const s of ['p', 'a']) for (const u of PORT.units[s] || []) { u.md = null; u.label = null; u.keep = null; }
    if (!keepDom) {
      document.body.classList.remove('px-live');
      if (!['pick', 'cards'].includes(PORT.phase)) PORT.phase = 'pick';
    }
  }

  /* ============ laço por quadro ============ */
  function frame(t, dt) {
    if (!P3.on || !P3.r) return;
    dt = dt || 0.016;
    P3.t += dt;
    const T = window.THREE;
    for (let i = P3.tws.length - 1; i >= 0; i--) {
      const w = P3.tws[i]; w.t += dt * 1000;
      const p = Math.min(1, w.t / w.d);
      try { w.fn(w.ease(p)); } catch (e) { console.warn(e); }
      if (p >= 1) { P3.tws.splice(i, 1); w.res(); }
    }
    // mira com teclado
    if (myAim() && PORT.phase === 'aim') {
      const k = P3.keys, mv = 7 * dt;
      let dx = 0, dz = 0;
      if (k.ArrowLeft || k.KeyA) dx -= mv; if (k.ArrowRight || k.KeyD) dx += mv;
      if (k.ArrowUp || k.KeyW) dz -= mv; if (k.ArrowDown || k.KeyS) dz += mv;
      if (dx || dz) moveAim(dx, dz);
    }
    // medidor de força
    if (PORT.phase === 'power' && P3.meterRes) {
      const S = SHOTS[P3.meterShot];
      PORT.meterT += dt / S.per;
      const ph = PORT.meterT % 2;
      PORT.meter = ph < 1 ? ph : 2 - ph;
      hudGauge();
    }
    // esfera rolando
    if (P3.roll) rollFrame(dt);
    // retícula
    if (P3.reticle) {
      const R = P3.reticle, show = !!PORT.aimSide && (['aim', 'power', 'gate'].includes(PORT.phase) || (PORT.turn === 'a' && PORT.phase === 'wait'));
      R.g.visible = show;
      if (show) {
        const tx = PORT.lock >= 0 ? SLOTS[PORT.lock].x : PORT.aim.x, tz = PORT.lock >= 0 ? SLOTS[PORT.lock].z : PORT.aim.z;
        R.x += (tx - R.x) * Math.min(1, dt * 14); R.z += (tz - R.z) * Math.min(1, dt * 14);
        R.g.position.set(R.x, 0.05, R.z);
        R.r2.rotation.z += dt * 1.5;
        const foe = PORT.lock >= 0 && onSlot(PORT.lock, other(PORT.aimSide)).length;
        const col = PORT.phase === 'gate' ? 0xffd166 : foe ? 0xff4a6a : 0x5ef0ff;
        R.r1.material.color.setHex(col); R.r2.material.color.setHex(col); R.beam.material.color.setHex(col);
        const s = PORT.lock >= 0 ? 1.25 + Math.sin(P3.t * 6) * 0.05 : 1;
        R.r1.scale.setScalar(s); R.r2.scale.setScalar(PORT.lock >= 0 ? 1.4 : 1);
      }
    }
    if (P3.camMode === 'aim' || P3.camMode === 'aimA') {
      const s = P3.camMode === 'aim' ? 'p' : 'a', h = P3.hum[s], ap = aimPoint();
      if (h && h.root) {
        const want = Math.atan2(ap.x - DUEL[s].x, ap.z - DUEL[s].z);
        h.root.rotation.y += wrapA(want - h.root.rotation.y) * Math.min(1, dt * 8);
      }
    }
    if (P3.path) P3.path.visible = PORT.phase === 'aim' && PORT.aimSide === 'p' && !!PORT.sol && P3.pathOk;
    // cartas pulsando
    for (const c of P3.cards) if (c.edge) c.edge.material.opacity = 0.55 + Math.sin(P3.t * 3 + c.slot) * 0.25;
    // criaturas e duelistas
    for (const md of P3.mons) if (md.ctl && md.ctl.update) try { md.ctl.update(dt); } catch (e) {}
    for (const s of ['p', 'a']) { const h = P3.hum[s]; if (h && h.ctl && h.ctl.update) try { h.ctl.update(dt); } catch (e) {} }
    if (P3.parts) P3.parts.update(dt);
    if (P3.vortex) P3.vortex.rotateZ(dt * 0.12);
    for (const c of P3.clouds) { c.userData.a += dt * 0.004; c.position.x = Math.cos(c.userData.a) * c.userData.r; c.position.z = Math.sin(c.userData.a) * c.userData.r; }
    camFrame(dt);
    P3.r.render(P3.sc, P3.cam);
  }

  /* ============ câmera ============ */
  function camGoal() {
    const T = window.THREE, m = P3.camMode;
    const P = new T.Vector3(), Lk = new T.Vector3();
    if (m === 'aim' || m === 'aimA') {
      const s = m === 'aim' ? 'p' : 'a', D = DUEL[s];
      const ax = PORT.lock >= 0 ? SLOTS[PORT.lock].x : PORT.aim.x, az = PORT.lock >= 0 ? SLOTS[PORT.lock].z : PORT.aim.z;
      let dx = ax - D.x, dz = az - D.z; const dl = Math.hypot(dx, dz) || 1; dx /= dl; dz /= dl;
      const rx = -dz, rz = dx; // direita do duelista
      const sw = P3.cam && P3.cam.aspect < 0.8 ? 0.75 : 1.75, bk = P3.cam && P3.cam.aspect < 0.8 ? 3.6 : 2.9;
      P.set(D.x - dx * bk + rx * sw, 3.05, D.z - dz * bk + rz * sw);
      const f = Math.min(dl, 10) * 0.8;
      Lk.set(D.x + dx * f + rx * 0.9, 0.15, D.z + dz * f + rz * 0.9);
    } else if (m === 'follow' && P3.ball) {
      const b = P3.ball.position, r = P3.roll;
      let vx = r ? r.b.vx : 0, vz = r ? r.b.vz : -1; const vl = Math.hypot(vx, vz);
      if (vl > 0.3) { vx /= vl; vz /= vl; P3.fdir = { x: vx, z: vz }; } else if (P3.fdir) { vx = P3.fdir.x; vz = P3.fdir.z; } else { vx = 0; vz = -1; }
      P.set(b.x - vx * 4.2 + vz * 0.8, 2.4, b.z - vz * 4.2 - vx * 0.8);
      Lk.set(b.x + vx * 1.5, 0.3, b.z + vz * 1.5);
    } else if (m === 'battle' && P3.battleC) {
      const c = P3.battleC, a = P3.battleA + (P3.t - P3.battleT) * 0.035;
      const big = P3.battleBig || 1, R = 5.6 * big;
      P.set(c.x + Math.sin(a) * R, 1.9 + 0.8 * big, c.z + Math.cos(a) * R);
      Lk.set(c.x, 0.75 + 0.3 * big, c.z);
    } else if (m === 'land' && P3.landC) {
      const c = P3.landC, s = P3.landS === 'p' ? 1 : -1;
      P.set(c.x + 2.6 * s, 2.3, c.z + 4.3 * s);
      Lk.set(c.x, 0.9, c.z);
    } else if (m === 'gate') {
      P.set(0, 15, 14.5); Lk.set(0, 0, -0.6);
    } else {
      P.set(0, 16, 17); Lk.set(0, 0, 0);
    }
    return { P, Lk };
  }
  function camFrame(dt) {
    if (!P3.cam) return;
    const g = camGoal();
    const k = 1 - Math.exp(-dt * (P3.camMode === 'follow' ? 6 : 4));
    P3.camAt.p.lerp(g.P, k); P3.camAt.l.lerp(g.Lk, k);
    P3.cam.position.copy(P3.camAt.p);
    P3.cam.lookAt(P3.camAt.l);
  }
  function camSnap() { const g = camGoal(); P3.camAt.p.copy(g.P); P3.camAt.l.copy(g.Lk); }

  /* ============ mira ============ */
  function moveAim(dx, dz) {
    // movimento relativo à câmera
    const T = window.THREE;
    const f = new T.Vector3(); P3.cam.getWorldDirection(f); f.y = 0; f.normalize();
    const r = new T.Vector3(-f.z, 0, f.x);
    let x = PORT.aim.x + r.x * dx - f.x * dz, z = PORT.aim.z + r.z * dx - f.z * dz;
    const d = Math.hypot(x, z), mx = WALL - 0.4;
    if (d > mx) { x *= mx / d; z *= mx / d; }
    PORT.aim.x = x; PORT.aim.z = z;
    updateLock();
  }
  function setAim(x, z) {
    const d = Math.hypot(x, z), mx = WALL - 0.4;
    if (d > mx) { x *= mx / d; z *= mx / d; }
    PORT.aim.x = x; PORT.aim.z = z;
    updateLock();
  }
  function updateLock() {
    let best = -1, bd = 1e9;
    const gate = PORT.phase === 'gate';
    SLOTS.forEach((s, i) => {
      if (gate ? PORT.field[i] : !PORT.field[i]) return;
      const d = Math.hypot(PORT.aim.x - s.x, PORT.aim.z - s.z);
      if (d < (gate ? 2.2 : 1.7) && d < bd) { bd = d; best = i; }
    });
    if (best !== PORT.lock) {
      PORT.lock = best;
      if (best >= 0) sfx('hover');
      hudTarget();
    }
    PORT.gateSlot = gate ? best : -1;
    recalcShot();
  }
  function aimPoint() { return PORT.lock >= 0 ? SLOTS[PORT.lock] : PORT.aim; }
  function recalcShot() {
    if (PORT.turn !== 'p' || PORT.phase !== 'aim') return;
    const u = PORT.units.p[PORT.sel];
    if (!u || u.state !== 'tray') { PORT.sol = null; hudGauge(); return; }
    const S = SHOTS[PORT.shot];
    PORT.sol = solve(u.cid, S, START.p, aimPoint());
    // desenha a trajetória prevista com a força ideal
    const pts = [];
    simulate(PORT.sol.k, START.p, PORT.sol.th, PORT.sol.p * PORT.sol.k.vmax, obstacles(), pts);
    const T = window.THREE, arr = [];
    for (let i = 0; i < pts.length; i += 2) arr.push(new T.Vector3(pts[i], 0.07, pts[i + 1]));
    if (P3.path) {
      P3.path.geometry.dispose();
      P3.path.geometry = new T.BufferGeometry().setFromPoints(arr);
      P3.path.computeLineDistances();
      P3.pathOk = arr.length > 1;
    }
    hudGauge();
  }

  /* ============ entrada ============ */
  function bindStage() {
    const cv = P3.r && P3.r.domElement; if (!cv) return;
    let down = null;
    cv.addEventListener('pointerdown', e => {
      if (!P3.on) return;
      down = { x: e.clientX, y: e.clientY, lx: e.clientX, ly: e.clientY, moved: 0 };
      try { cv.setPointerCapture(e.pointerId); } catch (er) {}
      e.preventDefault();
    });
    cv.addEventListener('pointermove', e => {
      if (!down) return;
      const dx = e.clientX - down.lx, dy = e.clientY - down.ly;
      down.lx = e.clientX; down.ly = e.clientY;
      down.moved += Math.abs(dx) + Math.abs(dy);
      if (down.moved > 8 && PORT.turn === 'p' && (PORT.phase === 'aim' || PORT.phase === 'gate')) {
        const k = 22 / Math.max(320, Math.min(cv.clientWidth, cv.clientHeight * 1.6));
        moveAim(dx * k, dy * k * 1.4);
      }
    });
    const up = e => {
      if (!down) return;
      const tap = down.moved <= 8; down = null;
      if (tap) onTap(e);
    };
    cv.addEventListener('pointerup', up);
    cv.addEventListener('pointercancel', () => { down = null; });
  }
  function floorHit(e) {
    const T = window.THREE, cv = P3.r.domElement, r = cv.getBoundingClientRect();
    const v = new T.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1);
    const rc = new T.Raycaster(); rc.setFromCamera(v, P3.cam);
    const pl = new T.Plane(new T.Vector3(0, 1, 0), 0), out = new T.Vector3();
    return rc.ray.intersectPlane(pl, out) ? out : null;
  }
  function onTap(e) {
    if (PORT.turn !== 'p') return;
    if (PORT.phase === 'aim' || PORT.phase === 'gate') {
      const h = floorHit(e); if (h) setAim(h.x, h.z);
    } else if (PORT.phase === 'power') release();
    else if (PORT.phase === 'roll') openPress();
  }
  window.addEventListener('keydown', e => {
    if (!P3.on || !$('#pxArena')) return;
    const md = $('#pxModal');
    if (md && !md.hidden && (!md.classList.contains('low') || P3.choiceRes)) return;
    P3.keys[e.code] = true;
    if (PORT.turn !== 'p') return;
    const k = e.code;
    if (PORT.phase === 'aim') {
      if (k === 'Space' || k === 'Enter') { e.preventDefault(); startPower(); }
      else if (k === 'KeyQ') cycleShot(-1);
      else if (k === 'KeyE') cycleShot(1);
      else if (k === 'KeyG') enterGate();
      else if (/^Digit[1-3]$/.test(k)) selBall(+k.slice(5) - 1);
      if (k.startsWith('Arrow')) e.preventDefault();
    } else if (PORT.phase === 'power') {
      if (k === 'Space' || k === 'Enter') { e.preventDefault(); release(); }
      else if (k === 'Escape') cancelPower();
    } else if (PORT.phase === 'roll') {
      if (k === 'Space' || k === 'Enter') { e.preventDefault(); openPress(); }
    } else if (PORT.phase === 'gate') {
      if (k === 'Escape' || k === 'KeyG') exitGate();
      else if (/^Digit[1-3]$/.test(k)) placeGateCard(+k.slice(5) - 1);
      if (k.startsWith('Arrow')) e.preventDefault();
    }
  });
  window.addEventListener('keyup', e => { P3.keys[e.code] = false; });
  window.addEventListener('blur', () => { P3.keys = {}; });

  function selBall(i) {
    const u = PORT.units.p[i];
    if (!u || u.state !== 'tray' || PORT.phase !== 'aim') { sfx('deny'); return; }
    PORT.sel = i; sfx('click'); recalcShot(); hudBot();
  }
  function cycleShot(d) {
    if (PORT.phase !== 'aim') return;
    PORT.shot = (PORT.shot + d + SHOTS.length) % SHOTS.length;
    sfx('click'); recalcShot(); hudBot();
  }

  /* ============ turnos ============ */
  async function startTurn(side) {
    if (!P3.on) return;
    if (checkOver()) return;
    PORT.turn = side; PORT.gateUsed = false; PORT.round++;
    PORT.lock = -1; PORT.aimSide = side;
    // sem esferas na mão: as que estão paradas no campo voltam
    if (!tray(side).length && PORT.units[side].some(u => u.state === 'field')) {
      hudMsg(side === 'p' ? L('Sem esferas na mão: as suas voltam do campo.', 'No spheres in hand: yours return from the field.') : L('As esferas do rival voltam do campo.', 'The rival\'s spheres return from the field.'));
      for (const u of PORT.units[side].filter(x => x.state === 'field')) await recall(u);
    }
    const canThrow = tray(side).length && (fieldSlots().length || (PORT.hand[side].length && emptySlots().length));
    if (!canThrow) {
      hudMsg(side === 'p' ? L('Você não tem jogada. A vez passa.', 'You have no move. Turn passes.') : L('O rival não tem jogada.', 'The rival has no move.'));
      hudTop(); hudBot();
      await wait(1100);
      const o = other(side), oCan = tray(o).length && (fieldSlots().length || (PORT.hand[o].length && emptySlots().length));
      if (!oCan && !PORT.units[o].some(u => u.state === 'field')) { finishMatch(PORT.caps.p.length >= PORT.caps.a.length ? 'p' : 'a'); return; }
      return startTurn(other(side));
    }
    hudTop();
    if (side === 'p') {
      if (PORT.units.p[PORT.sel].state !== 'tray') PORT.sel = PORT.units.p.findIndex(u => u.state === 'tray');
      if (PORT.lock < 0) {
        const foe = fieldSlots().find(i => onSlot(i, 'a').length && !onSlot(i, 'p').length);
        const any = foe != null ? foe : fieldSlots()[0];
        if (any != null) setAim(SLOTS[any].x, SLOTS[any].z); else setAim(0, 0);
      }
      PORT.phase = 'aim';
      P3.camMode = 'aim';
      hudMsg(fieldSlots().length ? L('Mire num portal, escolha a esfera e arremesse.', 'Aim at a portal, pick a sphere and throw.') : L('O campo está vazio: jogue uma Carta Portal primeiro.', 'The field is empty: place a Portal Card first.'));
      banner(L('SUA VEZ', 'YOUR TURN'), 'turn', '#5ef0ff');
      updateLock(); recalcShot(); hudAll(); hudTarget();
      sfx('turn');
    } else {
      PORT.phase = 'wait';
      hudAll(); hudTarget();
      banner(L('VEZ DO RIVAL', 'RIVAL\'S TURN'), 'turn', '#ff5c8a');
      sfx('turn');
      await wait(700);
      await aiTurn();
    }
  }

  /* --- carta portal --- */
  function enterGate() {
    if (PORT.phase === 'gate') { exitGate(); return; }
    if (PORT.phase !== 'aim' || PORT.gateUsed || !PORT.hand.p.length || !emptySlots().length) { sfx('deny'); return; }
    PORT.phase = 'gate';
    P3.camMode = 'gate';
    const e = emptySlots();
    const near = e.slice().sort((a, b) => Math.hypot(SLOTS[a].x - PORT.aim.x, SLOTS[a].z - PORT.aim.z) - Math.hypot(SLOTS[b].x - PORT.aim.x, SLOTS[b].z - PORT.aim.z))[0];
    setAim(SLOTS[near].x, SLOTS[near].z);
    hudMsg(L('Escolha a casa e depois a carta.', 'Pick a spot, then a card.'));
    gateHand();
    hudBot(); hudKeys(); hudTarget();
    sfx('click');
  }
  function gateHand() {
    modal(`<div class="px-hand">${PORT.hand.p.map((gid, i) => `<button class="px-cc" style="--cc:${gateColor(gid)}" data-pxa="gcard" data-v="${i}"><em>${i + 1}</em><b>${esc(gateName(gid))}</b><small>${esc(gateText(gid))}</small></button>`).join('')}
      <button class="px-x" data-pxa="gate">${L('Cancelar', 'Cancel')}</button></div>`);
    $('#pxModal').classList.add('low');
  }
  function exitGate() {
    modal(null); $('#pxModal').classList.remove('low');
    PORT.phase = 'aim'; P3.camMode = 'aim';
    PORT.lock = -1; updateLock();
    hudMsg(fieldSlots().length ? L('Mire num portal, escolha a esfera e arremesse.', 'Aim at a portal, pick a sphere and throw.') : L('O campo está vazio: jogue uma Carta Portal primeiro.', 'The field is empty: place a Portal Card first.'));
    hudBot(); hudKeys(); hudTarget();
  }
  async function placeGateCard(hi) {
    if (PORT.phase !== 'gate') return;
    const slot = PORT.gateSlot;
    if (slot < 0 || PORT.field[slot]) { toast(L('Escolha uma casa livre no campo.', 'Pick a free spot on the field.')); sfx('deny'); return; }
    const gid = PORT.hand.p[hi]; if (!gid) return;
    modal(null); $('#pxModal').classList.remove('low');
    PORT.phase = 'wait'; hudBot(); hudKeys();
    PORT.hand.p.splice(hi, 1);
    PORT.gateUsed = true;
    await tossCard('p', gid, slot);
    PORT.phase = 'aim'; P3.camMode = 'aim';
    setAim(SLOTS[slot].x, SLOTS[slot].z);
    hudMsg(L('Portal no campo! Agora arremesse uma esfera.', 'Portal placed! Now throw a sphere.'));
    hudAll(); hudTarget();
  }
  function mkCardMesh(gid, owner) {
    const T = window.THREE, g = new T.Group();
    const back = new T.Mesh(new T.PlaneGeometry(CW, CD), new T.MeshStandardMaterial({ map: P3.backTex || (P3.backTex = cardBackTex()), roughness: 0.35, metalness: 0.3, emissive: 0x222244, emissiveIntensity: 0.4 }));
    back.rotation.x = -Math.PI / 2; back.position.y = 0.012; back.receiveShadow = true;
    const front = new T.Mesh(new T.PlaneGeometry(CW, CD), new T.MeshStandardMaterial({ map: cardFrontTex(gid), roughness: 0.4, metalness: 0.2, emissive: 0xffffff, emissiveIntensity: 0.12 }));
    front.rotation.x = Math.PI / 2; front.rotation.z = Math.PI; front.position.y = -0.002; front.receiveShadow = true;
    const edge = new T.Mesh(new T.PlaneGeometry(CW + 0.22, CD + 0.22), new T.MeshBasicMaterial({ color: owner === 'p' ? 0x5ef0ff : 0xff5c8a, transparent: true, opacity: 0.6, depthWrite: false }));
    edge.rotation.x = -Math.PI / 2; edge.position.y = 0.004;
    const inner = new T.Group(); inner.add(back, front);
    g.add(edge, inner);
    return { g, inner, edge, front, back };
  }
  async function tossCard(side, gid, slot) {
    const T = window.THREE;
    const cm = mkCardMesh(gid, side);
    const D = DUEL[side], S = SLOTS[slot];
    const h = P3.hum[side];
    try { if (h && h.ctl) h.ctl.once('cast'); } catch (e) {}
    cm.g.position.set(D.x, 1.5, D.z);
    cm.edge.visible = false;
    P3.sc.add(cm.g);
    PORT.field[slot] = { gid, owner: side, open: false, cm };
    const rec = { slot, ...cm };
    P3.cards.push(rec);
    sfx('flip');
    const sx = D.x, sz = D.z;
    await tw(650, p => {
      cm.g.position.set(sx + (S.x - sx) * p, 1.5 * (1 - p) + Math.sin(p * Math.PI) * 2.2 + 0.01, sz + (S.z - sz) * p);
      cm.inner.rotation.y = (1 - p) * Math.PI * 4;
    }, eo);
    cm.g.position.set(S.x, 0, S.z); cm.inner.rotation.y = 0;
    cm.edge.visible = true;
    P3.parts.emit(new T.Vector3(S.x, 0.1, S.z), side === 'p' ? '#5ef0ff' : '#ff5c8a', 26, 3, 0.6);
    sfx('holo');
    await wait(200);
  }

  /* --- arremesso do jogador --- */
  function startPower() {
    if (PORT.phase !== 'aim') return;
    if (!fieldSlots().length) { toast(L('Jogue uma Carta Portal primeiro.', 'Place a Portal Card first.')); sfx('deny'); return; }
    const u = PORT.units.p[PORT.sel];
    if (!u || u.state !== 'tray') { toast(L('Escolha uma esfera.', 'Pick a sphere.')); sfx('deny'); return; }
    recalcShot();
    PORT.phase = 'power';
    PORT.meter = 0; PORT.meterT = 0; P3.meterShot = PORT.shot;
    P3.meterRes = true;
    sfx('scan');
    hudBot(); hudKeys();
  }
  function cancelPower() {
    if (PORT.phase !== 'power') return;
    P3.meterRes = null; PORT.phase = 'aim'; hudBot(); hudKeys();
  }
  async function release() {
    if (PORT.phase !== 'power') return;
    P3.meterRes = null;
    const p = clamp(PORT.meter, 0.04, 1);
    const u = PORT.units.p[PORT.sel], S = SHOTS[PORT.shot];
    const sol = PORT.sol || solve(u.cid, S, START.p, aimPoint());
    const zw = S.zw * (0.8 + 0.08 * bStats(u.cid).ctl);
    const err = Math.abs(p - sol.p);
    // dentro da faixa verde o arremesso sai com a força ideal (ajuda de mira)
    const pf = err <= zw ? sol.p + (p - sol.p) * 0.25 : p;
    if (err <= zw * 0.4) banner(L('FORÇA PERFEITA', 'PERFECT POWER'), 'ok', '#7dffa8');
    else if (err <= zw) banner(L('BOA FORÇA', 'GOOD POWER'), 'ok', '#5ef0ff');
    PORT.phase = 'roll'; hudBot(); hudKeys(); hudTarget();
    await doThrow('p', u, sol.th, pf, S).catch(e => { if (P3.on) console.warn('portal', e); });
  }
  function openPress() {
    const R = P3.roll;
    if (!R || R.pressed || PORT.phase !== 'roll' || R.side !== 'p') return;
    R.pressed = true;
    judgeRing(R);
    hudBot();
  }
  function judgeRing(R) {
    const s = R.ringS;
    const win = 0.16 + 0.025 * R.k.st.pre;
    let q = 0;
    if (R.ringOn && Math.abs(s - 1) <= win) q = 2;
    else if (R.ringOn && Math.abs(s - 1) <= win * 2.4) q = 1;
    R.q = q;
    const pos = P3.ball ? P3.ball.position.clone().setY(1.2) : null;
    if (q === 2) { banner(L('ABERTURA PERFEITA!', 'PERFECT OPEN!'), 'ok', '#7dffa8'); if (pos) popAt('+50', pos, 'up'); sfx('ach'); }
    else if (q === 1) { banner(L('BOA ABERTURA', 'GOOD OPEN'), 'ok', '#5ef0ff'); if (pos) popAt('+20', pos, 'up'); sfx('holo'); }
    else { banner(L('FORA DE TEMPO', 'MISTIMED'), 'bad', '#ff8a8a'); sfx('deny'); }
  }

  /* --- esfera --- */
  /* criatura de cada unidade: criada uma vez, ajustada ao tamanho da carta e reaproveitada */
  function monFor(u) {
    if (u.keep) return u.keep;
    const T = window.THREE, dh = DH(), c = CARD()[u.cid];
    const col = ELC[(c.el || [])[0]] || '#9ef';
    let md = null;
    try { if (dh.mkMonster) md = dh.mkMonster(c, null, 1); } catch (e) { console.warn('mkMonster', e); }
    if (!md) { const m = new T.Mesh(new T.CapsuleGeometry(0.4, 1, 4, 8), new T.MeshStandardMaterial({ color: col })); m.position.y = 0.9; md = { root: new T.Group(), h: 1.8 }; md.root.add(m); }
    md.root.traverse(o => { if (o.isMesh) o.castShadow = true; });
    let w = 1.2;
    try { md.root.updateMatrixWorld(true); const b = new T.Box3().setFromObject(md.root); w = Math.max(b.max.x - b.min.x, b.max.z - b.min.z); } catch (e) {}
    const h = md.h || 1.8;
    const fit = Math.min(1, CARD_H / Math.max(0.3, h), CARD_W / Math.max(0.3, w));
    md.fit = fit * (u.scale || 1);
    md.hw = h * md.fit; // altura no mundo
    u.keep = md;
    return md;
  }
  function mkGlow(col) {
    const T = window.THREE;
    const sp = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: new T.Color(col), transparent: true, depthWrite: false, blending: T.AdditiveBlending, opacity: 0 }));
    sp.scale.set(5, 5, 1);
    return sp;
  }
  function mkSphere(cid, side) {
    const T = window.THREE, c = CARD()[cid];
    const col = new T.Color(ELC[(c.el || [])[0]] || '#9ef'), shell = side === 'p' ? 0x1fb7d6 : 0xd6305a;
    const g = new T.Group();
    const top = new T.Mesh(new T.SphereGeometry(BR, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2), new T.MeshStandardMaterial({ color: shell, metalness: 0.6, roughness: 0.25 }));
    const bot = new T.Mesh(new T.SphereGeometry(BR, 24, 12, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), new T.MeshStandardMaterial({ color: 0x1a1d2e, metalness: 0.5, roughness: 0.35 }));
    const band = new T.Mesh(new T.TorusGeometry(BR * 1.01, BR * 0.09, 8, 32), new T.MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: 1.3 }));
    band.rotation.x = Math.PI / 2;
    const gem = new T.Mesh(new T.OctahedronGeometry(BR * 0.28), new T.MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: 1.6 }));
    gem.position.y = BR * 0.98;
    top.castShadow = bot.castShadow = true;
    const spin = new T.Group(); spin.add(top, bot, band, gem);
    g.add(spin);
    g.userData = { spin, top, bot, band, gem, col };
    return g;
  }
  async function doThrow(side, u, th, p, S) {
    const T = window.THREE, D = DUEL[side], st = START[side];
    const k = kin(u.cid, S);
    PORT.lastThrow = side;
    const h = P3.hum[side];
    try { if (h && h.ctl) h.ctl.once('cast'); } catch (e) {}
    if (h && h.root) { const a = Math.atan2(Math.sin(th), Math.cos(th)); h.root.rotation.y = a; }
    await wait(260);
    if (P3.ball) { P3.sc.remove(P3.ball); P3.ball = null; }
    const ball = mkSphere(u.cid, side);
    P3.sc.add(ball); P3.ball = ball;
    u.state = 'roll';
    hudBot();
    sfx('slash');
    const hx = D.x + Math.sin(th) * 0.5, hz = D.z + Math.cos(th) * 0.5;
    P3.camMode = 'follow'; P3.fdir = { x: Math.sin(th), z: Math.cos(th) };
    await tw(380, q => {
      ball.position.set(hx + (st.x - hx) * q, 1.5 * (1 - q) + Math.sin(q * Math.PI) * 0.9 + BR * q, hz + (st.z - hz) * q);
      ball.userData.spin.rotation.x -= 0.3;
    });
    sfx('move');
    const b = mkBallState(k, st, th, p * k.vmax);
    const res = await new Promise(r => {
      P3.roll = { b, k, side, u, res: r, pressed: false, q: 0, ringOn: false, ringS: 2.4, impact: !!S.impact, hits: 0 };
    });
    if (!res || !P3.on) return;
    await afterRoll(res);
  }
  function rollFrame(dt) {
    const R = P3.roll, T = window.THREE, ball = P3.ball;
    if (!R || !ball) return;
    const obs = obstacles();
    const n = Math.max(1, Math.ceil(dt / (1 / 120)));
    const h0 = R.b.hit || 0;
    for (let i = 0; i < n && !R.b.stop; i++) stepBall(R.b, dt / n, obs);
    if ((R.b.hit || 0) > h0) { sfx('hit'); P3.parts.emit(new T.Vector3(R.b.x, 0.3, R.b.z), '#ffffff', 8, 2); }
    const sp = Math.hypot(R.b.vx, R.b.vz);
    ball.position.set(R.b.x, BR, R.b.z);
    if (sp > 0.01) {
      const ax = new T.Vector3(R.b.vz / sp, 0, -R.b.vx / sp);
      const q = new T.Quaternion().setFromAxisAngle(ax, sp * dt / BR);
      ball.userData.spin.quaternion.premultiply(q);
    }
    // anel de tempo: aparece perto de parar
    const tLeft = sp / R.k.dec;
    if (!R.ringOn && tLeft < 1.05 && slotAt(R.b.x, R.b.z, 1.2) >= 0) R.ringOn = true;
    if (R.ringOn) {
      R.ringS = 0.55 + 1.85 * clamp(tLeft / 1.05, 0, 1);
      const rg = P3.ring.g;
      rg.visible = !R.pressed;
      rg.position.set(R.b.x, BR, R.b.z);
      rg.quaternion.copy(P3.cam.quaternion);
      P3.ring.rr.scale.setScalar(R.ringS * BR * 2.1);
      P3.ring.rt.scale.setScalar(BR * 2.1);
      const win = 0.16 + 0.025 * R.k.st.pre;
      P3.ring.rr.material.color.setHex(Math.abs(R.ringS - 1) <= win ? 0x7dffa8 : 0xffffff);
      // IA aperta sozinha
      if (R.side === 'a' && !R.pressed && R.aiAt != null && R.ringS <= R.aiAt) { R.pressed = true; judgeRing(R); }
    }
    if (R.b.stop) {
      P3.ring.g.visible = false;
      const r = R.res; P3.roll = null;
      r(R);
    }
  }
  async function afterRoll(R) {
    const T = window.THREE, u = R.u, side = R.side, ball = P3.ball;
    const slot = slotAt(R.b.x, R.b.z);
    if (slot < 0) {
      hudMsg(side === 'p' ? L('A esfera não parou num portal e voltou para a sua mão.', 'The sphere missed the portals and came back to you.') : L('A esfera do rival errou os portais.', 'The rival\'s sphere missed the portals.'));
      banner(L('ERROU O PORTAL', 'MISSED'), 'bad', '#ff8a8a');
      sfx('deny');
      await tw(520, p => { ball.scale.setScalar(1 - p * 0.9); ball.position.y = BR + Math.sin(p * Math.PI) * 1.2; });
      P3.sc.remove(ball); P3.ball = null;
      u.state = 'tray';
      await wait(500);
      return endThrow(side);
    }
    if (!R.pressed) { R.q = 0; banner(L('ABRIU SOZINHA', 'AUTO OPEN'), 'bad', '#c9d3ff'); }
    u.bonus = (R.q === 2 ? 50 : R.q === 1 ? 20 : 0) + (R.impact ? 30 + 6 * R.k.st.vel : 0);
    u.state = 'field'; u.slot = slot;
    P3.landC = SLOTS[slot]; P3.landS = side; P3.camMode = 'land';
    await openSphere(u, ball);
    P3.sc.remove(ball); P3.ball = null;
    if (R.impact) { banner(L('IMPACTO FORTE +', 'POWER IMPACT +') + (30 + 6 * R.k.st.vel), 'ok', '#ffb547'); await wait(500); }
    await layoutSlot(slot);
    const foes = onSlot(slot, other(side));
    if (foes.length) await battle(slot, side);
    else {
      hudMsg(side === 'p' ? L(CARD()[u.cid].n + ' está de pé no portal. Ele espera um rival.', CARD()[u.cid].n + ' stands on the portal, waiting for a rival.') : L('O rival ocupou um portal com ' + CARD()[u.cid].n + '.', 'The rival took a portal with ' + CARD()[u.cid].n + '.'));
      await wait(900);
    }
    return endThrow(side);
  }
  async function endThrow(side) {
    if (!P3.on) return;
    hudAll();
    if (checkOver()) return;
    await wait(250);
    if (!P3.on) return;
    startTurn(other(side)).catch(e => { if (P3.on) console.warn('portal', e); });
  }
  async function openSphere(u, ball) {
    const T = window.THREE, dh = DH(), c = CARD()[u.cid], pos = ball.position.clone();
    const col = ELC[(c.el || [])[0]] || '#9ef';
    sfx('riser');
    const ud = ball.userData;
    await tw(300, p => { ud.spin.quaternion.slerp(new T.Quaternion(), Math.min(1, p * 1.5)); ball.position.y = BR + p * 0.35; });
    sfx('holo');
    await tw(260, p => {
      ud.top.position.y = p * 0.5; ud.top.rotation.x = -p * 1.2; ud.gem.position.y = BR * 0.98 + p * 0.5;
      ud.bot.position.y = -p * 0.15; ud.band.scale.setScalar(1 + p * 1.6);
      ud.band.material.emissiveIntensity = 1.3 + p * 3;
    });
    const flash = mkGlow(col);
    flash.position.copy(pos).setY(1.0); P3.sc.add(flash);
    P3.parts.emit(pos.clone().setY(0.6), col, 60, 4.5, 1.2);
    P3.parts.emit(pos.clone().setY(0.6), '#ffffff', 25, 3, 1);
    // pilar de luz
    const pil = new T.Mesh(new T.CylinderGeometry(0.6, 0.9, 6, 20, 1, true), new T.MeshBasicMaterial({ color: new T.Color(col), transparent: true, opacity: 0.6, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
    pil.position.copy(pos).setY(3); P3.sc.add(pil);
    ball.visible = false;
    const md = monFor(u), usc = md.fit || 1;
    md.root.position.set(pos.x, 0, pos.z);
    md.root.rotation.y = u.side === 'p' ? Math.PI : 0;
    md.root.scale.setScalar(0.01);
    P3.sc.add(md.root); P3.mons.add(md);
    try { if (md.ctl) md.ctl.loop('idle'); } catch (e) {}
    u.md = md; u.pos = { x: pos.x, z: pos.z };
    sfx('roar');
    try { if (md.ctl) md.ctl.once('raise'); } catch (e) {}
    await tw(560, p => {
      md.root.scale.setScalar(Math.max(0.01, back(p) * usc));
      flash.material.opacity = Math.sin(Math.min(1, p * 1.6) * Math.PI) * 0.95;
      flash.scale.setScalar(3 + p * 4);
      pil.material.opacity = 0.6 * (1 - p); pil.scale.set(1 - p * 0.6, 1 + p * 0.4, 1 - p * 0.6);
    });
    P3.sc.remove(flash); flash.material.dispose();
    P3.sc.remove(pil); pil.geometry.dispose(); pil.material.dispose();
    md.root.scale.setScalar(usc);
    if ((u.scale || 1) > 1) { sfx('buzz'); P3.parts.emit(pos.clone().setY(0.3), '#ffffff', 40, 5); }
    setLabel(u);
    banner(c.n.toUpperCase() + '!', 'name', col);
  }
  function setLabel(u) {
    const T = window.THREE;
    if (!u.md) return;
    for (const ch of u.md.root.children.slice()) if (ch.userData && ch.userData.pxLabel) { u.md.root.remove(ch); try { ch.material.map.dispose(); ch.material.dispose(); } catch (e) {} }
    const tex = labelTex(u);
    const sp = new T.Sprite(new T.SpriteMaterial({ map: tex, transparent: true, depthTest: false, depthWrite: false }));
    const k = 1 / (u.md.fit || 1);
    sp.userData.pxLabel = 1;
    sp.scale.set(1.9 * k, 0.6 * k, 1); sp.position.y = ((u.md.hw || u.md.h || 1.8) + 0.5) * k; sp.renderOrder = 20;
    u.md.root.add(sp); u.label = sp;
  }
  function slotPositions(slot) {
    const S = SLOTS[slot], P = onSlot(slot, 'p'), A = onSlot(slot, 'a'), both = P.length && A.length;
    const out = [];
    const big = Math.max(1, ...P.concat(A).map(u => u.scale || 1));
    const spread = (list, z) => list.forEach((u, i) => out.push([u, S.x + (i - (list.length - 1) / 2) * 1.1 * big, z]));
    spread(P, both ? S.z + 1.15 * (big > 1 ? big * 0.85 : 1) : S.z + (A.length ? 0 : 0.1));
    spread(A, both ? S.z - 1.15 * (big > 1 ? big * 0.85 : 1) : S.z);
    return out;
  }
  async function layoutSlot(slot) {
    const moves = slotPositions(slot).filter(([u]) => u.md);
    const from = moves.map(([u]) => ({ x: u.md.root.position.x, z: u.md.root.position.z }));
    await tw(380, p => moves.forEach(([u, x, z], i) => { u.md.root.position.set(from[i].x + (x - from[i].x) * p, 0, from[i].z + (z - from[i].z) * p); }), eio);
    moves.forEach(([u, x, z]) => { u.pos = { x, z }; });
  }
  async function shrinkAway(u, toSide) {
    const T = window.THREE;
    if (!u.md) return;
    const md = u.md, p0 = md.root.position.clone(), D = DUEL[toSide || u.side];
    const s = mkSphere(u.cid, u.side); s.position.copy(p0).setY(0.9); s.scale.setScalar(0.01); P3.sc.add(s);
    P3.parts.emit(p0.clone().setY(1), ELC[(CARD()[u.cid].el || [])[0]] || '#fff', 24, 2.5);
    const s0 = md.root.scale.x;
    await tw(320, p => { md.root.scale.setScalar(Math.max(0.01, s0 * (1 - p))); s.scale.setScalar(Math.max(0.01, p)); });
    P3.sc.remove(md.root); P3.mons.delete(md);
    u.md = null; u.label = null;
    await tw(520, p => { s.position.set(p0.x + (D.x - p0.x) * p, 0.9 + Math.sin(p * Math.PI) * 2.5 + p * 0.6, p0.z + (D.z - p0.z) * p); s.userData.spin.rotation.x += 0.25; s.scale.setScalar(1 - p * 0.5); }, eio);
    P3.sc.remove(s);
  }
  async function recall(u) {
    await shrinkAway(u);
    u.state = 'tray'; u.slot = -1; u.pos = null; u.bonus = 0;
    hudBot();
  }

  /* ============ batalha ============ */
  async function battle(slot, attacker) {
    const T = window.THREE, f = PORT.field[slot];
    const B = { slot, gate: f, att: attacker, acts: [], u: { p: onSlot(slot, 'p'), a: onSlot(slot, 'a') } };
    PORT.phase = 'battle'; hudBot(); hudKeys(); hudTarget();
    P3.battleBig = clamp(Math.max(...B.u.p.concat(B.u.a).map(u => (u.md && (u.md.hw || u.md.h)) || 1.4)) / CARD_H, 1, 1.8);
    P3.battleC = SLOTS[slot]; P3.battleA = Math.PI / 2 - 0.32; P3.battleT = P3.t;
    P3.camMode = 'battle';
    // criaturas se encaram
    for (const s of ['p', 'a']) for (const u of B.u[s]) { if (u.md) u.md.root.rotation.y = s === 'p' ? Math.PI : 0; if (u.label) u.label.visible = false; }
    banner(L('BATALHA!', 'BATTLE!'), 'big', '#ffd166');
    sfx('buzz');
    await wait(900);
    // portal se abre
    f.open = true;
    const cm = f.cm;
    sfx('flip');
    await tw(700, p => { cm.inner.position.y = Math.sin(p * Math.PI) * 1.2; cm.inner.rotation.z = p * Math.PI; }, eio);
    cm.inner.position.y = 0;
    P3.parts.emit(new T.Vector3(SLOTS[slot].x, 0.2, SLOTS[slot].z), gateColor(f.gid), 50, 3.5, 1);
    sfx('holo');
    showBattle(B, true);
    banner(gateName(f.gid).toUpperCase(), 'gate', gateColor(f.gid));
    hudMsg(L('Portal aberto: ', 'Portal open: ') + gateText(f.gid));
    await wait(1300);
    await refreshBattle(B);
    // habilidades
    const silent = GATES[f.gid].fx === 'silence';
    if (silent) {
      banner(L('HABILIDADES BLOQUEADAS', 'ABILITIES BLOCKED'), 'bad', '#9aa7ff');
      await wait(1200);
    } else {
      const first = attacker, second = other(attacker);
      for (const s of [first, second]) {
        if (!P3.on) return;
        const id = s === 'p' ? await playerPickHab(B) : aiPickHab(B, 'a');
        if (!P3.on) return;
        if (id) await useHab(B, s, id);
        else { hudMsg(s === 'p' ? L('Você guardou suas habilidades.', 'You kept your abilities.') : L('O rival não usou habilidade.', 'The rival used no ability.')); await wait(650); }
      }
    }
    // resultado
    const { g } = totals(B);
    const win = g.p > g.a ? 'p' : g.a > g.p ? 'a' : other(attacker); // empate: quem já estava no portal
    const lose = other(win);
    await wait(400);
    // golpe
    for (const u of B.u[win]) try { if (u.md && u.md.ctl) u.md.ctl.once('atk'); } catch (e) {}
    await wait(380);
    sfx('slash');
    for (const u of B.u[lose]) {
      try { if (u.md && u.md.ctl) u.md.ctl.once('hit'); } catch (e) {}
      if (u.md) P3.parts.emit(u.md.root.position.clone().setY(1.1), '#ffffff', 30, 3.5);
    }
    await wait(500);
    for (const u of B.u[lose]) try { if (u.md && u.md.ctl) u.md.ctl.once('die'); } catch (e) {}
    sfx('ko');
    banner(win === 'p' ? L('VITÓRIA NO PORTAL!', 'PORTAL WON!') : L('PORTAL PERDIDO', 'PORTAL LOST'), win === 'p' ? 'big' : 'bad', win === 'p' ? '#7dffa8' : '#ff5c8a');
    hudMsg((win === 'p' ? L('Você', 'You') : L('O rival', 'The rival')) + L(' capturou ', ' captured ') + gateName(f.gid) + '. ' + B.u[lose].map(u => CARD()[u.cid].n).join(', ') + L(' saiu da partida.', ' left the match.'));
    await wait(1100);
    for (const u of B.u[win]) try { if (u.md && u.md.ctl) u.md.ctl.once('win'); } catch (e) {}
    // perdedores saem
    for (const u of B.u[lose]) {
      if (u.md) {
        const md = u.md;
        const s0 = md.root.scale.x;
        await tw(420, p => md.root.scale.setScalar(Math.max(0.01, s0 * (1 - p))));
        P3.sc.remove(md.root); P3.mons.delete(md);
      }
      u.md = null; u.label = null; u.state = 'out'; u.slot = -1; u.pos = null; u.bonus = 0;
    }
    // portal capturado voa para o vencedor
    const D = DUEL[win], c0 = cm.g.position.clone();
    sfx(win === 'p' ? 'cheer' : 'lose');
    await tw(700, p => {
      cm.g.position.set(c0.x + (D.x - c0.x) * p, Math.sin(p * Math.PI) * 3 + p * 1.6, c0.z + (D.z - c0.z) * p);
      cm.g.rotation.y = p * Math.PI * 3; cm.g.scale.setScalar(1 - p * 0.6);
    }, eio);
    P3.sc.remove(cm.g);
    P3.cards = P3.cards.filter(c => c.slot !== slot || c.g !== cm.g);
    PORT.field[slot] = null;
    PORT.caps[win].push(f.gid);
    hideBattle();
    hudTop();
    // vencedores voltam para a mão
    for (const u of B.u[win]) { await shrinkAway(u); u.state = 'tray'; u.slot = -1; u.pos = null; u.bonus = 0; }
    hudBot();
    await wait(300);
  }
  function showBattle(B, first) {
    const el = $('#pxBattle'); if (!el) return;
    const card = s => {
      const us = B.u[s];
      return `<div class="px-bc ${s}">
        <div class="px-bi">${us.map(u => `<img src="${kSrc(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'">`).join('')}</div>
        <div class="px-bn"><b>${esc(us.map(u => CARD()[u.cid].n).join(' + '))}</b><strong id="pxG${s}">${us.reduce((a, u) => a + uG(u), 0)}</strong></div>
      </div>`;
    };
    el.innerHTML = card('p') + `<div class="px-vs">VS</div>` + card('a') + `<div class="px-bg" id="pxBGate" style="--cc:${gateColor(B.gate.gid)}"><b>${esc(gateName(B.gate.gid))}</b><small>${esc(gateText(B.gate.gid))}</small></div><div class="px-bl" id="pxBLog"></div>`;
    el.hidden = false;
    B.shown = { p: B.u.p.reduce((a, u) => a + uG(u), 0), a: B.u.a.reduce((a, u) => a + uG(u), 0) };
  }
  function hideBattle() { const el = $('#pxBattle'); if (el) { el.hidden = true; el.innerHTML = ''; } }
  async function refreshBattle(B) {
    const { g, gateOff } = totals(B);
    const gb = $('#pxBGate'); if (gb) gb.classList.toggle('off', !!gateOff);
    const from = { ...B.shown };
    const ch = ['p', 'a'].filter(s => from[s] !== g[s]);
    for (const s of ch) {
      const d = g[s] - from[s];
      const el = $('#pxG' + s);
      if (el) {
        const r = el.getBoundingClientRect(), host = $('#pxPop').getBoundingClientRect();
        pop((d > 0 ? '+' : '−') + Math.abs(d), r.left - host.left + r.width / 2, r.top - host.top - 10, d > 0 ? 'up' : 'down');
      }
    }
    if (ch.length) sfx('hit');
    await tw(600, p => {
      for (const s of ['p', 'a']) { const el = $('#pxG' + s); if (el) el.textContent = Math.round(from[s] + (g[s] - from[s]) * p); }
    });
    B.shown = { ...g };
    for (const s of ['p', 'a']) {
      const el = $('#pxG' + s); if (!el) continue;
      el.classList.toggle('lead', g[s] > g[other(s)]);
    }
  }
  function playerPickHab(B) {
    const opts = PORT.habs.p.filter(h => !h.used);
    if (!opts.length) return Promise.resolve(null);
    const { g } = totals(B);
    return new Promise(res => {
      P3.choiceRes = res;
      modal(`<div class="px-box hab"><h3>${L('Usar uma habilidade?', 'Use an ability?')}</h3>
        <p class="px-bsum"><span class="p">${L('Você', 'You')} ${g.p}</span> × <span class="a">${L('Rival', 'Rival')} ${g.a}</span></p>
        <div class="px-hand">${opts.map(h => {
          const pv = totals(B, { s: 'p', id: h.id, fb: HABS[h.id].fx === 'cancel' && !B.acts.some(a => a.s === 'a' && !a.x) }).g;
          let prv = pv;
          if (HABS[h.id].fx === 'cancel') { const prev = B.acts.slice().reverse().find(x => x.s === 'a' && !x.x); if (prev) { prev.x = true; prv = totals(B).g; prev.x = false; } }
          return `<button class="px-cc hab" style="--cc:${habColor(h.id)}" data-pxa="hpick" data-v="${h.id}"><em>${L('HABILIDADE', 'ABILITY')}</em><b>${esc(habName(h.id))}</b><small>${esc(habText(h.id))}</small><i>${prv.p} × ${prv.a}</i></button>`;
        }).join('')}</div>
        <button class="btn" data-pxa="hpick" data-v="">${L('Não usar', 'Don\'t use')}</button></div>`);
      const m = $('#pxModal'); if (m) m.classList.add('low');
    }).then(id => { const m = $('#pxModal'); if (m) m.classList.remove('low'); modal(null); P3.choiceRes = null; return id || null; });
  }
  function aiPickHab(B, s) {
    const opts = PORT.habs[s].filter(h => !h.used);
    if (!opts.length) return null;
    const o = other(s);
    const cur = totals(B).g, m0 = cur[s] - cur[o];
    const respond = B.acts.length > 0 || B.att !== s; // responde depois do jogador
    let best = null, bm = m0;
    for (const h of opts) {
      const fx = HABS[h.id].fx;
      let g;
      if (fx === 'cancel') {
        const prev = B.acts.slice().reverse().find(x => x.s !== s && !x.x);
        if (prev) { prev.x = true; g = totals(B).g; prev.x = false; } else g = totals(B, { s, id: h.id, fb: true }).g;
      } else g = totals(B, { s, id: h.id }).g;
      const m = g[s] - g[o];
      if (m > bm) { bm = m; best = h.id; }
    }
    if (!best) return null;
    if (B.att === s && B.acts.length === 0) {
      // vai primeiro: só usa se estiver perdendo ou apertado
      if (m0 > 70) return null;
    } else {
      // responde: usa só se mudar o resultado ou se estiver perdendo
      if (m0 > 0 && Math.random() < 0.7) return null;
      if (bm <= 0 && m0 <= 0 && Math.random() < 0.5) return null;
    }
    return best;
  }
  async function useHab(B, s, id) {
    const T = window.THREE;
    const a = applyHab(B, s, id);
    const col = habColor(id);
    banner(habName(id).toUpperCase(), 'hab', col);
    sfx('mugic');
    for (const u of B.u[s]) {
      try { if (u.md && u.md.ctl) u.md.ctl.once('cast'); } catch (e) {}
      if (u.md) P3.parts.emit(u.md.root.position.clone().setY(1.2), col, 50, 3.2, 1.3);
    }
    const lg = $('#pxBLog');
    if (lg) lg.innerHTML += `<div class="${s}"><b style="color:${col}">${esc(habName(id))}</b> · ${esc(habText(id))}${a.hit ? ' — ' + L('anulou ', 'cancelled ') + esc(habName(a.hit)) : ''}</div>`;
    hudMsg((s === 'p' ? L('Você usou ', 'You used ') : L('O rival usou ', 'The rival used ')) + habName(id) + '.');
    await wait(700);
    await refreshBattle(B);
    await wait(500);
  }

  /* ============ IA ============ */
  async function aiTurn() {
    if (!P3.on) return;
    const side = 'a';
    PORT.phase = 'wait'; P3.camMode = 'aimA';
    // escolhe alvo e esfera
    const avail = tray(side);
    const myBest = u => gPow(u.cid);
    let plan = null;
    const evalTarget = (slot, u) => {
      const foes = onSlot(slot, 'p'), mine = onSlot(slot, 'a');
      const f = PORT.field[slot];
      let sc = 0;
      if (foes.length) {
        let pg = foes.reduce((a, x) => a + uG(x), 0), ag = mine.reduce((a, x) => a + uG(x), 0) + gPow(u.cid) + 25;
        if (f.owner === 'a') {
          const G = GATES[f.gid], c = CARD()[u.cid];
          if (G.fx === 'el' && (c.el || []).includes(G.el)) ag += G.v;
          if (G.fx === 'tr' && c.tr === G.tr) ag += G.v;
          if (G.fx === 'owner') ag += G.v;
        }
        sc = 40 + (ag - pg) * 0.6;
        if (PORT.caps.p.length >= 2) sc += 25;
      } else if (!mine.length) {
        sc = 18;
        if (f.owner === 'a') {
          const G = GATES[f.gid], c = CARD()[u.cid];
          if ((G.fx === 'el' && (c.el || []).includes(G.el)) || (G.fx === 'tr' && c.tr === G.tr) || G.fx === 'owner') sc += 30;
        }
      } else sc = -10;
      // caminho bloqueado deixa mais difícil
      const S = SLOTS[slot];
      return sc - Math.hypot(S.x - START.a.x, S.z - START.a.z) * 0.6 + Math.random() * 8;
    };
    for (const slot of fieldSlots()) for (const u of avail) {
      const s = evalTarget(slot, u);
      if (!plan || s > plan.s) plan = { s, slot, u };
    }
    // carta portal
    if (PORT.hand.a.length && emptySlots().length && (!plan || plan.s < 30 || Math.random() < 0.55)) {
      const best = avail.slice().sort((a, b) => myBest(b) - myBest(a))[0];
      const c = best ? CARD()[best.cid] : null;
      let gi = 0, gs = -1;
      PORT.hand.a.forEach((gid, i) => {
        const G = GATES[gid]; let v = Math.random();
        if (c && G.fx === 'el' && (c.el || []).includes(G.el)) v += 5;
        if (c && G.fx === 'tr' && c.tr === G.tr) v += 5;
        if (G.fx === 'owner') v += 3;
        if (v > gs) { gs = v; gi = i; }
      });
      const es = emptySlots();
      const slot = es.slice().sort((a, b) => (SLOTS[a].z - SLOTS[b].z) + (Math.random() - 0.5) * 6)[0];
      const gid = PORT.hand.a.splice(gi, 1)[0];
      PORT.gateUsed = true;
      hudMsg(L('O rival jogou uma Carta Portal.', 'The rival placed a Portal Card.'));
      PORT.aim = { x: SLOTS[slot].x, z: SLOTS[slot].z }; PORT.lock = -1;
      await tossCard('a', gid, slot);
      hudBot();
      if (best) {
        const s = evalTarget(slot, best) + 6;
        if (!plan || s > plan.s) plan = { s, slot, u: best };
      }
    }
    if (!plan) { await wait(400); return startTurn('p'); }
    // mira
    const S = SLOTS[plan.slot];
    const shot = (() => {
      // se houver criatura no caminho, tenta curva
      const k = kin(plan.u.cid, SHOTS[0]);
      const sol = solve(plan.u.cid, SHOTS[0], START.a, S);
      const e = simulate(k, START.a, sol.th, sol.p * k.vmax, obstacles());
      if (slotAt(e.x, e.z) === plan.slot) return Math.random() < 0.25 ? SHOTS[1] : SHOTS[0];
      for (const sh of [SHOTS[2], SHOTS[3]]) {
        const so = solve(plan.u.cid, sh, START.a, S);
        const ee = simulate(so.k, START.a, so.th, so.p * so.k.vmax, obstacles());
        if (slotAt(ee.x, ee.z) === plan.slot) return sh;
      }
      return SHOTS[1];
    })();
    hudMsg(L('O rival mira com ', 'The rival aims with ') + CARD()[plan.u.cid].n + ' (' + L(...shot.n) + ')…');
    const ax0 = PORT.aim.x, az0 = PORT.aim.z;
    await tw(900, p => { PORT.aim.x = ax0 + (S.x - ax0) * p; PORT.aim.z = az0 + (S.z - az0) * p; }, eio);
    PORT.lock = plan.slot;
    await wait(500);
    const sol = solve(plan.u.cid, shot, START.a, S);
    const noise = (Math.random() + Math.random() + Math.random() - 1.5) * 0.06;
    const p = clamp(sol.p + noise, 0.05, 1);
    PORT.lock = -1;
    PORT.phase = 'roll'; PORT.aimSide = null;
    hudBot();
    const thr = doThrow('a', plan.u, sol.th + (Math.random() - 0.5) * 0.03, p, shot);
    // tempo de abertura da IA
    const r = Math.random();
    const aiAt = r < 0.45 ? 1.0 : r < 0.8 ? 1.0 + (Math.random() < 0.5 ? -1 : 1) * 0.33 : 0.3;
    const setAi = () => { if (P3.roll && P3.roll.side === 'a') P3.roll.aiAt = aiAt; else if (P3.on && PORT.phase === 'roll') setTimeout(setAi, 60); };
    setTimeout(setAi, 50);
    await thr;
  }

  /* ============ fim de partida ============ */
  function checkOver() {
    let w = null;
    if (PORT.caps.p.length >= 3) w = 'p';
    else if (PORT.caps.a.length >= 3) w = 'a';
    else if (!alive('a').length) w = 'p';
    else if (!alive('p').length) w = 'a';
    if (!w) return false;
    finishMatch(w);
    return true;
  }
  function finishMatch(w) {
    PORT.phase = 'over'; PORT.winner = w; PORT.turn = null;
    P3.camMode = 'over';
    const h = P3.hum[w];
    try { if (h && h.ctl) h.ctl.once('win'); } catch (e) {}
    sfx(w === 'p' ? 'win' : 'lose');
    hudAll(); hudTarget();
    banner(w === 'p' ? L('VITÓRIA!', 'VICTORY!') : L('DERROTA', 'DEFEAT'), 'big', w === 'p' ? '#7dffa8' : '#ff5c8a');
    setTimeout(() => {
      if (PORT.phase !== 'over') return;
      if (PORT.custom) {
        const C = PORT.custom;
        const txt = w === 'p' ? (C.winText || L('Você venceu o duelo.', 'You won the duel.')) : (C.loseText || L('Você perdeu este duelo.', 'You lost this duel.'));
        modal(`<div class="px-box over ${w}"><h3>${w === 'p' ? L('Vitória!', 'Victory!') : L('Derrota', 'Defeat')}</h3>
          <p>${L('Portais capturados', 'Portals captured')}: <b class="p">${PORT.caps.p.length}</b> × <b class="a">${PORT.caps.a.length}</b></p>
          <p>${esc(txt)}</p>
          <div class="row"><button class="btn pri" data-pxa="cdone">${L('Continuar', 'Continue')}</button></div></div>`);
        return;
      }
      modal(`<div class="px-box over ${w}"><h3>${w === 'p' ? L('Vitória!', 'Victory!') : L('Derrota', 'Defeat')}</h3>
        <p>${L('Portais capturados', 'Portals captured')}: <b class="p">${PORT.caps.p.length}</b> × <b class="a">${PORT.caps.a.length}</b></p>
        <p>${w === 'p' ? L('Você dominou o Campo de Portais.', 'You ruled the Portal Field.') : L('O rival dominou o campo desta vez.', 'The rival ruled the field this time.')}</p>
        <div class="row"><button class="btn pri" data-pxa="again">${L('Jogar de novo', 'Play again')}</button><button class="btn" data-pxa="newteam">${L('Trocar time', 'Change team')}</button><button class="btn" data-a="menu">Menu</button></div></div>`);
    }, 1800);
  }

  /* ============ ações de botões ============ */
  function onAction(a, v, el) {
    switch (a) {
      case 'pick': togglePick(v); break;
      case 'tocards':
        if (PORT.team.length !== 3) return;
        if (PORT.gatesSel.length !== 3) PORT.gatesSel = suggestGates(PORT.team);
        if (PORT.habsSel.length !== 3) PORT.habsSel = suggestHabs(PORT.team);
        PORT.phase = 'cards'; sfx('scan'); renderPortal(); break;
      case 'topick': PORT.phase = 'pick'; renderPortal(); break;
      case 'gsel': toggleSel(PORT.gatesSel, v); break;
      case 'hsel': toggleSel(PORT.habsSel, v); break;
      case 'gauto': PORT.gatesSel = suggestGates(PORT.team); sfx('click'); renderPortal(); break;
      case 'hauto': PORT.habsSel = suggestHabs(PORT.team); sfx('click'); renderPortal(); break;
      case 'start': startMatch().catch(e => console.warn('portal', e)); break;
      case 'gate': if (PORT.turn === 'p') enterGate(); break;
      case 'gcard': placeGateCard(+v); break;
      case 'ball': selBall(+v); break;
      case 'shot': cycleShot(+v); break;
      case 'act':
        if (PORT.phase === 'aim') startPower();
        else if (PORT.phase === 'power') release();
        else if (PORT.phase === 'roll') openPress();
        break;
      case 'hpick': if (P3.choiceRes) P3.choiceRes(v || null); break;
      case 'quit':
        if (PORT.phase === 'over') { leave(); break; }
        P3.quitOpen = true;
        P3.prevModal = $('#pxModal') && !$('#pxModal').hidden ? $('#pxModal').innerHTML : null;
        modal(`<div class="px-box"><h3>${L('Sair do Campo de Portais?', 'Leave the Portal Field?')}</h3><p>${L('A partida atual será perdida.', 'The current match will be lost.')}</p>
          <div class="row"><button class="btn pri" data-pxa="leave">${L('Sair', 'Leave')}</button><button class="btn" data-pxa="stay">${L('Continuar', 'Keep playing')}</button></div></div>`);
        break;
      case 'stay':
        P3.quitOpen = false;
        if (P3.prevModal) { modal(P3.prevModal); } else modal(null);
        P3.prevModal = null; break;
      case 'leave': leave(); break;
      case 'cdone': endCustom(PORT.winner === 'p' ? 'win' : 'lose'); break;
      case 'again': modal(null); p3dispose(); PORT.phase = 'cards'; startMatch(); break;
      case 'newteam': modal(null); p3dispose(); PORT.phase = 'pick'; renderPortal(); break;
    }
  }
  function endCustom(r, toMenu) {
    const C = PORT.custom; if (!C) return;
    PORT.custom = null;
    const caps = PORT.caps.p.length, capsA = PORT.caps.a.length;
    modal(null);
    p3dispose();
    PORT.phase = 'pick';
    const el = $('#s-portal'); if (el && !toMenu) el.hidden = true;
    try { C.res({ win: r === 'win', quit: r === 'quit', toMenu: !!toMenu, caps, capsA }); } catch (e) { console.warn('portal', e); }
  }
  /* Duelo da história: cfg = { team, gates, habs, aiTeam, aiGates?, aiHabs?, aiHero (null = selvagem), aiName,
     extra?, aiExtra?, aiScale?, bossIdx?, title?, winText?, loseText?, hero? } → Promise<{win, quit, toMenu, caps}> */
  function customMatch(cfg) {
    return new Promise(res => {
      if (PORT.custom) endCustom('quit');
      p3dispose();
      PORT.custom = Object.assign({}, cfg, { res });
      PORT.team = cfg.team.slice(0, 3);
      PORT.gatesSel = (cfg.gates && cfg.gates.length ? cfg.gates : suggestGates(PORT.team)).slice(0, 3);
      PORT.habsSel = (cfg.habs && cfg.habs.length ? cfg.habs : suggestHabs(PORT.team)).slice(0, 3);
      PORT.phase = 'load';
      const root = $('#pfRoot'); if (root) root.innerHTML = '';
      portalShow('portal');
      startMatch().catch(e => { console.warn('portal', e); endCustom('quit'); });
    });
  }
  function leave() {
    if (PORT.custom) { endCustom('quit'); return; }
    modal(null);
    p3dispose();
    PORT.phase = 'pick';
    try { if (DH().show) DH().show('menu'); else portalShow('menu'); } catch (e) { portalShow('menu'); }
  }
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-pxa]');
    if (!b || b.disabled) return;
    e.preventDefault(); e.stopPropagation();
    onAction(b.dataset.pxa, b.dataset.v, b);
  }, true);
  // botões do menu principal (data-a="portal") e saída para o menu enquanto a arena está aberta
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-a]');
    if (!b || b.disabled) return;
    if (b.dataset.a === 'portal') { e.stopImmediatePropagation(); e.preventDefault(); try { if (DH().closeModal) DH().closeModal(); } catch (er) {} openPortalMode(); }
    else if (b.dataset.a === 'menu' && PORT.custom) { endCustom('quit', true); }
    else if (b.dataset.a === 'menu' && $('#pxArena')) { p3dispose(); }
  }, true);

  /* ============ estilos ============ */
  function injectCSS() {
    if ($('#pxCSS')) return;
    const st = document.createElement('style'); st.id = 'pxCSS';
    st.textContent = `
body.px-live #tbar,body.px-live #tabbar{display:none!important}
body.px-live{padding:0!important;overflow:hidden}
.px-gp{font:700 14px "Chakra Petch",sans-serif;color:#ffd166}.px-gp small{font-size:10px;opacity:.7;color:#cfe}
.px-cards{max-width:1100px}
.px-team{display:flex;flex-wrap:wrap;gap:10px;margin:4px 0 12px}
.px-tm{display:flex;gap:10px;align-items:center;background:linear-gradient(160deg,#122a38,#0a1822);border:1px solid var(--line,#234);border-radius:14px;padding:8px 12px 8px 8px;flex:1 1 220px}
.px-tm img{width:56px;height:56px;border-radius:50%;object-fit:cover;border:2px solid #5ef0ff;background:#000}
.px-tm b{display:block;font:700 14px "Chakra Petch",sans-serif}.px-tm span{font:600 12px "Chakra Petch",sans-serif;color:#ffd166}
.px-mst{display:flex;flex-wrap:wrap;gap:2px 8px;margin-top:3px}.px-mst i{font:600 10px monospace;font-style:normal;color:#9ef;letter-spacing:-1px}.px-mst u{text-decoration:none;color:#cde;margin-right:3px;letter-spacing:0;font-family:"Chakra Petch",sans-serif}
.px-rules{background:rgba(10,30,44,.7);border:1px solid var(--line,#234);border-radius:14px;padding:10px 14px;margin-bottom:10px;font-size:13px;line-height:1.45}
.px-rules ol{margin:6px 0 0;padding-left:20px}
.btn.sm{padding:3px 10px;font-size:12px;margin-left:8px;min-height:0}
.px-cgrid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px;margin-bottom:12px}
.px-cc{appearance:none;text-align:left;border-radius:12px;border:1px solid var(--cc);background:#0c1426;border:1px solid color-mix(in srgb,var(--cc) 45%,transparent);background:linear-gradient(160deg,color-mix(in srgb,var(--cc) 22%,#0c1426),#0a0f1e);color:#eaf6ff;padding:9px 10px;cursor:pointer;position:relative;transition:transform .12s,box-shadow .12s}
.px-cc:hover{transform:translateY(-2px)}
.px-cc.on{box-shadow:0 0 0 2px var(--cc),0 8px 22px color-mix(in srgb,var(--cc) 30%,transparent)}
.px-cc em{display:block;font:700 9px "Chakra Petch",sans-serif;letter-spacing:.12em;color:var(--cc);font-style:normal}
.px-cc b{display:block;font:700 13px/1.2 "Chakra Petch",sans-serif;margin:2px 0 3px}
.px-cc small{display:block;font-size:11px;line-height:1.3;opacity:.85}
.px-cc i{display:block;margin-top:5px;font:700 12px "Chakra Petch",sans-serif;font-style:normal;color:#ffd166}
.px-arena{position:fixed;inset:0;z-index:60;background:#cfd3f6;overflow:hidden;color:#eaf6ff;font-family:"Chakra Petch",sans-serif;user-select:none;-webkit-user-select:none}
.px-stage{position:absolute;inset:0;touch-action:none}
.px-canvas{width:100%!important;height:100%!important;display:block;touch-action:none}
.px-hud{position:absolute;inset:0;pointer-events:none}
.px-hud button,.px-hud .px-modal{pointer-events:auto}
.px-top{position:absolute;top:max(8px,env(safe-area-inset-top,0px));left:max(10px,env(safe-area-inset-left,0px));right:max(54px,env(safe-area-inset-right,0px));display:flex;justify-content:space-between;align-items:flex-start;gap:8px}
.px-pl{display:flex;align-items:center;gap:6px;filter:drop-shadow(0 3px 6px rgba(0,0,0,.35))}
.px-pl.a{flex-direction:row-reverse;text-align:right}
.px-av{width:54px;height:54px;clip-path:polygon(25% 0,100% 0,100% 75%,75% 100%,0 100%,0 25%);background:linear-gradient(135deg,#5ef0ff,#1a6aa0);padding:3px;flex:none}
.px-pl.a .px-av{background:linear-gradient(135deg,#ff5c8a,#8a1a40)}
.px-av img{width:100%;height:100%;object-fit:cover;clip-path:inherit;background:#123}
.px-pi{display:flex;flex-direction:column;gap:2px;background:linear-gradient(90deg,rgba(8,40,60,.85),rgba(8,40,60,.4));padding:4px 12px 4px 8px;clip-path:polygon(0 0,100% 0,92% 100%,0 100%)}
.px-pl.a .px-pi{background:linear-gradient(270deg,rgba(60,8,30,.85),rgba(60,8,30,.4));padding:4px 8px 4px 12px;clip-path:polygon(0 0,100% 0,100% 100%,8% 100%);align-items:flex-end}
.px-pi b{font:800 13px "Chakra Petch",sans-serif;letter-spacing:.06em;text-transform:uppercase}
.px-pi small{font-size:10px;opacity:.8}
.px-caps{display:flex;gap:4px}
.px-caps i{width:13px;height:17px;border:1.5px solid rgba(255,255,255,.55);border-radius:2px;transform:skewX(-12deg);background:rgba(0,0,0,.35)}
.px-caps i.on{background:var(--cc,#7dffa8);border-color:#fff;box-shadow:0 0 8px var(--cc,#7dffa8)}
.px-turn span{display:inline-block;font:800 12px "Chakra Petch",sans-serif;letter-spacing:.14em;padding:4px 12px;border-radius:4px;background:rgba(8,20,40,.7);border:1px solid #5ef0ff;color:#5ef0ff}
.px-turn span.a{border-color:#ff5c8a;color:#ff8aa8}
.px-quit{position:absolute;top:max(10px,env(safe-area-inset-top,0px));right:max(10px,env(safe-area-inset-right,0px));width:36px;height:36px;border-radius:50%;border:1px solid rgba(255,255,255,.4);background:rgba(10,20,40,.6);color:#fff;font-size:16px;cursor:pointer}
.px-msg{position:absolute;top:calc(max(8px,env(safe-area-inset-top,0px)) + 64px);left:50%;transform:translateX(-50%);max-width:min(640px,88vw);text-align:center;font:600 13px/1.35 "Chakra Petch",sans-serif;background:rgba(8,16,36,.72);border:1px solid rgba(94,240,255,.35);border-radius:10px;padding:6px 12px;text-shadow:0 1px 2px #000}
.px-tgt{position:absolute;right:max(10px,env(safe-area-inset-right,0px));top:calc(max(8px,env(safe-area-inset-top,0px)) + 104px);width:196px;background:linear-gradient(160deg,rgba(70,50,170,.9),rgba(30,24,80,.9));border:2px solid #b9a8ff;border-radius:6px;padding:7px 9px;box-shadow:0 8px 24px rgba(0,0,0,.35)}
.px-tgt.p{background:linear-gradient(160deg,rgba(20,110,140,.9),rgba(8,40,70,.9));border-color:#5ef0ff}
.px-tgt.only{width:180px;padding:5px}
.px-tg-h{display:flex;justify-content:space-between;align-items:center;font:800 13px "Chakra Petch",sans-serif;text-transform:uppercase}
.px-tg-h span{font-size:9px;letter-spacing:.1em;opacity:.8}
.px-tg-m{display:flex;align-items:center;justify-content:space-between;margin:3px 0 5px}
.px-tg-m img{width:44px;height:44px;border-radius:6px;object-fit:cover;background:#000;border:1px solid rgba(255,255,255,.4)}
.px-tg-m strong{font:900 30px/1 "Chakra Petch",sans-serif;font-style:italic;color:#fff;text-shadow:0 2px 0 #3a2a8a}
.px-tg-s{display:grid;grid-template-columns:72px 1fr 12px;align-items:center;gap:5px;font:600 10px "Chakra Petch",sans-serif;text-transform:uppercase;margin:2px 0}
.px-tg-s i{height:6px;background:rgba(0,0,0,.4);border-radius:3px;overflow:hidden}.px-tg-s u{display:block;height:100%;background:linear-gradient(90deg,#ffd166,#ff8a3a)}
.px-tg-s b{text-align:right}
.px-tg-x{font-size:10px;opacity:.85;margin-top:2px}
.px-tg-g{margin-top:5px;border-left:3px solid var(--cc,#9ef);background:rgba(0,0,0,.3);padding:3px 6px;border-radius:3px}
.px-tg-g b{display:block;font:700 11px "Chakra Petch",sans-serif;color:var(--cc,#fff)}.px-tg-g small{font-size:10px;opacity:.85}
.px-tg-g.q{border-color:#888}
.px-bot{position:absolute;left:0;right:0;bottom:max(18px,env(safe-area-inset-bottom,0px));display:flex;align-items:flex-end;justify-content:space-between;padding:0 max(10px,env(safe-area-inset-right,0px)) 0 max(10px,env(safe-area-inset-left,0px));gap:8px;transition:opacity .25s,transform .25s}
.px-bot.gating .px-mid,.px-bot.gating .px-right{visibility:hidden}
.px-bot.off{opacity:0;transform:translateY(20px);pointer-events:none}.px-bot.off *{pointer-events:none}
.px-left,.px-right{flex:0 0 auto;display:flex;flex-direction:column;align-items:center;gap:6px}
.px-mid{flex:1 1 auto;display:flex;flex-direction:column;align-items:center;gap:6px;min-width:0}
.px-gbtn{display:flex;align-items:center;gap:7px;padding:8px 12px 8px 9px;border:2px solid #5ef0ff;border-radius:10px;background:linear-gradient(180deg,rgba(20,120,150,.92),rgba(8,50,80,.92));color:#fff;cursor:pointer;font:800 13px "Chakra Petch",sans-serif;text-transform:uppercase;box-shadow:0 4px 0 rgba(0,40,60,.7)}
.px-gbtn:disabled{opacity:.45;cursor:default}
.px-gbtn.need{animation:pxPulse 1s infinite}.px-gbtn.on{border-color:#ffd166;background:linear-gradient(180deg,#8a6a10,#4a3808)}
.px-gbtn small{background:#fff;color:#0a3a5a;border-radius:9px;padding:0 6px;font-size:11px}
.px-gi{width:16px;height:21px;border-radius:2px;background:linear-gradient(135deg,#5ef0ff,#b98cff,#ff6fb1);border:1.5px solid #fff}
@keyframes pxPulse{50%{box-shadow:0 0 0 6px rgba(94,240,255,.35),0 4px 0 rgba(0,40,60,.7)}}
.px-tray{display:flex;gap:8px;padding:6px 10px;border-radius:40px;background:linear-gradient(180deg,rgba(40,48,60,.88),rgba(18,22,30,.9));border:2px solid rgba(94,240,255,.5);box-shadow:0 6px 18px rgba(0,0,0,.35)}
.px-ball{position:relative;width:58px;height:58px;border-radius:50%;border:3px solid rgba(255,255,255,.25);background:radial-gradient(circle at 35% 30%,#2a5a6a,#0a1a22);padding:0;cursor:pointer;transition:transform .12s,border-color .12s}
.px-ball span{position:absolute;inset:4px;border-radius:50%;overflow:hidden;box-shadow:inset 0 0 0 2px var(--ec)}
.px-ball img{width:100%;height:100%;object-fit:cover}
.px-ball b{position:absolute;left:50%;bottom:-8px;transform:translateX(-50%);font:800 11px "Chakra Petch",sans-serif;background:#0a1a28;border:1px solid var(--ec);border-radius:6px;padding:0 4px;color:#fff}
.px-ball kbd{position:absolute;top:-4px;left:-2px;font:700 9px monospace;background:#fff;color:#000;border-radius:4px;padding:0 3px}
.px-ball em{position:absolute;inset:0;display:grid;place-items:center;font:800 9px "Chakra Petch",sans-serif;font-style:normal;text-transform:uppercase;background:rgba(0,0,0,.55);border-radius:50%;text-align:center}
.px-ball.on{border-color:#5ef0ff;transform:translateY(-6px) scale(1.06);box-shadow:0 0 0 3px rgba(94,240,255,.35),0 0 18px #5ef0ff}
.px-ball.out{filter:grayscale(1);opacity:.5}.px-ball:disabled{cursor:default}
.px-shot{display:flex;align-items:center;gap:4px;background:rgba(8,20,36,.8);border:1px solid rgba(94,240,255,.4);border-radius:8px;padding:2px}
.px-shot button{width:28px;height:28px;border:0;background:rgba(94,240,255,.2);color:#fff;border-radius:6px;cursor:pointer}
.px-shot button:disabled{opacity:.4}
.px-shot span{min-width:150px;text-align:center;display:flex;flex-direction:column}
.px-shot b{font:800 13px "Chakra Petch",sans-serif;text-transform:uppercase;color:#5ef0ff}.px-shot small{font-size:9.5px;opacity:.8;line-height:1.1}
.px-gauge{width:126px;height:76px;position:relative;opacity:0;transition:opacity .2s}
.px-gauge.vis{opacity:1}
.px-gauge svg{width:100%;height:100%;overflow:visible}
.px-gauge .s{fill:none;stroke:rgba(30,60,70,.9);stroke-width:14}.px-gauge .s.f{stroke:#ff9a3a}
.px-gauge .z{fill:none;stroke:#7dffa8;stroke-width:18;opacity:.75}
.px-gauge .m{fill:none;stroke:rgba(255,200,80,.0);stroke-width:4}
.px-gauge .n{stroke:#fff;stroke-width:3;stroke-linecap:round}
.px-gauge span{position:absolute;left:0;right:0;bottom:-2px;text-align:center;font:800 12px "Chakra Petch",sans-serif;text-shadow:0 1px 3px #000}
.px-act{min-width:126px;padding:11px 14px;border-radius:12px;border:2px solid #fff;background:linear-gradient(180deg,#ff9a3a,#d2402a);color:#fff;font:900 16px "Chakra Petch",sans-serif;text-transform:uppercase;letter-spacing:.04em;cursor:pointer;box-shadow:0 5px 0 #7a200e,0 10px 20px rgba(0,0,0,.3)}
.px-act.hot{animation:pxHot .5s infinite alternate}
.px-act:disabled{opacity:.45;cursor:default;animation:none}
@keyframes pxHot{to{transform:scale(1.06);box-shadow:0 5px 0 #7a200e,0 0 24px #ffb04a}}
.px-keys{position:absolute;left:0;right:0;bottom:2px;text-align:center;font:600 10.5px "Chakra Petch",sans-serif;color:#fff;text-shadow:0 1px 2px #000;opacity:.85}
@media (hover:none){.px-keys{display:none}.px-ball kbd{display:none}}
.px-banner{position:absolute;left:0;right:0;top:34%;text-align:center;pointer-events:none;opacity:0}
.px-banner span{display:inline-block;font:italic 900 clamp(26px,5.6vw,60px)/1.05 "Chakra Petch",sans-serif;letter-spacing:.03em;color:#fff;-webkit-text-stroke:2px var(--bc,#2b8cff);paint-order:stroke fill;text-shadow:0 0 18px var(--bc,#2b8cff),0 4px 0 rgba(0,0,0,.35);padding:0 20px}
.px-banner.on{animation:pxBan 1.4s ease forwards}
.px-banner.big.on{animation:pxBan 1.6s ease forwards}.px-banner.big span{font-size:clamp(34px,7.5vw,84px)}
.px-banner.ok span,.px-banner.bad span{font-size:clamp(20px,3.6vw,36px)}
.px-banner.ok,.px-banner.bad{top:58%}
@keyframes pxBan{0%{opacity:0;transform:translateX(-30%) skewX(-12deg)}12%{opacity:1;transform:none}80%{opacity:1;transform:translateX(2%)}100%{opacity:0;transform:translateX(30%) skewX(12deg)}}
.px-pop{position:absolute;inset:0;pointer-events:none}
.px-p{position:absolute;transform:translate(-50%,-50%);font:900 30px "Chakra Petch",sans-serif;font-style:italic;color:#7dffa8;-webkit-text-stroke:1.5px #063;paint-order:stroke fill;animation:pxPop 1.3s ease forwards}
.px-p.down{color:#ff6f8a;-webkit-text-stroke-color:#600}
@keyframes pxPop{0%{opacity:0;transform:translate(-50%,-20%) scale(.6)}15%{opacity:1;transform:translate(-50%,-60%) scale(1.15)}100%{opacity:0;transform:translate(-50%,-180%) scale(1)}}
.px-battle{position:absolute;left:0;right:0;top:calc(max(8px,env(safe-area-inset-top,0px)) + 100px);display:grid;grid-template-columns:1fr auto 1fr;align-items:center;gap:8px;padding:0 max(12px,3vw);pointer-events:none}
.px-bc{display:flex;align-items:center;gap:8px}
.px-bc.a{flex-direction:row-reverse;text-align:right}
.px-bi{display:flex;gap:3px}
.px-bi img{width:62px;height:76px;object-fit:cover;border-radius:4px;border:2px solid #5ef0ff;background:#0a1a28;box-shadow:0 6px 16px rgba(0,0,0,.4)}
.px-bc.a .px-bi img{border-color:#ff5c8a}
.px-bn b{display:block;font:800 12px "Chakra Petch",sans-serif;text-transform:uppercase;text-shadow:0 1px 2px #000}
.px-bn strong{display:block;font:900 40px/1 "Chakra Petch",sans-serif;font-style:italic;color:#fff;-webkit-text-stroke:2px #1a6aa0;paint-order:stroke fill;text-shadow:0 3px 0 rgba(0,0,0,.3);transition:color .2s}
.px-bc.a .px-bn strong{-webkit-text-stroke-color:#a0204a}
.px-bn strong.lead{color:#ffd166}
.px-vs{font:900 italic 26px "Chakra Petch",sans-serif;color:#ffd166;-webkit-text-stroke:1.5px #6a3a00;paint-order:stroke fill}
.px-bg{grid-column:1/-1;justify-self:center;text-align:center;background:rgba(8,16,36,.78);border:1px solid var(--cc);border-radius:8px;padding:3px 12px;transition:opacity .3s}
.px-bg b{display:block;font:800 12px "Chakra Petch",sans-serif;color:var(--cc)}.px-bg small{font-size:11px}
.px-bg.off{opacity:.45;text-decoration:line-through}
.px-bl{grid-column:1/-1;justify-self:center;display:flex;flex-direction:column;gap:2px;font-size:11px;text-align:center}
.px-bl div{background:rgba(8,16,36,.6);border-radius:6px;padding:2px 8px}
.px-modal{position:absolute;inset:0;display:grid;place-items:center;background:rgba(6,10,24,.45);padding:16px}
.px-modal.low{place-items:end center;background:transparent;padding-bottom:max(18px,env(safe-area-inset-bottom,0px));pointer-events:none}
.px-modal.low>*{pointer-events:auto}
.px-box{width:min(560px,94vw);background:linear-gradient(180deg,#14284a,#0a1428);border:1px solid rgba(94,240,255,.5);border-radius:16px;padding:16px;text-align:center;box-shadow:0 20px 50px rgba(0,0,0,.5)}
.px-box h3{margin:0 0 8px;font:800 22px "Chakra Petch",sans-serif;color:#5ef0ff}
.px-box .row{display:flex;flex-wrap:wrap;gap:8px;justify-content:center;margin-top:10px}
.px-box.over.p h3{color:#7dffa8;font-size:32px}.px-box.over.a h3{color:#ff6f8a;font-size:32px}
.px-box b.p,.px-bsum .p{color:#5ef0ff}.px-box b.a,.px-bsum .a{color:#ff8aa8}
.px-bsum{font:800 18px "Chakra Petch",sans-serif;margin:0 0 8px}
.px-hand{display:flex;flex-wrap:wrap;gap:8px;justify-content:center;margin-bottom:8px}
.px-hand .px-cc{width:160px}
.px-modal.low .px-box{background:linear-gradient(180deg,rgba(20,40,74,.94),rgba(10,20,40,.94));padding:10px 12px}
.px-modal.low .px-box h3{font-size:17px;margin-bottom:2px}
.px-modal.low .px-box .px-hand{background:none;border:0;padding:0;margin-bottom:6px}
.px-modal.low .px-hand{background:rgba(8,16,36,.82);border:1px solid rgba(255,209,102,.5);border-radius:14px;padding:10px;margin:0}
.px-x{align-self:center;padding:8px 14px;border-radius:10px;border:1px solid #fff;background:rgba(0,0,0,.4);color:#fff;cursor:pointer;font:700 13px "Chakra Petch",sans-serif}
@media (max-width:640px){
 .px-av{width:42px;height:42px}.px-pi b{font-size:11px}
 .px-tgt{width:150px;top:calc(max(8px,env(safe-area-inset-top,0px)) + 118px);padding:5px 7px}.px-tg-s{grid-template-columns:62px 1fr 10px;font-size:9px}.px-tg-m strong{font-size:24px}
 .px-ball{width:48px;height:48px}.px-shot span{min-width:104px}.px-shot small{display:none}
 .px-gbtn{padding:7px 8px;font-size:11px}.px-gbtn b{max-width:62px;line-height:1.05}
 .px-act{min-width:96px;font-size:14px;padding:10px}.px-gauge{width:98px;height:60px}
 .px-bot{flex-wrap:wrap;gap:6px}.px-mid{order:-1;flex-basis:100%}
 .px-bi img{width:44px;height:54px}.px-bn strong{font-size:30px}.px-bn b{font-size:10px}
 .px-msg{font-size:12px;top:calc(max(8px,env(safe-area-inset-top,0px)) + 52px)}
 .px-battle{top:calc(max(8px,env(safe-area-inset-top,0px)) + 96px)}
 .px-hand .px-cc{width:140px}
}
@media (max-height:520px){.px-tgt{top:60px;transform:scale(.85);transform-origin:top right}.px-battle{top:56px}.px-msg{top:54px}.px-banner{top:28%}}
`;
    document.head.appendChild(st);
  }

  /* ============ integração com o jogo ============ */
  function patchGame() {
    const dh = DH();
    if (!dh.show || dh._portalPatched) return;
    const orig = dh.show;
    dh.show = function (scr) {
      if (scr === 'portal') { portalShow('portal'); return; }
      if (PORT.custom) endCustom('quit', true);
      p3dispose();
      const p = $('#s-portal'); if (p) p.hidden = true;
      return orig.apply(this, arguments);
    };
    dh.openPortalMode = openPortalMode;
    dh.PORT = PORT;
    dh._portalPatched = true;
  }
  (function waitBoot() { if (window.__DH && window.__DH.show) { patchGame(); return; } setTimeout(waitBoot, 50); })();
  window.__PORTAL = { open: openPortalMode, render: renderPortal, custom: customMatch, PORT, P3, solve, simulate, kin, SHOTS, GATES, HABS, totals, onAction, gPow, gateName, habName, gateText, habText, gateColor, habColor, ELC };
})();
