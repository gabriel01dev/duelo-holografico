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
  const ELC = { fogo: '#ff5a36', agua: '#3b9dff', ar: '#d8f6ff', terra: '#d0954f', luz: '#fff1a6', trevas: '#9b6bff' };
  const ELN = { fogo: ['Fogo', 'Fire'], agua: ['Água', 'Water'], ar: ['Ar', 'Air'], terra: ['Terra', 'Earth'], luz: ['Luz', 'Light'], trevas: ['Trevas', 'Dusk'] };
  const ELS = ['fogo', 'agua', 'ar', 'terra', 'luz', 'trevas'];
  /* 6 atributos: Luz e Trevas entram como segundo atributo de algumas criaturas */
  const EL_X = { c5: 'trevas', c6: 'trevas', c7: 'trevas', c8: 'trevas', c2: 'luz', c9: 'luz', c13: 'luz', c15: 'luz' };
  const els = cid => { const e = ((CARD()[cid] || {}).el || []).slice(); if (EL_X[cid] && !e.includes(EL_X[cid])) e.push(EL_X[cid]); return e; };
  const ELSVG = {
    fogo: '<path d="M12 2c1.2 4 6.5 6 6.5 12a6.5 6.5 0 0 1-13 0c0-3 1.8-5.2 3.2-6.4 0 2.2 1 3.4 2.3 3.6C10.6 8 10 5 12 2z" fill="currentColor"/>',
    agua: '<path d="M12 2.5c3 4.6 7 8.6 7 12.7a7 7 0 0 1-14 0c0-4.1 4-8.1 7-12.7z" fill="currentColor"/>',
    ar: '<path d="M3 8.5c3.5-2.6 7 2.6 11 0 2-1.3 4-1.3 6.5 0M3 13c3.5-2.6 7 2.6 11 0 2-1.3 4-1.3 6.5 0M3 17.5c3.5-2.6 7 2.6 11 0" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/>',
    terra: '<path d="M1.5 20.5 8.5 7l4.2 6.2L16 9l6.5 11.5z" fill="currentColor"/>',
    luz: '<path d="M12 1.5l2.2 6.3 6.3 2.2-6.3 2.2L12 18.5l-2.2-6.3L3.5 10l6.3-2.2zM19 16l.9 2.6 2.6.9-2.6.9L19 23l-.9-2.6-2.6-.9 2.6-.9z" fill="currentColor"/>',
    trevas: '<path d="M15.5 2.5a9.5 9.5 0 1 0 6 16.8A8 8 0 0 1 15.5 2.5z" fill="currentColor"/>',
  };
  const elSvg = (e, cls) => `<svg class="${cls || 'px-eli'}" viewBox="0 0 24 24" aria-hidden="true">${ELSVG[e] || ''}</svg>`;
  const elChips = (cid, full) => els(cid).map(e => `<span class="px-elc" style="--ec:${ELC[e] || '#fff'}">${elSvg(e)}${full ? `<b>${esc(elN(e))}</b>` : ''}</span>`).join('');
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
  /* Bônus por atributo de cada portal (fogo, água, ar, terra, luz, trevas) */
  const GB = {
    l1: [20, 60, 10, 100, 40, 30], l2: [100, 0, 50, 40, 30, 60], l3: [10, 100, 40, 30, 60, 20], l4: [50, 30, 100, 10, 60, 20],
    l5: [30, 20, 10, 40, 0, 80], l6: [60, 0, 40, 50, 50, 10], l7: [10, 50, 30, 60, 40, 0], l8: [0, 70, 20, 30, 10, 50],
    l9: [40, 40, 40, 40, 80, 40], l10: [30, 30, 60, 30, 50, 40], l11: [40, 40, 40, 40, 40, 90], l12: [60, 20, 40, 50, 30, 30],
  };
  for (const id in GB) GATES[id].b = Object.fromEntries(ELS.map((e, i) => [e, GB[id][i]]));
  /* Nível do portal: Bronze (afinidade), Prata (tribo) e Ouro (efeito especial). O deck leva 1 de cada */
  const TIERS = ['bronze', 'prata', 'ouro'];
  const TIERN = { bronze: ['Bronze', 'Bronze'], prata: ['Prata', 'Silver'], ouro: ['Ouro', 'Gold'] };
  const TIERC = { bronze: '#e0915a', prata: '#cfe3f2', ouro: '#ffd166' };
  const gTier = id => { const n = +String(id).slice(1); return n <= 4 ? 'bronze' : n <= 8 ? 'prata' : 'ouro'; };
  const tierN = t => L(...(TIERN[t] || [t, t]));
  /* bônus de atributo: vale o melhor atributo da criatura */
  const elBon = (gid, cid) => { const G = GATES[gid]; if (!G || !G.b) return 0; let v = 0; for (const e of els(cid)) v = Math.max(v, G.b[e] || 0); return v; };
  const gateTab = (id, small) => { const G = GATES[id]; if (!G || !G.b) return ''; return `<span class="px-gtab${small ? ' sm' : ''}">${ELS.map(e => `<i style="--ec:${ELC[e]}" class="${G.b[e] >= 80 ? 'hi' : G.b[e] ? '' : 'z'}">${elSvg(e)}${G.b[e]}</i>`).join('')}</span>`; };
  const gateName = id => (EN() ? GATES[id].en : (CARD()[id] && CARD()[id].n) || id);
  function gateText(id) {
    const g = GATES[id]; if (!g) return '';
    if (g.fx === 'el') return L('Afinidade com ' + elN(g.el) + ' (+' + g.b[g.el] + ')', elN(g.el) + ' affinity (+' + g.b[g.el] + ')');
    if (g.fx === 'tr') return L(trN(g.tr) + ' +' + g.v, trN(g.tr) + ' +' + g.v);
    if (g.fx === 'swap') return L('Troca o Poder das duas criaturas', 'Swaps both creatures\' Power');
    if (g.fx === 'owner') return L('Dono do portal +' + g.v, 'Portal owner +' + g.v);
    if (g.fx === 'silence') return L('Ninguém usa habilidades aqui', 'No abilities can be used here');
    if (g.fx === 'under') return L('Quem tem menos Poder base +' + g.v, 'Lower base Power +' + g.v);
    return '';
  }
  function gateShort(id) {
    const g = GATES[id]; if (!g) return '';
    if (g.fx === 'el') return elN(g.el) + ' +' + g.b[g.el];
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

  /* Habilidades: uso único; voltam quando as esferas usadas são recarregadas */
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
    x1: { en: 'Solar Flare', pt: 'Clarão Solar', fx: 'elb', el: 'luz' },
    x2: { en: 'Eclipse Fang', pt: 'Presa do Eclipse', fx: 'elb', el: 'trevas' },
    x3: { en: 'Frost Chains', pt: 'Correntes de Gelo', fx: 'sap' },
  };
  /* Cor da habilidade: Vermelha (fortalece a sua), Azul (enfraquece a rival), Verde (controle). O deck leva 1 de cada */
  const HCOLS = ['verm', 'azul', 'verde'];
  const HCN = { verm: ['Vermelha', 'Red'], azul: ['Azul', 'Blue'], verde: ['Verde', 'Green'] };
  const HCC = { verm: '#ff5a5a', azul: '#4aa8ff', verde: '#5ee08f' };
  const hCor = id => { const f = (HABS[id] || {}).fx; return f === 'elb' || f === 'charge' ? 'verm' : f === 'deb' || f === 'drain' || f === 'sap' ? 'azul' : 'verde'; };
  const hcN = c => L(...(HCN[c] || [c, c]));
  const habName = id => (EN() ? HABS[id].en : (CARD()[id] && CARD()[id].n) || HABS[id].pt || id);
  function habText(id) {
    const h = HABS[id]; if (!h) return '';
    if (h.fx === 'elb') return L('+100 se a criatura for de ' + elN(h.el) + ' (senão +40)', '+100 if the creature is ' + elN(h.el) + ' (else +40)');
    if (h.fx === 'deb') return L('Rival −100', 'Rival −100');
    if (h.fx === 'drain') return L('Rouba 60 de Poder do rival', 'Steals 60 Power from the rival');
    if (h.fx === 'charge') return L('+60, ou +120 se foi você quem arremessou', '+60, or +120 if you threw last');
    if (h.fx === 'cancel') return L('Anula a habilidade do rival (sem ela: rival −50)', 'Cancels the rival\'s ability (if none: rival −50)');
    if (h.fx === 'nogate') return L('Anula o efeito do portal e +30', 'Cancels the portal effect and +30');
    if (h.fx === 'swap') return L('Troca o Poder atual das duas criaturas', 'Swaps both creatures\' current Power');
    if (h.fx === 'sap') return L('O rival perde o bônus do portal e −40', 'The rival loses its portal bonus and −40');
    return '';
  }
  const habColor = id => { const h = HABS[id] || {}; return h.fx === 'elb' ? ELC[h.el] : { deb: '#ff6f8a', drain: '#b98cff', charge: '#ffb547', cancel: '#9aa7ff', nogate: '#7dffd6', swap: '#ffd166', sap: '#8fe3ff' }[h.fx] || '#9ef'; };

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
  const BASE_DEC = 5.0, DMAX = 24, CURV = 3.0;
  const MAG_V = 2.1, MAG_W = 7, STEER = 2.1, SPIN = 0.8;
  const CLOCK = 15; // segundos para arremessar // atração do portal e efeito na esfera
  const CARD_H = 1.4, CARD_W = 1.8;          // tamanho máximo da criatura em cima da carta
  const HELD_S = 0.6;                         // tamanho da esfera na mão do duelista
  const GEM_V = 10, GEM_MAX = 6;              // esferas de Poder espalhadas pelo campo
  // Dragão Titã: arco na grade esquerda; a esfera sobe nas costas dele e volta pela cabeça
  const TIT = { gz: 0, gw: 1.3, L: { x: -6.4, z: -6.6 }, aim: { x: -(WALL - 0.55), z: 0, ride: true }, RT: 1.3, dur: 3.3, jump: GEM_V * 2 };
  const titF = u => { const s = Math.min(1, Math.max(0, u / 0.3)); return 0.35 + 0.65 * s * s * (3 - 2 * s); };
  // saída: a cabeça joga a esfera na direção do portal mais perto, com a força certa para parar nele
  function titanExit(b) {
    const L = TIT.L;
    let best = -1, bd = 1e9;
    for (const i of fieldSlots()) { const d = Math.hypot(SLOTS[i].x - L.x, SLOTS[i].z - L.z); if (d < bd) { bd = d; best = i; } }
    const T = best >= 0 ? SLOTS[best] : { x: 0, z: 0 };
    const d = Math.max(0.5, Math.hypot(T.x - L.x, T.z - L.z));
    const k = Object.assign({}, b.k, { curve: 0 });
    const v = Math.sqrt(2 * k.dec * d);
    b.k = k; b.x = L.x; b.z = L.z; b.vx = (T.x - L.x) / d * v; b.vz = (T.z - L.z) / d * v;
    b.rode = true; b.rideHit = 1;
  }
  const GEM_SPOTS = [[-2.05, -2.1], [2.05, -2.1], [-2.05, 2.1], [2.05, 2.1], [-2.05, 0], [2.05, 0], [0, -2.1], [0, 2.1], [-6.4, 0], [6.4, 0],
    [-6.4, -4.2], [6.4, -4.2], [-6.4, 4.2], [6.4, 4.2], [-4.6, 7.4], [4.9, -7.4], [0, 6.5], [0, -6.5], [-2.05, 4.6], [2.05, -4.6]];
  // rampas de salto: a esfera rápida que passa pela crista voa por cima das criaturas (vale nos dois sentidos)
  const RAMP_H = 0.38, JUMP_MIN = 3.0, JUMP_V = 15;
  const RAMPS = [{ x: -1.45, z: 7.0, a: 0 }, { x: 1.05, z: 7.0, a: 0 }, { x: 1.45, z: -7.0, a: 0 }, { x: -1.05, z: -7.0, a: 0 }]
    .map(r => Object.assign(r, { dx: Math.sin(r.a), dz: Math.cos(r.a), w: 0.5, l: 0.7 }));
  // anéis turbo nas laterais: aceleram a esfera e dão um pouco de Poder
  const TURBO_DV = 4.2, TURBO_V = 5;
  const TURBOS = [{ x: 7.9, z: 0.6, a: 0 }, { x: -7.9, z: -0.6, a: 0 }]
    .map(r => Object.assign(r, { dx: Math.sin(r.a), dz: Math.cos(r.a), w: 1.15, l: 0.6 }));
  // v48: pilares de ricochete (simétricos para o online): rebatem a esfera com força e dão Poder
  const BUMP_V = 5;
  const BUMPS = [{ x: 6.6, z: 5.6 }, { x: -6.6, z: -5.6 }, { x: -6.6, z: 5.6 }, { x: 6.6, z: -5.6 }].map(b => Object.assign(b, { r: 0.55 }));
  // batida direta numa criatura rival: tira Poder (vida), mas a esfera perde o bônus de abertura
  const HIT_MAX = 120;
  function rampH(x, z) {
    for (const R of RAMPS) {
      const ox = x - R.x, oz = z - R.z, u = ox * R.dx + oz * R.dz, v = ox * R.dz - oz * R.dx;
      if (Math.abs(v) < R.w && Math.abs(u) < R.l) { const q = u / R.l; return RAMP_H * (1 - q * q); }
    }
    return 0;
  }
  // altura da esfera (y do chão até o centro, sem o raio) no estado físico
  function ballLift(b) {
    if (b.air > 0) { const q = 1 - b.air / b.airT; return RAMP_H * (1 - q) + 4 * b.airH * q * (1 - q); }
    return rampH(b.x, b.z);
  }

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
    fx: [], fxTex: null, big: null, sup: null, shk: null, hs: 0, ghost: null, dragSteer: 0,
    held: null, aiHold: null, thr: null, gems: [], deco: [], btnSteer: 0, hint: 0,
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
    for (const s of ['p', 'a']) for (const u of PORT.units[s]) if (u.state === 'field' && u.pos) o.push({ x: u.pos.x, z: u.pos.z, r: 0.55 * (u.scale || 1), u });
    return o;
  }
  function stepBall(b, dt, obs) {
    let sp = Math.hypot(b.vx, b.vz);
    if (sp < 0.04) { b.vx = b.vz = 0; b.stop = true; return; }
    if (b.k.curve) {
      const w = Math.min(3.6, CURV / Math.max(sp, 0.45)) * b.k.curve * dt;
      const c = Math.cos(w), s = Math.sin(w);
      const vx = b.vx * c - b.vz * s, vz = b.vx * s + b.vz * c;
      b.vx = vx; b.vz = vz;
    }
    if (b.steer) {
      const w = b.steer * dt, c = Math.cos(w), s = Math.sin(w);
      const vx = b.vx * c - b.vz * s, vz = b.vx * s + b.vz * c;
      b.vx = vx; b.vz = vz;
    }
    const air = b.air > 0;
    // atração do portal: esfera lenta em cima de uma carta é puxada para o centro dela
    if (sp < MAG_V && !air) {
      const si = slotAt(b.x, b.z, 0);
      if (si >= 0) {
        const S = SLOTS[si], tx = S.x - b.x, tz = S.z - b.z;
        if (tx * tx + tz * tz > 0.01) {
          const cur = Math.atan2(b.vx, b.vz), want = Math.atan2(tx, tz);
          const na = cur + clamp(wrapA(want - cur), -1, 1) * MAG_W * (1 - sp / MAG_V) * dt;
          b.vx = Math.sin(na) * sp; b.vz = Math.cos(na) * sp;
        }
      }
    }
    const ns = Math.max(0, sp - b.k.dec * (air ? 0.15 : 1) * dt);
    b.vx *= ns / sp; b.vz *= ns / sp;
    b.x += b.vx * dt; b.z += b.vz * dt;
    if (air) {
      b.air -= dt;
      if (b.air <= 0) { b.air = 0; (b.ev || (b.ev = [])).push({ t: 'land', h: b.airH }); }
    } else if (ns > 0.3) {
      // rampas: cruzar a crista com velocidade lança a esfera
      for (let i = 0; i < RAMPS.length; i++) {
        const R = RAMPS[i], ox = b.x - R.x, oz = b.z - R.z, u1 = ox * R.dx + oz * R.dz, v1 = ox * R.dz - oz * R.dx;
        if (Math.abs(v1) > R.w || Math.abs(u1) > R.l) continue;
        const vu = b.vx * R.dx + b.vz * R.dz, u0 = u1 - vu * dt;
        if ((u0 < 0) === (u1 < 0) || ns < JUMP_MIN || Math.abs(vu) < 0.5 * ns) continue;
        b.airT = b.air = clamp(0.2 + ns * 0.055, 0.4, 0.9); b.airH = 0.35 + ns * 0.1;
        b.jumps = (b.jumps || 0) + 1;
        const first = !((b.jb || 0) & (1 << i)); b.jb = (b.jb || 0) | (1 << i);
        (b.ev || (b.ev = [])).push({ t: 'jump', i, first });
        break;
      }
      // anéis turbo: aceleram uma vez por arremesso
      for (let i = 0; i < TURBOS.length; i++) {
        const R = TURBOS[i]; if ((b.tb || 0) & (1 << i)) continue;
        const ox = b.x - R.x, oz = b.z - R.z, u1 = ox * R.dx + oz * R.dz, v1 = ox * R.dz - oz * R.dx;
        if (Math.abs(v1) > R.w || Math.abs(u1) > R.l) continue;
        const vu = b.vx * R.dx + b.vz * R.dz, u0 = u1 - vu * dt;
        if ((u0 < 0) === (u1 < 0)) continue;
        const s2 = Math.min(ns + TURBO_DV, b.k.vmax * 1.1);
        b.vx *= s2 / ns; b.vz *= s2 / ns;
        b.tb = (b.tb || 0) | (1 << i); b.turbos = (b.turbos || 0) + 1;
        (b.ev || (b.ev = [])).push({ t: 'turbo', i });
      }
    }
    if (!air) for (let i = 0; i < BUMPS.length; i++) {
      const B = BUMPS[i], dx = b.x - B.x, dz = b.z - B.z, d = Math.hypot(dx, dz), rr = B.r + BR;
      if (d >= rr || d < 1e-4) continue;
      const nx = dx / d, nz = dz / d, vn = b.vx * nx + b.vz * nz;
      b.x = B.x + nx * rr; b.z = B.z + nz * rr;
      if (vn >= 0) continue;
      b.vx -= 2 * vn * nx; b.vz -= 2 * vn * nz;
      const s0 = Math.hypot(b.vx, b.vz) || 1, s2 = Math.min(Math.max(s0 * 1.08, s0 + 1.6), b.k.vmax);
      b.vx *= s2 / s0; b.vz *= s2 / s0;
      const first = !((b.bb || 0) & (1 << i)); b.bb = (b.bb || 0) | (1 << i);
      (b.ev || (b.ev = [])).push({ t: 'bump', i, first });
    }
    const r = Math.hypot(b.x, b.z);
    if (!air && !b.rode && !b.noRide && r > WALL - 0.08 && b.x * (TIT.sg || 1) < 0 && Math.abs(b.z - TIT.gz) < TIT.gw && sp > 0.5) { titanExit(b); return; }
    if (r > WALL) {
      const nx = b.x / r, nz = b.z / r, d = b.vx * nx + b.vz * nz;
      if (d > 0) { b.vx -= 2 * d * nx; b.vz -= 2 * d * nz; b.vx *= 0.55; b.vz *= 0.55; b.hit = (b.hit || 0) + 1; }
      b.x = nx * WALL; b.z = nz * WALL;
    }
    if (obs && !air) for (const o of obs) {
      const dx = b.x - o.x, dz = b.z - o.z, d = Math.hypot(dx, dz), mn = o.r + BR;
      if (d < mn && d > 1e-4) {
        const nx = dx / d, nz = dz / d;
        b.x = o.x + nx * mn; b.z = o.z + nz * mn;
        const vn = b.vx * nx + b.vz * nz;
        if (vn < 0) {
          // batida direta numa criatura do rival
          if (o.u && b.side && o.u.side !== b.side && -vn > 1.0 && !(b.hitU || []).some(h => h.u === o.u)) {
            (b.hitU || (b.hitU = [])).push({ u: o.u, v: -vn });
            (b.ev || (b.ev = [])).push({ t: 'hit', u: o.u, v: -vn });
          }
          b.vx -= (1 + b.k.bounce) * vn * nx; b.vz -= (1 + b.k.bounce) * vn * nz; b.vx *= 0.85; b.vz *= 0.85; b.hit = (b.hit || 0) + 1;
        }
      }
    }
  }
  function mkBallState(k, start, th, v) { return { x: start.x, z: start.z, vx: Math.sin(th) * v, vz: Math.cos(th) * v, k, stop: false, air: 0, side: start === START.a ? 'a' : start === START.p ? 'p' : null }; }
  function simulate(k, start, th, v, obs, pts, noRide) {
    const b = mkBallState(k, start, th, v);
    b.noRide = !!noRide;
    for (let i = 0; i < 1400 && !b.stop; i++) {
      stepBall(b, 1 / 90, obs);
      if (b.ev) b.ev.length = 0;
      if (pts && (i % 4 === 0 || b.air > 0) && !b.rode) pts.push(b.x, ballLift(b), b.z);
    }
    if (pts && !b.rode) pts.push(b.x, ballLift(b), b.z);
    return b;
  }
  function solve(cid, shot, start, target) {
    const k = kin(cid, shot);
    const ta = Math.atan2(target.x - start.x, target.z - start.z);
    const dist = Math.hypot(target.x - start.x, target.z - start.z);
    let th = ta - (k.curve ? k.curve * 0.35 : 0), v = Math.sqrt(2 * k.dec * dist);
    // ajuste iterativo (curva, atração dos portais e paredes)
    for (let i = 0, n = k.curve ? 12 : 4; i < n; i++) {
      const e = simulate(k, start, th, v, null, null, true);
      const ea = Math.atan2(e.x - start.x, e.z - start.z);
      th += wrapA(ta - ea) * 0.9;
      const de = Math.hypot(e.x - start.x, e.z - start.z);
      v *= Math.pow(dist / Math.max(0.2, de), 0.6);
    }
    if (target.ride) v = Math.sqrt(v * v + 3.4 * 3.4); // chega no arco do Titã ainda com força
    return { th, p: clamp(v / k.vmax, 0.05, 1), k };
  }

  /* ============ regras ============ */
  const other = s => (s === 'p' ? 'a' : 'p');
  const tray = s => PORT.units[s].filter(u => u.state === 'tray');
  const alive = s => PORT.units[s].filter(u => u.state !== 'out');
  const onSlot = (slot, s) => PORT.units[s].filter(u => u.state === 'field' && u.slot === slot);
  const fieldSlots = () => PORT.field.map((f, i) => (f ? i : -1)).filter(i => i >= 0);
  const emptySlots = () => PORT.field.map((f, i) => (f ? -1 : i)).filter(i => i >= 0);
  const uG = u => Math.max(1, gPow(u.cid) + (u.bonus || 0) + (u.extra || 0) - (u.dmg || 0));
  const uMax = u => gPow(u.cid) + (u.bonus || 0) + (u.extra || 0);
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
      for (const s of ['p', 'a']) for (const u of B.u[s]) gl[s] += elBon(B.gate.gid, u.cid);
      if (G.fx === 'tr') for (const s of ['p', 'a']) for (const u of B.u[s]) if (CARD()[u.cid].tr === G.tr) gl[s] += G.v;
      if (G.fx === 'owner') gl[B.gate.owner] += G.v;
      if (G.fx === 'under') { if (base.p < base.a) gl.p += G.v; else if (base.a < base.p) gl.a += G.v; }
      g.p += gl.p; g.a += gl.a;
      if (G.fx === 'swap') { const t = g.p; g.p = g.a; g.a = t; }
    }
    const pg = { ...g };
    for (const a of acts) {
      if (a.x) continue;
      const h = HABS[a.id], s = a.s, o = other(s);
      if (h.fx === 'elb') g[s] += B.u[s].some(u => els(u.cid).includes(h.el)) ? 100 : 40;
      else if (h.fx === 'sap') { g[o] -= (gateOff ? 0 : gl[o]) + 40; gl[o] = 0; }
      else if (h.fx === 'deb') g[o] -= h.v;
      else if (h.fx === 'drain') { g[s] += h.v; g[o] -= h.v; }
      else if (h.fx === 'charge') g[s] += B.att === s ? 120 : 60;
      else if (h.fx === 'cancel') { if (a.fb) g[o] -= 50; }
      else if (h.fx === 'nogate') g[s] += 30;
      else if (h.fx === 'swap') { const t = g.p; g.p = g.a; g.a = t; }
      g.p = Math.max(0, g.p); g.a = Math.max(0, g.a);
    }
    g.p = Math.max(0, g.p); g.a = Math.max(0, g.a);
    return { g, gl, gateOff, pg };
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
    const ids = ['menu', 'online', 'col', 'pass', 'tower', 'shop', 'portal', 'story'];
    for (const id of ids) { const el = $('#s-' + id); if (el) el.hidden = id !== scr; }
    try { document.body.dataset.scr = scr; if (DH().S) DH().S.screen = scr; } catch (e) {}
    window.scrollTo(0, 0);
    // a vitrine 3D do lobby para de renderizar fora do menu (antes ela continuava ligada atrás da arena)
    if (scr !== 'menu') { try { if (DH().msClose) DH().msClose(); } catch (e) {} }
    if (scr === 'portal') { try { if (DH().music) DH().music('board'); } catch (e) {} renderPortal(); } else { p3dispose(); pvDispose(); }
  }

  function suggestGates(team) {
    const sc = {};
    for (const id of Object.keys(GATES)) {
      const g = GATES[id]; let v = 0;
      for (const cid of team) {
        const c = CARD()[cid]; if (!c) continue;
        v += elBon(id, cid) / 40;
        if (g.fx === 'tr' && c.tr === g.tr) v += 2.5;
      }
      if (g.fx === 'owner') v += 2.5;
      if (g.fx === 'under') v += 1;
      sc[id] = v + Math.random() * 0.8;
    }
    return TIERS.map(t => Object.keys(sc).filter(id => gTier(id) === t).sort((a, b) => sc[b] - sc[a])[0]);
  }
  function suggestHabs(team) {
    const sc = {};
    for (const id of Object.keys(HABS)) {
      const h = HABS[id]; let v = 1;
      if (h.fx === 'elb') v = team.some(cid => els(cid).includes(h.el)) ? 3.2 : 0.2;
      if (h.fx === 'deb') v = 2.6; if (h.fx === 'drain') v = 2.4; if (h.fx === 'charge') v = 2.2; if (h.fx === 'sap') v = 2.3;
      if (h.fx === 'cancel') v = 1.6; if (h.fx === 'swap') v = 1.2; if (h.fx === 'nogate') v = 1.4;
      sc[id] = v + Math.random() * 0.8;
    }
    return HCOLS.map(k => Object.keys(sc).filter(id => hCor(id) === k).sort((a, b) => sc[b] - sc[a])[0]);
  }
  /* deck válido: 1 portal de cada nível e 1 habilidade de cada cor (decks antigos são completados) */
  const fixGates = (l, team) => { const sg = suggestGates(team || PORT.team); return TIERS.map((t, i) => (l || []).find(id => GATES[id] && gTier(id) === t) || sg[i]); };
  const fixHabs = (l, team) => { const sh = suggestHabs(team || PORT.team); return HCOLS.map((k, i) => (l || []).find(id => HABS[id] && hCor(id) === k) || sh[i]); };

  const monImg = cid => PV.snap[cid] || kSrc(cid);
  const elCols = cid => { const e = els(cid); const a = ELC[e[0]] || '#5ef0ff'; return [a, ELC[e[1]] || a]; };
  function monChip(cid, on) {
    const c = CARD()[cid]; if (!c) return '';
    const [c1, c2] = elCols(cid);
    return `<button type="button" class="pv-card ${on ? 'on' : ''} ${PV.focus === cid ? 'fo' : ''}" data-pxa="focus" data-v="${cid}" style="--ec:${c1};--ec2:${c2}">
      <span class="pv-pic"><img data-pvs="${cid}" src="${monImg(cid)}" alt="" loading="lazy" onerror="this.src='${pSrc(cid)}'"></span>
      <span class="pv-els">${elChips(cid)}</span>
      <span class="pv-mn">${esc(c.n)}</span>
      <span class="px-gp">${gPow(cid)} <small>${L('Poder', 'Power')}</small></span>
      ${on ? `<i class="pv-chk">${PORT.team.indexOf(cid) + 1}</i>` : ''}
    </button>`;
  }
  function pvInfoHTML() {
    const cid = PV.focus, c = CARD()[cid];
    if (!c) return '';
    const st = bStats(cid), inT = PORT.team.includes(cid), full = PORT.team.length >= 3 && !inT;
    const tr = TRN[c.tr] ? L(...TRN[c.tr]) : '';
    return `<div class="pv-nm"><b>${esc(c.n)}</b>${tr ? `<small style="--tc:${TRC[c.tr] || '#cfdbe6'}">${esc(tr)}</small>` : ''}</div>
      <div class="pv-elrow">${elChips(cid, true)}</div>
      <div class="pv-pw"><strong>${gPow(cid)}</strong><span>${L('Poder', 'Power')}</span></div>
      <div class="pv-st">${Object.keys(STAT_N).map(k => `<div><span>${esc(L(...STAT_N[k]))}</span><i><u style="width:${st[k] * 20}%"></u></i></div>`).join('')}</div>
      <div class="pv-sup">★ ${esc(superName(cid))}</div>
      <button class="pv-add ${inT ? 'rm' : full ? 'full' : 'go'}" data-pxa="pick" data-v="${cid}">${inT ? L('Tirar do time', 'Remove') : full ? L('Time cheio', 'Team full') : L('+ Colocar no time', '+ Add to team')}</button>`;
  }
  function pvTeamHTML() {
    return [0, 1, 2].map(i => {
      const cid = PORT.team[i];
      if (!cid) return `<button class="pv-slot empty" disabled><i>${i + 1}</i></button>`;
      const [c1, c2] = elCols(cid);
      return `<button class="pv-slot ${PV.focus === cid ? 'fo' : ''}" data-pxa="focus" data-v="${cid}" style="--ec:${c1};--ec2:${c2}"><img data-pvs="${cid}" src="${monImg(cid)}" alt="" onerror="this.src='${pSrc(cid)}'"><span>${esc(CARD()[cid].n)}</span></button>`;
    }).join('');
  }

  function renderPortal() {
    const root = $('#pfRoot'); if (!root) return;
    injectCSS();
    if (PORT.phase !== 'pick') pvDispose();
    if (PORT.phase === 'pick') {
      if (!PV.focus || !CARD()[PV.focus]) PV.focus = PORT.team[0] || (CRI()[0] && CRI()[0].id);
      const ok3 = has3();
      root.innerHTML = `<div class="pf-pick pv-pick">
        <div class="bhead"><h2>${esc(modeInfo().t)}</h2><button class="btn" data-a="menu">Menu</button></div>
        <div class="pv-show ${ok3 ? '' : 'no3'}" style="--ec:${elCols(PV.focus)[0]};--ec2:${elCols(PV.focus)[1]}">
          <div class="pv-stage" id="pvStage">${ok3 ? `<div class="pv-load" id="pvLoad">${L('Carregando 3D…', 'Loading 3D…')}</div><div class="pv-hint">${L('⟲ arraste para girar', '⟲ drag to spin')}</div>` : `<img class="pv-flat" src="${kSrc(PV.focus)}" alt="">`}</div>
          <div class="pv-info" id="pvInfo">${pvInfoHTML()}</div>
        </div>
        <div class="pv-team" id="pvTeam">${pvTeamHTML()}</div>
        <p class="pf-lead">${L('Toque numa criatura para ver em 3D e coloque <b>3</b> no time. Na arena você joga Cartas Portal e arremessa as esferas até elas. Capture <b>3 portais</b> para vencer.',
          'Tap a creature to see it in 3D and add <b>3</b> to your team. In the arena you place Portal Cards and throw your spheres onto them. Capture <b>3 portals</b> to win.')}</p>
        <div class="pv-grid">${CRI().map(c => monChip(c.id, PORT.team.includes(c.id))).join('')}</div>
        <div class="pv-dock"><span>${L('Time', 'Team')} <b>${PORT.team.length}/3</b></span><button class="btn pri big" data-pxa="tocards" ${PORT.team.length === 3 ? '' : 'disabled'}>${L('Escolher cartas ▶', 'Choose cards ▶')}</button></div>
      </div>`;
      if (ok3) pvMount($('#pvStage'));
      return;
    }
    if (PORT.phase === 'cards') {
      const gt = TIERS.map(t => `<div class="px-tier" style="--tc:${TIERC[t]}"><h4><i></i>${L('Portal de ', '')}${esc(tierN(t))}${L('', ' Portal')} <small>${L('escolha 1', 'pick 1')}</small></h4><div class="px-cgrid">${Object.keys(GATES).filter(id => gTier(id) === t).map(id => `<button type="button" class="px-cc ${PORT.gatesSel.includes(id) ? 'on' : ''}" style="--cc:${gateColor(id)}" data-pxa="gsel" data-v="${id}">
          <em>${esc(tierN(t).toUpperCase())}</em><b>${esc(gateName(id))}</b><small>${esc(gateText(id))}</small>${gateTab(id, 1)}</button>`).join('')}</div></div>`).join('');
      const hb = HCOLS.map(k => `<div class="px-tier" style="--tc:${HCC[k]}"><h4><i></i>${L('Habilidade ', '')}${esc(hcN(k))}${L('', ' Ability')} <small>${L('escolha 1', 'pick 1')}</small></h4><div class="px-cgrid">${Object.keys(HABS).filter(id => hCor(id) === k).map(id => `<button type="button" class="px-cc hab ${PORT.habsSel.includes(id) ? 'on' : ''}" style="--cc:${habColor(id)}" data-pxa="hsel" data-v="${id}">
          <em>${esc(hcN(k).toUpperCase())}</em><b>${esc(habName(id))}</b><small>${esc(habText(id))}</small></button>`).join('')}</div></div>`).join('');
      const team = PORT.team.map(cid => {
        const st = bStats(cid);
        return `<div class="px-tm" style="--ec:${elCols(cid)[0]}"><img src="${monImg(cid)}" alt="" onerror="this.src='${pSrc(cid)}'"><div><b>${esc(CARD()[cid].n)}</b><span>${gPow(cid)} ${L('Poder', 'Power')}</span><span class="pv-els in">${elChips(cid, true)}</span>
          <div class="px-mst">${Object.keys(STAT_N).map(k => `<i title="${esc(L(...STAT_N[k]) + ': ' + L(...STAT_D[k]))}"><u>${esc(L(...STAT_N[k]).slice(0, 3))}</u>${'▮'.repeat(st[k])}${'▯'.repeat(5 - st[k])}</i>`).join('')}</div></div></div>`;
      }).join('');
      root.innerHTML = `<div class="pf-pick px-cards">
        <div class="bhead"><h2>${esc(modeInfo().t)}</h2><button class="btn" data-pxa="topick">${L('Voltar', 'Back')}</button><button class="btn" data-a="menu">Menu</button></div>
        <div class="px-team">${team}</div>
        <div class="px-rules">
          <b>${L('Como jogar', 'How to play')}</b>
          <ol>
            <li>${L('<b>Preparação:</b> com o campo vazio, os <b>dois</b> duelistas colocam uma Carta Portal. Depois, só quem está na vez pode colocar mais uma.', '<b>Set phase:</b> when the field is empty, <b>both</b> duelists place a Portal Card. After that, only the player whose turn it is may add one.')}</li>
            <li>${L('Mire, escolha a esfera e o tipo de arremesso, e pare o <b>medidor de força</b> na faixa verde.', 'Aim, choose a sphere and shot type, and stop the <b>power meter</b> in the green zone.')}</li>
            <li>${L('Quando o anel encolher até a esfera, toque para <b>abrir no tempo certo</b> (+Poder).', 'When the ring shrinks onto the sphere, tap to <b>open on time</b> (+Power).')}</li>
            <li>${L('Errou o portal? A esfera vai para os <b>usados</b> e a vez passa. Sozinha num portal, ela fica esperando. Duas suas no mesmo portal = <b>Captura Dupla</b> automática!', 'Missed? The sphere goes to the <b>used pile</b> and the turn passes. Alone on a portal it stays. Two of yours on one portal = automatic <b>Double Capture</b>!')}</li>
            <li>${L('Rivais no mesmo portal: ele se abre e dá o bônus do <b>atributo</b>. Vocês jogam habilidades em sequência até os dois passarem. <b>Total = Base + Portal + Habilidades</b>; empate fica com quem chegou primeiro. O vencedor captura o portal e as duas criaturas vão para os usados.', 'Rivals on one portal: it opens and grants its <b>attribute</b> bonus. You take turns playing abilities until both pass. <b>Total = Base + Portal + Abilities</b>; a tie goes to whoever landed first. The winner captures the portal and both creatures go to the used pile.')}</li>
            <li>${L('Quando as 3 esferas forem usadas, todas (e as habilidades) voltam para a mão. Capture <b>3 portais</b> para vencer.', 'When all 3 spheres are used, they (and your abilities) return to your hand. Capture <b>3 portals</b> to win.')}</li>
          </ol>
        </div>
        <div class="pf-sel">${L('Cartas Portal · Bronze, Prata e Ouro', 'Portal Cards · Bronze, Silver and Gold')}: <b>${PORT.gatesSel.length}/3</b> <button class="btn sm" data-pxa="gauto">${L('Sugerir', 'Suggest')}</button></div>
        ${gt}
        <div class="pf-sel">${L('Habilidades · Vermelha, Azul e Verde', 'Abilities · Red, Blue and Green')}: <b>${PORT.habsSel.length}/3</b> <button class="btn sm" data-pxa="hauto">${L('Sugerir', 'Suggest')}</button></div>
        ${hb}
        <div class="pf-sel">${L('Sua esfera', 'Your sphere')} <small class="px-mut">${L('(“Elemento” usa a cor do elemento de cada criatura)', '(“Element” uses each creature\'s element color)')}</small></div>
        ${ballHTML()}
        <div class="pv-dock"><span>${L('Cartas', 'Cards')} <b>${PORT.gatesSel.length + PORT.habsSel.length}/6</b></span><button class="btn pri big" data-pxa="start" ${PORT.gatesSel.length === 3 && PORT.habsSel.length === 3 ? '' : 'disabled'}>${modeInfo().b}</button></div>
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
    else if (PORT.team.length < 3) { PORT.team.push(cid); PV.burst = 1; }
    else { toast(L('Já escolheu 3 criaturas.', 'You already picked 3 creatures.')); sfx('deny'); return; }
    PV.focus = cid;
    sfx(i >= 0 ? 'click' : 'holo'); pvRefresh();
  }
  function pvFocus(cid) {
    if (!CARD()[cid]) return;
    if (PV.focus === cid && !PORT.team.includes(cid) && PORT.team.length < 3) { togglePick(cid); return; } // 2º toque = colocar no time
    PV.focus = cid; sfx('click'); pvRefresh();
  }
  // atualiza só as partes que mudam (mantém a rolagem e o canvas 3D)
  function pvRefresh() {
    if (PORT.phase !== 'pick' || !$('.pv-pick')) { renderPortal(); return; }
    const sh = $('.pv-show'); if (sh) { const [a, b] = elCols(PV.focus); sh.style.setProperty('--ec', a); sh.style.setProperty('--ec2', b); }
    const inf = $('#pvInfo'); if (inf) inf.innerHTML = pvInfoHTML();
    const tm = $('#pvTeam'); if (tm) tm.innerHTML = pvTeamHTML();
    for (const b of document.querySelectorAll('.pv-grid .pv-card')) {
      const cid = b.dataset.v; b.outerHTML = monChip(cid, PORT.team.includes(cid));
    }
    const dk = $('.pv-dock');
    if (dk) dk.innerHTML = `<span>${L('Time', 'Team')} <b>${PORT.team.length}/3</b></span><button class="btn pri big" data-pxa="tocards" ${PORT.team.length === 3 ? '' : 'disabled'}>${L('Escolher cartas ▶', 'Choose cards ▶')}</button>`;
    const fl = $('.pv-flat'); if (fl) fl.src = kSrc(PV.focus);
    pvShow(PV.focus);
  }

  /* ============ vitrine 3D da escolha de criaturas ============ */
  const PV = { r: null, sc: null, cam: null, host: null, view: null, ro: null, md: null, cid: null, focus: null, burst: 0, t: 0, rot: 0.5, vr: 0, drag: null, snap: {}, tok: 0, snapBusy: false, tex: [] };
  function pvTex(w, h, draw) {
    const T = window.THREE, c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h);
    const t = new T.CanvasTexture(c); PV.tex.push(t); return t;
  }
  function pvMount(host) {
    if (!host || !has3()) return;
    const T = window.THREE, dh = DH();
    if (PV.r) {
      host.appendChild(PV.r.domElement);
      PV.host = host;
      try { PV.ro.disconnect(); PV.ro.observe(host); } catch (e) {}
      const ld = $('#pvLoad'); if (ld && PV.md) ld.hidden = true;
      pvFit(); pvShow(PV.focus); return;
    }
    PV.host = host;
    PV.r = dh.mkRenderer ? dh.mkRenderer(true) : new T.WebGLRenderer({ antialias: true, alpha: true });
    PV.r.setClearColor(0x000000, 0);
    PV.r.domElement.className = 'pv-canvas';
    host.appendChild(PV.r.domElement);
    const sc = PV.sc = new T.Scene();
    PV.cam = new T.PerspectiveCamera(32, 1, 0.1, 100);
    PV.cam.position.set(0, 1.45, 5.1); PV.cam.lookAt(0, 0.9, 0);
    sc.add(new T.HemisphereLight(0xeef2ff, 0x141c24, 1.0));
    const key = new T.DirectionalLight(0xffffff, 1.1); key.position.set(3, 6, 5); sc.add(key);
    const rim = new T.DirectionalLight(0x9fe8ff, 0.9); rim.position.set(-4, 3, -4); sc.add(rim); PV.rim = rim;
    // pedestal holográfico
    const ped = new T.Group();
    const metal = new T.MeshStandardMaterial({ color: 0x1b2236, roughness: 0.35, metalness: 0.6 });
    const b1 = new T.Mesh(new T.CylinderGeometry(1.25, 1.45, 0.34, 40), metal); b1.position.y = -0.17; ped.add(b1);
    const b2 = new T.Mesh(new T.CylinderGeometry(1.5, 1.7, 0.16, 40), metal); b2.position.y = -0.42; ped.add(b2);
    const topM = new T.MeshBasicMaterial({ color: 0x5ef0ff, transparent: true, opacity: 0.9 });
    const top = new T.Mesh(new T.RingGeometry(1.0, 1.22, 48), topM); top.rotation.x = -Math.PI / 2; top.position.y = 0.006; ped.add(top);
    const runeT = pvTex(256, 256, (x, w) => { x.translate(w / 2, w / 2); x.strokeStyle = '#fff'; x.lineWidth = 5; x.beginPath(); x.arc(0, 0, 118, 0, Math.PI * 2); x.stroke(); x.lineWidth = 3; for (let i = 0; i < 12; i++) { x.rotate(Math.PI / 6); x.beginPath(); x.moveTo(0, -112); x.lineTo(0, -92); x.stroke(); } x.beginPath(); x.arc(0, 0, 86, 0, Math.PI * 2); x.setLineDash([10, 8]); x.stroke(); });
    const runeM = new T.MeshBasicMaterial({ map: runeT, color: 0x5ef0ff, transparent: true, opacity: 0.75, blending: T.AdditiveBlending, depthWrite: false });
    const rn = new T.Mesh(new T.PlaneGeometry(2.6, 2.6), runeM); rn.rotation.x = -Math.PI / 2; rn.position.y = 0.012; ped.add(rn);
    const glowT = pvTex(128, 128, (x) => { const g = x.createRadialGradient(64, 64, 0, 64, 64, 64); g.addColorStop(0, 'rgba(255,255,255,.95)'); g.addColorStop(0.4, 'rgba(255,255,255,.35)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); });
    const beamM = new T.MeshBasicMaterial({ color: 0x5ef0ff, transparent: true, opacity: 0.16, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide });
    const beam = new T.Mesh(new T.CylinderGeometry(1.0, 1.2, 3.2, 32, 1, true), beamM); beam.position.y = 1.6; ped.add(beam);
    const back = new T.Sprite(new T.SpriteMaterial({ map: glowT, color: 0x5ef0ff, transparent: true, opacity: 0.55, blending: T.AdditiveBlending, depthWrite: false }));
    back.scale.set(5.2, 5.2, 1); back.position.set(0, 1.2, -1.6); sc.add(back);
    sc.add(ped);
    PV.ped = { g: ped, topM, runeM, beamM, back, rn };
    // partículas do elemento subindo
    const N = 70, pos = new Float32Array(N * 3), sp = [];
    for (let i = 0; i < N; i++) { const a = Math.random() * 6.28, r = 0.4 + Math.random() * 1.1; pos[i * 3] = Math.cos(a) * r; pos[i * 3 + 1] = Math.random() * 3; pos[i * 3 + 2] = Math.sin(a) * r; sp.push(0.3 + Math.random() * 0.7); }
    const pg = new T.BufferGeometry(); pg.setAttribute('position', new T.BufferAttribute(pos, 3));
    const pm = new T.PointsMaterial({ color: 0x5ef0ff, size: 0.09, map: glowT, transparent: true, depthWrite: false, blending: T.AdditiveBlending });
    const pts = new T.Points(pg, pm); sc.add(pts);
    PV.pts = { o: pts, pos, sp, m: pm };
    // anel de explosão quando entra no time
    const burst = new T.Mesh(new T.RingGeometry(0.9, 1.05, 48), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
    burst.rotation.x = -Math.PI / 2; burst.position.y = 0.05; sc.add(burst); PV.burstM = burst;
    // girar arrastando
    const cv = PV.r.domElement;
    cv.addEventListener('pointerdown', e => { PV.drag = { x: e.clientX, y: e.clientY, mv: 0 }; PV.vr = 0; try { cv.setPointerCapture(e.pointerId); } catch (er) {} });
    cv.addEventListener('pointermove', e => { if (!PV.drag) return; const dx = e.clientX - PV.drag.x; PV.drag.x = e.clientX; PV.drag.mv += Math.abs(dx); PV.rot += dx * 0.012; PV.vr = dx * 0.6; });
    const up = () => { if (PV.drag && PV.drag.mv < 6 && PV.md && PV.md.ctl) { try { PV.md.ctl.once(Math.random() < 0.5 ? 'win' : 'atk'); } catch (e) {} sfx('holo'); } PV.drag = null; };
    cv.addEventListener('pointerup', up); cv.addEventListener('pointercancel', () => { PV.drag = null; });
    cv.style.touchAction = 'pan-y';
    PV.ro = new ResizeObserver(pvFit); PV.ro.observe(host);
    PV.view = { frame: pvFrame };
    if (dh.VIEWS) dh.VIEWS.add(PV.view);
    pvFit(); kick();
    pvShow(PV.focus);
    setTimeout(pvSnapAll, 900);
  }
  function pvFit() {
    if (!PV.r || !PV.host) return;
    const w = PV.host.clientWidth || 320, h = PV.host.clientHeight || 260;
    PV.r.setSize(w, h, false);
    PV.cam.aspect = w / Math.max(1, h);
    PV.cam.fov = PV.cam.aspect < 0.9 ? 40 : 32;
    PV.cam.updateProjectionMatrix();
  }
  async function pvModel(cid, h) {
    const T = window.THREE, dh = DH(), c = CARD()[cid];
    try { const mm = dh.MON_MDL || {}; if (dh.need && mm[cid]) await dh.need([mm[cid]], 9000); } catch (e) {}
    let md = null;
    try { if (dh.mkMonster) md = dh.mkMonster(c, null, 1); } catch (e) { console.warn('pv', e); }
    if (!md) return null;
    const grp = new T.Group(); grp.add(md.root);
    let bw = 1.2, bh = md.h || 1.8;
    try { md.root.updateMatrixWorld(true); const b = new T.Box3().setFromObject(md.root); bw = Math.max(b.max.x - b.min.x, b.max.z - b.min.z); bh = Math.max(0.3, b.max.y - b.min.y, bh * 0.6); } catch (e) {}
    const s = Math.min(h / bh, (h * 1.25) / Math.max(0.3, bw));
    grp.scale.setScalar(s);
    md.grp = grp;
    return md;
  }
  async function pvShow(cid) {
    if (!PV.r || !cid) return;
    const [c1, c2] = elCols(cid);
    if (PV.ped) {
      const T = window.THREE;
      PV.ped.topM.color.set(c1); PV.ped.runeM.color.set(c2); PV.ped.beamM.color.set(c1); PV.ped.back.material.color.set(c1);
      PV.pts.m.color.set(c2); PV.rim.color.set(c1);
    }
    if (PV.cid === cid && PV.md) { if (PV.burst) pvBurst(); return; }
    PV.cid = cid;
    const tok = ++PV.tok;
    const ld = $('#pvLoad'); if (ld && !PV.md) ld.hidden = false;
    const md = await pvModel(cid, 1.75);
    if (tok !== PV.tok || !PV.r) return;
    if (ld) ld.hidden = true;
    if (PV.md) PV.sc.remove(PV.md.grp);
    PV.md = md;
    if (!md) return;
    md.grp.position.y = 0;
    md.sp = 0; // escala de entrada
    md.grp.userData.s = md.grp.scale.x;
    md.grp.scale.setScalar(0.001);
    PV.sc.add(md.grp);
    try { if (md.ctl) md.ctl.once('win'); } catch (e) {}
    if (PV.burst) pvBurst(); else PV.burstT = 0.6;
    kick();
  }
  function pvBurst() { PV.burst = 0; PV.burstT = 0; sfx('riser'); }
  function pvFrame(t, dt) {
    if (!PV.r || !PV.sc) return;
    dt = Math.min(0.05, dt || 0.016); PV.t += dt;
    if (!PV.drag) { PV.vr *= Math.pow(0.05, dt); PV.rot += dt * 0.45 + PV.vr * dt * 0.02; }
    const md = PV.md;
    if (md) {
      md.sp = Math.min(1, md.sp + dt * 3.2);
      const e = md.sp, b = 1 + 2.2 * Math.pow(e - 1, 3) + 1.2 * Math.pow(e - 1, 2);
      md.grp.scale.setScalar(Math.max(0.001, md.grp.userData.s * b));
      md.grp.rotation.y = PV.rot;
      md.grp.position.y = 0.04 + Math.sin(PV.t * 2) * 0.03;
      if (md.ctl && md.ctl.update) try { md.ctl.update(dt); } catch (er) {}
    }
    if (PV.ped) { PV.ped.rn.rotation.z += dt * 0.5; PV.ped.beamM.opacity = 0.12 + Math.sin(PV.t * 3) * 0.05; }
    if (PV.pts) {
      const p = PV.pts.pos, sp = PV.pts.sp;
      for (let i = 0; i < sp.length; i++) { p[i * 3 + 1] += dt * sp[i]; if (p[i * 3 + 1] > 3.2) p[i * 3 + 1] = 0; }
      PV.pts.o.geometry.attributes.position.needsUpdate = true;
    }
    if (PV.burstM) {
      if (PV.burstT != null && PV.burstT < 0.6) {
        PV.burstT += dt; const q = Math.min(1, PV.burstT / 0.6);
        PV.burstM.scale.setScalar(0.6 + q * 2.2); PV.burstM.material.opacity = 0.9 * (1 - q);
        PV.burstM.material.color.set(elCols(PV.cid)[0]);
      } else PV.burstM.material.opacity = 0;
    }
    PV.r.render(PV.sc, PV.cam);
  }
  // fotos 3D (fundo transparente) para os cards: renderizadas uma vez e guardadas
  async function pvSnapAll() {
    if (PV.snapBusy || !PV.r) return;
    PV.snapBusy = true;
    const T = window.THREE;
    try {
      const sc = new T.Scene();
      sc.add(new T.HemisphereLight(0xffffff, 0x2a3540, 1.7));
      const dl = new T.DirectionalLight(0xffffff, 1.35); dl.position.set(2, 4, 5); sc.add(dl);
      const cam = new T.PerspectiveCamera(30, 1, 0.1, 50); cam.position.set(0, 1.15, 4.1); cam.lookAt(0, 0.78, 0);
      for (const c of CRI()) {
        if (!PV.r || PORT.phase !== 'pick') break;
        if (PV.snap[c.id]) continue;
        const md = await pvModel(c.id, 1.6);
        if (!md || !PV.r) continue;
        md.grp.rotation.y = 0.45;
        try { if (md.ctl && md.ctl.update) md.ctl.update(0.3); } catch (e) {}
        sc.add(md.grp);
        const r = PV.r, sz = new T.Vector2(); r.getSize(sz);
        const pr = r.getPixelRatio();
        r.setPixelRatio(1); r.setSize(200, 200, false);
        r.render(sc, cam);
        let url = null; try { url = r.domElement.toDataURL('image/png'); } catch (e) {}
        r.setPixelRatio(pr); r.setSize(sz.x, sz.y, false);
        sc.remove(md.grp);
        if (PV.sc) r.render(PV.sc, PV.cam);
        if (url && url.length > 2000) {
          PV.snap[c.id] = url;
          for (const im of document.querySelectorAll(`img[data-pvs="${c.id}"]`)) im.src = url;
        }
        await new Promise(res => setTimeout(res, 40));
      }
    } catch (e) { console.warn('pv snap', e); }
    PV.snapBusy = false;
  }
  function pvDispose() {
    if (!PV.r) return;
    if (PV.view && DH().VIEWS) DH().VIEWS.delete(PV.view);
    if (PV.ro) { try { PV.ro.disconnect(); } catch (e) {} }
    for (const t of PV.tex.splice(0)) { try { t.dispose(); } catch (e) {} }
    try { PV.r.dispose(); PV.r.forceContextLoss(); } catch (e) {}
    if (PV.r.domElement && PV.r.domElement.parentNode) PV.r.domElement.parentNode.removeChild(PV.r.domElement);
    try { if (DH().RNDS) DH().RNDS.delete(PV.r); } catch (e) {}
    Object.assign(PV, { r: null, sc: null, cam: null, host: null, view: null, ro: null, md: null, cid: null, ped: null, pts: null, burstM: null, tok: PV.tok + 1 });
  }
  // 1 por nível/cor: escolher outra do mesmo grupo substitui
  function toggleSel(list, id, grp) {
    const i = list.indexOf(id);
    if (i >= 0) list.splice(i, 1);
    else { const j = list.findIndex(x => grp(x) === grp(id)); if (j >= 0) list.splice(j, 1, id); else list.push(id); }
    sfx('click'); renderPortal();
  }

  /* ============ início da partida ============ */
  async function startMatch() {
    const C = PORT.custom || PORT.cfg;
    titSet(!!(C && C.net && NETP.flip));
    PORT.dmgD = { p: 0, a: 0 };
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
    pvDispose();
    PORT.msg = L('Preparando a arena…', 'Preparing the arena…');
    renderPortal();
    sfx('scan');
    const ok = await p3build();
    if (!ok) return;
    PORT.busy = false;
    banner(C && C.title ? C.title : L('DUELO DE PORTAIS!', 'PORTAL DUEL!'), 'big');
    try { if (DH().music) DH().music((C && (C.music || (C.bossIdx != null ? 'boss' : null))) || 'arena'); } catch (e) {}
    await wait(900);
    const eb = $('#pxEmo'); if (eb) eb.hidden = !NETP.on;
    if (P3.on) await startTurn((C && C.first) || 'p');
  }

  /* ============ DOM da arena / HUD ============ */
  function buildArenaDOM(root) {
    root.innerHTML = `<div class="px-arena" id="pxArena">
      <div class="px-stage" id="pfStage"></div>
      <div class="px-lbox" id="pxLbox"></div>
      <div class="px-flash" id="pxFlash"></div>
      <div class="px-hud">
        <div class="px-top">
          <div class="px-pl p" id="pxPlP"></div>
          <div class="px-turn" id="pxTurn"></div>
          <div class="px-pl a" id="pxPlA"></div>
        </div>
        <div class="px-clock" id="pxClock" hidden></div>
        <button class="px-quit" data-pxa="quit" title="${L('Sair', 'Quit')}">✕</button>
        <button class="px-emo" id="pxEmo" data-a="emo" hidden aria-label="Emotes"><svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="9" fill="none" stroke="currentColor" stroke-width="2"/><circle cx="9" cy="10" r="1.3" fill="currentColor"/><circle cx="15" cy="10" r="1.3" fill="currentColor"/><path d="M8 14.5c1 1.6 2.4 2.4 4 2.4s3-.8 4-2.4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg></button>
        <div class="px-msg" id="pxMsg"></div>
        <div class="px-tgt" id="pxTgt" hidden></div>
        <div class="px-battle" id="pxBattle" hidden></div>
        <div class="px-cut" id="pxCut"></div>
        <div class="px-banner" id="pxBanner"></div>
        <div class="px-pop" id="pxPop"></div>
        <div class="px-bot" id="pxBot">
          <div class="px-left"><button class="px-gbtn" id="pxGate" data-pxa="gate"></button></div>
          <div class="px-mid"><div class="px-tray" id="pxTray"></div><div class="px-shot" id="pxShot"></div></div>
          <div class="px-right"><div class="px-gauge" id="pxGauge"></div><button class="px-act" id="pxAct" data-pxa="act"></button></div>
        </div>
        <div class="px-roll" id="pxRoll" hidden>
          <div class="px-gemc" id="pxGemC"><i></i><b>+0</b><small>${L('Poder', 'Power')}</small></div>
          <div class="px-spd"><span>${L('FORÇA', 'FORCE')}</span><div><i id="pxSpdI"></i></div></div>
        </div>
        <div class="px-steer" id="pxSteer" hidden>
          <button type="button" data-steer="-1" aria-label="${L('Esquerda', 'Left')}"><svg viewBox="0 0 24 24"><path d="M15 4 7 12l8 8" fill="none" stroke="currentColor" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/></svg></button>
          <div class="px-sthint" id="pxStHint"><b>${L('MOVA A ESFERA!', 'STEER THE SPHERE!')}</b><small>${L('segure ◀ ▶ ou arraste · pegue as esferas de Poder', 'hold ◀ ▶ or drag · grab the Power orbs')}</small></div>
          <button type="button" data-steer="1" aria-label="${L('Direita', 'Right')}"><svg viewBox="0 0 24 24"><path d="m9 4 8 8-8 8" fill="none" stroke="currentColor" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/></svg></button>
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
    const nm = s === 'p' ? L('Você', 'You') : pName() ? esc(pName()) : L('Rival', 'Rival');
    const al = tray(s).length, us = PORT.units[s].filter(u => u.state === 'used').length;
    const img = PORT.heroes[s] ? dSrc(PORT.heroes[s]) : kSrc(PORT.aiTeam[0]);
    return `<span class="px-av"><img src="${img}" alt="" onerror="this.style.visibility='hidden'"></span>
      <span class="px-pi"><b>${nm}</b><span class="px-caps">${[0, 1, 2].map(i => `<i class="${caps[i] ? 'on' : ''}" style="${caps[i] ? '--cc:' + gateColor(caps[i]) : ''}"></i>`).join('')}</span>
      <small>${al} ${L('na mão', 'in hand')} · ${us} ${L(us === 1 ? 'usada' : 'usadas', 'used')}</small></span>`;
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
      g.disabled = (!can && PORT.phase !== 'gate') || !!PORT.setRes;
      g.classList.toggle('need', PORT.phase === 'aim' && !fieldSlots().length && !!can);
      g.classList.toggle('on', PORT.phase === 'gate');
      g.innerHTML = `<span class="px-gi"></span><b>${PORT.setRes ? L('Preparação', 'Set phase') : PORT.phase === 'gate' ? L('Cancelar', 'Cancel') : L('Carta Portal', 'Portal Card')}</b><small>${PORT.hand.p.length}</small>`;
    }
    const tr = $('#pxTray');
    bot.classList.toggle('rolling', PORT.phase === 'roll');
    if (tr) tr.innerHTML = `<span class="px-trl">${L('ESFERAS', 'SPHERES')}</span>` + PORT.units.p.map((u, i) => {
      const c = CARD()[u.cid], els = c.el || [], col = ELC[els[0]] || '#9ef', col2 = ELC[els[1]] || col;
      const st = u.state === 'used' ? L('Usada', 'Used') : u.state === 'out' ? L('Fora', 'Out') : u.state === 'field' ? L('No campo', 'On field') : u.state === 'roll' ? L('Rolando', 'Rolling') : '';
      return `<button class="px-ball ${PORT.sel === i ? 'on' : ''} ${u.state}" style="--ec:${col};--ec2:${col2}" data-pxa="ball" data-v="${i}" ${u.state === 'tray' && PORT.phase === 'aim' ? '' : 'disabled'}>
        <span><img src="${monImg(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'"></span><i class="px-bel">${els.map(e => `<u style="--ec:${ELC[e]}">${elSvg(e)}</u>`).join('')}</i><b>${gPow(u.cid)}</b>${st ? `<em>${st}</em>` : `<kbd>${i + 1}</kbd>`}</button>`;
    }).join('');
    const sh = $('#pxShot'), S = SHOTS[PORT.shot];
    if (sh) sh.innerHTML = `<button data-pxa="shot" data-v="-1" ${PORT.phase === 'aim' ? '' : 'disabled'}>◀</button><span><b>${esc(L(...S.n))}</b><small>${esc(L(...S.d))}</small></span><button data-pxa="shot" data-v="1" ${PORT.phase === 'aim' ? '' : 'disabled'}>▶</button>`;
    const act = $('#pxAct');
    if (act) {
      let t = '', dis = false, cls = '';
      if (PORT.phase === 'aim') { t = L('Lançar', 'Throw'); dis = !fieldSlots().length || !tray('p').length; cls = 'aim'; }
      else if (PORT.phase === 'power') { t = L('Soltar!', 'Release!'); cls = 'hot pw'; }
      else if (PORT.phase === 'roll') { const nop = !!(P3.roll && P3.roll.noOpen); t = nop ? L('Sem bônus', 'No bonus') : L('Abrir!', 'Open!'); cls = nop ? 'noopen' : 'hot open'; dis = !!(P3.roll && (P3.roll.pressed || nop)); }
      else if (PORT.phase === 'gate') { t = L('Carta', 'Card'); dis = true; }
      else { t = '…'; dis = true; }
      const u0 = PORT.units.p[PORT.sel], ec = u0 ? ELC[(CARD()[u0.cid].el || [])[0]] || '#5ef0ff' : '#5ef0ff';
      act.innerHTML = `<span class="px-aball" style="--ec:${ec}"></span><b>${t}</b>`;
      act.disabled = dis || PORT.turn !== 'p'; act.className = 'px-act ' + cls;
      act.style.setProperty('--pw', PORT.phase === 'power' ? PORT.meter : 0);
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
    const rollP = PORT.turn === 'p' && PORT.phase === 'roll' && P3.roll && P3.roll.side === 'p';
    const show = PORT.turn === 'p' && (PORT.phase === 'aim' || PORT.phase === 'power') || !!rollP;
    el.classList.toggle('vis', show);
    if (!show) return;
    if (rollP) {
      el.innerHTML = `<div class="px-spin"><span>${L('Efeito', 'Spin')}</span><div><i id="pxSpinI" style="width:${Math.round(P3.roll.spin / SPIN * 100)}%"></i></div><small>← →</small></div>`;
      return;
    }
    // arco de 200°: da esquerda-baixo até a direita-baixo, enche de verde até vermelho
    const A0 = Math.PI * 1.06, SW = Math.PI * 1.12, A = m => A0 - m * SW;
    const sol = PORT.sol, S = SHOTS[PORT.shot];
    const m = PORT.phase === 'power' ? PORT.meter : 0;
    const act = $('#pxAct'); if (act) act.style.setProperty('--pw', m);
    let zone = '', zs = '';
    if (sol) {
      const zw = S.zw * (0.8 + 0.08 * bStats(PORT.units.p[PORT.sel].cid).ctl);
      const z0 = clamp(sol.p - zw, 0, 1), z1 = clamp(sol.p + zw, 0, 1);
      const inZ = PORT.phase === 'power' && m >= z0 && m <= z1;
      zone = `<path d="${arcPath(70, 66, 58, A(z0), A(z1))}" class="z ${inZ ? 'in' : ''}"/>`;
      const zc = A(sol.p);
      zs = `<text x="${70 + Math.cos(zc) * 73}" y="${66 - Math.sin(zc) * 73 + 4}" class="zs">★</text>`;
    }
    const N = 22, segs = [];
    for (let i = 0; i < N; i++) {
      const a0 = A(i / N + 0.008), a1 = A((i + 1) / N - 0.008), on = m >= (i + 0.5) / N;
      const hue = Math.round(130 - 130 * (i / (N - 1)));
      segs.push(`<path d="${arcPath(70, 66, 46, a0, a1)}" class="s" style="stroke:${on ? `hsl(${hue} 95% 56%)` : `hsl(${hue} 45% 22%)`}${on ? `;filter:drop-shadow(0 0 3px hsl(${hue} 95% 56%))` : ''}"/>`);
    }
    const pct = Math.round(m * 100);
    el.innerHTML = `<svg viewBox="0 0 140 96"><path d="${arcPath(70, 66, 46, A0 + 0.04, A0 - SW - 0.04)}" class="bg"/>${segs.join('')}${zone}${zs}
      <line x1="70" y1="66" x2="${70 + Math.cos(A(m)) * 40}" y2="${66 - Math.sin(A(m)) * 40}" class="n"/><circle cx="70" cy="66" r="5" class="nc"/></svg>
      <span class="${PORT.phase === 'power' ? 'on' : ''}">${PORT.phase === 'power' ? `<b>${pct}</b>%` : L('FORÇA', 'POWER')}</span>`;
  }
  function hudKeys() {
    const k = $('#pxKeys'); if (!k) return;
    const t = {
      aim: L('Arraste ou ←↑→↓ mirar · Toque num portal para travar · 1-3 esfera · Q/E arremesso · G carta · Segure Espaço ou o botão para carregar', 'Drag or ←↑→↓ aim · Tap a portal to lock · 1-3 sphere · Q/E shot · G card · Hold Space or the button to charge'),
      power: L('Solte na faixa verde · o alvo no chão mostra onde a esfera vai parar · Esc: voltar', 'Let go in the green zone · the floor marker shows where the sphere will stop · Esc: back'),
      roll: L('←/→ ou arraste: efeito na esfera · Espaço / toque quando o anel encostar', '←/→ or drag: spin the sphere · Space / tap when the ring meets the sphere'),
      gate: L('Toque numa casa livre e depois numa carta da mão · Esc: cancelar', 'Tap a free spot, then a card in your hand · Esc: cancel'),
    }[PORT.phase];
    k.textContent = PORT.turn === 'p' && t ? t : '';
  }
  function hudTarget() {
    const el = $('#pxTgt'); if (!el) return;
    const slot = PORT.lock;
    if (myAim() && PORT.ride && PORT.phase !== 'gate' && slot < 0) {
      el.className = 'px-tgt ride';
      el.innerHTML = `<div class="px-tg-h"><b>${L('Dragão Titã', 'Titan Dragon')}</b><span>${L('SUBIR', 'RIDE')}</span></div>
        <div class="px-tg-ride">${L('Lance com força no arco: a esfera sobe nas costas do dragão. Use ◀ ▶ para pegar as esferas <b>+10</b> e a cabeça lança você perto de um portal (+20).', 'Throw hard into the arch: the sphere rides the dragon\'s back. Use ◀ ▶ to grab the <b>+10</b> orbs; the head throws you near a portal (+20).')}</div>`;
      el.hidden = false; return;
    }
    if (!myAim() || slot < 0) { el.hidden = true; return; }
    const foes = onSlot(slot, 'a'), mine = onSlot(slot, 'p'), f = PORT.field[slot];
    const u = foes[0] || mine[0];
    let gateLine = '';
    if (f) gateLine = f.owner === 'p' || f.open ? `<div class="px-tg-g" style="--cc:${gateColor(f.gid)}"><b>${esc(gateName(f.gid))}</b><small>${esc(gateText(f.gid))}</small></div>`
      : `<div class="px-tg-g q"><b>${L('Portal do rival', 'Rival portal')}</b><small>${L('Efeito escondido', 'Hidden effect')}</small></div>`;
    if (!u) { el.innerHTML = gateLine; el.className = 'px-tgt only'; el.hidden = !gateLine; return; }
    const c = CARD()[u.cid], st = bStats(u.cid);
    el.className = 'px-tgt ' + u.side;
    el.innerHTML = `<div class="px-tg-h"><b>${esc(c.n)}</b><span>${u.side === 'a' ? L('RIVAL', 'RIVAL') : L('SUA', 'YOURS')}</span></div><div class="px-tg-el">${elChips(u.cid, true)}</div>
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
      g.addColorStop(0, '#2d363b'); g.addColorStop(0.55, '#1d2327'); g.addColorStop(1, '#131719');
      x.fillStyle = g; x.fillRect(0, 0, w, w);
      // ladrilhos hexagonais
      {
        const hs = w / 46, hh = hs * Math.sqrt(3) / 2;
        x.lineWidth = Math.max(1, w / 1400);
        for (let row = 0, y = 0; y < w + hs; row++, y += hh) {
          for (let xx = (row % 2) * hs * 0.75; xx < w + hs; xx += hs * 1.5) {
            const d = Math.hypot(xx - c, y - c) / c;
            if (d > 0.84) continue;
            x.strokeStyle = 'rgba(157,189,207,' + (0.05 + 0.07 * (1 - d)).toFixed(3) + ')';
            x.beginPath();
            for (let k = 0; k < 6; k++) { const a = k * Math.PI / 3; x.lineTo(xx + Math.cos(a) * hs * 0.48, y + Math.sin(a) * hs * 0.48); }
            x.closePath(); x.stroke();
            if (((row * 7 + Math.round(xx)) % 23) === 0) { x.fillStyle = 'rgba(128,170,193,.05)'; x.fill(); }
          }
        }
      }
      // halo do centro
      const g2 = x.createRadialGradient(c, c, 0, c, c, c * 0.5);
      g2.addColorStop(0, 'rgba(138,176,198,.16)'); g2.addColorStop(1, 'rgba(138,176,198,0)');
      x.fillStyle = g2; x.fillRect(0, 0, w, w);
      x.strokeStyle = 'rgba(125,148,160,.10)'; x.lineWidth = w / 700;
      for (let i = 0; i < 16; i++) { const a = i / 16 * Math.PI * 2; x.beginPath(); x.moveTo(c + Math.cos(a) * c * 0.1, c + Math.sin(a) * c * 0.1); x.lineTo(c + Math.cos(a) * c, c + Math.sin(a) * c); x.stroke(); }
      for (const [r, col, lw] of [[0.97, 'rgba(126,168,191,.55)', 5], [0.80, 'rgba(126,168,191,.45)', 4], [0.62, 'rgba(255,255,255,.08)', 3], [0.15, 'rgba(126,168,191,.25)', 3]]) {
        x.strokeStyle = col; x.lineWidth = w / 1000 * lw; x.beginPath(); x.arc(c, c, c * r, 0, Math.PI * 2); x.stroke();
      }
      const cols = ['#74a1bb', '#80aac1', '#ffffff', '#8bb1c6', '#88afc4'];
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
        x.globalAlpha = 1; x.fillStyle = '#15181a'; x.beginPath(); x.arc(cx, cy, s * 1.02, 0, Math.PI * 2); x.fill();
        x.fillStyle = ELC[e]; x.strokeStyle = ELC[e]; elIcon(x, e, cx, cy, s * 0.6);
        x.restore();
      });
      // marcas de lançamento
      for (const sgn of [1, -1]) {
        x.strokeStyle = sgn > 0 ? 'rgba(126,168,191,.7)' : 'rgba(127,169,192,.7)'; x.lineWidth = w / 400;
        x.beginPath(); x.arc(c, c + sgn * c * 0.84, c * 0.05, 0, Math.PI * 2); x.stroke();
      }
    });
  }
  function cardBackTex() {
    return canvasTex(256, 334, (x, w, h) => {
      const g = x.createLinearGradient(0, 0, w, h);
      g.addColorStop(0, '#80aac1'); g.addColorStop(0.5, '#9dbdcf'); g.addColorStop(1, '#8bb1c6');
      x.fillStyle = g; x.fillRect(0, 0, w, h);
      x.fillStyle = '#161c20'; x.fillRect(10, 10, w - 20, h - 20);
      x.strokeStyle = 'rgba(128,170,193,.35)'; x.lineWidth = 2;
      for (let i = -h; i < w + h; i += 22) { x.beginPath(); x.moveTo(i, 10); x.lineTo(i + h, h - 10); x.stroke(); }
      const cx = w / 2, cy = h / 2;
      x.fillStyle = '#161c20'; x.beginPath();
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
      const g = x.createLinearGradient(0, 0, 0, h); g.addColorStop(0, '#21292d'); g.addColorStop(1, '#101517');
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
      g.addColorStop(0, 'rgba(255,255,255,.9)'); g.addColorStop(0.08, 'rgba(194,214,225,.5)'); g.addColorStop(0.3, 'rgba(126,168,191,.12)'); g.addColorStop(1, 'rgba(0,0,0,0)');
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
    const c = CARD()[u.cid], col = u.side === 'p' ? '#80aac1' : '#7fa9c0';
    return canvasTex(256, 96, (x, w, h0) => {
      const h = 80;
      x.fillStyle = 'rgba(13,18,20,.78)';
      x.beginPath(); x.moveTo(14, 6); x.lineTo(w - 6, 6); x.lineTo(w - 14, h - 6); x.lineTo(6, h - 6); x.closePath(); x.fill();
      // barra de vida (Poder atual / Poder cheio)
      const fr = clamp(uG(u) / Math.max(1, uMax(u)), 0, 1);
      x.fillStyle = 'rgba(13,18,20,.85)'; x.fillRect(10, 82, w - 20, 12);
      x.fillStyle = fr > 0.6 ? '#759db4' : fr > 0.35 ? '#6d9db7' : '#74a1bb'; x.fillRect(12, 84, (w - 24) * fr, 8);
      if (fr < 1) { x.fillStyle = 'rgba(116,161,187,.35)'; x.fillRect(12 + (w - 24) * fr, 84, (w - 24) * (1 - fr), 8); }
      x.strokeStyle = col; x.lineWidth = 2; x.strokeRect(10, 82, w - 20, 12);
      x.strokeStyle = col; x.lineWidth = 3; x.stroke();
      x.fillStyle = col; x.font = '700 22px "Chakra Petch",sans-serif'; x.textAlign = 'left'; x.textBaseline = 'middle';
      x.fillText((u.side === 'p' ? L('VOCÊ', 'YOU') : L('RIVAL', 'RIVAL')) + ' · ' + c.n, 22, 26);
      x.fillStyle = '#fff'; x.font = '800 28px "Chakra Petch",sans-serif';
      x.fillText(String(uG(u)), 22, 56);
      if (u.bonus) { x.fillStyle = '#94b6ca'; x.font = '700 18px "Chakra Petch",sans-serif'; x.fillText('+' + u.bonus, 22 + x.measureText(String(uG(u))).width * 1.6, 57); }
      if (u.dmg) { x.fillStyle = '#8bb1c6'; x.font = '800 18px "Chakra Petch",sans-serif'; x.textAlign = 'right'; x.fillText('−' + u.dmg, w - 100, 57); x.textAlign = 'left'; }
      (c.el || []).slice(0, 2).forEach((e, i) => {
        const cx = w - 34 - i * 40, cy = 54;
        x.fillStyle = ELC[e]; x.beginPath(); x.arc(cx, cy, 17, 0, Math.PI * 2); x.fill();
        x.lineWidth = 3; x.strokeStyle = '#151d22'; x.stroke();
        x.fillStyle = '#151d22'; x.strokeStyle = '#151d22'; elIcon(x, e, cx, cy + 1, 10);
      });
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
    // com o bloom ligado a imagem final é um quadro de pós-processo com MSAA próprio: o antisserrilhado da tela seria trabalho dobrado
    let noAA = false; try { const G = dh.GFX || {}; noAA = (G.q ? G.q !== 'baixa' : true) && typeof WebGL2RenderingContext !== 'undefined'; } catch (e) {}
    P3.r = dh.mkRenderer ? dh.mkRenderer(false, noAA) : new T.WebGLRenderer({ antialias: true });
    P3.r.setClearColor(0x0a0f13, 1);
    P3.r.domElement.className = 'px-canvas';
    host.appendChild(P3.r.domElement);
    const sc = P3.sc = new T.Scene();
    sc.fog = new T.Fog(0x111a20, 34, 118);

    // céu
    const sky = new T.Mesh(new T.SphereGeometry(120, 32, 16), new T.ShaderMaterial({
      side: T.BackSide, depthWrite: false, fog: false,
      uniforms: { a: { value: new T.Color('#05080b') }, b: { value: new T.Color('#34444f') }, c: { value: new T.Color('#16212a') }, d: { value: new T.Color('#0b1116') } },
      vertexShader: 'varying vec3 vp;void main(){vp=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
      fragmentShader: 'uniform vec3 a;uniform vec3 b;uniform vec3 c;uniform vec3 d;varying vec3 vp;void main(){float h=clamp(vp.y*1.4+.05,0.,1.);vec3 col=mix(b,c,smoothstep(0.,.3,h));col=mix(col,a,smoothstep(.3,1.,h));if(vp.y<0.)col=mix(b,d,clamp(-vp.y*3.,0.,1.));float n=sin(vp.x*9.+vp.z*7.)*sin(vp.z*11.-vp.y*5.)*.5+.5;col+=vec3(.03,.045,.06)*n*smoothstep(.1,.6,h)*(1.-smoothstep(.6,1.,h));gl_FragColor=vec4(col,1.);}',
    }));
    sc.add(sky);
    // estrelas
    {
      const N = 700, pos = new Float32Array(N * 3), colA = new Float32Array(N * 3), tc = new T.Color();
      for (let i = 0; i < N; i++) {
        const a = Math.random() * Math.PI * 2, y = 0.12 + Math.pow(Math.random(), 0.7) * 0.88, r = Math.sqrt(1 - y * y);
        pos[i * 3] = Math.cos(a) * r * 112; pos[i * 3 + 1] = y * 112; pos[i * 3 + 2] = Math.sin(a) * r * 112;
        tc.setHSL(0.55 + Math.random() * 0.06, 0.25, 0.75 + Math.random() * 0.25).multiplyScalar(0.55 + Math.random() * 0.45);
        colA[i * 3] = tc.r; colA[i * 3 + 1] = tc.g; colA[i * 3 + 2] = tc.b;
      }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('color', new T.BufferAttribute(colA, 3));
      const stars = new T.Points(g, new T.PointsMaterial({ size: 2.2, vertexColors: true, transparent: true, depthWrite: false, fog: false, blending: T.AdditiveBlending, sizeAttenuation: false }));
      sc.add(stars); P3.stars = stars;
    }
    const vt = vortexTex();
    const vortex = new T.Mesh(new T.PlaneGeometry(110, 110), new T.MeshBasicMaterial({ map: vt, transparent: true, depthWrite: false, blending: T.AdditiveBlending, fog: false, color: 0x2c3a44, opacity: 0.5 }));
    vortex.position.set(26, 20, -80); vortex.lookAt(0, 4, 12);
    sc.add(vortex); P3.vortex = vortex;
    const ct = cloudTex();
    P3.clouds = [];
    for (let i = 0; i < 16; i++) {
      const s = new T.Sprite(new T.SpriteMaterial({ map: ct, color: i % 3 ? 0x3c4a55 : 0x46545f, transparent: true, depthWrite: false, opacity: 0.38, fog: false }));
      const a = i / 16 * Math.PI * 2 + Math.random() * 0.3, r = 60 + Math.random() * 25;
      s.position.set(Math.cos(a) * r, -4 + Math.random() * 14, Math.sin(a) * r);
      s.scale.set(40 + Math.random() * 30, 16 + Math.random() * 10, 1);
      s.userData.a = a; s.userData.r = r;
      sc.add(s); P3.clouds.push(s);
    }

    // luzes
    sc.add(new T.HemisphereLight(0xc4d2de, 0x161e24, 0.66));
    const sun = new T.DirectionalLight(0xdfe8f2, 0.98);
    sun.position.set(7, 16, 9); sun.castShadow = true;
    const shm = (DH().GFX && DH().GFX.shm) || 1024;
    sun.shadow.mapSize.set(shm, shm);
    Object.assign(sun.shadow.camera, { left: -15, right: 15, top: 15, bottom: -15, near: 1, far: 50 });
    sc.add(sun);
    // luz de contorno (rosa, por trás) e de preenchimento (ciano, pela frente): destaca as criaturas no crepúsculo
    const rim = new T.DirectionalLight(0x92b5c9, 0.42); rim.position.set(-6, 12, -8); sc.add(rim);
    const fill = new T.DirectionalLight(0x8bb1c6, 0.32); fill.position.set(10, 5, 12); sc.add(fill);
    sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.02;
    // reflexos: mapa de ambiente gerado do próprio céu (esferas, chão e criaturas brilham de verdade)
    try {
      const es = new T.Scene();
      es.add(new T.Mesh(new T.SphereGeometry(10, 24, 12), new T.ShaderMaterial({ side: T.BackSide,
        vertexShader: 'varying vec3 vp;void main(){vp=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
        fragmentShader: 'varying vec3 vp;void main(){float h=vp.y;vec3 c=mix(vec3(.24,.27,.31),vec3(.19,.22,.27),smoothstep(0.,.6,h));c=mix(c,vec3(.27,.31,.36),smoothstep(.6,1.,h));if(h<0.)c=mix(vec3(.24,.27,.31),vec3(.05,.06,.08),clamp(-h*3.,0.,1.));gl_FragColor=vec4(c,1.);}' })));
      for (const [x, y, z, c, w] of [[6, 7, 4, 0x7d8790, 3], [-7, 3, -5, 0x495b65, 4], [3, 2, -8, 0x415560, 4]]) {
        const m = new T.Mesh(new T.PlaneGeometry(w, w * 0.6), new T.MeshBasicMaterial({ color: c, side: T.DoubleSide }));
        m.position.set(x, y, z); m.lookAt(0, 0, 0); es.add(m);
      }
      const pm = new T.PMREMGenerator(P3.r);
      const rt = pm.fromScene(es, 0.03);
      sc.environment = rt.texture; P3.tex.push(rt.texture); P3.envRT = rt;
      pm.dispose();
      es.traverse(o => { if (o.geometry) o.geometry.dispose(); if (o.material) o.material.dispose(); });
    } catch (e) { console.warn('portal env', e); }

    // plataforma octogonal
    const base = new T.Mesh(new T.CylinderGeometry(RA, RA + 0.6, 1.6, 8), new T.MeshStandardMaterial({ color: 0x1b1f21, roughness: 0.7, metalness: 0.2 }));
    base.rotation.y = Math.PI / 8; base.position.y = -0.81; base.receiveShadow = true;
    sc.add(base);
    const under = new T.Mesh(new T.CylinderGeometry(RA + 0.6, 4, 6, 8), new T.MeshStandardMaterial({ color: 0x272d31, roughness: 0.8 }));
    under.rotation.y = Math.PI / 8; under.position.y = -4.6; sc.add(under);
    const ft = floorTex();
    const floor = new T.Mesh(new T.CircleGeometry(RA - 0.02, 8, Math.PI / 8), new T.MeshStandardMaterial({ map: ft, roughness: 0.5, metalness: 0.3, envMapIntensity: 0.4, emissive: 0xffffff, emissiveMap: ft, emissiveIntensity: 0.2 }));
    floor.rotation.x = -Math.PI / 2; floor.position.y = 0.005; floor.receiveShadow = true;
    sc.add(floor);
    P3.floor = floor;
    // grades vermelhas (abertas nas pontas onde ficam os duelistas)
    const railM = new T.MeshStandardMaterial({ color: 0x4b7289, roughness: 0.4, metalness: 0.3, emissive: 0x121d24 });
    const side = 2 * RA * Math.sin(Math.PI / 8), ap = RA * Math.cos(Math.PI / 8);
    for (let i = 0; i < 8; i++) {
      const a = i * Math.PI / 4;
      if (i === 0 || i === 4) continue;
      if (i === ((TIT.sg || 1) > 0 ? 6 : 2)) { // abertura do arco do Titã
        const seg = (side * 0.98 - TIT.gw * 2 - 0.2) / 2;
        for (const sg of [-1, 1]) {
          const rl = new T.Mesh(new T.BoxGeometry(seg, 0.7, 0.55), railM), off = sg * (TIT.gw + 0.1 + seg / 2);
          rl.position.set(Math.sin(a) * (ap + 0.05) + Math.cos(a) * off, 0.35, Math.cos(a) * (ap + 0.05) - Math.sin(a) * off);
          rl.rotation.y = a; rl.castShadow = true; rl.receiveShadow = true; sc.add(rl);
        }
        continue;
      }
      const rail = new T.Mesh(new T.BoxGeometry(side * 0.98, 0.7, 0.55), railM);
      rail.position.set(Math.sin(a) * (ap + 0.05), 0.35, Math.cos(a) * (ap + 0.05));
      rail.rotation.y = a; rail.castShadow = true; rail.receiveShadow = true;
      sc.add(rail);
    }
    // varandas dos duelistas
    const balcM = new T.MeshStandardMaterial({ color: 0x2f3538, roughness: 0.6, metalness: 0.3 });
    for (const s of ['p', 'a']) {
      const z = DUEL[s].z, sg = Math.sign(z);
      const bal = new T.Mesh(new T.BoxGeometry(6, 0.4, 3.2), balcM);
      bal.position.set(0, -0.2, z + sg * 0.3); bal.receiveShadow = true; sc.add(bal);
      const glow = new T.Mesh(new T.BoxGeometry(5.6, 0.05, 0.12), new T.MeshBasicMaterial({ color: s === 'p' ? 0x80aac1 : 0x7fa9c0 }));
      glow.position.set(0, 0.02, z - sg * 1.3); sc.add(glow);
    }
    // torres de plateia
    const towM = new T.MeshStandardMaterial({ color: 0x515a60, roughness: 0.7, metalness: 0.2 });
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
    const r1 = new T.Mesh(new T.RingGeometry(0.62, 0.76, 40), new T.MeshBasicMaterial({ color: 0x80aac1, transparent: true, opacity: 0.9, side: T.DoubleSide, depthWrite: false }));
    r1.rotation.x = -Math.PI / 2;
    const r2 = new T.Mesh(new T.RingGeometry(0.95, 1.02, 4, 1, 0, Math.PI * 2), new T.MeshBasicMaterial({ color: 0x80aac1, transparent: true, opacity: 0.7, side: T.DoubleSide, depthWrite: false }));
    r2.rotation.x = -Math.PI / 2;
    const beam = new T.Mesh(new T.CylinderGeometry(0.03, 0.03, 3, 6), new T.MeshBasicMaterial({ color: 0x80aac1, transparent: true, opacity: 0.35, depthWrite: false }));
    beam.position.y = 1.5;
    ret.add(r1, r2, beam); ret.position.y = 0.04; ret.renderOrder = 3;
    sc.add(ret); P3.reticle = { g: ret, r1, r2, beam, x: 0, z: 0 };
    // trajetória prevista
    const pathM = new T.LineDashedMaterial({ color: 0x80aac1, dashSize: 0.28, gapSize: 0.2, transparent: true, opacity: 0.85, depthWrite: false });
    P3.path = new T.Line(new T.BufferGeometry(), pathM);
    P3.path.visible = false; P3.path.renderOrder = 2; sc.add(P3.path);
    // anel de tempo
    const ring = new T.Group();
    const rr = new T.Mesh(new T.RingGeometry(0.9, 1, 48), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.95, side: T.DoubleSide, depthTest: false, depthWrite: false }));
    const rt = new T.Mesh(new T.RingGeometry(0.97, 1.02, 48), new T.MeshBasicMaterial({ color: 0x94b6ca, transparent: true, opacity: 0.55, side: T.DoubleSide, depthTest: false, depthWrite: false }));
    ring.add(rr, rt); ring.visible = false; ring.renderOrder = 10;
    sc.add(ring); P3.ring = { g: ring, rr, rt };
    // partículas
    P3.parts = mkParts(sc);
    P3.big = mkParts(sc, 0.75, 240);
    P3.fxTex = fxTextures();
    // alvo-fantasma: onde a esfera vai parar com a força atual
    {
      const gh = new T.Group();
      const g1 = new T.Mesh(new T.RingGeometry(0.3, 0.42, 32), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.9, side: T.DoubleSide, depthWrite: false }));
      const g2 = new T.Mesh(new T.CircleGeometry(0.13, 20), new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.8, side: T.DoubleSide, depthWrite: false }));
      g1.rotation.x = g2.rotation.x = -Math.PI / 2;
      gh.add(g1, g2); gh.visible = false; gh.renderOrder = 4; sc.add(gh);
      P3.ghost = { g: gh, m1: g1.material, m2: g2.material, t: 1, x: 0, z: 0 };
    }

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
      if (!md) { const m = new T.Mesh(new T.CapsuleGeometry(0.35, 1.1, 4, 8), new T.MeshStandardMaterial({ color: s === 'p' ? 0x80aac1 : 0x7fa9c0 })); m.position.y = 0.9; md = { root: new T.Group() }; md.root.add(m); }
      md.root.position.set(DUEL[s].x, 0, DUEL[s].z);
      md.root.rotation.y = s === 'p' ? Math.PI : 0;
      md.root.traverse(o => { if (o.isMesh) { o.castShadow = true; for (const m of [].concat(o.material || [])) if (m && 'envMapIntensity' in m) { m.envMapIntensity = 0.25; } } });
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
    try { buildDeco(sc); } catch (e) { console.warn('portal deco', e); }
    try { const tg = new T.Group(); if ((TIT.sg || 1) < 0) tg.rotation.y = Math.PI; sc.add(tg); buildTitan(tg); } catch (e) { console.warn('portal titan', e); P3.titan = null; }
    try { buildRamps(sc); } catch (e) { console.warn('portal ramps', e); }
    try { buildBumps(sc); buildArenaPlus(sc); } catch (e) { console.warn('portal v48 deco', e); }
    try { buildMotes(sc); } catch (e) { console.warn('portal motes', e); }
    try {
      const warm = [];
      for (const s of ['p', 'a']) for (const u of PORT.units[s]) { const md = monFor(u); md.root.position.set(0, 0, 0); sc.add(md.root); warm.push(md.root); }
      for (const s of ['p', 'a']) { const b = mkSphere(PORT.units[s][0].cid, s); sc.add(b); warm.push(b); }
      const gl = mkGlow('#ffffff'); sc.add(gl); warm.push(gl);
      {
        const a = new T.Mesh(new T.PlaneGeometry(1, 1), addMat('#ffffff', 0.5)), b = new T.Mesh(new T.PlaneGeometry(1, 1), addMat('#ffffff', 0.5, P3.fxTex.streak));
        const c = new T.Mesh(new T.ConeGeometry(0.2, 1, 6), new T.MeshStandardMaterial({ color: 0xffffff, emissive: 0x1e1f21, flatShading: true, transparent: true }));
        const d = new T.Sprite(new T.SpriteMaterial({ map: P3.fxTex.slash, transparent: true, depthWrite: false, depthTest: false, blending: T.AdditiveBlending }));
        const e = new T.Mesh(new T.SphereGeometry(0.2, 8, 6), new T.MeshBasicMaterial({ color: 0xffffff, fog: false }));
        for (const o of [a, b, c, d, e]) { o.position.set(0, -5, 0); sc.add(o); warm.push(o); }
      }
      P3.r.compile(sc, P3.cam);
      P3.r.render(sc, P3.cam);
      for (const o of warm) sc.remove(o);
    } catch (e) { console.warn('portal warm', e); }
    P3.ro = new ResizeObserver(fit); P3.ro.observe(host);
    try { const G = DH().GFX || {}; P3.bloom = G.q ? G.q !== 'baixa' : true; } catch (e) { P3.bloom = false; }
    P3.view = { frame: frame };
    P3.on = true;
    if (dh.VIEWS) dh.VIEWS.add(P3.view);
    kick();
    bindStage();
    PORT.phase = 'wait';
    try { gemsFill(GEM_MAX); } catch (e) { console.warn('portal gems', e); }
    hudAll();
    return true;
  }

  /* ============ cenário extra: cristais, pilares dos elementos, rochas flutuantes ============ */
  function buildDeco(sc) {
    const T = window.THREE, D = P3.deco = [];
    const rand = (a, b) => a + Math.random() * (b - a);
    // borda brilhante do campo (mostra o limite onde a esfera quica)
    const rv = (WALL + 0.25) / Math.cos(Math.PI / 8), rv2 = (WALL + 0.5) / Math.cos(Math.PI / 8);
    const edgeM = new T.MeshBasicMaterial({ color: 0x80aac1, transparent: true, opacity: 0.8, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide });
    const edge = new T.Mesh(new T.RingGeometry(rv, rv2, 8, 1, Math.PI / 8), edgeM);
    edge.rotation.x = -Math.PI / 2; edge.position.y = 0.03; sc.add(edge);
    D.push(t => { edgeM.opacity = 0.55 + Math.sin(t * 2.2) * 0.25; });
    // pilares dos 4 elementos nas diagonais
    const stone = new T.MeshStandardMaterial({ color: 0x2a3236, roughness: 0.75, metalness: 0.25, flatShading: true });
    const els = ['fogo', 'agua', 'terra', 'ar'];
    els.forEach((el, i) => {
      const a = Math.PI / 4 + i * Math.PI / 2, R = RA + 3.4, x = Math.sin(a) * R, z = Math.cos(a) * R;
      const col = new T.Color(ELC[el]);
      const g = new T.Group(); g.position.set(x, 0, z);
      const p1 = new T.Mesh(new T.CylinderGeometry(0.75, 1.15, 6.5, 6), stone); p1.position.y = 1.6; g.add(p1);
      const p2 = new T.Mesh(new T.CylinderGeometry(1.3, 1.3, 0.35, 6), stone); p2.position.y = 4.95; g.add(p2);
      const orbM = new T.MeshBasicMaterial({ color: col, fog: false });
      const orb = new T.Mesh(new T.IcosahedronGeometry(0.62, 1), orbM); orb.position.y = 6.0; g.add(orb);
      const glow = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: col, transparent: true, opacity: 0.9, depthWrite: false, blending: T.AdditiveBlending, fog: false }));
      glow.scale.set(4.2, 4.2, 1); glow.position.y = 6.0; g.add(glow);
      const beamM = new T.MeshBasicMaterial({ color: col, transparent: true, opacity: 0.18, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide, fog: false });
      const beam = new T.Mesh(new T.CylinderGeometry(0.28, 0.5, 46, 10, 1, true), beamM); beam.position.y = 29; g.add(beam);
      const embT = canvasTex(128, 128, (x2) => { x2.fillStyle = 'rgba(14,19,21,.85)'; x2.beginPath(); x2.arc(64, 64, 58, 0, Math.PI * 2); x2.fill(); x2.lineWidth = 7; x2.strokeStyle = ELC[el]; x2.stroke(); x2.fillStyle = ELC[el]; x2.strokeStyle = ELC[el]; elIcon(x2, el, 64, 66, 34); });
      const emb = new T.Sprite(new T.SpriteMaterial({ map: embT, transparent: true, depthWrite: false, fog: false }));
      emb.scale.set(2.3, 2.3, 1); emb.position.y = 8.2; g.add(emb);
      const crM = new T.MeshStandardMaterial({ color: col, emissive: col.clone().multiplyScalar(0.55), roughness: 0.25, metalness: 0.1, flatShading: true, transparent: true, opacity: 0.92 });
      for (let k = 0; k < 6; k++) {
        const h = rand(1.2, 3.2), c = new T.Mesh(new T.ConeGeometry(rand(0.25, 0.5), h, 5), crM);
        const ca = rand(0, Math.PI * 2), cr = rand(1.1, 2.2);
        c.position.set(Math.cos(ca) * cr, h / 2 - 0.3, Math.sin(ca) * cr); c.rotation.set(rand(-0.35, 0.35), rand(0, 3), rand(-0.35, 0.35)); g.add(c);
      }
      sc.add(g);
      const ph = i * 1.7;
      D.push(t => { const s = 1 + Math.sin(t * 2.4 + ph) * 0.1; orb.scale.setScalar(s); glow.scale.set(4.2 * s, 4.2 * s, 1); emb.position.y = 8.2 + Math.sin(t * 1.3 + ph) * 0.25; orb.rotation.y = t; beamM.opacity = 0.14 + Math.sin(t * 3 + ph) * 0.06; });
    });
    // aglomerados de cristais em volta da arena
    const pal = [0x6c9cb7, 0x76a2bb, 0x80aac1, 0x81aac1, 0x7fa9c0];
    const crMs = pal.map(c => new T.MeshStandardMaterial({ color: c, emissive: new T.Color(c).multiplyScalar(0.45), roughness: 0.3, flatShading: true }));
    const coneG = new T.ConeGeometry(1, 1, 5);
    for (let i = 0; i < 16; i++) {
      let a = rand(0, Math.PI * 2);
      if (Math.abs(Math.cos(a)) > 0.93) a += 0.5; // deixa livre a frente dos duelistas
      const R = rand(16.5, 27), g = new T.Group();
      g.position.set(Math.sin(a) * R, -0.6, Math.cos(a) * R);
      const m = crMs[i % crMs.length], n = 3 + (i % 3);
      for (let k = 0; k < n; k++) {
        const c = new T.Mesh(coneG, m), h = rand(2, 7.5), r = rand(0.4, 1.1);
        c.scale.set(r, h, r); c.position.set(rand(-1.6, 1.6), h / 2, rand(-1.6, 1.6));
        c.rotation.set(rand(-0.4, 0.4), rand(0, 3), rand(-0.4, 0.4)); g.add(c);
      }
      sc.add(g);
    }
    // rochas e cristais flutuando no céu
    const rockM = new T.MeshStandardMaterial({ color: 0x364045, roughness: 0.85, flatShading: true, emissive: 0x11161a });
    const rockG = new T.DodecahedronGeometry(1, 0);
    for (let i = 0; i < 12; i++) {
      const o = new T.Mesh(rockG, rockM), s = rand(0.7, 2.2);
      o.scale.set(s, s * rand(0.6, 1), s * rand(0.7, 1.1));
      const a0 = rand(0, Math.PI * 2), R = rand(20, 34), y0 = rand(3, 13), sp = rand(0.01, 0.03) * (i % 2 ? 1 : -1), rs = rand(0.1, 0.4);
      sc.add(o);
      D.push(t => { const a = a0 + t * sp; o.position.set(Math.sin(a) * R, y0 + Math.sin(t * 0.6 + a0) * 0.6, Math.cos(a) * R); o.rotation.set(t * rs, t * rs * 0.7, 0); });
    }
    const fcG = new T.OctahedronGeometry(1, 0);
    for (let i = 0; i < 9; i++) {
      const c = pal[i % pal.length];
      const m = new T.MeshStandardMaterial({ color: c, emissive: new T.Color(c).multiplyScalar(0.6), roughness: 0.2, flatShading: true, transparent: true, opacity: 0.85 });
      const o = new T.Mesh(fcG, m), s = rand(0.5, 1.1);
      o.scale.set(s, s * 1.4, s);
      let a0 = rand(0, Math.PI * 2); if (Math.abs(Math.cos(a0)) > 0.9) a0 += 0.6;
      const R = rand(14.5, 19), y0 = rand(3.5, 8), ph = rand(0, 6);
      o.position.set(Math.sin(a0) * R, y0, Math.cos(a0) * R);
      sc.add(o);
      D.push(t => { o.position.y = y0 + Math.sin(t * 1.1 + ph) * 0.5; o.rotation.y = t * 0.8 + ph; o.rotation.z = Math.sin(t * 0.7 + ph) * 0.3; });
    }
  }
  /* ============ rampas de salto e anéis turbo ============ */
  function buildRamps(sc) {
    const T = window.THREE, D = P3.deco;
    P3.rampM = []; P3.turboM = [];
    const W = RAMPS[0].w, Lr = RAMPS[0].l;
    // textura do topo: setas amarelas saindo da crista para os dois lados
    const topT = canvasTex(256, 512, (x, w, h) => {
      const g = x.createLinearGradient(0, 0, 0, h);
      g.addColorStop(0, '#1d2529'); g.addColorStop(0.5, '#3c4c55'); g.addColorStop(1, '#1d2529');
      x.fillStyle = g; x.fillRect(0, 0, w, h);
      // faixas de perigo nas bordas
      for (const ex of [0, w - 26]) for (let y = -26; y < h; y += 26) {
        x.fillStyle = '#6d9db7'; x.beginPath(); x.moveTo(ex, y); x.lineTo(ex + 26, y + 13); x.lineTo(ex + 26, y + 26); x.lineTo(ex, y + 13); x.fill();
      }
      x.lineCap = 'round'; x.lineJoin = 'round'; x.shadowColor = '#6d9db7'; x.shadowBlur = 18;
      for (const dir of [-1, 1]) for (let k = 0; k < 3; k++) {
        const y = h / 2 + dir * (70 + k * 62);
        x.strokeStyle = k === 0 ? '#a9c5d5' : '#6d9db7'; x.lineWidth = 20 - k * 3; x.globalAlpha = 1 - k * 0.22;
        x.beginPath(); x.moveTo(60, y - dir * 34); x.lineTo(w / 2, y + dir * 10); x.lineTo(w - 60, y - dir * 34); x.stroke();
      }
      x.globalAlpha = 1; x.shadowBlur = 0;
      x.fillStyle = '#c2d6e1'; x.fillRect(30, h / 2 - 5, w - 60, 10);
    });
    const topG = new T.PlaneGeometry(W * 2, Lr * 2, 1, 18); topG.rotateX(-Math.PI / 2);
    { const p = topG.attributes.position; for (let i = 0; i < p.count; i++) { const z = p.getZ(i), q = z / Lr; p.setY(i, RAMP_H * (1 - q * q) + 0.012); } topG.computeVertexNormals(); }
    const sh = new T.Shape(); sh.moveTo(-Lr, 0);
    for (let i = 0; i <= 18; i++) { const u = -Lr + 2 * Lr * i / 18, q = u / Lr; sh.lineTo(u, RAMP_H * (1 - q * q)); }
    sh.lineTo(Lr, 0); sh.lineTo(-Lr, 0);
    const bodyG = new T.ExtrudeGeometry(sh, { depth: W * 2, bevelEnabled: false, steps: 1 }); bodyG.rotateY(Math.PI / 2); bodyG.translate(-W, 0, 0);
    const bodyM = new T.MeshStandardMaterial({ color: 0x2e3940, roughness: 0.35, metalness: 0.6, emissive: 0x12191d });
    const pts = []; for (let i = 0; i <= 12; i++) { const u = -Lr + 2 * Lr * i / 12, q = u / Lr; pts.push(new T.Vector3(0, RAMP_H * (1 - q * q) + 0.02, u)); }
    const edgeG = new T.TubeGeometry(new T.CatmullRomCurve3(pts), 16, 0.05, 6, false);
    const crestG = new T.BoxGeometry(W * 2 + 0.12, 0.06, 0.1);
    const postG = new T.CylinderGeometry(0.06, 0.09, 1.0, 8), knobG = new T.SphereGeometry(0.11, 12, 8);
    const postM = new T.MeshStandardMaterial({ color: 0x1e2529, metalness: 0.7, roughness: 0.3 });
    const labT = canvasTex(256, 96, (x, w, h) => {
      x.fillStyle = 'rgba(22,29,33,.82)'; x.strokeStyle = '#6d9db7'; x.lineWidth = 5;
      x.beginPath(); x.moveTo(18, 8); x.lineTo(w - 18, 8); x.lineTo(w - 4, h / 2); x.lineTo(w - 18, h - 8); x.lineTo(18, h - 8); x.lineTo(4, h / 2); x.closePath(); x.fill(); x.stroke();
      x.font = '900 46px "Lilita One","Chakra Petch",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle';
      x.fillStyle = '#6d9db7'; x.fillText(L('▲ SALTO', '▲ JUMP'), w / 2, h / 2 + 3);
    });
    RAMPS.forEach((R, i) => {
      const g = new T.Group(); g.position.set(R.x, 0, R.z); g.rotation.y = R.a;
      const topM = new T.MeshStandardMaterial({ map: topT, emissive: 0xffffff, emissiveMap: topT, emissiveIntensity: 0.55, roughness: 0.35, metalness: 0.35 });
      const top = new T.Mesh(topG, topM); top.receiveShadow = true;
      const body = new T.Mesh(bodyG, bodyM); body.castShadow = true; body.receiveShadow = true;
      const edM = new T.MeshBasicMaterial({ color: 0x6d9db7 });
      for (const sx of [-1, 1]) { const e = new T.Mesh(edgeG, edM); e.position.x = sx * (W + 0.01); g.add(e); }
      const crest = new T.Mesh(crestG, new T.MeshBasicMaterial({ color: 0xa9c5d5 })); crest.position.y = RAMP_H + 0.03; g.add(crest);
      for (const sx of [-1, 1]) {
        const p = new T.Mesh(postG, postM); p.position.set(sx * (W + 0.2), 0.5, 0); p.castShadow = true; g.add(p);
        const k = new T.Mesh(knobG, edM); k.position.set(sx * (W + 0.2), 1.05, 0); g.add(k);
        const kg = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: 0x6d9db7, transparent: true, opacity: 0.8, depthWrite: false, blending: T.AdditiveBlending }));
        kg.scale.set(0.9, 0.9, 1); kg.position.copy(k.position); g.add(kg);
      }
      const fg = new T.Mesh(new T.PlaneGeometry(W * 2 + 1.4, Lr * 2 + 1.6), new T.MeshBasicMaterial({ map: P3.glowTex, color: 0x5a90ae, transparent: true, opacity: 0.38, depthWrite: false, blending: T.AdditiveBlending }));
      fg.rotation.x = -Math.PI / 2; fg.position.y = 0.02; g.add(fg);
      const lab = new T.Sprite(new T.SpriteMaterial({ map: labT, transparent: true, depthWrite: false }));
      lab.scale.set(1.05, 0.39, 1); lab.position.set(0, 1.35, 0); g.add(lab);
      g.add(top, body);
      sc.add(g);
      const M = { g, topM, crest, lab, flash: 0, ph: i * 1.3 };
      P3.rampM.push(M);
      D.push(t => {
        M.flash = Math.max(0, M.flash - 0.035);
        topM.emissiveIntensity = 0.5 + Math.sin(t * 3 + M.ph) * 0.12 + M.flash * 1.6;
        crest.scale.y = 1 + M.flash * 2;
        lab.position.y = 1.35 + Math.sin(t * 2 + M.ph) * 0.06;
        if (P3.cam) lab.visible = Math.hypot(P3.cam.position.x - R.x, P3.cam.position.z - R.z) > 5.5;
      });
    });
    // anéis turbo
    const archG = new T.TorusGeometry(1.32, 0.1, 10, 36, Math.PI), archInG = new T.TorusGeometry(1.2, 0.045, 8, 36, Math.PI);
    const archM = new T.MeshStandardMaterial({ color: 0x262f34, metalness: 0.75, roughness: 0.25 });
    const padT = canvasTex(256, 256, (x, w, h) => {
      x.fillStyle = '#171f23'; x.fillRect(0, 0, w, h);
      x.strokeStyle = 'rgba(148,182,202,.6)'; x.lineWidth = 6; x.strokeRect(8, 8, w - 16, h - 16);
      x.font = '900 52px "Lilita One","Chakra Petch",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle';
      x.save(); x.translate(w / 2, h / 2); x.rotate(-Math.PI / 2); x.fillStyle = '#94b6ca'; x.shadowColor = '#94b6ca'; x.shadowBlur = 16; x.fillText('TURBO', 0, 4); x.restore();
    });
    const barG = new T.BoxGeometry(TURBOS[0].w * 1.6, 0.04, 0.12);
    TURBOS.forEach((R, i) => {
      const g = new T.Group(); g.position.set(R.x, 0, R.z); g.rotation.y = R.a;
      const inM = new T.MeshBasicMaterial({ color: 0x94b6ca, transparent: true, opacity: 0.9 });
      for (const uz of [-0.42, 0.42]) {
        const a = new T.Mesh(archG, archM); a.position.z = uz; a.castShadow = true; g.add(a);
        const b = new T.Mesh(archInG, inM); b.position.z = uz; g.add(b);
      }
      const pad = new T.Mesh(new T.PlaneGeometry(R.w * 2, R.l * 2 + 0.9), new T.MeshStandardMaterial({ map: padT, emissive: 0xffffff, emissiveMap: padT, emissiveIntensity: 0.6, roughness: 0.4, metalness: 0.3 }));
      pad.rotation.x = -Math.PI / 2; pad.position.y = 0.015; pad.receiveShadow = true; g.add(pad);
      const bars = [];
      for (const uz of [-0.9, -0.62, -0.34, 0.34, 0.62, 0.9]) {
        const b = new T.Mesh(barG, new T.MeshBasicMaterial({ color: 0x94b6ca, transparent: true, opacity: 0.3 })); b.position.set(0, 0.03, uz * (R.l + 0.45) / 0.9); g.add(b); bars.push([b, Math.abs(uz)]);
      }
      const glow = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: 0x94b6ca, transparent: true, opacity: 0.35, depthWrite: false, blending: T.AdditiveBlending }));
      glow.scale.set(3.4, 3.4, 1); glow.position.y = 0.9; g.add(glow);
      sc.add(g);
      const M = { g, inM, flash: 0 };
      P3.turboM.push(M);
      D.push(t => {
        M.flash = Math.max(0, M.flash - 0.03);
        for (const [b, d] of bars) { const k = (Math.sin(t * 8 - d * 7) + 1) / 2; b.material.opacity = 0.18 + k * 0.7 + M.flash * 0.4; }
        inM.opacity = 0.65 + Math.sin(t * 5) * 0.2 + M.flash * 0.3;
        glow.material.opacity = 0.28 + M.flash * 0.6;
      });
    });
  }
  // pilares de ricochete: cristal sobre base hexagonal, anel girando e brilho quando a esfera bate
  function buildBumps(sc) {
    const T = window.THREE; P3.bumpM = [];
    const baseG = new T.CylinderGeometry(0.78, 0.9, 0.22, 6), crG = new T.OctahedronGeometry(0.5, 0), ringG = new T.TorusGeometry(0.72, 0.045, 6, 36);
    const baseM = new T.MeshStandardMaterial({ color: 0x1d262b, metalness: 0.6, roughness: 0.35, emissive: 0x0d1418 });
    BUMPS.forEach((B, i) => {
      const g = new T.Group(); g.position.set(B.x, 0, B.z);
      const base = new T.Mesh(baseG, baseM); base.position.y = 0.11; base.castShadow = base.receiveShadow = true; g.add(base);
      const crM = new T.MeshStandardMaterial({ color: 0xffc8f6, emissive: 0xff5fe0, emissiveIntensity: 0.6, roughness: 0.15, metalness: 0.1, flatShading: true, transparent: true, opacity: 0.92 });
      const cr = new T.Mesh(crG, crM); cr.scale.set(0.95, 1.9, 0.95); cr.position.y = 1.15; cr.castShadow = true; g.add(cr);
      const rgM = new T.MeshBasicMaterial({ color: 0xff8af0, transparent: true, opacity: 0.8, blending: T.AdditiveBlending, depthWrite: false });
      const rg = new T.Mesh(ringG, rgM); rg.rotation.x = Math.PI / 2; rg.position.y = 0.3; g.add(rg);
      const gl = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: 0xff7ae6, transparent: true, opacity: 0.4, depthWrite: false, blending: T.AdditiveBlending }));
      gl.scale.set(3, 3, 1); gl.position.y = 1.1; g.add(gl);
      sc.add(g);
      const M = { flash: 0 }; P3.bumpM.push(M);
      P3.deco.push(t => {
        M.flash = Math.max(0, M.flash - 0.035);
        cr.rotation.y = t * 0.6 + i; cr.position.y = 1.15 + Math.sin(t * 1.6 + i) * 0.08;
        crM.emissiveIntensity = 0.55 + Math.sin(t * 3 + i) * 0.15 + M.flash * 2.2;
        rg.scale.setScalar(1 + M.flash * 0.6); rg.position.y = 0.3 + Math.sin(t * 2 + i) * 0.1; rgM.opacity = 0.6 + M.flash * 0.4;
        gl.material.opacity = 0.32 + M.flash * 0.6;
      });
    });
  }
  // arena maior: obeliscos de energia ao redor, telões com o placar e um anel de runas no céu
  function buildArenaPlus(sc) {
    const T = window.THREE;
    const obM = new T.MeshStandardMaterial({ color: 0x1a2328, metalness: 0.55, roughness: 0.4, emissive: 0x0b1216 });
    const obG = new T.CylinderGeometry(0.35, 0.75, 7.5, 6), capG = new T.OctahedronGeometry(0.6, 0);
    const beamG = new T.CylinderGeometry(0.08, 0.35, 26, 8, 1, true);
    const obs = [];
    for (let i = 0; i < 8; i++) {
      const a = (i + 0.5) / 8 * Math.PI * 2, R0 = RA + 7.5;
      const x = Math.cos(a) * R0, z = Math.sin(a) * R0;
      if (x < -RA && Math.abs(z) < 9) continue; // deixa o Dragão Titã livre
      const g = new T.Group(); g.position.set(x, -0.6, z);
      const ob = new T.Mesh(obG, obM); ob.position.y = 3.75; g.add(ob);
      const cpM = new T.MeshBasicMaterial({ color: 0x8fe6ff }); const cp = new T.Mesh(capG, cpM); cp.position.y = 8.1; g.add(cp);
      const bm = new T.Mesh(beamG, new T.MeshBasicMaterial({ color: 0x7fdcff, transparent: true, opacity: 0.12, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide })); bm.position.y = 21; g.add(bm);
      const gl = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: 0x8fe6ff, transparent: true, opacity: 0.7, depthWrite: false, blending: T.AdditiveBlending })); gl.scale.set(3.2, 3.2, 1); gl.position.y = 8.1; g.add(gl);
      sc.add(g); obs.push({ cp, bm, gl, i });
    }
    // telões holográficos com o placar
    const scr = [];
    const mkScreen = (x, z, ry) => {
      const cv = document.createElement('canvas'); cv.width = 512; cv.height = 256;
      const tx = new T.CanvasTexture(cv);
      const m = new T.Mesh(new T.PlaneGeometry(7.2, 3.6), new T.MeshBasicMaterial({ map: tx, transparent: true, opacity: 0.92, depthWrite: false, side: T.DoubleSide }));
      m.position.set(x, 8.6, z); m.rotation.y = ry; sc.add(m);
      const fr = new T.Mesh(new T.PlaneGeometry(7.6, 4.0), new T.MeshBasicMaterial({ color: 0x0a1218, transparent: true, opacity: 0.7, side: T.DoubleSide })); fr.position.copy(m.position); fr.rotation.y = ry; fr.translateZ(-0.05); sc.add(fr);
      scr.push({ cv, tx, m });
    };
    mkScreen(RA + 4.5, 0, -Math.PI / 2);
    mkScreen(0, -(RA + 5.5), 0);
    let key = '';
    const draw = t => {
      const k = PORT.caps.p.length + ':' + PORT.caps.a.length + ':' + (PORT.turn || '') + ':' + (Math.floor(t * 2) % 2);
      if (k === key) return; key = k;
      for (const S of scr) {
        const x = S.cv.getContext('2d'), w = 512, h = 256;
        x.clearRect(0, 0, w, h);
        const g = x.createLinearGradient(0, 0, 0, h); g.addColorStop(0, 'rgba(12,30,40,.92)'); g.addColorStop(1, 'rgba(6,14,20,.92)');
        x.fillStyle = g; x.fillRect(0, 0, w, h);
        x.strokeStyle = 'rgba(127,220,255,.8)'; x.lineWidth = 4; x.strokeRect(6, 6, w - 12, h - 12);
        x.fillStyle = 'rgba(127,220,255,.08)'; for (let y = 10; y < h; y += 6) x.fillRect(8, y, w - 16, 2);
        x.textAlign = 'center'; x.textBaseline = 'middle';
        x.font = '700 26px "Chakra Petch",sans-serif'; x.fillStyle = '#9fdcf0'; x.fillText(L('CAMPO DE PORTAIS', 'PORTAL FIELD'), w / 2, 40);
        x.font = '900 110px "Chakra Petch",sans-serif';
        x.fillStyle = '#5ef0ff'; x.shadowColor = '#5ef0ff'; x.shadowBlur = 18; x.fillText(String(PORT.caps.p.length), w * 0.27, 145);
        x.fillStyle = '#ff7a9c'; x.shadowColor = '#ff7a9c'; x.fillText(String(PORT.caps.a.length), w * 0.73, 145);
        x.shadowBlur = 0; x.fillStyle = '#cfe3f2'; x.font = '900 60px "Chakra Petch",sans-serif'; x.fillText('×', w / 2, 145);
        x.font = '700 24px Inter,sans-serif'; x.fillStyle = '#5ef0ff'; x.fillText(L('VOCÊ', 'YOU'), w * 0.27, 222);
        x.fillStyle = '#ff7a9c'; x.fillText((pName() || L('RIVAL', 'RIVAL')).toUpperCase().slice(0, 12), w * 0.73, 222);
        if (PORT.turn && (Math.floor(t * 2) % 2)) { x.fillStyle = PORT.turn === 'p' ? '#5ef0ff' : '#ff7a9c'; x.beginPath(); x.arc(PORT.turn === 'p' ? w * 0.27 : w * 0.73, 75, 7, 0, Math.PI * 2); x.fill(); }
        S.tx.needsUpdate = true;
      }
    };
    // anel de runas girando no céu
    const rT = canvasTex(1024, 64, (x, w, h) => { x.fillStyle = 'rgba(0,0,0,0)'; x.fillRect(0, 0, w, h); x.font = '700 44px "Chakra Petch",sans-serif'; x.fillStyle = '#9fe8ff'; x.textBaseline = 'middle'; const s = 'ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ'; for (let i = 0; i < 26; i++) x.fillText(s[i % s.length], 10 + i * 39, h / 2); });
    rT.wrapS = T.RepeatWrapping; rT.repeat.set(4, 1);
    const ring = new T.Mesh(new T.CylinderGeometry(RA + 9, RA + 9, 1.4, 64, 1, true), new T.MeshBasicMaterial({ map: rT, transparent: true, opacity: 0.45, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
    ring.position.y = 13; sc.add(ring);
    P3.deco.push(t => {
      for (const o of obs) { o.cp.rotation.y = t * 0.8 + o.i; o.gl.material.opacity = 0.5 + Math.sin(t * 2 + o.i) * 0.2; o.bm.material.opacity = 0.08 + Math.sin(t * 1.3 + o.i * 0.7) * 0.05; }
      ring.rotation.y = t * 0.03;
      draw(t);
    });
  }
  // poeira de luz subindo pela arena
  function buildMotes(sc) {
    const T = window.THREE, N = 90;
    const pos = new Float32Array(N * 3), cl = new Float32Array(N * 3), sp = [], tc = new T.Color();
    const pal = ['#80aac1', '#92b5c9', '#9dbdcf', '#6d9db7'];
    for (let i = 0; i < N; i++) {
      const a = Math.random() * Math.PI * 2, r = Math.sqrt(Math.random()) * (RA + 6);
      pos[i * 3] = Math.cos(a) * r; pos[i * 3 + 1] = Math.random() * 7; pos[i * 3 + 2] = Math.sin(a) * r;
      tc.set(pal[i % pal.length]); cl[i * 3] = tc.r; cl[i * 3 + 1] = tc.g; cl[i * 3 + 2] = tc.b;
      sp.push(0.25 + Math.random() * 0.5);
    }
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('color', new T.BufferAttribute(cl, 3));
    const m = new T.Points(g, new T.PointsMaterial({ size: 0.16, map: P3.glowTex, vertexColors: true, transparent: true, opacity: 0.85, depthWrite: false, blending: T.AdditiveBlending }));
    m.frustumCulled = false; sc.add(m); P3.motes = m;
    P3.deco.push(t => {
      const dt = 1 / 60;
      for (let i = 0; i < N; i++) {
        let y = pos[i * 3 + 1] + sp[i] * dt;
        if (y > 7.5) y = 0;
        pos[i * 3 + 1] = y; pos[i * 3] += Math.sin(t * 0.7 + i) * 0.004;
      }
      g.attributes.position.needsUpdate = true;
    });
  }
  function decoFrame(dt) { if (P3.deco && P3.deco.length) for (const f of P3.deco) f(P3.t); if (P3.titan) titanFrame(dt); if (P3.vc) vcFrame(dt); }

  /* ============ Dragão Titã ============ */
  function titPos(u, off, out) { const p = titPosL(u, off, out); if ((TIT.sg || 1) < 0) { p.x = -p.x; p.z = -p.z; } return p; }
  function titPosL(u, off, out) {
    const T = window.THREE, TT = P3.titan;
    const c = TT.curve.getPointAt(u), tg = TT.curve.getTangentAt(u);
    const sd = new T.Vector3().crossVectors(tg, new T.Vector3(0, 1, 0)).normalize();
    const rr = TIT.RT * titF(u) + BR, h = Math.sqrt(Math.max(0.01, rr * rr - off * off));
    return (out || new T.Vector3()).copy(c).addScaledVector(sd, off).add(new T.Vector3(0, h, 0));
  }
  function buildTitan(sc) {
    const T = window.THREE;
    const curve = new T.CatmullRomCurve3([[-WALL - 0.25, -0.45, 0], [-14.4, 0.15, 0.7], [-18.4, 1.8, -0.9], [-20.3, 3.7, -6.2], [-18.7, 5.2, -11.9], [-14.4, 5.9, -15.4], [-11.0, 5.7, -16.0]].map(p => new T.Vector3(...p)), false, 'catmullrom', 0.5);
    P3.titan = { curve };
    const N = 110, M = 16;
    // v48: escamas de verdade (textura + relevo) e veios de energia brilhando
    const bodyM = new T.MeshStandardMaterial({ color: 0x36434a, roughness: 0.55, metalness: 0.25, flatShading: true, emissive: 0x0f161a });
    const scT = canvasTex(512, 256, (x, w, h) => {
      const bg = x.createLinearGradient(0, 0, 0, h); bg.addColorStop(0, '#26343b'); bg.addColorStop(0.5, '#41545d'); bg.addColorStop(1, '#26343b');
      x.fillStyle = bg; x.fillRect(0, 0, w, h);
      const R0 = 16;
      for (let r = -1; r < h / (R0 * 0.9) + 1; r++) for (let c = -1; c < w / (R0 * 1.6) + 1; c++) {
        const cx = c * R0 * 1.6 + (r % 2 ? R0 * 0.8 : 0), cy = r * R0 * 0.9;
        const g = x.createRadialGradient(cx, cy - R0 * 0.4, 2, cx, cy, R0 * 1.1);
        g.addColorStop(0, 'rgba(150,180,192,.9)'); g.addColorStop(0.6, 'rgba(70,92,102,.95)'); g.addColorStop(1, 'rgba(18,26,30,1)');
        x.fillStyle = g; x.beginPath(); x.arc(cx, cy, R0, 0, Math.PI); x.closePath(); x.fill();
        x.strokeStyle = 'rgba(8,12,14,.8)'; x.lineWidth = 2; x.beginPath(); x.arc(cx, cy, R0, 0, Math.PI); x.stroke();
      }
    });
    scT.wrapS = scT.wrapT = T.RepeatWrapping; scT.repeat.set(30, 3);
    const vnT = canvasTex(512, 128, (x, w, h) => {
      x.fillStyle = '#000'; x.fillRect(0, 0, w, h);
      x.strokeStyle = '#ffffff'; x.lineCap = 'round'; x.shadowColor = '#ffffff'; x.shadowBlur = 6;
      for (const y0 of [h * 0.5, h * 0.06, h * 0.94]) {
        x.lineWidth = y0 === h * 0.5 ? 3 : 2; x.beginPath();
        for (let i = 0; i <= w; i += 16) x.lineTo(i, y0 + Math.sin(i * 0.05) * 6 + (i % 32 ? 3 : -3));
        x.stroke();
      }
    });
    vnT.wrapS = vnT.wrapT = T.RepeatWrapping; vnT.repeat.set(8, 2);
    const skinM = new T.MeshStandardMaterial({ map: scT, bumpMap: scT, bumpScale: 0.08, color: 0xb6c8d0, roughness: 0.48, metalness: 0.3, emissive: 0x47c8ff, emissiveMap: vnT, emissiveIntensity: 0.75 });
    const geo = new T.TubeGeometry(curve, N, TIT.RT, M, false);
    const pa = geo.attributes.position, v = new T.Vector3();
    for (let i = 0; i <= N; i++) {
      const u = i / N, c = curve.getPointAt(u), f = titF(u);
      for (let j = 0; j <= M; j++) { const k = i * (M + 1) + j; v.fromBufferAttribute(pa, k).sub(c).multiplyScalar(f).add(c); pa.setXYZ(k, v.x, v.y, v.z); }
    }
    geo.computeVertexNormals();
    const body = new T.Mesh(geo, skinM); body.castShadow = true; body.receiveShadow = true; sc.add(body);
    // runas na espinha: acendem quando a esfera passa por cima
    const runes = [];
    const runeG = new T.BoxGeometry(0.5, 0.05, 0.32);
    for (let i = 0; i < 26; i++) {
      const u = 0.06 + i * 0.035; if (u > 0.97) break;
      const m = new T.Mesh(runeG, new T.MeshBasicMaterial({ color: 0x4fd0ff, transparent: true, opacity: 0.3, blending: T.AdditiveBlending, depthWrite: false }));
      const p = titPosL(u, 0); p.y += 0.02 - BR + 0.04;
      m.position.copy(p); const tg = curve.getTangentAt(u); m.lookAt(p.clone().add(tg)); m.rotateY(Math.PI / 2);
      sc.add(m); runes.push({ m, lit: 0 });
    }
    // asas gigantes de membrana, presas no meio do corpo
    const wings = [];
    try {
      const boneM = new T.MeshStandardMaterial({ color: 0x5d7480, roughness: 0.4, metalness: 0.35, emissive: 0x1a3440 });
      const memT = canvasTex(256, 256, (x, w, h) => {
        const g = x.createLinearGradient(0, 0, w, h); g.addColorStop(0, '#1d2d36'); g.addColorStop(0.6, '#2b4656'); g.addColorStop(1, '#4a7d94');
        x.fillStyle = g; x.fillRect(0, 0, w, h);
        x.strokeStyle = 'rgba(120,220,255,.35)'; x.lineWidth = 1.5;
        for (let i = 0; i < 26; i++) { x.beginPath(); let px = Math.random() * w, py = Math.random() * h; x.moveTo(px, py); for (let k = 0; k < 5; k++) { px += (Math.random() - 0.3) * 40; py += (Math.random() - 0.5) * 40; x.lineTo(px, py); } x.stroke(); }
      });
      const memM = new T.MeshStandardMaterial({ map: memT, color: 0xe2f2fa, roughness: 0.6, metalness: 0.05, emissive: 0x2fa8d8, emissiveMap: memT, emissiveIntensity: 1.1, transparent: true, opacity: 0.8, side: T.DoubleSide, depthWrite: false });
      const edgeM = new T.MeshBasicMaterial({ color: 0x8fe6ff, transparent: true, opacity: 0.9, blending: T.AdditiveBlending, depthWrite: false });
      const pts = { root: [0, 0], el: [2.6, 2.3], wr: [5.3, 3.5], f1: [9.4, 4.4], f2: [8.9, 1.2], f3: [7.2, -1.5], f4: [4.5, -2.6], tail: [1.1, -1.1] };
      const sh = new T.Shape(); const P = k => pts[k];
      sh.moveTo(...P('root')); sh.lineTo(...P('el')); sh.lineTo(...P('wr')); sh.lineTo(...P('f1'));
      const scal = (a, b) => { const A = P(a), B = P(b), W = P('wr'); sh.quadraticCurveTo((A[0] + B[0]) / 2 * 0.72 + W[0] * 0.28, (A[1] + B[1]) / 2 * 0.72 + W[1] * 0.28, B[0], B[1]); };
      scal('f1', 'f2'); scal('f2', 'f3'); scal('f3', 'f4');
      sh.quadraticCurveTo(2.6, -1.4, ...P('tail')); sh.lineTo(...P('root'));
      const memG = new T.ShapeGeometry(sh, 10); memG.rotateX(-Math.PI / 2);
      { const uv = memG.attributes.uv, pp = memG.attributes.position; for (let i = 0; i < uv.count; i++) uv.setXY(i, pp.getX(i) / 9.5, -pp.getZ(i) / 7 + 0.4); }
      const bone = (a, b, r) => {
        const A = new T.Vector3(a[0], 0, -a[1]), B = new T.Vector3(b[0], 0, -b[1]), d = B.clone().sub(A), L0 = d.length();
        const m = new T.Mesh(new T.CylinderGeometry(r * 0.6, r, L0, 7), boneM);
        m.position.copy(A).addScaledVector(d, 0.5); m.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), d.normalize()); return m;
      };
      const u0 = 0.5, c0 = curve.getPointAt(u0), tg0 = curve.getTangentAt(u0), up = new T.Vector3(0, 1, 0);
      const sd0 = new T.Vector3().crossVectors(tg0, up).normalize();
      for (const sg of [-1, 1]) {
        const X = sd0.clone().multiplyScalar(sg), Y = up.clone(), Z = new T.Vector3().crossVectors(X, Y).normalize();
        const piv = new T.Group(); piv.quaternion.setFromRotationMatrix(new T.Matrix4().makeBasis(X, Y, Z));
        piv.position.copy(c0).addScaledVector(X, TIT.RT * titF(u0) * 0.7).add(new T.Vector3(0, TIT.RT * 0.6, 0));
        const wg = new T.Group(); piv.add(wg);
        const inner = new T.Group(); inner.scale.set(0.95, 0.95, 0.95 * (Z.dot(tg0) > 0 ? -1 : 1)); wg.add(inner);
        const mem = new T.Mesh(memG, memM); mem.renderOrder = 2; inner.add(mem);
        // contorno de neon da membrana
        const op = sh.getPoints(8).map(p => new T.Vector3(p.x, 0.02, -p.y));
        inner.add(new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(op, true), 120, 0.06, 4, true), edgeM));
        for (const [a, b, r] of [['root', 'el', 0.24], ['el', 'wr', 0.2], ['wr', 'f1', 0.12], ['wr', 'f2', 0.11], ['wr', 'f3', 0.1], ['wr', 'f4', 0.09]]) inner.add(bone(P(a), P(b), r));
        const claw = new T.Mesh(new T.ConeGeometry(0.16, 0.7, 5), boneM); claw.position.set(P('wr')[0], 0.2, -P('wr')[1]); claw.rotation.z = -0.8; inner.add(claw);
        sc.add(piv); wings.push({ wg, sg });
      }
    } catch (e) { console.warn('titan wings', e); }
    // trilho brilhante nas costas (mostra o caminho da esfera)
    const top = []; for (let i = 0; i <= 60; i++) { const u = i / 60; top.push(curve.getPointAt(u).add(new T.Vector3(0, TIT.RT * titF(u) + 0.03, 0))); }
    const railM = new T.MeshBasicMaterial({ color: 0x81aac1, transparent: true, opacity: 0.85, blending: T.AdditiveBlending, depthWrite: false });
    sc.add(new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(top), 80, 0.07, 5, false), railM));
    // espinhos de cristal dos lados
    const spM = new T.MeshStandardMaterial({ color: 0x6295b2, emissive: 0x253d4b, roughness: 0.25, flatShading: true });
    const coneG = new T.ConeGeometry(1, 1, 5), up = new T.Vector3(0, 1, 0);
    for (let u = 0.07; u < 0.985; u += 0.042) {
      const c = curve.getPointAt(u), tg = curve.getTangentAt(u), f = titF(u);
      const sd = new T.Vector3().crossVectors(tg, up).normalize();
      for (const sg of [-1, 1]) {
        const dir = sd.clone().multiplyScalar(sg * Math.sin(1.0)).addScaledVector(up, Math.cos(1.0)).normalize();
        const h = 0.5 + 0.9 * f + Math.random() * 0.4;
        const m = new T.Mesh(coneG, spM); m.scale.set(0.22 * f + 0.06, h, 0.22 * f + 0.06);
        m.quaternion.setFromUnitVectors(up, dir); m.position.copy(c).addScaledVector(dir, TIT.RT * f * 0.92 + h * 0.4);
        sc.add(m);
      }
    }
    // cabeça
    const end = curve.getPointAt(1), LP = { x: TIT.L.x * (TIT.sg || 1), z: TIT.L.z * (TIT.sg || 1) };
    const head = new T.Group(); head.position.set(end.x + 0.9, end.y + 0.1, end.z + 1.4);
    head.lookAt(LP.x, end.y - 1.6, LP.z);
    const hg = new T.Group(); head.add(hg);
    const skull = new T.Mesh(new T.DodecahedronGeometry(1, 0), bodyM); skull.scale.set(1.45, 1.1, 1.75); hg.add(skull);
    // chifres extras, espinhos nas bochechas e boca brilhando
    for (const sg of [-1, 1]) {
      for (let i = 0; i < 3; i++) { const hn = new T.Mesh(new T.ConeGeometry(1, 1, 5), new T.MeshStandardMaterial({ color: 0x8fb6c9, emissive: 0x23485a, roughness: 0.3, flatShading: true })); hn.scale.set(0.16 - i * 0.03, 1.1 - i * 0.2, 0.16 - i * 0.03); hn.position.set(sg * (1.05 + i * 0.12), 0.35 - i * 0.18, -0.4 - i * 0.45); hn.rotation.set(-1.3, 0, sg * -1.0); hg.add(hn); }
      const ck = new T.Mesh(new T.ConeGeometry(0.14, 0.7, 4), bodyM); ck.position.set(sg * 0.95, -0.35, 0.6); ck.rotation.set(-0.6, 0, sg * -1.3); hg.add(ck);
    }
    const mouthP = new T.Object3D(); mouthP.position.set(0, -0.15, 2.9); hg.add(mouthP);
    const mouthL = new T.PointLight(0x7fdcff, 1.5, 9); mouthL.position.set(0, -0.2, 2.4); hg.add(mouthL);
    const core = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: 0x9fe8ff, transparent: true, opacity: 0.0, depthWrite: false, blending: T.AdditiveBlending })); core.scale.set(2.6, 2.6, 1); core.position.set(0, -0.2, 2.2); hg.add(core);
    const snout = new T.Mesh(new T.BoxGeometry(1.5, 0.75, 2.1), bodyM); snout.position.set(0, 0.1, 1.85); hg.add(snout);
    const jaw = new T.Group(); jaw.position.set(0, -0.35, 0.7); hg.add(jaw);
    const jm = new T.Mesh(new T.BoxGeometry(1.3, 0.38, 2.3), bodyM); jm.position.set(0, -0.2, 1.15); jaw.add(jm);
    const toothM = new T.MeshStandardMaterial({ color: 0xf6f4f9, roughness: 0.4, flatShading: true });
    for (let i = 0; i < 5; i++) for (const sg of [-1, 1]) {
      const t1 = new T.Mesh(coneG, toothM); t1.scale.set(0.09, 0.3, 0.09); t1.position.set(sg * 0.6, -0.12, 1.0 + i * 0.4); t1.rotation.x = Math.PI; hg.add(t1);
      const t2 = new T.Mesh(coneG, toothM); t2.scale.set(0.08, 0.26, 0.08); t2.position.set(sg * 0.52, 0.08, 0.6 + i * 0.4); jaw.add(t2);
    }
    for (const sg of [-1, 1]) {
      const horn = new T.Mesh(coneG, spM); horn.scale.set(0.28, 1.9, 0.28); horn.position.set(sg * 0.75, 0.95, -0.7); horn.rotation.set(-1.05, 0, sg * -0.35); hg.add(horn);
      const eye = new T.Mesh(new T.SphereGeometry(0.2, 10, 8), new T.MeshBasicMaterial({ color: 0xbff3ff })); eye.position.set(sg * 0.66, 0.45, 1.05); hg.add(eye);
      const eg = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: 0x5fd8ff, transparent: true, opacity: 0.95, depthWrite: false, blending: T.AdditiveBlending })); eg.scale.set(1.3, 1.3, 1); eg.position.copy(eye.position); hg.add(eg);
      (P3.titEyes = P3.titEyes || []).push(eg);
    }
    for (let i = 0; i < 3; i++) { const cr = new T.Mesh(coneG, spM); cr.scale.set(0.2, 0.8 - i * 0.15, 0.2); cr.position.set(0, 1.05 - i * 0.08, 0.3 - i * 0.55); cr.rotation.x = -0.5; hg.add(cr); }
    const mg = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: 0x81aac1, transparent: true, opacity: 0.85, depthWrite: false, blending: T.AdditiveBlending })); mg.scale.set(1.8, 1.8, 1); mg.position.set(0, -0.2, 2.0); hg.add(mg);
    hg.traverse(o => { if (o.isMesh) o.castShadow = false; }); // a sombra da cabeça cairia fora da arena
    sc.add(head);
    // arco de entrada na grade + setas no chão
    const archM = new T.MeshStandardMaterial({ color: 0x212b30, emissive: 0x6a9bb6, emissiveIntensity: 0.55, roughness: 0.4, metalness: 0.3 });
    const ax = -(WALL + 0.55);
    for (const sg of [-1, 1]) { const p = new T.Mesh(new T.BoxGeometry(0.4, 3.8, 0.4), archM); p.position.set(ax, 1.9, sg * (TIT.gw + 0.3)); sc.add(p); }
    const beam = new T.Mesh(new T.BoxGeometry(0.45, 0.4, TIT.gw * 2 + 1.0), archM); beam.position.set(ax, 3.95, 0); sc.add(beam);
    const signT = canvasTex(256, 96, (x, w, h) => { x.fillStyle = 'rgba(14,20,23,.9)'; x.fillRect(4, 4, w - 8, h - 8); x.lineWidth = 6; x.strokeStyle = '#81aac1'; x.strokeRect(4, 4, w - 8, h - 8); x.font = '900 46px "Lilita One","Chakra Petch",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillStyle = '#fff'; x.fillText(L('TITÃ ▲', 'TITAN ▲'), w / 2, h / 2 + 3); });
    const sign = new T.Sprite(new T.SpriteMaterial({ map: signT, transparent: true, depthWrite: false })); sign.scale.set(2.6, 0.98, 1); sign.position.set(ax + 0.2, 4.9, 0); sc.add(sign);
    const chT = canvasTex(128, 128, (x) => { x.strokeStyle = '#fff'; x.lineWidth = 16; x.lineCap = 'round'; x.lineJoin = 'round'; for (const y of [30, 78]) { x.beginPath(); x.moveTo(24, y + 26); x.lineTo(64, y - 8); x.lineTo(104, y + 26); x.stroke(); } });
    chT.wrapS = chT.wrapT = T.RepeatWrapping; chT.repeat.set(1, 2);
    const chM = new T.MeshBasicMaterial({ map: chT, color: 0x81aac1, transparent: true, opacity: 0.8, blending: T.AdditiveBlending, depthWrite: false });
    const ch = new T.Mesh(new T.PlaneGeometry(TIT.gw * 1.7, 3.2), chM); ch.rotation.x = -Math.PI / 2; ch.rotation.z = Math.PI / 2; ch.position.set(-(WALL - 1.5), 0.03, 0); sc.add(ch);
    // esferas de Poder nas costas do dragão
    const A = gemAssets(), orbs = [], offs = [0, -0.7, 0.7, 0, 0.75, -0.75, 0, 0.6];
    offs.forEach((o, i) => {
      const u = 0.17 + i * 0.096, off = o * titF(u);
      const g = new T.Group(); const core = new T.Mesh(A.geo, A.mat); core.position.y = 0.1; const lab = new T.Sprite(A.labM); lab.scale.set(0.8, 0.4, 1); lab.position.y = 0.62;
      g.add(core, lab); g.position.copy(titPosL(u, off)); sc.add(g);
      orbs.push({ g, core, u, off, got: false, dead: 0 });
    });
    Object.assign(P3.titan, { head, hg, jaw, chT, signS: sign, orbs, roar: 0, runes, wings, mouthP, mouthL, core, eyes: P3.titEyes || [], boost: 0, vnT });
    P3.titEyes = null;
  }
  function titanFrame(dt) {
    const TT = P3.titan, t = P3.t;
    TT.chT.offset.y = (TT.chT.offset.y - dt * 0.9) % 1;
    if (TT.roar > 0) { TT.roar += dt; if (TT.roar > 1.1) TT.roar = 0; }
    const r = TT.roar > 0 ? Math.sin(Math.min(1, TT.roar / 1.1) * Math.PI) : 0;
    TT.jaw.rotation.x = 0.22 + Math.sin(t * 1.4) * 0.07 + r * 0.55;
    TT.hg.rotation.x = Math.sin(t * 0.9) * 0.05 - r * 0.35;
    TT.hg.position.y = Math.sin(t * 0.9) * 0.12;
    TT.signS.position.y = 4.9 + Math.sin(t * 2.2) * 0.12;
    // v48: asas batendo (mais forte enquanto alguém passa), runas, olhos e boca
    const rideOn = !!(P3.roll && P3.roll.ride) || (P3.ball && P3.ball.position.y > 1.2 && P3.camMode === 'ride');
    TT.boost = rideOn ? Math.min(1, TT.boost + dt * 2) : Math.max(0, TT.boost - dt * 0.5);
    const bst = TT.boost;
    TT.flp = (TT.flp || 0) + dt * (0.8 + bst * 2.6);
    for (const wn of TT.wings || []) wn.wg.rotation.z = 0.8 + Math.sin(TT.flp) * (0.12 + bst * 0.3) + bst * 0.15;
    if (TT.vnT) TT.vnT.offset.x = (TT.vnT.offset.x - dt * (0.05 + bst * 0.6)) % 1;
    const bp = P3.ball && rideOn ? P3.ball.position : null;
    for (const rn of TT.runes || []) {
      if (bp) { if (!rn.wp) rn.wp = rn.m.getWorldPosition(new window.THREE.Vector3()); if (Math.hypot(rn.wp.x - bp.x, rn.wp.y - bp.y, rn.wp.z - bp.z) < 1.4) rn.lit = 1; }
      rn.lit = Math.max(0, rn.lit - dt * 0.35);
      rn.m.material.opacity = 0.22 + rn.lit * 0.75 + Math.sin(t * 2 + rn.m.position.x) * 0.05;
      rn.m.material.color.setHex(rn.lit > 0.05 ? 0xff8af0 : 0x4fd0ff);
    }
    for (const e of TT.eyes || []) { e.material.color.setHex(bst > 0.1 ? 0xff7ae6 : 0x5fd8ff); e.scale.setScalar(1.3 + bst * 0.9 + Math.sin(t * 6) * 0.08); }
    if (TT.mouthL) TT.mouthL.intensity = 1.2 + r * 7 + bst * 2;
    if (TT.core) TT.core.material.opacity = Math.min(1, r * 1.1 + bst * 0.3);
    for (const o of TT.orbs) {
      if (o.got) { if (o.dead < 1) { o.dead = Math.min(1, o.dead + dt * 2.5); o.g.scale.setScalar(Math.max(0.01, 1.4 * (1 - o.dead))); o.g.position.y += dt * 3; } continue; }
      o.core.rotation.y += dt * 2.6; o.core.position.y = 0.1 + Math.sin(t * 3 + o.u * 20) * 0.08;
    }
  }
  function titRideFx() {
    const TT = P3.titan; if (!TT) return;
    TT.boost = 1; flash('#ffb8f4', 200); sfx('gong');
    for (const rn of TT.runes || []) rn.lit = Math.max(rn.lit, 0.15);
  }
  // sopro do Titã: a cabeça cospe a esfera com uma rajada de energia
  function titBreath() {
    const T = window.THREE, TT = P3.titan; if (!TT || !TT.mouthP) return;
    const at = TT.mouthP.getWorldPosition(new T.Vector3());
    const dir = new T.Vector3(TIT.L.x - at.x, -at.y * 0.6, TIT.L.z - at.z).normalize();
    P3.parts.emit(at, '#7fdcff', 46, 9, 0, { dir, spread: 0.22, g: 0, life: 0.7, drag: 0.94 });
    P3.parts.emit(at, '#ff8af0', 26, 7, 0, { dir, spread: 0.3, g: 0, life: 0.8, drag: 0.94 });
    P3.parts.emit(at, '#ffffff', 18, 5, 0, { dir, spread: 0.15, g: 0, life: 0.5 });
    if (P3.big) P3.big.emit(at, '#9fe8ff', 10, 4, 0, { dir, spread: 0.3, g: 0, life: 0.6 });
    flash('#dff8ff', 160); shake(0.16, 0.45);
    banner(L('SOPRO DO TITÃ!', 'TITAN BREATH!'), 'big', '#7fdcff');
  }
  function startRide(R) {
    const TT = P3.titan;
    R.ride = { ph: 'ride', t: 0, off: 0 }; recEv(R, ['r']);
    R.y = BR; R.vy = 0;
    for (const o of TT.orbs) { if (o.got) { o.got = false; o.dead = 0; o.g.scale.setScalar(1); o.g.position.copy(titPosL(o.u, o.off)); } }
    banner(L('SUBIU NO TITÃ!', 'TITAN RIDE!'), 'big', '#ff5fe0');
    sfx('riser'); shake(0.08, 0.3);
    TT.roar = 0.0001;
    titRideFx();
    P3.camMode = 'ride';
    hudRoll();
  }
  function rideFrame(R, dt) {
    const T = window.THREE, Q = R.ride, TT = P3.titan, ball = P3.ball;
    if (!TT) { R.ride = null; return; }
    const col = ball.userData.top.material.color;
    if (Q.ph === 'ride') {
      Q.t += dt / TIT.dur;
      const u = Math.min(1, Q.t);
      let inp = 0;
      if (R.side === 'p') { const k = P3.keys; inp = clamp((k.ArrowRight || k.KeyD ? 1 : 0) - (k.ArrowLeft || k.KeyA ? 1 : 0) + (P3.dragSteer || 0) * 1.5 + (P3.btnSteer || 0), -1, 1); }
      else { const nx = TT.orbs.find(o => !o.got && o.u > u - 0.01); inp = nx && Math.random() < 0.85 ? clamp((nx.off - Q.off) * 3, -1, 1) * 0.8 : 0; }
      P3.dragSteer = (P3.dragSteer || 0) * Math.pow(0.004, dt);
      const lim = TIT.RT * titF(u) * 0.78;
      Q.off = clamp(Q.off + inp * dt * 3.4, -lim, lim);
      const p = titPos(u, Q.off, Q.p || (Q.p = new T.Vector3()));
      ball.position.copy(p);
      const tg = TT.curve.getTangentAt(u), sp = TT.curve.getLength() / TIT.dur;
      const ax = new T.Vector3(tg.z, 0, -tg.x).normalize().multiplyScalar(TIT.sg || 1);
      ball.userData.spin.quaternion.premultiply(new T.Quaternion().setFromAxisAngle(ax, sp * dt / BR));
      if (Math.random() < 0.8) P3.parts.emit(p, col, 1, 0.4, 0.2, { g: -0.5, life: 1.5 });
      for (const o of TT.orbs) {
        if (o.got || Math.abs(o.u - u) > 0.025 || Math.abs(o.off - Q.off) > 0.55) continue;
        o.got = true; o.dead = 0;
        recEv(R, ['o', TT.orbs.indexOf(o)]);
        R.gem = (R.gem || 0) + GEM_V;
        const at = o.g.getWorldPosition(new T.Vector3());
        P3.parts.emit(at, '#ffd23f', 16, 3, 0.5, { g: 3, life: 1.3 });
        popAt('+' + GEM_V, at, 'up gem'); sfx('holo');
        const c = $('#pxGemC'); if (c) { c.querySelector('b').textContent = '+' + R.gem; c.classList.remove('bump'); void c.offsetWidth; c.classList.add('bump'); }
      }
      const sb = $('#pxSpdI'); if (sb) sb.style.width = '100%';
      if (u >= 1) {
        Q.ph = 'jump'; Q.t = 0; Q.p0 = p.clone(); recEv(R, ['rj']);
        R.gem = (R.gem || 0) + TIT.jump;
        TT.roar = 0.0001; sfx('launch'); shake(0.12, 0.35); titBreath();
        P3.parts.emit(p, '#ff5fe0', 22, 4, 0.5, { g: 2, life: 1.3 }); P3.parts.emit(p, col, 12, 3);
        popAt('+' + TIT.jump + ' ' + L('TITÃ', 'TITAN'), p.clone().setY(p.y + 0.6), 'up gem');
        const c = $('#pxGemC'); if (c) c.querySelector('b').textContent = '+' + R.gem;
      }
    } else {
      Q.t += dt / 0.8;
      const q = Math.min(1, Q.t), L0 = TIT.L;
      ball.position.set(Q.p0.x + (L0.x - Q.p0.x) * q, Q.p0.y * (1 - q) + Math.sin(q * Math.PI) * 2.6 + BR * q, Q.p0.z + (L0.z - Q.p0.z) * q);
      ball.userData.spin.rotation.x -= dt * 12;
      if (Math.random() < 0.8) P3.parts.emit(ball.position, col, 1, 0.3, 0.2, { g: -0.5, life: 1.5 });
      if (q >= 1) {
        R.ride = null; R.y = BR; R.vy = 2.2; recEv(R, ['rl']);
        const vl = Math.hypot(R.b.vx, R.b.vz) || 1;
        P3.fdir = { x: R.b.vx / vl, z: R.b.vz / vl };
        P3.camMode = 'follow';
        P3.parts.emit(new T.Vector3(L0.x, 0.1, L0.z), '#ffffff', 14, 3, 0.6, { g: 4, life: 1.2 });
        sfx('hit'); shake(0.1, 0.3);
        hudRoll();
      }
    }
  }

  /* ============ esferas de Poder no campo (+10 para quem passar por cima) ============ */
  function gemAssets() {
    if (P3.gemA) return P3.gemA;
    const T = window.THREE;
    const lab = canvasTex(128, 64, (x, w, h) => { x.font = '900 44px "Lilita One","Chakra Petch",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.lineWidth = 8; x.strokeStyle = '#121d24'; x.strokeText('+' + GEM_V, w / 2, h / 2 + 2); x.fillStyle = '#74a1bb'; x.fillText('+' + GEM_V, w / 2, h / 2 + 2); });
    P3.gemA = {
      geo: new T.OctahedronGeometry(0.24, 0),
      mat: new T.MeshStandardMaterial({ color: 0x6d9db7, emissive: 0x3d657b, emissiveIntensity: 0.9, metalness: 0.5, roughness: 0.25, flatShading: true }),
      ringG: new T.RingGeometry(0.34, 0.46, 24),
      ringM: new T.MeshBasicMaterial({ color: 0x6d9db7, transparent: true, opacity: 0.7, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }),
      labM: new T.SpriteMaterial({ map: lab, transparent: true, depthWrite: false }),
    };
    return P3.gemA;
  }
  function gemsFill(n) {
    if (!P3.sc) return;
    const T = window.THREE, A = gemAssets();
    P3.gems = (P3.gems || []).filter(G => !G.gone && !(NETP.on && G.dead));
    const busy = NETP.on
      ? (x, z) => P3.gems.some(G => Math.hypot(G.x - x, G.z - z) < 1) || PORT.field.some((f, i) => f && (onSlot(i, 'p').length || onSlot(i, 'a').length) && Math.hypot(SLOTS[i].x - x, SLOTS[i].z - z) < 1.9)
      : (x, z) => P3.gems.some(G => Math.hypot(G.x - x, G.z - z) < 1) ||
      ['p', 'a'].some(s => PORT.units[s].some(u => u.state === 'field' && u.pos && Math.hypot(u.pos.x - x, u.pos.z - z) < 1.3));
    const spots = NETP.on ? seedShuffle(GEM_SPOTS, NETP.rng).map(([x, z]) => NETP.flip ? [-x, -z] : [x, z]) : shuffle(GEM_SPOTS);
    const free = spots.filter(([x, z]) => !busy(x, z));
    let add = Math.min(n, GEM_MAX - P3.gems.length);
    for (const [x, z] of free) {
      if (add-- <= 0) break;
      const g = new T.Group();
      const core = new T.Mesh(A.geo, A.mat); core.position.y = 0.55; core.castShadow = true;
      const ring = new T.Mesh(A.ringG, A.ringM); ring.rotation.x = -Math.PI / 2; ring.position.y = 0.03;
      const lab = new T.Sprite(A.labM); lab.scale.set(0.95, 0.48, 1); lab.position.y = 1.08;
      g.add(core, ring, lab); g.position.set(x, 0, z); g.scale.setScalar(0.01);
      P3.sc.add(g);
      P3.gems.push({ g, core, x, z, ph: Math.random() * 6, born: 0, dead: 0, gone: false, id: NETP.on ? NETP.gid++ : 0 });
    }
  }
  function gemsFrame(dt) {
    if (!P3.gems || !P3.gems.length) return;
    for (const G of P3.gems) {
      if (G.gone) continue;
      if (G.dead) {
        G.dead += dt; const q = Math.min(1, G.dead / 0.45);
        G.g.position.y = q * 2.2; G.g.scale.setScalar(Math.max(0.01, 1.4 * (1 - q)));
        if (q >= 1) { G.gone = true; P3.sc.remove(G.g); }
        continue;
      }
      G.born = Math.min(1, G.born + dt * 2.5);
      G.g.scale.setScalar(Math.max(0.01, back(G.born)));
      G.core.rotation.y += dt * 2.6;
      G.core.position.y = 0.55 + Math.sin(P3.t * 3 + G.ph) * 0.09;
    }
  }
  function gemCheck(R) {
    if (!P3.gems) return;
    for (const G of P3.gems) {
      if (G.dead || G.gone || Math.hypot(G.x - R.b.x, G.z - R.b.z) > 0.66 || (R.y || 0) > 1.5) continue;
      gemTake(R, G);
    }
  }
  function gemTake(R, G) {
    {
      G.dead = 0.0001;
      recEv(R, ['g', G.id]);
      R.gem = (R.gem || 0) + GEM_V;
      const at = new window.THREE.Vector3(G.x, 0.6, G.z);
      P3.parts.emit(at, '#ffd23f', 16, 3, 0.5, { g: 3, life: 1.3 });
      P3.parts.emit(at, '#ffffff', 6, 2);
      popAt('+' + GEM_V, at, 'up gem');
      sfx('holo');
      const c = $('#pxGemC');
      if (c) { c.querySelector('b').textContent = '+' + R.gem; c.classList.remove('bump'); void c.offsetWidth; c.classList.add('bump'); }
    }
  }

  /* ============ esfera na mão + anel de seleção ============ */
  function handPos(side, out) {
    const T = window.THREE, h = P3.hum[side];
    out = out || new T.Vector3();
    if (!h || !h.root) { const D = DUEL[side]; return out.set(D.x, 1.1, D.z); }
    const m = h.mount && h.mount !== h.body && h.glb ? h.mount : null;
    if (m) {
      m.getWorldPosition(out);
      const a = h.root.rotation.y; out.x += Math.sin(a) * 0.16; out.z += Math.cos(a) * 0.16; out.y += 0.05;
      return out;
    }
    h.root.getWorldPosition(out);
    const a = h.root.rotation.y; out.x += Math.sin(a) * 0.45 - Math.cos(a) * 0.3; out.z += Math.cos(a) * 0.45 + Math.sin(a) * 0.3; out.y += 1.05;
    return out;
  }
  function mkSelRing(col) {
    const T = window.THREE, g = new T.Group();
    const m1 = new T.MeshBasicMaterial({ color: new T.Color(col), transparent: true, opacity: 0.95, depthTest: false, depthWrite: false, side: T.DoubleSide });
    const m2 = new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.9, depthTest: false, depthWrite: false, side: T.DoubleSide });
    const r1 = new T.Mesh(new T.RingGeometry(0.3, 0.335, 40), m1);
    const spin = new T.Group();
    for (let i = 0; i < 4; i++) {
      const a = i * Math.PI / 2;
      spin.add(new T.Mesh(new T.RingGeometry(0.4, 0.43, 10, 1, a + 0.22, Math.PI / 2 - 0.44), m2));
      const tri = new T.Mesh(new T.CircleGeometry(0.055, 3), m1);
      tri.position.set(Math.cos(a + Math.PI / 4) * 0.415, Math.sin(a + Math.PI / 4) * 0.415, 0); tri.rotation.z = a + Math.PI / 4 + Math.PI;
      spin.add(tri);
    }
    g.add(r1, spin); g.userData.spin = spin;
    g.traverse(o => { o.renderOrder = 12; });
    return g;
  }
  function heldFrame(dt) {
    if (!P3.sc || P3.thr) return;
    const T = window.THREE;
    let side = null, u = null;
    if (PORT.turn === 'p' && (PORT.phase === 'aim' || PORT.phase === 'power')) { const x = PORT.units.p[PORT.sel]; if (x && x.state === 'tray') { side = 'p'; u = x; } }
    else if (P3.aiHold && P3.aiHold.state === 'tray') { side = 'a'; u = P3.aiHold; }
    let H = P3.held;
    const key = u ? side + ':' + u.cid + ':' + (side === 'p' ? ballPref().c : '') : '';
    if (H && H.key !== key) {
      P3.sc.remove(H.g); P3.sc.remove(H.ring);
      if (u && H.g.position) P3.parts.emit(H.g.position, '#ffffff', 10, 1.6);
      P3.held = H = null;
    }
    if (!u) return;
    const col = ELC[(CARD()[u.cid].el || [])[0]] || '#9ef';
    if (!H) {
      const g = mkSphere(u.cid, side); g.scale.setScalar(0.01);
      const ring = mkSelRing(col);
      P3.sc.add(g); P3.sc.add(ring);
      H = P3.held = { g, ring, key, side, cid: u.cid, t: 0, col, p: new T.Vector3() };
    }
    H.t += dt;
    const pos = handPos(side, H.p);
    H.g.position.copy(pos);
    const pw = side === 'p' && PORT.phase === 'power' ? PORT.meter : 0;
    const sIn = eo(Math.min(1, H.t * 4));
    H.g.scale.setScalar(Math.max(0.01, HELD_S * sIn * (1 + pw * 0.18)));
    H.g.userData.spin.rotation.y += dt * (1.2 + pw * 16);
    H.ring.visible = side === 'p';
    H.ring.position.copy(pos); H.ring.quaternion.copy(P3.cam.quaternion);
    H.ring.userData.spin.rotation.z -= dt * (1.6 + pw * 13);
    H.ring.scale.setScalar(Math.max(0.01, sIn * (1 + pw * 0.4)));
    if (pw > 0.05 && Math.random() < 0.35 + pw) P3.parts.emit(pos, col, 1, 0.5 + pw * 1.5, 0.25, { g: -1.5, life: 0.9 });
  }
  // corpo do duelista: inclina para trás ao carregar a força e lança para a frente
  function windupFrame(dt) {
    for (const s of ['p', 'a']) {
      const h = P3.hum[s]; if (!h || !h.body) continue;
      let tx = 0, ty = 0, k = Math.min(1, dt * 9);
      if (P3.thr && P3.thr.side === s) { tx = P3.thr.bx; ty = P3.thr.by; k = 1; }
      else if (s === 'p' && PORT.turn === 'p' && PORT.phase === 'power') { const m = PORT.meter; tx = -0.15 * m; ty = -0.5 * m; }
      if (Math.abs(h.body.rotation.x - tx) + Math.abs(h.body.rotation.y - ty) < 1e-4) continue;
      h.body.rotation.x += (tx - h.body.rotation.x) * k;
      h.body.rotation.y += (ty - h.body.rotation.y) * k;
    }
  }
  // botões ◀ ▶ (segurar) para mexer a esfera enquanto ela rola
  function hudRoll() {
    const R = P3.roll, mine = !!(R && R.side === 'p');
    const ro = $('#pxRoll'); if (ro) { ro.hidden = !R; ro.className = 'px-roll ' + (R ? R.side : ''); }
    const st = $('#pxSteer'); if (st) st.hidden = !(mine && ((R.spin > 0.02 && !R.b.stop) || R.ride));
    const c = $('#pxGemC'); if (c && R) c.querySelector('b').textContent = '+' + (R.gem || 0);
    const hn = $('#pxStHint'); if (hn && mine) {
      hn.classList.toggle('on', (P3.hint || 0) < 3 || !!R.ride);
      hn.querySelector('b').textContent = R.ride ? L('PEGUE OS +10!', 'GRAB THE +10!') : L('MOVA A ESFERA!', 'STEER THE SPHERE!');
    }
  }

  function mkParts(sc, size, N) {
    const T = window.THREE; N = N || 500;
    const pos = new Float32Array(N * 3), col = new Float32Array(N * 3), geo = new T.BufferGeometry();
    for (let i = 0; i < N; i++) pos[i * 3 + 1] = -999;
    geo.setAttribute('position', new T.BufferAttribute(pos, 3));
    geo.setAttribute('color', new T.BufferAttribute(col, 3));
    const dot = canvasTex(64, 64, (x) => { const g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(0.4, 'rgba(255,255,255,.6)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); });
    const pts = new T.Points(geo, new T.PointsMaterial({ size: size || 0.28, map: dot, vertexColors: true, transparent: true, depthWrite: false, blending: T.AdditiveBlending }));
    pts.frustumCulled = false; sc.add(pts);
    const P = Array.from({ length: N }, () => ({ l: 0 })); let nx = 0; const tc = new T.Color();
    return {
      // o: { dir, spread, g (gravidade), life, drag, floor }
      emit(at, color, n, sp, up, o) {
        tc.set(color); o = o || {};
        const g = o.g == null ? 4 : o.g, dr = o.drag == null ? 0.98 : o.drag, lf = o.life || 1, fl = o.floor !== false;
        for (let j = 0; j < n; j++) {
          const p = P[nx]; nx = (nx + 1) % N;
          const s = (0.5 + Math.random()) * (sp == null ? 3 : sp);
          let vx, vy, vz;
          if (o.dir) {
            const q = o.spread == null ? 0.3 : o.spread;
            vx = o.dir.x + (Math.random() - 0.5) * 2 * q; vy = o.dir.y + (Math.random() - 0.5) * 2 * q; vz = o.dir.z + (Math.random() - 0.5) * 2 * q;
            const l = Math.hypot(vx, vy, vz) || 1; vx *= s / l; vy *= s / l; vz *= s / l;
          } else {
            const a = Math.random() * Math.PI * 2, b = Math.random() * Math.PI - Math.PI / 2;
            vx = Math.cos(a) * Math.cos(b) * s; vy = Math.abs(Math.sin(b)) * s * (up == null ? 1 : up); vz = Math.sin(a) * Math.cos(b) * s;
          }
          Object.assign(p, { x: at.x, y: at.y, z: at.z, vx, vy, vz, l: 1, d: (0.7 + Math.random() * 0.8) / lf, r: tc.r, g: tc.g, b: tc.b, gr: g, dr, fl });
        }
      },
      update(dt) {
        for (let i = 0; i < N; i++) {
          const p = P[i];
          if (p.l <= 0) { pos[i * 3 + 1] = -999; continue; }
          const dk = Math.pow(p.dr, dt * 60);
          p.l -= dt * p.d; p.vy -= p.gr * dt; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; p.vx *= dk; p.vz *= dk; if (p.dr < 0.98) p.vy *= dk;
          if (p.fl && p.y < 0.05) { p.y = 0.05; p.vy *= -0.4; }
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
    P3.vc = null; { const el = $('#pxVic'); if (el) el.remove(); }
    for (const t of P3.tws.splice(0)) { try { t.fn(1); } catch (e) {} t.res(); }
    for (const f of P3.fx.splice(0)) { try { if (f.done) f.done(); } catch (e) {} f.res(); }
    P3.sup = null; P3.shk = null; P3.hs = 0; P3.dragSteer = 0; P3.hold = null; P3.kHold = null;
    P3.held = null; P3.aiHold = null; P3.thr = null; P3.gems = []; P3.deco = []; P3.btnSteer = 0; P3.gemA = null; P3.titan = null;
    try { lbox(false); } catch (e) {}
    if (P3.roll && P3.roll.res) { const r = P3.roll.res; P3.roll = null; r(null); }
    P3.meterRes = null; P3.backTex = null;
    if (P3.choiceRes) { const r = P3.choiceRes; P3.choiceRes = null; r(null); }
    if (P3.ro) { try { P3.ro.disconnect(); } catch (e) {} P3.ro = null; }
    if (P3.view && DH().VIEWS) DH().VIEWS.delete(P3.view);
    for (const t of P3.tex.splice(0)) { try { t.dispose(); } catch (e) {} }
    if (P3.envRT) { try { P3.envRT.dispose(); } catch (e) {} P3.envRT = null; }
    P3.stars = null; P3.rampM = null; P3.turboM = null; P3.motes = null;
    if (P3.r) {
      try { if (P3.r.userData && P3.r.userData.post) { P3.r.userData.post.dispose(); P3.r.userData.post = null; } } catch (e) {}
      try { P3.r.dispose(); P3.r.forceContextLoss(); } catch (e) {}
      if (P3.r.domElement && P3.r.domElement.parentNode) P3.r.domElement.parentNode.removeChild(P3.r.domElement);
    }
    Object.assign(P3, { r: null, sc: null, cam: null, host: null, view: null, cards: [], ball: null, roll: null, reticle: null, path: null, ring: null, parts: null, big: null, ghost: null, fxTex: null, vortex: null, clouds: [], hum: {} });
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
    // alvo-fantasma da força atual
    if (P3.ghost) {
      const G = P3.ghost, on = PORT.phase === 'power' && PORT.turn === 'p' && !!P3.meterRes && !!PORT.sol;
      G.g.visible = on;
      if (on) {
        G.t += dt;
        if (G.t > 0.04) {
          G.t = 0;
          const u = PORT.units.p[PORT.sel], S = SHOTS[P3.meterShot], sol = PORT.sol;
          if (u) {
            const a = assistPow(u, S, sol, clamp(PORT.meter, 0.04, 1));
            const e = simulate(sol.k, START.p, sol.th, a.pf * sol.k.vmax, obstacles());
            G.x = e.x; G.z = e.z;
            const ok = a.err <= a.zw ? 0x7dffa8 : slotAt(e.x, e.z) >= 0 ? 0xffd166 : 0xff6a6a;
            G.m1.color.setHex(ok); G.m2.color.setHex(ok);
          }
        }
        G.g.position.set(G.x, 0.06, G.z);
        G.g.scale.setScalar(1 + Math.sin(P3.t * 12) * 0.1);
      }
    }
    clockFrame(dt);
    // esfera rolando
    if (P3.roll) { const R0 = P3.roll; rollFrame(dt); if (R0.rec) recFrame(R0, dt); }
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
        const col = PORT.phase === 'gate' ? 0xffd166 : foe ? 0xff4a6a : PORT.ride ? 0xff5fe0 : 0x5ef0ff;
        R.r1.material.color.setHex(col); R.r2.material.color.setHex(col); R.beam.material.color.setHex(col);
        const s = PORT.lock >= 0 ? 1.25 + Math.sin(P3.t * 6) * 0.05 : 1;
        R.r1.scale.setScalar(s); R.r2.scale.setScalar(PORT.lock >= 0 ? 1.4 : 1);
      }
    }
    heldFrame(dt); windupFrame(dt); gemsFrame(dt); decoFrame(dt);
    if ((P3.camMode === 'aim' || P3.camMode === 'aimA') && !P3.thr) {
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
    // pausa de impacto: tudo congela por um instante no golpe
    let mdt = dt;
    if (P3.hs > 0) { P3.hs -= dt; mdt = dt * 0.05; }
    for (const md of P3.mons) {
      if (md.ctl && md.ctl.update) try { md.ctl.update(mdt); } catch (e) {}
      if (md.aura) for (let i = 0; i < md.aura.length; i++) { const a = md.aura[i]; if (a.isSprite) a.material.opacity = 0.35 + Math.sin(P3.t * 3) * 0.15; else { a.rotation.z += dt * (i ? -0.8 : 0.8); a.material.opacity = 0.6 + Math.sin(P3.t * 4 + i) * 0.25; } }
    }
    for (const s of ['p', 'a']) { const h = P3.hum[s]; if (h && h.ctl && h.ctl.update) try { h.ctl.update(dt); } catch (e) {} }
    if (P3.fx.length) fxTick(mdt);
    if (P3.parts) P3.parts.update(mdt);
    if (P3.big) P3.big.update(mdt);
    if (P3.vortex) P3.vortex.rotateZ(dt * 0.12);
    if (P3.ball && P3.ball.userData.rainbow) P3.ball.userData.top.material.color.setHSL((P3.t * 0.35) % 1, 0.85, 0.55);
    for (const c of P3.clouds) { c.userData.a += dt * 0.004; c.position.x = Math.cos(c.userData.a) * c.userData.r; c.position.z = Math.sin(c.userData.a) * c.userData.r; }
    if (P3.stars) P3.stars.rotation.y += dt * 0.004;
    camFrame(dt);
    const pr = DH().pRender;
    if (pr && P3.bloom) {
      const po = P3.r.userData && P3.r.userData.post;
      if (po && po.comp && !po.cold) { const u = po.comp.uniforms; po.cold = 1; po.sk = 0.62; u.sat.value = 0.5; u.vg.value = 0.62; if (u.tn) u.tn.value.set(0.86, 0.96, 1.1); }
      pr(P3.r, P3.sc, P3.cam, true);
    } else P3.r.render(P3.sc, P3.cam);
    P3.r.domElement.classList.toggle('px-flat', !(pr && P3.bloom));
  }

  /* cronômetro: com portal no campo, o jogador tem CLOCK segundos para arremessar */
  function clockFrame(dt) {
    const el = $('#pxClock'); if (!el) return;
    const md = $('#pxModal');
    const run = PORT.turn === 'p' && (PORT.phase === 'aim' || PORT.phase === 'power' || (NETP.on && PORT.phase === 'gate')) && (fieldSlots().length > 0 || NETP.on) && PORT.clock > 0;
    el.hidden = !(PORT.turn === 'p' && (PORT.phase === 'aim' || PORT.phase === 'power' || PORT.phase === 'gate') && PORT.clock > 0);
    if (!run || (!NETP.on && md && !md.hidden && !md.classList.contains('low'))) return;
    PORT.clock -= dt;
    const s = Math.max(0, Math.ceil(PORT.clock));
    if (s !== PORT.clockS) {
      PORT.clockS = s;
      el.textContent = s; el.classList.toggle('hot', s <= 5);
      if (s <= 5 && s > 0) { sfx('tick'); el.classList.remove('beat'); void el.offsetWidth; el.classList.add('beat'); }
    }
    el.style.setProperty('--cp', Math.max(0, PORT.clock / CLOCK));
    if (PORT.clock <= 0) {
      PORT.clock = 0; el.hidden = true;
      banner(L('TEMPO!', 'TIME!'), 'bad', '#ffb547'); sfx('deny');
      if (PORT.setRes) { autoSetGate(); return; }
      if (NETP.on) { netAuto().catch(e => console.warn('portal', e)); return; }
      if (PORT.phase === 'aim') { startPower(); PORT.meter = 0.2 + Math.random() * 0.6; }
      if (PORT.phase === 'power') release();
    }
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
    } else if (m === 'ride' && P3.ball && P3.titan && P3.roll && P3.roll.ride) {
      const Q = P3.roll.ride, b = P3.ball.position;
      let tg;
      if (Q.ph === 'ride') tg = P3.titan.curve.getTangentAt(Math.min(0.999, Q.t)).clone().multiplyScalar(TIT.sg || 1);
      else tg = new T.Vector3(TIT.L.x - Q.p0.x, 0, TIT.L.z - Q.p0.z).normalize();
      const hz = Math.hypot(tg.x, tg.z) || 1, fx = tg.x / hz, fz = tg.z / hz;
      if (Q.ph === 'ride') { P.set(b.x - fx * 4.4, b.y + 2.4, b.z - fz * 4.4); Lk.set(b.x + fx * 3, b.y + 0.2, b.z + fz * 3); }
      else { P.set(b.x - fx * 2.2 + fz * 2.5, Math.max(b.y, 1) + 4.6, b.z - fz * 2.2 - fx * 2.5); Lk.set(b.x + fx * 2.5, Math.max(0.3, b.y - 1.5), b.z + fz * 2.5); }
    } else if (m === 'follow' && P3.ball) {
      const b = P3.ball.position, r = P3.roll;
      let vx = r ? r.b.vx : 0, vz = r ? r.b.vz : -1; const vl = Math.hypot(vx, vz);
      if (vl > 0.3) { vx /= vl; vz /= vl; P3.fdir = { x: vx, z: vz }; } else if (P3.fdir) { vx = P3.fdir.x; vz = P3.fdir.z; } else { vx = 0; vz = -1; }
      const ly = Math.max(0, b.y - BR);
      P.set(b.x - vx * 4.4 + vz * 0.8, 2.9 + ly * 0.7, b.z - vz * 4.4 - vx * 0.8);
      Lk.set(b.x + vx * 1.6, 0.3 + ly * 0.55, b.z + vz * 1.6);
    } else if (m === 'battle' && P3.battleC) {
      const c = P3.battleC, a = P3.battleA + (P3.t - P3.battleT) * 0.035;
      const big = P3.battleBig || 1, R = 5.6 * big;
      P.set(c.x + Math.sin(a) * R, 1.9 + 0.8 * big, c.z + Math.cos(a) * R);
      Lk.set(c.x, 0.75 + 0.3 * big, c.z);
    } else if (m === 'super' && P3.sup) {
      const S = P3.sup, d = S.dir, pp = S.perp, b = S.big * (P3.cam && P3.cam.aspect < 0.8 ? 1.45 : 1);
      if (S.ph === 'att') {
        P.set(S.A.x + d.x * 1.7 * b + pp.x * 2.8 * b, 0.8 + 0.5 * b, S.A.z + d.z * 1.7 * b + pp.z * 2.8 * b);
        Lk.set(S.A.x, S.hw * 0.55, S.A.z);
      } else if (S.ph === 'tgt') {
        P.set(S.B.x - d.x * 1.5 * b + pp.x * 2.5 * b, 0.9 + 0.5 * b, S.B.z - d.z * 1.5 * b + pp.z * 2.5 * b);
        Lk.set(S.B.x, 0.7 * b, S.B.z);
      } else {
        const sky = S.ph === 'sky', mx = (S.A.x + S.B.x) / 2, mz = (S.A.z + S.B.z) / 2;
        P.set(mx + pp.x * 6 * b - d.x * (sky ? 1.5 : 0), sky ? 1.0 : 1.9 + 0.5 * b, mz + pp.z * 6 * b - d.z * (sky ? 1.5 : 0));
        Lk.set(mx + d.x * (sky ? 0.8 : 0), sky ? 2.6 : 0.85, mz + d.z * (sky ? 0.8 : 0));
      }
    } else if (m === 'dbg' && P3.dbgCam) {
      P.set(...P3.dbgCam.P); Lk.set(...P3.dbgCam.L);
    } else if (m === 'vcut' && P3.vc) {
      const V = P3.vc, e = Math.min(1, Math.max(0, (P3.t - V.t0) / 3.6)), k = e * e * (3 - 2 * e);
      const prt = P3.cam && P3.cam.aspect < 0.8, a = -0.75 + 1.05 * k + (P3.t - V.t0) * 0.04, R = (9.5 - 4.3 * k) * (prt ? 1.45 : 1);
      P.set(Math.sin(a) * R, 4.4 - 2.3 * k, V.sg * Math.cos(a) * R);
      Lk.set(0, prt ? 0.2 : 1.5, -V.sg * 1.0);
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
    const k = 1 - Math.exp(-dt * (P3.camMode === 'follow' ? 8 : P3.camMode === 'ride' ? 7 : P3.camMode === 'super' ? 5 : 5));
    P3.camAt.p.lerp(g.P, k); P3.camAt.l.lerp(g.Lk, k);
    P3.cam.position.copy(P3.camAt.p);
    // tremor de câmera
    if (P3.shk) {
      const s = P3.shk; s.t += dt;
      const f = 1 - s.t / s.d;
      if (f <= 0) P3.shk = null;
      else { const a = s.a * f * f; P3.cam.position.x += (Math.random() - 0.5) * 2 * a; P3.cam.position.y += (Math.random() - 0.5) * 1.2 * a; P3.cam.position.z += (Math.random() - 0.5) * 2 * a; }
    }
    P3.cam.lookAt(P3.camAt.l);
    for (const sd of ['p', 'a']) {
      const h = P3.hum[sd]; if (!h || !h.root) continue;
      if (P3.camMode === 'vcut' && P3.vc) { h.root.visible = sd === P3.vc.w; continue; }
      const hp = h.root.position, c = P3.cam.position, l = P3.camAt.l;
      const d = Math.hypot(c.x - hp.x, (c.y - 1.3) * 0.8, c.z - hp.z);
      // distância da cabeça do duelista até a linha câmera → alvo
      const ax = l.x - c.x, ay = l.y - c.y, az = l.z - c.z, al = ax * ax + ay * ay + az * az || 1;
      const t = ((hp.x - c.x) * ax + (hp.y + 1.2 - c.y) * ay + (hp.z - c.z) * az) / al;
      let blk = false;
      if (t > 0 && t < 1 && P3.camMode !== 'aim' && P3.camMode !== 'aimA') {
        const qx = c.x + ax * t - hp.x, qy = c.y + ay * t - (hp.y + 1.2), qz = c.z + az * t - hp.z;
        blk = Math.hypot(qx, qy, qz) < 1.0 && Math.sqrt(al) * t < 6;
      }
      const near = (P3.camMode === 'follow' || P3.camMode === 'ride') && Math.hypot(c.x - hp.x, c.z - hp.z) < 3.2 && c.y < hp.y + 3.4;
      h.root.visible = d > 1.45 && !blk && !near;
    }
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
    const ride = !gate && best < 0 && Math.hypot(PORT.aim.x - TIT.aim.x, PORT.aim.z - TIT.aim.z) < 1.9;
    if (ride !== !!PORT.ride) { PORT.ride = ride; if (ride) sfx('hover'); hudTarget(); }
    PORT.gateSlot = gate ? best : -1;
    recalcShot();
  }
  function aimPoint() { return PORT.lock >= 0 ? SLOTS[PORT.lock] : PORT.ride ? TIT.aim : PORT.aim; }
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
    for (let i = 0; i < pts.length; i += 3) arr.push(new T.Vector3(pts[i], 0.07 + pts[i + 1], pts[i + 2]));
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
      } else if (down.moved > 8 && PORT.phase === 'roll' && P3.roll && P3.roll.side === 'p') {
        P3.dragSteer = clamp((P3.dragSteer || 0) + dx * 0.045, -1, 1);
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
    if (e.repeat && (k === 'Space' || k === 'Enter')) { e.preventDefault(); return; }
    if (PORT.phase === 'aim') {
      if (k === 'Space' || k === 'Enter') { e.preventDefault(); startPower(); if (PORT.phase === 'power') P3.kHold = performance.now(); }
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
  window.addEventListener('keyup', e => {
    P3.keys[e.code] = false;
    // segurar para carregar: soltar a tecla arremessa
    if ((e.code === 'Space' || e.code === 'Enter') && P3.kHold != null) {
      const held = performance.now() - P3.kHold; P3.kHold = null;
      if (held > 260 && P3.on && PORT.phase === 'power' && PORT.turn === 'p') release();
    }
  });
  // segurar o botão de arremesso: apertar começa a força, soltar arremessa (toque-toque também funciona)
  document.addEventListener('pointerdown', e => {
    const b = e.target.closest && e.target.closest('#pxAct');
    if (!b || b.disabled || !P3.on || PORT.turn !== 'p' || PORT.phase !== 'aim') return;
    startPower();
    if (PORT.phase === 'power') { P3.hold = performance.now(); P3.eat = performance.now(); }
  }, true);
  document.addEventListener('pointerup', () => {
    if (P3.hold == null) return;
    const held = performance.now() - P3.hold; P3.hold = null;
    if (held > 260 && P3.on && PORT.phase === 'power') { P3.eat = performance.now(); release(); }
  }, true);
  window.addEventListener('blur', () => { P3.keys = {}; P3.btnSteer = 0; });
  document.addEventListener('pointerdown', e => {
    const b = e.target.closest && e.target.closest('[data-steer]');
    if (!b || !P3.on) return;
    e.preventDefault();
    P3.btnSteer = +b.dataset.steer; P3.steerBtn = b; b.classList.add('on');
    const hn = $('#pxStHint'); if (hn) hn.classList.remove('on');
    P3.hint = 9;
  }, true);
  const steerOff = () => { if (P3.steerBtn) { P3.steerBtn.classList.remove('on'); P3.steerBtn = null; } P3.btnSteer = 0; };
  document.addEventListener('pointerup', steerOff, true);
  document.addEventListener('pointercancel', steerOff, true);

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
    if (!P3.on || PORT.winner) return;
    if (checkOver()) return;
    PORT.turn = side; PORT.gateUsed = false; PORT.round++;
    PORT.lock = -1; PORT.aimSide = side; PORT.ride = false;
    // sem esferas na mão: as usadas voltam (com as habilidades); se não houver, as do campo voltam
    const used = PORT.units[side].filter(u => u.state === 'used');
    if (!tray(side).length && used.length) {
      for (const u of used) u.state = 'tray';
      for (const h of PORT.habs[side]) h.used = false;
      banner(L('RECARGA!', 'RELOAD!'), 'ok', '#7dffd6'); sfx('scan');
      hudMsg(side === 'p' ? L('Suas esferas usadas e suas habilidades voltaram para a mão!', 'Your used spheres and abilities are back in hand!') : L('As esferas e habilidades do rival voltaram para a mão.', 'The rival\'s spheres and abilities are back in hand.'));
      hudBot(); await wait(650);
    }
    if (!tray(side).length && PORT.units[side].some(u => u.state === 'field')) {
      hudMsg(side === 'p' ? L('Sem esferas na mão: as suas voltam do campo.', 'No spheres in hand: yours return from the field.') : L('As esferas do rival voltam do campo.', 'The rival\'s spheres return from the field.'));
      for (const u of PORT.units[side].filter(x => x.state === 'field')) await recall(u);
    }
    // campo vazio: fase de preparação (os dois colocam um portal)
    if (!fieldSlots().length && emptySlots().length && (PORT.hand.p.length || PORT.hand.a.length)) {
      await setPhase(side);
      if (!P3.on || PORT.winner) return;
      PORT.turn = side; PORT.gateUsed = true;
    }
    const canThrow = tray(side).length && (fieldSlots().length || (PORT.hand[side].length && emptySlots().length));
    if (!canThrow) {
      hudMsg(side === 'p' ? L('Você não tem jogada. A vez passa.', 'You have no move. Turn passes.') : L('O rival não tem jogada.', 'The rival has no move.'));
      hudTop(); hudBot();
      await wait(700);
      const o = other(side), oCan = tray(o).length && (fieldSlots().length || (PORT.hand[o].length && emptySlots().length));
      if (!oCan && !PORT.units[o].some(u => u.state === 'field')) { finishMatch(PORT.caps.p.length > PORT.caps.a.length ? 'p' : PORT.caps.p.length < PORT.caps.a.length ? 'a' : NETP.on && NETP.flip ? 'a' : 'p'); return; }
      return startTurn(other(side));
    }
    hudTop();
    if (side === 'p' || NETP.on) { try { gemsFill(2); } catch (e) {} }
    if (side === 'p') {
      if (PORT.units.p[PORT.sel].state !== 'tray') PORT.sel = PORT.units.p.findIndex(u => u.state === 'tray');
      if (PORT.lock < 0) {
        const foe = fieldSlots().find(i => onSlot(i, 'a').length && !onSlot(i, 'p').length);
        const any = foe != null ? foe : fieldSlots()[0];
        if (any != null) setAim(SLOTS[any].x, SLOTS[any].z); else setAim(0, 0);
      }
      PORT.phase = 'aim';
      P3.camMode = 'aim';
      PORT.clock = CLOCK; PORT.clockS = CLOCK + 1;
      const tips = [
        L('Mire num portal, ou no arco rosa do Dragão Titã (à esquerda) para subir nele e pegar Poder!', 'Aim at a portal, or at the Titan Dragon\'s pink arch (left) to ride it and grab Power!'),
        L('Passe rápido pelas RAMPAS amarelas para pular por cima das criaturas (+' + JUMP_V + ' de Poder)!', 'Cross the yellow RAMPS fast to jump over creatures (+' + JUMP_V + ' Power)!'),
        L('Bata direto numa criatura rival para tirar Poder dela, mas a esfera perde o bônus de abertura.', 'Hit a rival creature directly to drain its Power, but the sphere loses its opening bonus.'),
        L('Os ANÉIS TURBO nas laterais aceleram a esfera (+' + TURBO_V + ' de Poder).', 'The side TURBO RINGS speed up the sphere (+' + TURBO_V + ' Power).'),
        L('Os PILARES DE RICOCHETE rosa rebatem a esfera com força (+' + BUMP_V + ' de Poder).', 'The pink BOUNCE PILLARS kick the sphere back hard (+' + BUMP_V + ' Power).'),
      ];
      hudMsg(fieldSlots().length ? (PORT.round <= 10 ? tips[Math.floor((PORT.round - 1) / 2) % tips.length] : L('Mire num portal, escolha a esfera e arremesse.', 'Aim at a portal, pick a sphere and throw.')) : L('O campo está vazio: jogue uma Carta Portal primeiro.', 'The field is empty: place a Portal Card first.'));
      banner(L('SUA VEZ', 'YOUR TURN'), 'turn', '#5ef0ff');
      updateLock(); recalcShot(); hudAll(); hudTarget();
      sfx('turn');
    } else {
      PORT.phase = 'wait';
      hudAll(); hudTarget();
      banner(L('VEZ DO RIVAL', 'RIVAL\'S TURN'), 'turn', '#ff5c8a');
      sfx('turn');
      await wait(320);
      await aiTurn();
    }
  }

  /* --- fase de preparação --- */
  async function setPhase(first) {
    PORT.phase = 'wait'; hudBot(); hudKeys();
    banner(L('PREPARAÇÃO', 'SET PHASE'), 'big', '#ffd166'); sfx('scan');
    hudMsg(L('Campo vazio! Cada duelista coloca uma Carta Portal.', 'Empty field! Each duelist places a Portal Card.'));
    await wait(900);
    for (const s of [first, other(first)]) {
      if (!P3.on || PORT.winner) return;
      if (!PORT.hand[s].length || !emptySlots().length) continue;
      PORT.turn = s; hudTop();
      if (s === 'p') await humanSet();
      else if (NETP.on) await netSetGate();
      else await aiSetGate();
      if (!P3.on) return;
      hudAll(); hudTarget();
    }
    PORT.turn = first;
  }
  function humanSet() {
    return new Promise(res => {
      PORT.setRes = res; PORT.gateUsed = false; PORT.phase = 'aim'; PORT.lock = -1;
      PORT.clock = CLOCK; PORT.clockS = CLOCK + 1;
      enterGate();
      hudMsg(L('Preparação: mova a mira até uma casa livre e escolha a sua Carta Portal.', 'Set phase: move the aim to a free spot and choose your Portal Card.'));
    });
  }
  function autoSetGate() {
    const e = emptySlots(); if (!e.length) return;
    if (PORT.gateSlot < 0 || PORT.field[PORT.gateSlot]) PORT.gateSlot = e[Math.floor(Math.random() * e.length)];
    placeGateCard(0);
  }
  async function netSetGate() {
    PORT.phase = 'wait'; P3.camMode = 'aimA';
    hudMsg((pName() || 'Rival') + L(' está escolhendo uma Carta Portal…', ' is choosing a Portal Card…'));
    hudBot();
    while (P3.on && NETP.on) {
      const a = await netNextP();
      if (!a || !P3.on || !NETP.on || PORT.winner) return;
      if (a[0] === 'g' && await netGate(a)) return;
      console.warn('portal net: esperava carta portal', a);
    }
  }
  async function netGate(a) {
    const gid = String(a[1]), sl = 8 - (a[2] | 0), hi = PORT.hand.a.indexOf(gid);
    if (hi < 0 || sl < 0 || sl > 8 || PORT.field[sl]) { console.warn('portal net: carta inválida', a); return false; }
    PORT.hand.a.splice(hi, 1); PORT.gateUsed = true;
    hudMsg((pName() || 'Rival') + L(' jogou uma Carta Portal.', ' placed a Portal Card.'));
    await tossCard('a', gid, sl);
    hudAll(); hudTarget();
    return true;
  }
  // IA escolhe a carta que combina com a sua criatura mais forte
  async function aiSetGate() {
    P3.camMode = 'aimA';
    const best = (tray('a').length ? tray('a') : PORT.units.a).slice().sort((x, y) => gPow(y.cid) - gPow(x.cid))[0];
    const c = best ? CARD()[best.cid] : null;
    let gi = 0, gs = -1;
    PORT.hand.a.forEach((gid, i) => {
      const G = GATES[gid]; let v = Math.random();
      if (best) v += elBon(gid, best.cid) / 20;
      if (c && G.fx === 'tr' && c.tr === G.tr) v += 5;
      if (G.fx === 'owner') v += 3;
      if (v > gs) { gs = v; gi = i; }
    });
    const es = emptySlots();
    const slot = es.slice().sort((a, b) => (SLOTS[a].z - SLOTS[b].z) + (Math.random() - 0.5) * 6)[0];
    const gid = PORT.hand.a.splice(gi, 1)[0];
    hudMsg(L('O rival jogou uma Carta Portal.', 'The rival placed a Portal Card.'));
    PORT.aim = { x: SLOTS[slot].x, z: SLOTS[slot].z }; PORT.lock = -1;
    await tossCard('a', gid, slot);
    hudBot();
    return { slot, best };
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
    modal(`<div class="px-hand">${PORT.hand.p.map((gid, i) => `<button class="px-cc" style="--cc:${gateColor(gid)}" data-pxa="gcard" data-v="${i}"><em>${i + 1} · ${esc(tierN(gTier(gid)))}</em><b>${esc(gateName(gid))}</b><small>${esc(gateText(gid))}</small>${gateTab(gid, 1)}</button>`).join('')}
      ${PORT.setRes ? '' : `<button class="px-x" data-pxa="gate">${L('Cancelar', 'Cancel')}</button>`}</div>`);
    $('#pxModal').classList.add('low');
  }
  function exitGate() {
    if (PORT.setRes) { sfx('deny'); return; }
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
    if (NETP.on) netSend(['g', gid, slot]);
    await tossCard('p', gid, slot);
    if (PORT.setRes) { const r = PORT.setRes; PORT.setRes = null; PORT.phase = 'wait'; r(); return; }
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
    await tw(470, p => {
      cm.g.position.set(sx + (S.x - sx) * p, 1.5 * (1 - p) + Math.sin(p * Math.PI) * 2.2 + 0.01, sz + (S.z - sz) * p);
      cm.inner.rotation.y = (1 - p) * Math.PI * 4;
    }, eo);
    cm.g.position.set(S.x, 0, S.z); cm.inner.rotation.y = 0;
    cm.edge.visible = true;
    P3.parts.emit(new T.Vector3(S.x, 0.1, S.z), side === 'p' ? '#5ef0ff' : '#ff5c8a', 26, 3, 0.6);
    sfx('holo');
    await wait(80);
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
    const { pf, err, zw } = assistPow(u, S, sol, p);
    if (P3.ghost) P3.ghost.g.visible = false;
    if (err <= zw * 0.4) banner(L('FORÇA PERFEITA', 'PERFECT POWER'), 'ok', '#7dffa8');
    else if (err <= zw) banner(L('BOA FORÇA', 'GOOD POWER'), 'ok', '#5ef0ff');
    PORT.phase = 'roll'; hudBot(); hudKeys(); hudTarget();
    await doThrow('p', u, sol.th, pf, S).catch(e => { if (P3.on) console.warn('portal', e); });
  }
  // dentro da faixa verde o arremesso sai com a força ideal (ajuda de mira)
  function assistPow(u, S, sol, p) {
    const zw = S.zw * (0.8 + 0.08 * bStats(u.cid).ctl);
    const err = Math.abs(p - sol.p);
    return { pf: err <= zw ? sol.p + (p - sol.p) * 0.25 : p, err, zw };
  }
  function openPress() {
    const R = P3.roll;
    if (!R || R.pressed || R.ride || PORT.phase !== 'roll' || R.side !== 'p') return;
    if (R.noOpen) { sfx('deny'); toast(L('Batida direta: esta esfera não tem bônus de abertura.', 'Direct hit: this sphere has no opening bonus.')); return; }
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
    recEv(R, ['q', q]);
    qShow(q);
  }
  function qShow(q) {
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
    try {
      const els = c.el || [], k = 1 / md.fit;
      md.aura = els.slice(0, 2).map((e, i) => {
        const m = new T.Mesh(new T.RingGeometry(0.5 + i * 0.2, 0.64 + i * 0.2, 36), new T.MeshBasicMaterial({ color: new T.Color(ELC[e] || '#fff'), transparent: true, opacity: 0.85, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
        m.rotation.x = -Math.PI / 2; m.position.y = 0.04 * k; m.scale.setScalar(k * (u.scale || 1)); m.renderOrder = 3;
        md.root.add(m); return m;
      });
      const g2 = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: new T.Color(col), transparent: true, opacity: 0.55, depthWrite: false, blending: T.AdditiveBlending }));
      g2.scale.set(2.2 * k, 2.2 * k, 1); g2.position.y = 0.2 * k; md.root.add(g2); md.aura.push(g2);
    } catch (e) {}
    u.keep = md;
    return md;
  }
  function mkGlow(col) {
    const T = window.THREE;
    const sp = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: new T.Color(col), transparent: true, depthWrite: false, blending: T.AdditiveBlending, opacity: 0 }));
    sp.scale.set(5, 5, 1);
    return sp;
  }
  /* personalização da esfera: padrão = cor do elemento da criatura; a faixa brilhante mostra o dono */
  const BALLS = [
    { id: 'el', n: ['Elemento', 'Element'] },
    { id: 'azul', n: ['Azul', 'Blue'], c: '#2f8cff' },
    { id: 'verm', n: ['Vermelha', 'Red'], c: '#e63946' },
    { id: 'verde', n: ['Verde', 'Green'], c: '#2bb673' },
    { id: 'roxa', n: ['Roxa', 'Purple'], c: '#8e44ff' },
    { id: 'rosa', n: ['Rosa', 'Pink'], c: '#ff5fa2' },
    { id: 'lar', n: ['Laranja', 'Orange'], c: '#ff8a1f' },
    { id: 'preta', n: ['Preta', 'Black'], c: '#1d1f2e' },
    { id: 'branca', n: ['Branca', 'White'], c: '#eef1ff' },
    { id: 'ouro', n: ['Dourada', 'Gold'], c: '#ffc933', lock: 1, metal: 1 },
    { id: 'arco', n: ['Arco-íris', 'Rainbow'], c: '#ff5fa2', lock: 1, rainbow: 1 },
    { id: 'galaxia', n: ['Galáxia', 'Galaxy'], c: '#3a2a8a', lock: 1, stars: 1 },
  ];
  function ballPref() {
    let v = null; try { v = JSON.parse(localStorage.getItem('dh-ball') || 'null'); } catch (e) {}
    v = v && typeof v === 'object' ? v : {};
    if (!Array.isArray(v.own)) v.own = [];
    if (!BALLS.some(b => b.id === v.c)) v.c = 'el';
    const b = BALLS.find(x => x.id === v.c);
    if (b.lock && !v.own.includes(b.id)) v.c = 'el';
    return v;
  }
  function setBallPref(v) { try { localStorage.setItem('dh-ball', JSON.stringify(v)); } catch (e) {} }
  function ballOwn(id) { const v = ballPref(); if (!v.own.includes(id)) v.own.push(id); setBallPref(v); }
  function ballHTML() {
    injectCSS();
    const v = ballPref();
    return `<div class="px-balls">${BALLS.map(b => {
      const locked = b.lock && !v.own.includes(b.id);
      const bg = b.id === 'el' ? 'conic-gradient(#ff5a36 0 25%,#3b9dff 0 50%,#d0954f 0 75%,#d8f6ff 0)' : b.rainbow ? 'conic-gradient(#ff5a5a,#ffd166,#7dffa8,#5ef0ff,#8e7dff,#ff5fa2,#ff5a5a)' : b.stars ? 'radial-gradient(circle at 30% 30%,#fff 0 6%,transparent 7%),radial-gradient(circle at 65% 60%,#fff 0 4%,transparent 5%),#3a2a8a' : b.metal ? 'linear-gradient(135deg,#fff3b0,#ffc933 45%,#b8860b)' : b.c;
      return `<button type="button" class="px-bs ${v.c === b.id ? 'on' : ''} ${locked ? 'lk' : ''}" data-pxa="ballc" data-v="${b.id}" title="${esc(L(...b.n))}${locked ? ' — ' + esc(L('compre na Loja da Vila (História)', 'buy it at the Village Shop (Story)')) : ''}" ${locked ? 'disabled' : ''}><i style="background:${bg}"></i><small>${esc(L(...b.n))}</small></button>`;
    }).join('')}</div>`;
  }
  function mkSphere(cid, side) {
    const T = window.THREE, c = CARD()[cid];
    const col = new T.Color(ELC[(c.el || [])[0]] || '#9ef');
    const pref = (side === 'p' ? BALLS.find(b => b.id === ballPref().c) : NETP.on && NETP.foeBall ? BALLS.find(b => b.id === NETP.foeBall) : null) || BALLS[0];
    const shellC = pref.id === 'el' ? col.clone() : new T.Color(pref.c);
    const own = new T.Color(side === 'p' ? 0x5ef0ff : 0xff4a7a);
    const g = new T.Group();
    const top = new T.Mesh(new T.SphereGeometry(BR, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2), new T.MeshStandardMaterial({ color: shellC, metalness: pref.metal ? 0.45 : 0.3, roughness: pref.metal ? 0.22 : 0.3, emissive: pref.stars ? new T.Color(0x1a1050) : shellC.clone().multiplyScalar(pref.metal ? 0.35 : 0.15) }));
    const bot = new T.Mesh(new T.SphereGeometry(BR, 24, 12, 0, Math.PI * 2, Math.PI / 2, Math.PI / 2), new T.MeshStandardMaterial({ color: pref.stars ? new T.Color(0x1a1238) : shellC.clone().multiplyScalar(0.5), metalness: 0.3, roughness: 0.4, emissive: shellC.clone().multiplyScalar(0.08) }));
    const band = new T.Mesh(new T.TorusGeometry(BR * 1.01, BR * 0.09, 8, 32), new T.MeshStandardMaterial({ color: own, emissive: own, emissiveIntensity: 1.3 }));
    band.rotation.x = Math.PI / 2;
    const gem = new T.Mesh(new T.OctahedronGeometry(BR * 0.28), new T.MeshStandardMaterial({ color: col, emissive: col, emissiveIntensity: 1.6 }));
    gem.position.y = BR * 0.98;
    top.castShadow = bot.castShadow = true;
    const spin = new T.Group(); spin.add(top, bot, band, gem);
    if (pref.stars) {
      const pts = []; for (let i = 0; i < 40; i++) { const v = new T.Vector3(Math.random() - 0.5, Math.random() * 0.5, Math.random() - 0.5).normalize().multiplyScalar(BR * 1.005); pts.push(v); }
      const st = new T.Points(new T.BufferGeometry().setFromPoints(pts), new T.PointsMaterial({ color: 0xffffff, size: 0.035, transparent: true, opacity: 0.95 }));
      spin.add(st);
    }
    g.add(spin);
    if (P3.glowTex) {
      const halo = new T.Sprite(new T.SpriteMaterial({ map: P3.glowTex, color: col, transparent: true, opacity: 0.55, depthWrite: false, blending: T.AdditiveBlending }));
      halo.scale.set(BR * 4.2, BR * 4.2, 1); g.add(halo);
    }
    g.userData = { spin, top, bot, band, gem, col, rainbow: !!pref.rainbow };
    return g;
  }
  async function doThrow(side, u, th, p, S) {
    const T = window.THREE, D = DUEL[side], st = START[side];
    const k = kin(u.cid, S);
    const tg0 = side === 'p' ? PORT.lock : -1, ap0 = side === 'p' ? aimPoint() : { x: 0, z: 0 };
    PORT.lastThrow = side;
    const h = P3.hum[side];
    if (h && h.root) { const a = Math.atan2(Math.sin(th), Math.cos(th)); h.root.rotation.y = a; }
    if (P3.ball) { P3.sc.remove(P3.ball); P3.ball = null; }
    // a esfera que está na mão vira a esfera lançada
    let ball = null;
    const H = P3.held;
    if (H && H.side === side && H.cid === u.cid) { ball = H.g; P3.sc.remove(H.ring); P3.held = null; }
    else {
      if (H) { P3.sc.remove(H.g); P3.sc.remove(H.ring); P3.held = null; }
      ball = mkSphere(u.cid, side); ball.scale.setScalar(HELD_S); ball.position.copy(handPos(side)); P3.sc.add(ball);
    }
    P3.aiHold = null;
    P3.ball = ball;
    u.state = 'roll';
    hudBot();
    const col = ELC[(CARD()[u.cid].el || [])[0]] || '#9ef';
    // animação do duelista: puxa o braço para trás e lança
    P3.thr = { side, th, bx: -0.18, by: -0.55 };
    P3.camMode = side === 'p' ? 'aim' : 'aimA';
    if (h && h.ctl) { try { h.ctl.once(h.ctl.has && h.ctl.has('1H_Melee_Attack_Stab') ? '1H_Melee_Attack_Stab' : 'cast', { speed: 1.55 }); } catch (e) {} }
    const hp = new T.Vector3();
    if (h && h.root) {
      await tw(210, q => { const e = eo(q); P3.thr.bx = -0.18 + 0.42 * e; P3.thr.by = -0.55 + 0.8 * e; handPos(side, hp); ball.position.lerp(hp, 0.65); ball.userData.spin.rotation.x -= 0.25; });
    }
    sfx('launch');
    const p0 = ball.position.clone();
    P3.parts.emit(p0, col, 18, 3.4, 0.4, { g: 2, life: 1.2 });
    P3.parts.emit(p0, '#ffffff', 8, 2.2);
    shake(0.04, 0.18);
    P3.fdir = { x: Math.sin(th), z: Math.cos(th) };
    await tw(300, q => {
      ball.position.set(p0.x + (st.x - p0.x) * q, p0.y * (1 - q) + Math.sin(q * Math.PI) * 0.8 + (BR + 0.45) * q, p0.z + (st.z - p0.z) * q);
      ball.scale.setScalar(HELD_S + (1 - HELD_S) * q);
      ball.userData.spin.rotation.x -= 0.3;
      if (P3.thr) { P3.thr.bx = 0.24 * (1 - q); P3.thr.by = 0.25 * (1 - q); }
      if (q > 0.3) P3.camMode = 'follow';
    });
    P3.thr = null;
    P3.camMode = 'follow';
    sfx('move');
    const b = mkBallState(k, st, th, p * k.vmax);
    const res = await new Promise(r => {
      P3.roll = { b, k, side, u, res: r, pressed: false, q: 0, ringOn: false, ringS: 2.4, impact: !!S.impact, hits: 0, y: BR + 0.45, vy: -3.2, bn: 0, spin: side === 'p' ? SPIN : 0, tr: 0, gem: 0, v0: Math.max(0.1, p * k.vmax) };
      P3.dragSteer = 0; P3.btnSteer = 0;
      if (NETP.on) {
        const R = P3.roll; R.rt = 0;
        if (side === 'p') Object.assign(R, { rec: { p: [], n: 0, ev: [] }, tg: tg0, ax: ap0.x, az: ap0.z });
        else if (NETP.rep) { Object.assign(R, { rep: NETP.rep, si: 0, ei: 0, spin: 0 }); NETP.rep = null; }
      }
      if (side === 'p') { hudGauge(); P3.hint = (P3.hint || 0) + 1; }
      hudRoll();
    });
    if (!res || !P3.on) return;
    if (res.rec && NETP.on) netSendThrow(res, u, th, p, S);
    await afterRoll(res);
  }
  function rollFrame(dt) {
    const R = P3.roll, T = window.THREE, ball = P3.ball;
    if (!R || !ball) return;
    if (R.rep) { repFrame(R, dt); return; }
    if (R.ride) { rideFrame(R, dt); return; }
    const obs = obstacles();
    // efeito: o jogador desvia a esfera segurando ←/→ ou arrastando (reserva limitada)
    R.b.steer = 0;
    if (R.side === 'p' && R.spin > 0 && !R.b.stop) {
      const k = P3.keys;
      const inp = clamp((k.ArrowRight || k.KeyD ? 1 : 0) - (k.ArrowLeft || k.KeyA ? 1 : 0) + (P3.dragSteer || 0) + (P3.btnSteer || 0), -1, 1);
      if (Math.abs(inp) > 0.08) {
        R.b.steer = inp * STEER;
        R.spin = Math.max(0, R.spin - dt * Math.abs(inp));
        if (Math.random() < 0.7) P3.parts.emit(ball.position, inp > 0 ? '#ffd166' : '#5ef0ff', 1, 1.3, 0.5, { g: -1, life: 1.6 });
        const si = $('#pxSpinI'); if (si) si.style.width = Math.round(R.spin / SPIN * 100) + '%';
        if (R.spin <= 0) hudRoll();
      }
    }
    P3.dragSteer = (P3.dragSteer || 0) * Math.pow(0.004, dt);
    const n = Math.max(1, Math.ceil(dt / (1 / 120)));
    const h0 = R.b.hit || 0;
    for (let i = 0; i < n && !R.b.stop && !R.b.rideHit; i++) stepBall(R.b, dt / n, obs);
    if (R.b.ev && R.b.ev.length) for (const e of R.b.ev.splice(0)) { try { rollEvent(R, e); } catch (er) { console.warn('portal ev', er); } }
    if (R.b.rideHit) { R.b.rideHit = 0; if (P3.titan) { startRide(R); return; } }
    const sp = Math.hypot(R.b.vx, R.b.vz);
    if ((R.b.hit || 0) > h0) {
      sfx('hit');
      const at = new T.Vector3(R.b.x, 0.3, R.b.z);
      P3.parts.emit(at, '#ffffff', 8, 2);
      P3.parts.emit(at, '#ffd27a', 12, 3 + sp * 0.35, 1.2, { g: 8, life: 1.5 });
      R.vy = Math.max(R.vy, 1.3 + Math.min(sp, 7) * 0.3);
      if (sp > 2.5) shake(Math.min(0.16, sp * 0.02), 0.25);
    }
    // quique (só visual: a física do chão continua 2D); no ar segue o arco do salto
    if (R.b.air > 0) { R.y = BR + ballLift(R.b); R.vy = 0; }
    else {
    const fl = BR + rampH(R.b.x, R.b.z);
    R.vy -= 22 * dt; R.y += R.vy * dt;
    if (R.y <= fl) {
      R.y = fl;
      if (R.vy < -1.8) {
        if (R.bn++ < 3) sfx('move');
        P3.parts.emit(new T.Vector3(R.b.x, 0.08, R.b.z), '#e8e2ff', 5 + Math.round(-R.vy), 1 - R.vy * 0.25, 0.6, { g: 3, life: 1.3 });
        R.vy = -R.vy * 0.42;
      } else R.vy = 0;
    }
    }
    ball.position.set(R.b.x, R.y, R.b.z);
    gemCheck(R);
    const sb = $('#pxSpdI'); if (sb) sb.style.width = Math.round(clamp(sp / R.v0, 0, 1) * 100) + '%';
    // rastro na cor do elemento
    if (sp > 0.7) { R.tr += dt; if (R.tr > 0.025) { R.tr = 0; P3.parts.emit(new T.Vector3(R.b.x, 0.12, R.b.z), ball.userData.top.material.color, 1, 0.25, 0.2, { g: -0.4, life: 2.2 }); } }
    if (sp > 0.01) {
      const ax = new T.Vector3(R.b.vz / sp, 0, -R.b.vx / sp);
      const q = new T.Quaternion().setFromAxisAngle(ax, sp * dt / BR);
      ball.userData.spin.quaternion.premultiply(q);
    }
    // anel de tempo: aparece perto de parar
    const tLeft = sp / R.k.dec;
    if (!R.ringOn && !R.noOpen && !(R.b.air > 0) && tLeft < 1.05 && slotAt(R.b.x, R.b.z, 1.2) >= 0) R.ringOn = true;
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
      P3.btnSteer = 0;
      hudRoll();
      r(R);
    }
  }
  // eventos da física: salto, pouso, turbo e batida direta
  function bonusHud(R) {
    const c = $('#pxGemC');
    if (c) { c.querySelector('b').textContent = '+' + (R.gem || 0); c.classList.remove('bump'); void c.offsetWidth; c.classList.add('bump'); }
  }
  function rollEvent(R, e) {
    const T = window.THREE, ball = P3.ball;
    if (R.rec && e.t !== 'hit') recEv(R, [e.t, e.i == null ? -1 : e.i, e.first ? 1 : 0, e.h || 0]);
    const at = new T.Vector3(R.b.x, RAMP_H + 0.1, R.b.z);
    if (e.t === 'jump') {
      sfx('launch');
      const col = ball ? ball.userData.top.material.color : '#5ef0ff';
      P3.parts.emit(at, '#ffd23f', 18, 3.2, 0.6, { g: 5, life: 1.1 });
      P3.parts.emit(at, col, 12, 2.4, 0.8, { g: 2, life: 1.4 });
      shake(0.05, 0.2);
      const rp = P3.rampM && P3.rampM[e.i]; if (rp) rp.flash = 1;
      if (e.first) {
        R.gem = (R.gem || 0) + JUMP_V; bonusHud(R);
        popAt(L('SALTO +', 'JUMP +') + JUMP_V, at.clone().setY(1.6), 'up gem');
        if (R.side === 'p' && !P3.jumpTold) { P3.jumpTold = 1; banner(L('SALTO!', 'JUMP!'), 'ok', '#ffd23f'); }
      }
    } else if (e.t === 'land') {
      sfx('hit');
      const g = new T.Vector3(R.b.x, 0.08, R.b.z);
      P3.parts.emit(g, '#e8e2ff', 16, 2.6, 0.5, { g: 4, life: 1.1 });
      fxRing(g, '#ffffff', 0.2, 1.6, 360, 0.7);
      shake(0.06 + (e.h || 0) * 0.04, 0.25);
      R.y = BR; R.vy = 1.4 + (e.h || 0) * 1.2;
    } else if (e.t === 'turbo') {
      sfx('launch');
      const tb = P3.turboM && P3.turboM[e.i]; if (tb) tb.flash = 1;
      const d = Math.hypot(R.b.vx, R.b.vz) || 1;
      P3.parts.emit(new T.Vector3(R.b.x, 0.4, R.b.z), '#7dffd6', 24, 6, 0, { dir: new T.Vector3(-R.b.vx / d, 0.15, -R.b.vz / d), spread: 0.35, g: 0, life: 0.9 });
      R.gem = (R.gem || 0) + TURBO_V; bonusHud(R);
      popAt('TURBO +' + TURBO_V, new T.Vector3(R.b.x, 1.4, R.b.z), 'up gem');
      shake(0.05, 0.2);
    } else if (e.t === 'bump') {
      sfx('hit');
      const B = BUMPS[e.i], bm = P3.bumpM && P3.bumpM[e.i]; if (bm) bm.flash = 1;
      const bp = new T.Vector3(B ? B.x : R.b.x, 0.9, B ? B.z : R.b.z);
      P3.parts.emit(bp, '#ff9bf0', 22, 4.5, 0.6, { g: 3, life: 1 });
      P3.parts.emit(bp, '#ffffff', 10, 3);
      shake(0.07, 0.22);
      if (e.first) { R.gem = (R.gem || 0) + BUMP_V; bonusHud(R); popAt(L('RICOCHETE +', 'BOUNCE +') + BUMP_V, bp.clone().setY(2), 'up gem'); }
    } else if (e.t === 'hit') onDirectHit(R, e);
  }
  function onDirectHit(R, e) {
    const T = window.THREE, u = e.u;
    if (!u || u.state !== 'field' || !u.pos) return;
    const floor = Math.round(gPow(u.cid) * 0.3);
    let dmg = Math.round((30 + e.v * 7 + 4 * R.k.st.vel) / 5) * 5;
    dmg = Math.max(0, Math.min(dmg, HIT_MAX, uMax(u) - (u.dmg || 0) - floor));
    if (e.fix != null) dmg = e.fix;
    recEv(R, ['x', u.i, dmg, Math.round(e.v * 100) / 100]);
    if (PORT.dmgD) PORT.dmgD[R.side] = (PORT.dmgD[R.side] || 0) + dmg;
    u.dmg = (u.dmg || 0) + dmg;
    R.noOpen = true; R.dmg = (R.dmg || 0) + dmg;
    R.ringOn = false; if (P3.ring) P3.ring.g.visible = false;
    const at = new T.Vector3(u.pos.x, 0.9, u.pos.z);
    hitstop(0.13); shake(0.26, 0.4); sfx('clash'); sfx('hit');
    P3.parts.emit(at, '#ff3d5a', 34, 5.5, 1, { g: 6, life: 1.2 });
    P3.parts.emit(at, '#ffffff', 16, 4);
    fxRing(new T.Vector3(u.pos.x, 0.08, u.pos.z), '#ff3d5a', 0.4, 2.8, 460, 0.95);
    fxGlow(at, '#ff5a6a', 0.6, 3.4, 320, 0.9);
    popAt('−' + dmg, at.clone().setY(2.1), 'down hitp');
    banner(L('BATIDA DIRETA! −', 'DIRECT HIT! −') + dmg, R.side === 'p' ? 'ok' : 'bad', '#ff4a6a');
    hudMsg(R.side === 'p'
      ? L(CARD()[u.cid].n + ' perdeu ' + dmg + ' de Poder! Mas esta esfera ficou sem bônus de abertura.', CARD()[u.cid].n + ' lost ' + dmg + ' Power! But this sphere has no opening bonus.')
      : L('O rival acertou ' + CARD()[u.cid].n + ' em cheio: −' + dmg + ' de Poder!', 'The rival hit ' + CARD()[u.cid].n + ' directly: −' + dmg + ' Power!'));
    const md = u.md;
    if (md && md.root) {
      try { if (md.ctl) md.ctl.once('hit'); } catch (er) {}
      const d = Math.hypot(R.b.vx, R.b.vz) || 1, kx = -R.b.vx / d, kz = -R.b.vz / d;
      const x0 = md.root.position.x, z0 = md.root.position.z, s0 = md.root.scale.x;
      // empurrão e tremida
      tw(380, p => {
        const k = Math.sin(p * Math.PI) * (1 - p) * 0.9;
        md.root.position.x = x0 - kx * k + Math.sin(p * 40) * 0.05 * (1 - p);
        md.root.position.z = z0 - kz * k;
        md.root.scale.set(s0 * (1 + 0.12 * Math.sin(p * Math.PI)), s0 * (1 - 0.1 * Math.sin(p * Math.PI)), s0 * (1 + 0.12 * Math.sin(p * Math.PI)));
      }).then(() => { md.root.position.x = x0; md.root.position.z = z0; md.root.scale.setScalar(s0); });
    }
    setLabel(u);
    hudBot();
  }
  async function afterRoll(R) {
    if (PORT.winner) return;
    const T = window.THREE, u = R.u, side = R.side, ball = P3.ball;
    const slot = R.forceSlot != null ? (R.forceSlot >= 0 && PORT.field[R.forceSlot] ? R.forceSlot : -1) : slotAt(R.b.x, R.b.z);
    if (slot < 0) {
      hudMsg(side === 'p' ? L('A esfera não parou num portal e foi para os usados. A vez passa.', 'The sphere missed the portals and went to the used pile. Turn passes.') : L('A esfera do rival errou os portais e foi para os usados.', 'The rival\'s sphere missed and went to the used pile.'));
      banner(L('ERROU O PORTAL', 'MISSED'), 'bad', '#ff8a8a');
      sfx('deny');
      await tw(380, p => { ball.scale.setScalar(1 - p * 0.9); ball.position.y = BR + Math.sin(p * Math.PI) * 1.2; });
      P3.sc.remove(ball); P3.ball = null;
      u.state = 'used';
      hudBot();
      await wait(250);
      return endThrow(side);
    }
    if (R.noOpen) { R.q = 0; banner(L('SEM BÔNUS DE ABERTURA', 'NO OPENING BONUS'), 'bad', '#ff8aa0'); }
    else if (!R.pressed) { R.q = 0; banner(L('ABRIU SOZINHA', 'AUTO OPEN'), 'bad', '#c9d3ff'); }
    u.bonus = (R.q === 2 ? 50 : R.q === 1 ? 20 : 0) + (R.impact ? 30 + 6 * R.k.st.vel : 0) + (R.gem || 0);
    u.state = 'field'; u.slot = slot;
    P3.landC = SLOTS[slot]; P3.landS = side; P3.camMode = 'land';
    await openSphere(u, ball);
    P3.sc.remove(ball); P3.ball = null;
    if (R.impact) { banner(L('IMPACTO FORTE +', 'POWER IMPACT +') + (30 + 6 * R.k.st.vel), 'ok', '#ffb547'); await wait(300); }
    await layoutSlot(slot);
    const foes = onSlot(slot, other(side));
    if (foes.length) await battle(slot, side);
    else if (onSlot(slot, side).length >= 2) await doubleStand(slot, side);
    else {
      hudMsg(side === 'p' ? L(CARD()[u.cid].n + ' está de pé no portal. Ele espera um rival.', CARD()[u.cid].n + ' stands on the portal, waiting for a rival.') : L('O rival ocupou um portal com ' + CARD()[u.cid].n + '.', 'The rival took a portal with ' + CARD()[u.cid].n + '.'));
      await wait(450);
    }
    return endThrow(side);
  }
  /* Captura Dupla: duas criaturas do mesmo duelista no mesmo portal capturam na hora */
  async function doubleStand(slot, side) {
    const T = window.THREE, f = PORT.field[slot], cm = f.cm, us = onSlot(slot, side);
    PORT.phase = 'battle'; hudBot(); hudKeys();
    P3.battleC = SLOTS[slot]; P3.battleA = Math.PI / 2 - 0.32; P3.battleT = P3.t; P3.battleBig = 1.2; P3.camMode = 'battle';
    banner(L('CAPTURA DUPLA!', 'DOUBLE CAPTURE!'), 'big', '#ffd166');
    sfx('clash'); flash('#fff3c0', 220); shake(0.18, 0.35);
    hudMsg((side === 'p' ? L('Você', 'You') : (NETP.on && pName()) || L('O rival', 'The rival')) + L(' colocou duas criaturas no mesmo portal: ', ' stacked two creatures on one portal: ') + us.map(u => CARD()[u.cid].n).join(' + ') + L(' capturam ', ' capture ') + gateName(f.gid) + '!');
    f.open = true; sfx('flip');
    await tw(420, p => { cm.inner.position.y = Math.sin(p * Math.PI) * 1.2; cm.inner.rotation.z = p * Math.PI; }, eio);
    cm.inner.position.y = 0;
    P3.parts.emit(new T.Vector3(SLOTS[slot].x, 0.2, SLOTS[slot].z), gateColor(f.gid), 60, 4, 1.2);
    for (const u of us) try { if (u.md && u.md.ctl) u.md.ctl.once('win'); } catch (e) {}
    await wait(900);
    const D = DUEL[side], c0 = cm.g.position.clone();
    sfx(side === 'p' ? 'cheer' : 'lose');
    await tw(520, p => {
      cm.g.position.set(c0.x + (D.x - c0.x) * p, Math.sin(p * Math.PI) * 3 + p * 1.6, c0.z + (D.z - c0.z) * p);
      cm.g.rotation.y = p * Math.PI * 3; cm.g.scale.setScalar(1 - p * 0.6);
    }, eio);
    P3.sc.remove(cm.g);
    P3.cards = P3.cards.filter(c => c.slot !== slot || c.g !== cm.g);
    PORT.field[slot] = null;
    PORT.caps[side].push(f.gid);
    hudTop();
    for (const u of us) { await shrinkAway(u); u.state = 'used'; u.slot = -1; u.pos = null; u.bonus = 0; u.dmg = 0; }
    hudBot();
    await wait(150);
  }
  async function endThrow(side) {
    if (!P3.on || PORT.winner) return;
    hudAll();
    if (checkOver()) return;
    await wait(120);
    if (!P3.on) return;
    startTurn(other(side)).catch(e => { if (P3.on) console.warn('portal', e); });
  }
  async function openSphere(u, ball) {
    const T = window.THREE, dh = DH(), c = CARD()[u.cid], pos = ball.position.clone();
    const col = ELC[(c.el || [])[0]] || '#9ef';
    sfx('riser');
    const ud = ball.userData;
    await tw(200, p => { ud.spin.quaternion.slerp(new T.Quaternion(), Math.min(1, p * 1.5)); ball.position.y = BR + p * 0.35; });
    sfx('holo');
    await tw(180, p => {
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
    await tw(420, p => {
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
    sp.scale.set(1.9 * k, 0.712 * k, 1); sp.position.y = ((u.md.hw || u.md.h || 1.8) + 0.56) * k; sp.renderOrder = 20;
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
    await tw(260, p => moves.forEach(([u, x, z], i) => { u.md.root.position.set(from[i].x + (x - from[i].x) * p, 0, from[i].z + (z - from[i].z) * p); }), eio);
    moves.forEach(([u, x, z]) => { u.pos = { x, z }; });
  }
  async function shrinkAway(u, toSide) {
    const T = window.THREE;
    if (!u.md) return;
    const md = u.md, p0 = md.root.position.clone(), D = DUEL[toSide || u.side];
    const s = mkSphere(u.cid, u.side); s.position.copy(p0).setY(0.9); s.scale.setScalar(0.01); P3.sc.add(s);
    P3.parts.emit(p0.clone().setY(1), ELC[(CARD()[u.cid].el || [])[0]] || '#fff', 24, 2.5);
    const s0 = md.root.scale.x;
    await tw(220, p => { md.root.scale.setScalar(Math.max(0.01, s0 * (1 - p))); s.scale.setScalar(Math.max(0.01, p)); });
    P3.sc.remove(md.root); P3.mons.delete(md);
    u.md = null; u.label = null;
    await tw(380, p => { s.position.set(p0.x + (D.x - p0.x) * p, 0.9 + Math.sin(p * Math.PI) * 2.5 + p * 0.6, p0.z + (D.z - p0.z) * p); s.userData.spin.rotation.x += 0.25; s.scale.setScalar(1 - p * 0.5); }, eio);
    P3.sc.remove(s);
  }
  async function recall(u) {
    await shrinkAway(u);
    u.state = 'tray'; u.slot = -1; u.pos = null; u.bonus = 0; u.dmg = 0;
    hudBot();
  }

  /* ============ efeitos especiais (golpes especiais das criaturas) ============ */
  // cada efeito roda no laço da arena; respeita a velocidade do jogo e o "hitstop"
  function fxRun(ms, upd, done) {
    return new Promise(res => {
      if (!P3.on) { try { if (done) done(); } catch (e) {} res(); return; }
      P3.fx.push({ t: 0, d: Math.max(1, ms * spd()), upd, done, res });
      kick();
    });
  }
  function fxTick(dt) {
    for (let i = P3.fx.length - 1; i >= 0; i--) {
      const f = P3.fx[i]; f.t += dt * 1000;
      let p = Math.min(1, f.t / f.d);
      try { if (f.upd) f.upd(p, dt); } catch (e) { console.warn(e); p = 1; }
      if (p >= 1) { P3.fx.splice(i, 1); try { if (f.done) f.done(); } catch (e) {} f.res(); }
    }
  }
  const V3 = (x, y, z) => new window.THREE.Vector3(x, y, z);
  const env = (p, a, b) => (p < a ? p / a : p > b ? Math.max(0, 1 - (p - b) / (1 - b)) : 1);
  const rr = (a, b) => a + Math.random() * (b - a);
  function addMat(col, op, map) {
    const T = window.THREE;
    return new T.MeshBasicMaterial({ color: new T.Color(col), map: map || null, transparent: true, opacity: op == null ? 1 : op, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide, fog: false });
  }
  function fxAdd(o) { if (P3.sc) P3.sc.add(o); return o; }
  function rmObj(o) {
    if (!o) return;
    if (o.parent) o.parent.remove(o);
    o.traverse(c => {
      if (c.geometry && !c.isSprite) c.geometry.dispose();
      if (c.material) (Array.isArray(c.material) ? c.material : [c.material]).forEach(m => m.dispose());
    });
  }
  function fxTextures() {
    const T = window.THREE;
    const slash = canvasTex(256, 256, x => {
      const g = x.createLinearGradient(40, 0, 250, 0);
      g.addColorStop(0, 'rgba(255,255,255,0)'); g.addColorStop(0.55, 'rgba(255,255,255,.9)'); g.addColorStop(1, 'rgba(255,255,255,1)');
      x.fillStyle = g; x.beginPath();
      x.arc(128, 128, 118, -1.35, 1.35); x.arc(86, 128, 104, 1.2, -1.2, true); x.closePath(); x.fill();
    });
    const runeT = canvasTex(256, 256, x => {
      x.strokeStyle = '#fff'; x.lineCap = 'round';
      x.lineWidth = 6; x.beginPath(); x.arc(128, 128, 120, 0, Math.PI * 2); x.stroke();
      x.lineWidth = 3; x.beginPath(); x.arc(128, 128, 98, 0, Math.PI * 2); x.stroke();
      x.beginPath(); x.arc(128, 128, 52, 0, Math.PI * 2); x.stroke();
      x.lineWidth = 3; x.beginPath();
      for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2, b = (i + 2) / 6 * Math.PI * 2; x.moveTo(128 + Math.cos(a) * 98, 128 + Math.sin(a) * 98); x.lineTo(128 + Math.cos(b) * 98, 128 + Math.sin(b) * 98); }
      x.stroke();
      x.lineWidth = 4;
      for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2; rune(x, 128 + Math.cos(a) * 110, 128 + Math.sin(a) * 110, 14, 11 + i * 7); }
    });
    const streak = canvasTex(128, 128, x => {
      for (let i = 0; i < 16; i++) {
        x.strokeStyle = `rgba(255,255,255,${0.25 + Math.random() * 0.6})`; x.lineWidth = 2 + Math.random() * 6;
        const s = Math.random() * 128; x.beginPath(); x.moveTo(s, 128); x.lineTo(s + 60, 0); x.stroke();
        x.beginPath(); x.moveTo(s - 128, 128); x.lineTo(s - 68, 0); x.stroke();
      }
    });
    streak.wrapS = streak.wrapT = T.RepeatWrapping; streak.repeat.set(3, 1);
    return { slash, rune: runeT, streak };
  }

  /* --- primitivas --- */
  function fxGlow(at, col, s0, s1, ms, op) {
    const g = fxAdd(mkGlow(col)); g.position.copy(at); op = op == null ? 1 : op;
    return fxRun(ms, p => { g.scale.setScalar(s0 + (s1 - s0) * eo(p)); g.material.opacity = op * env(p, 0.15, 0.3); }, () => rmObj(g));
  }
  function fxRing(at, col, r0, r1, ms, op) {
    const T = window.THREE; op = op == null ? 0.9 : op;
    const m = fxAdd(new T.Mesh(new T.RingGeometry(0.8, 1, 48), addMat(col, op)));
    m.rotation.x = -Math.PI / 2; m.position.set(at.x, Math.max(0.07, at.y), at.z);
    return fxRun(ms, p => { m.scale.setScalar(Math.max(0.01, r0 + (r1 - r0) * eo(p))); m.material.opacity = op * (1 - p); }, () => rmObj(m));
  }
  // anel em pé que viaja (onda sonora)
  function fxSonic(from, to, col, ms, r0, r1) {
    const T = window.THREE;
    const m = fxAdd(new T.Mesh(new T.TorusGeometry(1, 0.06, 6, 40), addMat(col, 0.95)));
    m.lookAt(to.x - from.x + m.position.x, to.y - from.y + m.position.y, to.z - from.z + m.position.z);
    const q = m.quaternion.clone(), tmp = new T.Vector3();
    return fxRun(ms, p => {
      tmp.copy(from).lerp(to, p); m.position.copy(tmp); m.quaternion.copy(q);
      m.scale.setScalar(r0 + (r1 - r0) * p); m.material.opacity = 0.95 * env(p, 0.1, 0.7);
    }, () => rmObj(m));
  }
  function fxPillar(at, col, rad, h, ms, op) {
    const T = window.THREE, g = new T.Group(); op = op == null ? 0.8 : op;
    const a = new T.Mesh(new T.CylinderGeometry(rad, rad * 1.25, h, 24, 1, true), addMat(col, op, P3.fxTex.streak));
    const b = new T.Mesh(new T.CylinderGeometry(rad * 0.45, rad * 0.6, h, 16, 1, true), addMat('#ffffff', 0.6));
    a.geometry.translate(0, h / 2, 0); b.geometry.translate(0, h / 2, 0);
    g.add(a, b); g.position.set(at.x, 0, at.z); fxAdd(g);
    return fxRun(ms, (p, dt) => {
      const s = p < 0.18 ? eo(p / 0.18) : 1;
      g.scale.set(1 + p * 0.35, Math.max(0.01, s), 1 + p * 0.35);
      a.rotation.y += dt * 9;
      a.material.opacity = op * env(p, 0.05, 0.5);
      b.material.opacity = 0.6 * (1 - p); b.scale.set(1 - p * 0.7, 1, 1 - p * 0.7);
    }, () => rmObj(g));
  }
  function fxOrb(from, to, col, ms, o) {
    o = o || {};
    const T = window.THREE, g = new T.Group(), r = o.r || 0.2;
    const core = new T.Mesh(new T.SphereGeometry(r, 14, 10), new T.MeshBasicMaterial({ color: 0xffffff, fog: false }));
    const gl = mkGlow(col); gl.material.opacity = 1; gl.scale.setScalar(r * 9);
    g.add(core, gl); g.position.copy(from); fxAdd(g);
    const tmp = new T.Vector3(); let acc = 0;
    return fxRun(ms, (p, dt) => {
      const q = o.ease ? o.ease(p) : p;
      tmp.copy(from).lerp(to, q); tmp.y += Math.sin(q * Math.PI) * (o.arc || 0);
      if (o.wob != null) { const w = (1 - q) * 0.35; tmp.x += Math.sin(q * 19 + o.wob) * w; tmp.z += Math.cos(q * 15 + o.wob) * w; }
      g.position.copy(tmp);
      acc += dt; if (acc > 0.018) { acc = 0; P3.parts.emit(tmp, col, o.trail || 2, 0.4, 0.2, { g: -0.4, life: 1.7 }); }
    }, () => rmObj(g));
  }
  function fxBeam(from, to, col, ms, w) {
    const T = window.THREE, g = new T.Group(), len = from.distanceTo(to);
    const outer = new T.Mesh(new T.CylinderGeometry(w, w, len, 16, 1, true), addMat(col, 0.85, P3.fxTex.streak));
    const inner = new T.Mesh(new T.CylinderGeometry(w * 0.4, w * 0.4, len, 12, 1, true), addMat('#ffffff', 0.95));
    outer.geometry.translate(0, len / 2, 0); inner.geometry.translate(0, len / 2, 0);
    g.add(outer, inner); g.position.copy(from);
    g.quaternion.setFromUnitVectors(V3(0, 1, 0), to.clone().sub(from).normalize());
    fxAdd(g);
    const tip = fxAdd(mkGlow(col)); tip.position.copy(to);
    return fxRun(ms, (p, dt) => {
      const grow = clamp(p / 0.14, 0, 1), s = p > 0.75 ? 1 - (p - 0.75) / 0.25 : 1 + Math.sin(p * 70) * 0.1;
      g.scale.set(Math.max(0.01, s), Math.max(0.01, grow), Math.max(0.01, s));
      outer.rotation.y += dt * 14;
      tip.material.opacity = grow >= 1 ? 0.9 * s : 0; tip.scale.setScalar(2 + Math.sin(p * 50) * 0.4);
    }, () => { rmObj(g); rmObj(tip); });
  }
  function boltGeo(a, b, segs, jit, rad) {
    const T = window.THREE, path = new T.CurvePath();
    let prev = a.clone();
    for (let i = 1; i <= segs; i++) {
      const pt = a.clone().lerp(b, i / segs);
      if (i < segs) { pt.x += rr(-jit, jit); pt.y += rr(-jit, jit) * 0.6; pt.z += rr(-jit, jit); }
      path.add(new T.LineCurve3(prev, pt)); prev = pt;
    }
    return new T.TubeGeometry(path, segs * 2, rad, 4, false);
  }
  function fxBolt(a, b, col, ms) {
    const T = window.THREE, seg = Math.max(5, Math.round(a.distanceTo(b) * 1.6)), j = Math.min(0.5, a.distanceTo(b) * 0.08);
    const m = fxAdd(new T.Mesh(boltGeo(a, b, seg, j, 0.035), addMat('#ffffff', 1)));
    const m2 = fxAdd(new T.Mesh(boltGeo(a, b, seg, j * 1.3, 0.09), addMat(col, 0.8)));
    let acc = 0;
    return fxRun(ms, (p, dt) => {
      acc += dt;
      if (acc > 0.055) { acc = 0; m.geometry.dispose(); m.geometry = boltGeo(a, b, seg, j, 0.035); m2.geometry.dispose(); m2.geometry = boltGeo(a, b, seg, j * 1.3, 0.09); }
      const o = p < 0.65 ? (Math.random() < 0.2 ? 0.5 : 1) : 1 - (p - 0.65) / 0.35;
      m.material.opacity = o; m2.material.opacity = o * 0.8;
    }, () => { rmObj(m); rmObj(m2); });
  }
  // espinhos / raízes / tentáculos que brotam do chão
  function fxSpikes(pts, col, h, ms, o) {
    o = o || {};
    const T = window.THREE, g = new T.Group(), geo = new T.ConeGeometry(o.w || 0.16, 1, 6);
    geo.translate(0, 0.5, 0);
    const mat = new T.MeshStandardMaterial({ color: new T.Color(col), emissive: new T.Color(o.glow || col), emissiveIntensity: 0.35, roughness: 0.6, flatShading: true, transparent: true });
    const list = pts.map((pt, i) => {
      const m = new T.Mesh(geo, mat);
      m.position.set(pt.x, 0, pt.z);
      if (o.center) { m.rotation.order = 'YXZ'; m.rotation.y = Math.atan2(o.center.x - pt.x, o.center.z - pt.z); m.rotation.x = o.lean || 0.45; }
      else m.rotation.set(rr(-0.25, 0.25), rr(0, 6), rr(-0.25, 0.25));
      m.userData = { d: (i / pts.length) * (o.stag == null ? 0.35 : o.stag), h: h * rr(0.7, 1.25), e: 0 };
      m.scale.setScalar(0.001); m.castShadow = true; g.add(m);
      return m;
    });
    fxAdd(g);
    return fxRun(ms, p => {
      const out = p > 0.72 ? Math.max(0, 1 - (p - 0.72) / 0.28) : 1;
      for (const m of list) {
        const q = clamp((p - m.userData.d) / 0.16, 0, 1);
        if (q > 0 && !m.userData.e) { m.userData.e = 1; P3.parts.emit(m.position.clone().setY(0.15), o.dust || '#c9a27a', 5, 1.6, 1.2, { g: 6 }); }
        const s = Math.max(0.001, back(q) * out);
        m.scale.set(s * (o.fat || 1), Math.max(0.001, m.userData.h * s), s * (o.fat || 1));
      }
    }, () => { if (g.parent) g.parent.remove(g); geo.dispose(); mat.dispose(); });
  }
  function fxSlash(at, col, size, rot, ms) {
    const T = window.THREE;
    const sp = fxAdd(new T.Sprite(new T.SpriteMaterial({ map: P3.fxTex.slash, color: new T.Color(col), transparent: true, depthWrite: false, depthTest: false, blending: T.AdditiveBlending, rotation: rot })));
    sp.position.copy(at); sp.renderOrder = 15;
    return fxRun(ms, p => {
      const s = size * (0.55 + 0.65 * eo(p)); sp.scale.set(s, s, 1);
      sp.material.opacity = env(p, 0.1, 0.35); sp.material.rotation = rot - p * 0.7;
    }, () => rmObj(sp));
  }
  function fxTornado(at, col, h, ms, rad, to) {
    const T = window.THREE, g = new T.Group(); rad = rad || 1.1;
    const layers = [0, 1, 2].map(i => {
      const hh = h * (1 - i * 0.12);
      const m = new T.Mesh(new T.CylinderGeometry(rad * (1 - i * 0.2), rad * 0.2, hh, 20, 1, true), addMat(i === 1 ? '#ffffff' : col, i === 1 ? 0.3 : 0.6, P3.fxTex.streak));
      m.geometry.translate(0, hh / 2, 0); g.add(m); return m;
    });
    g.position.set(at.x, 0, at.z); fxAdd(g);
    let acc = 0;
    return fxRun(ms, (p, dt) => {
      if (to) { const q = eio(clamp(p / 0.7, 0, 1)); g.position.set(at.x + (to.x - at.x) * q, 0, at.z + (to.z - at.z) * q); }
      layers.forEach((m, i) => { m.rotation.y += dt * (10 + i * 5) * (i % 2 ? -1 : 1); });
      const s = p < 0.18 ? eo(p / 0.18) : p > 0.82 ? Math.max(0.01, 1 - (p - 0.82) / 0.18) : 1;
      g.scale.set(s, Math.max(0.01, s), s);
      acc += dt;
      if (acc > 0.03) { acc = 0; const a = Math.random() * 6.28, y = Math.random() * h, rr = rad * (0.3 + 0.7 * y / h); P3.parts.emit(V3(g.position.x + Math.cos(a) * rr, y, g.position.z + Math.sin(a) * rr), col, 2, 1.4, 1, { g: -1.5 }); }
    }, () => rmObj(g));
  }
  // onda (meio-tubo que avança e quebra)
  function fxWave(from, to, col, ms, w) {
    const T = window.THREE, g = new T.Group(), geo = new T.CylinderGeometry(1, 1, w || 2.6, 22, 1, true, 0, Math.PI);
    const m = new T.Mesh(geo, addMat(col, 0.7, P3.fxTex.streak)), m2 = new T.Mesh(geo.clone(), addMat('#ffffff', 0.32));
    m.rotation.z = m2.rotation.z = Math.PI / 2; m2.scale.setScalar(0.82);
    g.add(m, m2); g.rotation.y = Math.atan2(to.x - from.x, to.z - from.z); fxAdd(g);
    let acc = 0;
    return fxRun(ms, (p, dt) => {
      const q = eio(p);
      g.position.set(from.x + (to.x - from.x) * q, 0, from.z + (to.z - from.z) * q);
      const s = p < 0.25 ? eo(p / 0.25) : p > 0.8 ? Math.max(0.01, 1 - (p - 0.8) / 0.2) : 1;
      g.scale.set(1, Math.max(0.01, s * 1.25), Math.max(0.01, s));
      acc += dt;
      if (acc > 0.025) { acc = 0; P3.parts.emit(g.position.clone().setY(rr(0.3, 1.3)), col, 3, 2.2, 1.3, { g: 8 }); P3.parts.emit(g.position.clone().setY(1.2), '#ffffff', 2, 1.8, 1.5, { g: 8 }); }
    }, () => rmObj(g));
  }
  function fxRune(at, col, r, ms) {
    const T = window.THREE;
    const m = fxAdd(new T.Mesh(new T.PlaneGeometry(2, 2), addMat(col, 0.9, P3.fxTex.rune)));
    m.rotation.x = -Math.PI / 2; m.position.set(at.x, 0.08, at.z);
    return fxRun(ms, (p, dt) => {
      m.rotation.z += dt * 1.8;
      m.scale.setScalar(Math.max(0.01, r * (p < 0.2 ? back(p / 0.2) : 1)));
      m.material.opacity = 0.9 * env(p, 0.08, 0.8);
    }, () => rmObj(m));
  }
  function fxBurst(at, col, r, ms) {
    const T = window.THREE;
    const m = fxAdd(new T.Mesh(new T.SphereGeometry(1, 20, 14), addMat(col, 0.65)));
    m.position.copy(at);
    return fxRun(ms, p => { m.scale.setScalar(Math.max(0.01, r * eo(p))); m.material.opacity = 0.65 * (1 - p); }, () => rmObj(m));
  }
  // jato de partículas num cone (sopro, gêiser)
  function fxStream(at, dir, col, col2, ms, sp, o) {
    o = o || {};
    let acc = 0;
    return fxRun(ms, (p, dt) => {
      acc += dt;
      while (acc > 0.022) {
        acc -= 0.022;
        P3.big.emit(at, Math.random() < 0.6 ? col : col2, 1, sp, 0, { dir, spread: o.spread || 0.18, g: o.g == null ? -0.6 : o.g, life: o.life || 1.5, drag: 0.97, floor: o.floor });
        P3.parts.emit(at, col2, 3, sp * 1.1, 0, { dir, spread: (o.spread || 0.18) * 1.4, g: o.g == null ? -0.8 : o.g, life: (o.life || 1.5) * 0.9 });
      }
    });
  }

  /* --- tela: clarão, faixas de cinema, tremor, pausa de impacto, corte com o retrato --- */
  function flash(col, ms) {
    const f = $('#pxFlash'); if (!f) return;
    f.style.setProperty('--fc', col || '#fff');
    f.style.animationDuration = Math.round((ms || 320) * spd()) + 'ms';
    f.classList.remove('on'); void f.offsetWidth; f.classList.add('on');
  }
  function lbox(on) { const l = $('#pxLbox'); if (l) l.classList.toggle('on', !!on); }
  function shake(a, s) { if (!P3.shk || P3.shk.a * (1 - P3.shk.t / P3.shk.d) < a) P3.shk = { a, t: 0, d: (s || 0.45) }; }
  function hitstop(s) { P3.hs = Math.max(P3.hs || 0, s); }
  function cutIn(u, name, col) {
    const el = $('#pxCut'); if (!el) return;
    const c = CARD()[u.cid];
    el.style.setProperty('--cc', col);
    el.style.setProperty('--cd', Math.round(1300 * spd()) + 'ms');
    el.className = 'px-cut ' + u.side;
    el.innerHTML = `<div class="bar"></div><img src="${kSrc(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'"><b>${esc(name)}<small>${esc(c.n)}</small></b>`;
    void el.offsetWidth; el.classList.add('on');
    clearTimeout(cutIn._h); cutIn._h = setTimeout(() => { el.className = 'px-cut'; el.innerHTML = ''; }, 1400 * spd());
  }

  /* --- golpe especial de cada criatura --- */
  const SUPER = {
    c1: { n: ['Raízes Ancestrais', 'Ancient Roots'], async run(x) {
      x.ph('att'); x.anim('raise'); sfx('terra'); x.charge(800, '#9ad35a');
      fxRune(x.A, '#9ad35a', 1.5 * x.big, 1500);
      await wait(650); x.ph('wide'); x.anim('atk');
      const line = []; for (let i = 1; i <= 8; i++) line.push(x.A.clone().lerp(x.B, i / 8.5).addScaledVector(x.perp, rr(-0.25, 0.25)));
      fxSpikes(line, '#7a4f2a', 0.9 * x.big, 1300, { glow: '#3a2a10', stag: 0.3 });
      sfx('hit'); shake(0.12);
      await wait(380); x.ph('tgt');
      const ring = []; for (let i = 0; i < 9; i++) { const a = i / 9 * Math.PI * 2; ring.push(x.B.clone().add(V3(Math.cos(a) * 0.75 * x.big, 0, Math.sin(a) * 0.75 * x.big))); }
      fxSpikes(ring, '#5c8f3a', 1.8 * x.big, 1100, { center: x.B, lean: 0.35, stag: 0.15, glow: '#2f5a1a', w: 0.2 });
      await wait(220);
      x.hit({ col: '#9ad35a', shake: 0.4 }); fxRing(x.B, '#c8ff8a', 0.3, 3 * x.big, 700);
      await wait(800);
    } },
    c2: { n: ['Enxame Ciclone', 'Cyclone Swarm'], async run(x) {
      x.ph('att'); x.anim('cast'); sfx('buzz'); x.charge(600, '#ffd23a');
      await wait(480); x.ph('wide');
      for (let i = 0; i < 8; i++) {
        fxOrb(x.at(x.hw * 0.6).addScaledVector(x.perp, rr(-0.5, 0.5)), x.bt(x.th * rr(0.3, 0.8)), i % 2 ? '#ffd23a' : '#fff3a0', 520, { r: 0.08, arc: rr(0.5, 1.4), wob: i * 1.7, trail: 1 });
        if (i % 3 === 0) sfx('ar');
        await wait(65);
      }
      await wait(380); x.ph('tgt');
      fxTornado(x.B, '#ffe27a', 3.2 * x.big, 1300, 1.05 * x.big); sfx('ar');
      await wait(280); x.hit({ col: '#ffd23a', shake: 0.25 });
      await wait(320); x.hit({ col: '#fff3a0', shake: 0.2 });
      await wait(650);
    } },
    c3: { n: ['Chuva de Esporos', 'Spore Rain'], async run(x) {
      x.ph('att'); x.anim('raise'); sfx('mugic'); x.charge(700, '#c58bff');
      for (let i = 0; i < 10; i++) { P3.parts.emit(x.at(x.hw * 0.9), i % 2 ? '#c58bff' : '#8bff9b', 6, 1.4, 2.5, { g: -4, life: 0.8 }); await wait(45); }
      x.ph('wide');
      const sky = x.bt(4.2);
      fxGlow(sky, '#c58bff', 1, 5 * x.big, 1300, 0.7);
      await wait(250);
      for (let i = 0; i < 16; i++) {
        P3.parts.emit(sky.clone().add(V3(rr(-1.2, 1.2), 0, rr(-1.2, 1.2))), i % 2 ? '#c58bff' : '#8bff9b', 5, 0.5, 0.2, { g: 10, life: 0.8 });
        if (i === 8) x.ph('tgt');
        await wait(40);
      }
      P3.big.emit(x.bt(0.7), '#9b5cff', 16, 1.3, 0.4, { g: -0.4, life: 0.55, drag: 0.9 });
      P3.big.emit(x.bt(0.7), '#5cff9b', 8, 1.1, 0.4, { g: -0.4, life: 0.55, drag: 0.9 });
      x.hit({ col: '#b47aff', shake: 0.22, sfx: 'agua' });
      await wait(350); x.hit({ col: '#8bff9b', shake: 0.15 });
      await wait(700);
    } },
    c4: { n: ['Muralha de Espinhos', 'Thorn Rampart'], async run(x) {
      x.ph('att'); x.anim('super'); sfx('terra'); x.charge(500, '#7bd14a');
      await wait(450); x.ph('wide'); shake(0.15);
      for (let k = 1; k <= 3; k++) {
        const r = k * 0.72 * x.big, n = 7 + k * 3, pts = [];
        for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + k; pts.push(x.A.clone().add(V3(Math.cos(a) * r, 0, Math.sin(a) * r))); }
        fxSpikes(pts, '#4f7d2e', (0.55 + 0.22 * k) * x.big, 950, { stag: 0.1, glow: '#2a4a14' });
        fxRing(x.A, '#7bd14a', r * 0.6, r * 1.35, 500); sfx('hit'); shake(0.12 + k * 0.04);
        await wait(190);
      }
      x.ph('tgt');
      const pts = []; for (let i = 0; i < 6; i++) pts.push(x.B.clone().add(V3(rr(-0.5, 0.5), 0, rr(-0.5, 0.5))));
      fxSpikes(pts, '#7bd14a', 2.3 * x.big, 1000, { stag: 0.1, w: 0.22, glow: '#3a7a1a' });
      await wait(160); x.hit({ col: '#7bd14a', shake: 0.45, flash: '#e0ffc0' });
      await wait(850);
    } },
    c5: { n: ['Golpe Vulcânico', 'Volcanic Slam'], async run(x) {
      x.ph('att'); x.anim('raise'); sfx('fogo'); x.charge(600, '#ff5a36');
      await wait(520); x.ph('wide'); x.anim('super');
      const near = x.B.clone().addScaledVector(x.dir, -0.95 * x.big);
      await x.mv(near, 520, 2.6 * x.big);
      shake(0.6); sfx('fogo'); hitstop(0.08);
      fxRing(x.B, '#ff7a2a', 0.4, 3.6 * x.big, 750); fxGlow(x.bt(0.5), '#ff5a36', 1, 6 * x.big, 650);
      for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2; fxPillar(x.B.clone().add(V3(Math.cos(a) * 1.15 * x.big, 0, Math.sin(a) * 1.15 * x.big)), '#ff6a1a', 0.22, 2.4 * x.big, 950); }
      P3.big.emit(x.bt(0.2), '#ff9a3a', 18, 4, 1.8, { g: 9, life: 0.9 });
      x.ph('tgt'); x.hit({ col: '#ff6a1a', shake: 0.55, flash: '#ffb070' });
      await wait(750);
      await x.mv(x.home, 420, 1.2);
    } },
    c6: { n: ['Lâminas da Penumbra', 'Twilight Blades'], async run(x) {
      x.ph('att'); x.anim('cast'); sfx('mugic');
      P3.big.emit(x.at(x.hw * 0.5), '#7a3aff', 12, 1.2, 0.6, { g: -0.6, life: 0.7 });
      await x.fade(0, 260);
      x.ph('tgt');
      const behind = x.B.clone().addScaledVector(x.dir, 1.05 * x.big);
      x.md.root.position.copy(behind); x.md.root.rotation.y = Math.atan2(-x.dir.x, -x.dir.z);
      P3.big.emit(behind.clone().setY(x.hw * 0.5), '#7a3aff', 10, 1.2, 0.6, { g: -0.6, life: 0.7 });
      await x.fade(1, 180); x.anim('atk');
      for (let i = 0; i < 4; i++) {
        const at = x.bt(x.th * 0.55), r = [0.7, 2.4, -0.2, 1.5][i];
        fxSlash(at, i % 2 ? '#ff4adf' : '#a15cff', 2.6 * x.big, r, 380); fxSlash(at, '#ffffff', 1.9 * x.big, r, 260);
        sfx('slash'); if (i === 1 || i === 3) x.hit({ col: i === 3 ? '#ff4adf' : '#a15cff', shake: 0.2 + i * 0.06, flash: i === 3 ? '#e2c6ff' : null });
        await wait(150);
      }
      await wait(450);
      await x.fade(0, 200);
      x.md.root.position.copy(x.home); x.md.root.rotation.y = x.rot0;
      await x.fade(1, 200);
      await wait(250);
    } },
    c7: { n: ['Mordida Sísmica', 'Seismic Bite'], async run(x) {
      x.ph('att'); x.anim('raise'); sfx('terra'); x.charge(500, '#d0954f');
      await wait(420); x.ph('wide');
      await x.mv(x.B.clone().addScaledVector(x.dir, -0.95 * x.big), 280, 0.35); x.anim('atk');
      const at = x.bt(x.th * 0.5), T = window.THREE;
      const mk = r => fxAdd(new T.Sprite(new T.SpriteMaterial({ map: P3.fxTex.slash, color: new T.Color('#fff1d0'), transparent: true, depthWrite: false, depthTest: false, blending: T.AdditiveBlending, rotation: r })));
      const up = mk(Math.PI / 2), dn = mk(-Math.PI / 2), s = 1.9 * x.big;
      up.renderOrder = dn.renderOrder = 15;
      await fxRun(300, p => { const k = eio(p); up.position.copy(at).setY(at.y + s * 0.55 * (1 - k)); dn.position.copy(at).setY(at.y - s * 0.55 * (1 - k)); up.scale.set(s, s, 1); dn.scale.set(s, s, 1); up.material.opacity = dn.material.opacity = Math.min(1, p * 3); }, () => { rmObj(up); rmObj(dn); });
      sfx('hit'); x.hit({ col: '#d0954f', shake: 0.5, flash: '#fff1d0' });
      for (let k = 0; k < 3; k++) fxRing(x.B, '#d0954f', 0.3, (2 + k) * x.big, 600 + k * 150);
      P3.big.emit(x.bt(0.3), '#a07850', 12, 3.5, 1.8, { g: 10, life: 0.8 });
      await wait(650);
      await x.mv(x.home, 380, 0.5);
    } },
    c8: { n: ['Maldição Coroada', 'Crowned Curse'], async run(x) {
      x.ph('att'); x.anim('mugic'); sfx('mugic'); x.charge(700, '#7a5cff');
      fxRune(x.B, '#a07aff', 1.7 * x.big, 2100);
      await wait(450); x.ph('wide');
      for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2; fxOrb(x.B.clone().add(V3(Math.cos(a) * 2.3, 2.4, Math.sin(a) * 2.3)), x.bt(x.th * 0.6), i % 2 ? '#5ce1ff' : '#c05cff', 680, { r: 0.13, ease: eio }); }
      await wait(680); x.ph('tgt');
      fxPillar(x.B, '#8a5cff', 0.8 * x.big, 5.5, 1050); fxGlow(x.bt(1), '#c05cff', 1, 7 * x.big, 700);
      x.hit({ col: '#c05cff', shake: 0.38, flash: '#d9c2ff' });
      await wait(950);
    } },
    c9: { n: ['Rajada Sônica', 'Sonic Gust'], async run(x) {
      x.ph('att'); x.anim('cast'); sfx('ar'); x.charge(420, '#d8f6ff');
      await wait(380); x.ph('wide');
      for (let i = 0; i < 6; i++) { fxSonic(x.at(x.hw * 0.6), x.bt(x.th * 0.6), i % 2 ? '#bff3ff' : '#ffffff', 420, 0.25, 1.1 * x.big); if (i % 2 === 0) sfx('holo'); await wait(85); }
      await wait(300); x.ph('tgt');
      x.hit({ col: '#d8f6ff', shake: 0.3 }); P3.parts.emit(x.bt(x.th * 0.6), '#ffffff', 30, 4.5, 1);
      fxTornado(x.B, '#e8fbff', 2.2 * x.big, 700, 0.7 * x.big);
      await wait(750);
    } },
    c10: { n: ['Raio Ciclópico', 'Cyclops Ray'], async run(x) {
      x.ph('att'); x.anim('cast'); sfx('riser');
      const eye = x.at(x.hw * 0.72).addScaledVector(x.dir, 0.3 * x.big);
      fxGlow(eye, '#ff3a2a', 0.2, 2.4, 850, 1);
      fxRun(700, (p, dt) => { if (Math.random() < 0.5) { const o = V3(rr(-1, 1), rr(-0.6, 1), rr(-1, 1)).normalize().multiplyScalar(1.3); P3.parts.emit(eye.clone().add(o), '#ffb03a', 1, 1.6, 0, { dir: o.clone().negate(), spread: 0.05, g: 0, drag: 1, life: 1 }); } });
      await wait(760); x.ph('wide'); sfx('fogo');
      fxBeam(eye, x.bt(x.th * 0.5), '#ff4a2a', 950, 0.2 * x.big); flash('#ffd0b0', 220); shake(0.2);
      await wait(220); x.ph('tgt'); x.hit({ col: '#ff6a3a', shake: 0.35 });
      for (let i = 0; i < 5; i++) { P3.parts.emit(x.bt(x.th * 0.5), i % 2 ? '#ffb03a' : '#ff4a2a', 10, 3.2); await wait(90); }
      fxRing(x.B, '#ff4a2a', 0.2, 2.6 * x.big, 700); x.hit({ col: '#ffb03a', shake: 0.25 });
      await wait(600);
    } },
    c11: { n: ['Tempestade de Areia', 'Sandstorm'], async run(x) {
      x.ph('att'); x.anim('super'); sfx('ar'); x.charge(500, '#f2c46a');
      await wait(420); x.ph('wide');
      fxTornado(x.A.clone().addScaledVector(x.dir, 0.6 * x.big), '#e8b860', 3.1 * x.big, 1500, 1.1 * x.big, x.B);
      for (let i = 0; i < 12; i++) { P3.parts.emit(x.A.clone().lerp(x.B, i / 12).setY(0.2), '#f2c46a', 4, 2, 0.8, { g: 3 }); if (i === 7) x.ph('tgt'); await wait(70); }
      x.hit({ col: '#f2c46a', shake: 0.3 });
      fxBolt(x.at(x.hw * 0.85), x.bt(x.th * 0.5), '#ffd76a', 380); sfx('buzz');
      await wait(250); x.hit({ col: '#ffd76a', shake: 0.35, flash: '#fff0c0' });
      await wait(700);
    } },
    c12: { n: ['Sopro Escarlate', 'Scarlet Breath'], async run(x) {
      x.ph('att'); x.anim('cast'); sfx('fogo'); x.charge(450, '#ff5a1a');
      await wait(380); x.ph('wide');
      const mouth = x.at(x.hw * 0.6).addScaledVector(x.dir, 0.35 * x.big);
      const d = x.bt(x.th * 0.45).sub(mouth).normalize();
      fxStream(mouth, d, '#ff5a1a', '#ffd23a', 800, 5.5);
      await wait(380); x.hit({ col: '#ff5a1a', shake: 0.2 });
      await wait(420); x.ph('sky');
      const sky = x.B.clone().addScaledVector(x.dir, -2.2).addScaledVector(x.perp, 1.2).setY(9);
      sfx('riser');
      await fxOrb(sky, x.bt(0.2), '#ff7a1a', 560, { r: 0.38, ease: p => p * p, trail: 5 });
      x.ph('tgt'); sfx('fogo'); hitstop(0.1);
      fxBurst(x.bt(0.3), '#ff7a1a', 2 * x.big, 520); fxRing(x.B, '#ffb03a', 0.4, 3.6 * x.big, 800); fxPillar(x.B, '#ff6a1a', 0.7 * x.big, 3.4, 800);
      P3.big.emit(x.bt(0.3), '#ff9a3a', 16, 4.5, 1.8, { g: 9, life: 0.9 });
      x.hit({ col: '#ff5a1a', shake: 0.6, flash: '#ffc890' });
      await wait(800);
    } },
    c13: { n: ['Maremoto', 'Tidal Surge'], async run(x) {
      x.ph('att'); x.anim('raise'); sfx('agua'); fxPillar(x.A, '#3b9dff', 0.75 * x.big, 3.3, 950); x.charge(600, '#7fd0ff');
      await wait(620); x.ph('wide'); x.anim('cast');
      fxWave(x.A.clone().addScaledVector(x.dir, 0.4), x.B.clone().addScaledVector(x.dir, 0.6), '#3b9dff', 950, 2.6 * x.big);
      await wait(760); x.ph('tgt'); sfx('agua');
      P3.parts.emit(x.bt(0.6), '#bfe8ff', 50, 5, 1.6, { g: 9 }); fxRing(x.B, '#7fd0ff', 0.3, 3 * x.big, 750);
      x.hit({ col: '#3b9dff', shake: 0.4, flash: '#cfefff' });
      await wait(850);
    } },
    c14: { n: ['Pinça Abissal', 'Abyssal Pincer'], async run(x) {
      x.ph('att'); x.anim('raise'); sfx('agua'); x.charge(450, '#5fc8ff');
      await wait(380); x.ph('wide');
      await x.mv(x.B.clone().addScaledVector(x.dir, -0.95 * x.big), 280, 0.25); x.anim('atk');
      const at = x.bt(x.th * 0.5);
      fxSlash(at.clone().addScaledVector(x.perp, 0.25), '#5fc8ff', 2.2 * x.big, 0.4, 380); fxSlash(at.clone().addScaledVector(x.perp, -0.25), '#5fc8ff', 2.2 * x.big, Math.PI - 0.4, 380);
      fxSlash(at, '#ffffff', 1.6 * x.big, 0.4, 260); sfx('slash');
      await wait(150); x.hit({ col: '#5fc8ff', shake: 0.35 });
      fxPillar(x.B, '#7fd8ff', 0.45 * x.big, 3.6, 950); fxStream(x.bt(0.1), V3(0, 1, 0), '#3b9dff', '#e0f6ff', 500, 7, { spread: 0.25, g: 9, life: 1.1 }); sfx('agua');
      await wait(300); x.hit({ col: '#e0f6ff', shake: 0.3, flash: '#d8f4ff' });
      await wait(400); await x.mv(x.home, 360, 0.4);
    } },
    c15: { n: ['Descarga Trovejante', 'Thunder Discharge'], async run(x) {
      x.ph('att'); x.anim('cast'); sfx('riser');
      const c = x.at(x.hw * 0.5);
      for (let i = 0; i < 6; i++) { fxBolt(c.clone().add(V3(rr(-0.6, 0.6), rr(-0.4, 0.4), rr(-0.6, 0.6))), c.clone().add(V3(rr(-0.8, 0.8), rr(-0.4, 0.6), rr(-0.8, 0.8))), '#7ff3ff', 170); await wait(70); }
      x.ph('sky'); x.anim('mugic');
      for (let k = 0; k < 3; k++) {
        const p = x.B.clone().add(V3(rr(-0.4, 0.4), 0, rr(-0.4, 0.4)));
        fxBolt(p.clone().setY(10), p.clone().setY(0.1), '#9ff6ff', 320); flash('#e6fbff', 150); shake(0.22); sfx('buzz');
        fxRing(p, '#9ff6ff', 0.2, 1.8 * x.big, 420);
        if (k === 1) x.ph('tgt');
        if (k) x.hit({ col: '#9ff6ff', shake: 0.25 });
        await wait(180);
      }
      fxBolt(x.at(x.hw * 0.5), x.bt(x.th * 0.5), '#5ce1ff', 520);
      x.hit({ col: '#ffffff', shake: 0.45, flash: '#ffffff' });
      await wait(750);
    } },
    c16: { n: ['Abismo Voraz', 'Ravenous Abyss'], async run(x) {
      x.ph('att'); x.anim('mugic'); sfx('mugic'); x.charge(650, '#5a3aff');
      fxRune(x.B, '#5a3aff', 1.9 * x.big, 2100); fxGlow(x.bt(0.2), '#5a3aff', 1, 4.5 * x.big, 1800, 0.7);
      await wait(480); x.ph('wide');
      const ring = []; for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2; ring.push(x.B.clone().add(V3(Math.cos(a) * 1.05 * x.big, 0, Math.sin(a) * 1.05 * x.big))); }
      fxSpikes(ring, '#2a2a6a', 2.3 * x.big, 1200, { center: x.B, lean: 0.5, stag: 0.25, glow: '#4a3aff', w: 0.14, dust: '#6a5aff' });
      sfx('agua');
      await wait(380); x.ph('tgt');
      x.hit({ col: '#6a4aff', shake: 0.35 });
      P3.big.emit(x.bt(x.th * 0.5), '#3d5cff', 14, 3, 1.2, { g: 6, life: 0.8 });
      await wait(320); x.hit({ col: '#a08aff', shake: 0.3, flash: '#c8bcff' });
      await wait(800);
    } },
  };
  // reserva por elemento (caso apareça uma criatura nova)
  const SUPER_EL = { fogo: 'c12', agua: 'c13', terra: 'c4', ar: 'c9' };

  function superName(cid) {
    const c = CARD()[cid] || {}, S = SUPER[cid] || SUPER[SUPER_EL[(c.el || [])[0]] || 'c9'];
    return L(...S.n);
  }
  async function superMove(B, win, lose) {
    const T = window.THREE;
    const ws = B.u[win].filter(u => u.md), tg = B.u[lose].filter(u => u.md);
    if (!ws.length || !P3.on) return;
    const atk = ws.slice().sort((a, b) => uG(b) - uG(a))[0];
    for (const u of ws) if (u !== atk) try { u.md.ctl.once('atk'); } catch (e) {}
    const c = CARD()[atk.cid] || {};
    const S = SUPER[atk.cid] || SUPER[SUPER_EL[(c.el || [])[0]] || 'c9'];
    const col = ELC[(c.el || [])[0]] || '#9ef';
    const md = atk.md, A = md.root.position.clone().setY(0);
    const Bp = new T.Vector3();
    if (tg.length) { for (const u of tg) Bp.add(u.md.root.position); Bp.multiplyScalar(1 / tg.length).setY(0); }
    else Bp.copy(A).add(V3(0, 0, atk.side === 'p' ? -2.3 : 2.3));
    const dir = Bp.clone().sub(A).setY(0); const dist = dir.length() || 1; dir.multiplyScalar(1 / dist);
    const perp = V3(-dir.z, 0, dir.x);
    if (P3.cam && perp.dot(P3.cam.position.clone().sub(A).setY(0)) < 0) perp.negate();
    const big = P3.battleBig || 1;
    const x = {
      A, B: Bp, dir, perp, dist, col, big, md, u: atk, tg,
      hw: md.hw || 1.2, th: Math.max(0.6, ...tg.map(u => u.md.hw || 1.2)) || 1.2,
      home: A.clone(), rot0: md.root.rotation.y, usc: md.fit || 1,
      at: h => A.clone().setY(h), bt: h => Bp.clone().setY(h),
      ph: v => { if (P3.sup) P3.sup.ph = v; },
      anim: n => { try { if (md.ctl) md.ctl.once(n); } catch (e) {} },
      mv: (to, ms, hop) => { const r = md.root, p0 = r.position.clone(); return tw(ms, q => { r.position.set(p0.x + (to.x - p0.x) * q, Math.sin(q * Math.PI) * (hop || 0), p0.z + (to.z - p0.z) * q); }, eio).then(() => { r.position.y = 0; }); },
      fade: (on, ms) => { const r = md.root, s0 = r.scale.x, s1 = on ? (md.fit || 1) : 0.01; return tw(ms, q => r.scale.setScalar(Math.max(0.01, s0 + (s1 - s0) * q))); },
      charge: (ms, cc) => {
        cc = cc || col;
        fxRing(A, cc, 1.7 * big, 0.3, ms, 0.9);
        fxGlow(A.clone().setY(x.hw * 0.5), cc, 0.5, 3 * big, ms, 0.75);
        let acc = 0;
        fxRun(ms, (p, dt) => { acc += dt; while (acc > 0.02) { acc -= 0.02; const a = Math.random() * 6.28, r = rr(0.5, 0.9) * big; P3.parts.emit(V3(A.x + Math.cos(a) * r, 0.1, A.z + Math.sin(a) * r), cc, 1, 0.3, 0.2, { g: -5, life: 1.3 }); } });
      },
      hit: o => {
        o = o || {}; const cc = o.col || col;
        sfx('hit'); if (o.sfx) sfx(o.sfx);
        shake(o.shake == null ? 0.3 : o.shake); hitstop(0.085);
        if (o.flash) flash(o.flash, 280);
        for (const t of tg) {
          if (!t.md) continue;
          try { if (t.md.ctl) t.md.ctl.once('hit'); } catch (e) {}
          const r = t.md.root, p0 = r.position.clone(), at = p0.clone().setY(x.th * 0.55);
          P3.parts.emit(at, cc, 24, 4.5, 1); P3.parts.emit(at, '#ffffff', 10, 3);
          fxGlow(at, cc, 0.6, 3.2 * big, 360, 0.9); fxRing(p0, cc, 0.3, 2 * big, 450, 0.8);
          tw(240, q => { r.position.set(p0.x + dir.x * Math.sin(q * Math.PI) * 0.35, 0, p0.z + dir.z * Math.sin(q * Math.PI) * 0.35); });
        }
      },
    };
    P3.sup = { A, B: Bp, dir, perp, big, hw: x.hw, ph: 'att' };
    P3.camMode = 'super';
    lbox(true);
    cutIn(atk, L(...S.n), col);
    sfx('supercut');
    await wait(450);
    try { await S.run(x); } catch (e) { console.warn('super', e); }
    if (md.root) { md.root.position.set(x.home.x, 0, x.home.z); md.root.rotation.y = x.rot0; md.root.scale.setScalar(md.fit || 1); }
    lbox(false);
    P3.sup = null;
    if (P3.on) P3.camMode = 'battle';
  }

  // vitrine de golpes (para testes): põe duas criaturas no portal central e roda o golpe especial
  async function superDemo(cw, cl) {
    if (!P3.on) return;
    const S = SLOTS[4], mk = (cid, side) => ({ cid, side, state: 'field', slot: -1, bonus: 0 });
    const a = mk(cw, 'p'), b = mk(cl, 'a');
    for (const [u, z] of [[a, S.z + 1.15], [b, S.z - 1.15]]) {
      const md = monFor(u); md.root.position.set(S.x, 0, z); md.root.rotation.y = u.side === 'p' ? Math.PI : 0;
      md.root.scale.setScalar(md.fit || 1); P3.sc.add(md.root); P3.mons.add(md); u.md = md;
    }
    P3.battleBig = clamp(Math.max(a.md.hw || 1.4, b.md.hw || 1.4) / CARD_H, 1, 1.8);
    P3.battleC = S; P3.battleA = Math.PI / 2 - 0.32; P3.battleT = P3.t; P3.camMode = 'battle';
    await wait(600);
    await superMove({ u: { p: [a], a: [b] } }, 'p', 'a');
    try { b.md.ctl.once('die'); } catch (e) {}
    await wait(700);
    for (const u of [a, b]) if (u.md) { P3.sc.remove(u.md.root); P3.mons.delete(u.md); u.md = null; }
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
    sfx('clash'); shake(0.25, 0.4); flash('#fff3c0', 260);
    await wait(550);
    // portal se abre
    f.open = true;
    const cm = f.cm;
    sfx('flip');
    await tw(480, p => { cm.inner.position.y = Math.sin(p * Math.PI) * 1.2; cm.inner.rotation.z = p * Math.PI; }, eio);
    cm.inner.position.y = 0;
    P3.parts.emit(new T.Vector3(SLOTS[slot].x, 0.2, SLOTS[slot].z), gateColor(f.gid), 50, 3.5, 1);
    sfx('holo');
    showBattle(B, true);
    banner(gateName(f.gid).toUpperCase(), 'gate', gateColor(f.gid));
    hudMsg(L('Portal aberto: ', 'Portal open: ') + gateText(f.gid));
    await wait(800);
    await refreshBattle(B);
    // habilidades
    const silent = GATES[f.gid].fx === 'silence';
    if (silent) {
      banner(L('HABILIDADES BLOQUEADAS', 'ABILITIES BLOCKED'), 'bad', '#9aa7ff');
      await wait(750);
    } else {
      // os dois jogam habilidades em sequência (começa quem arremessou) até ambos passarem
      let s = attacker, passes = 0, n = 0;
      while (passes < 2 && n < 8) {
        n++;
        if (!P3.on) return;
        const has = PORT.habs[s].some(h => !h.used);
        const id = !has ? null : s === 'p' ? await playerPickHab(B) : NETP.on ? await netPickHab(B) : aiPickHab(B, 'a');
        if (!P3.on) return;
        if (id) { await useHab(B, s, id); passes = 0; }
        else { passes++; if (has) { hudMsg(s === 'p' ? L('Você passou.', 'You passed.') : (NETP.on && pName() ? pName() : L('O rival', 'The rival')) + L(' passou.', ' passed.')); await wait(380); } }
        s = other(s);
      }
    }
    // resultado: Total = Base + Portal + Habilidades
    const { g, pg } = totals(B);
    const win = g.p > g.a ? 'p' : g.a > g.p ? 'a' : other(attacker); // empate: quem chegou primeiro ao portal
    const lose = other(win);
    await narrate(B, g, pg, win, g.p === g.a);
    await wait(150);
    // golpe especial do vencedor (cada criatura tem o seu)
    await superMove(B, win, lose);
    if (!P3.on) return;
    for (const u of B.u[lose]) try { if (u.md && u.md.ctl) u.md.ctl.once('die'); } catch (e) {}
    sfx('ko');
    banner(win === 'p' ? L('VITÓRIA NO PORTAL!', 'PORTAL WON!') : L('PORTAL PERDIDO', 'PORTAL LOST'), win === 'p' ? 'big' : 'bad', win === 'p' ? '#7dffa8' : '#ff5c8a');
    hudMsg((win === 'p' ? L('Você', 'You') : L('O rival', 'The rival')) + L(' capturou ', ' captured ') + gateName(f.gid) + '. ' + L('As duas criaturas vão para os usados.', 'Both creatures go to the used pile.'));
    await wait(700);
    for (const u of B.u[win]) try { if (u.md && u.md.ctl) u.md.ctl.once('win'); } catch (e) {}
    // perdedores voltam para a pilha de usados
    for (const u of B.u[lose]) {
      if (u.md) {
        const md = u.md;
        const s0 = md.root.scale.x;
        await tw(300, p => md.root.scale.setScalar(Math.max(0.01, s0 * (1 - p))));
        P3.sc.remove(md.root); P3.mons.delete(md);
      }
      u.md = null; u.label = null; u.state = 'used'; u.slot = -1; u.pos = null; u.bonus = 0; u.dmg = 0;
    }
    // portal capturado voa para o vencedor
    const D = DUEL[win], c0 = cm.g.position.clone();
    sfx(win === 'p' ? 'cheer' : 'lose');
    await tw(520, p => {
      cm.g.position.set(c0.x + (D.x - c0.x) * p, Math.sin(p * Math.PI) * 3 + p * 1.6, c0.z + (D.z - c0.z) * p);
      cm.g.rotation.y = p * Math.PI * 3; cm.g.scale.setScalar(1 - p * 0.6);
    }, eio);
    P3.sc.remove(cm.g);
    P3.cards = P3.cards.filter(c => c.slot !== slot || c.g !== cm.g);
    PORT.field[slot] = null;
    PORT.caps[win].push(f.gid);
    hideBattle();
    hudTop();
    // vencedores também vão para os usados
    for (const u of B.u[win]) { await shrinkAway(u); u.state = 'used'; u.slot = -1; u.pos = null; u.bonus = 0; u.dmg = 0; }
    hudBot();
    await wait(150);
  }
  /* narração épica com a conta exata */
  async function narrate(B, g, pg, win, tie) {
    const nm = s => B.u[s].map(u => CARD()[u.cid].n).join(' + ');
    const sg = v => (v < 0 ? '− ' : '+ ') + Math.abs(v);
    const line = s => { const b = B.u[s].reduce((a, u) => a + uG(u), 0), po = pg[s] - b, hb = g[s] - pg[s];
      return { b, po, hb, t: g[s], txt: `${b} ${L('base', 'base')} ${sg(po)} ${L('portal', 'portal')} ${sg(hb)} ${L('habilidades', 'abilities')} = ${g[s]}` }; };
    const lp = line('p'), la = line('a');
    const who = s => (s === 'p' ? L('Você', 'You') : (NETP.on && pName()) || L('Rival', 'Rival'));
    const lg = $('#pxBLog');
    if (lg) lg.innerHTML += `<div class="px-calc"><p class="p"><b>${esc(nm('p'))}</b> ${esc(lp.txt)}</p><p class="a"><b>${esc(nm('a'))}</b> ${esc(la.txt)}</p>
      <p class="w ${win}">${tie ? L('EMPATE! Vence quem chegou primeiro ao portal: ', 'TIE! The first to land wins: ') : ''}<b>${esc(nm(win))}</b> ${L('vence', 'wins')} (${g[win]} × ${g[other(win)]})</p></div>`;
    const ep = rnd([L('O portal treme com o choque de poderes!', 'The portal shakes with the clash of powers!'), L('Energia pura explode no campo!', 'Pure energy bursts across the field!'), L('As duas lendas se encaram no centro do portal!', 'Two legends face off at the heart of the portal!')]);
    hudMsg(`${ep} ${nm('p')}: ${lp.txt} · ${nm('a')}: ${la.txt}. ${tie ? L('Empate: quem chegou primeiro vence. ', 'Tie: first to land wins. ') : ''}${who(win)} ${L('vence!', 'win' + (win === 'p' ? '' : 's') + '!')}`);
    await wait(1500);
  }
  function showBattle(B, first) {
    const el = $('#pxBattle'); if (!el) return;
    const card = s => {
      const us = B.u[s];
      return `<div class="px-bc ${s}">
        <div class="px-bi">${us.map(u => `<img src="${kSrc(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'">`).join('')}</div>
        <div class="px-bn"><b>${esc(us.map(u => CARD()[u.cid].n).join(' + '))}</b><span class="px-bel2">${[...new Set(us.flatMap(u => els(u.cid)))].map(e => `<span class="px-elc" style="--ec:${ELC[e]}">${elSvg(e)}<b>${esc(elN(e))}</b></span>`).join('')}</span><strong id="pxG${s}">${us.reduce((a, u) => a + uG(u), 0)}</strong></div>
      </div>`;
    };
    el.innerHTML = card('p') + `<div class="px-vs">VS</div>` + card('a') + `<div class="px-bg" id="pxBGate" style="--cc:${gateColor(B.gate.gid)}"><b>${esc(gateName(B.gate.gid))} · ${esc(tierN(gTier(B.gate.gid)))}</b><small>${esc(gateText(B.gate.gid))}</small>${gateTab(B.gate.gid, 1)}</div><div class="px-bl" id="pxBLog"></div>`;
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
    await tw(400, p => {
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
      if (NETP.on) { clearTimeout(P3.habT); P3.habT = setTimeout(() => { if (P3.choiceRes === res) res(null); }, 20000); }
      modal(`<div class="px-box hab"><h3>${B.acts.length ? L('Responder com uma habilidade?', 'Respond with an ability?') : L('Usar uma habilidade?', 'Use an ability?')}</h3>${NETP.on ? `<p class="px-mut">${L('Você tem 20 s para decidir.', 'You have 20 s to decide.')}</p>` : ''}
        <p class="px-bsum"><span class="p">${L('Você', 'You')} ${g.p}</span> × <span class="a">${L('Rival', 'Rival')} ${g.a}</span></p>
        <div class="px-hand">${opts.map(h => {
          const pv = totals(B, { s: 'p', id: h.id, fb: HABS[h.id].fx === 'cancel' && !B.acts.some(a => a.s === 'a' && !a.x) }).g;
          let prv = pv;
          if (HABS[h.id].fx === 'cancel') { const prev = B.acts.slice().reverse().find(x => x.s === 'a' && !x.x); if (prev) { prev.x = true; prv = totals(B).g; prev.x = false; } }
          return `<button class="px-cc hab" style="--cc:${habColor(h.id)}" data-pxa="hpick" data-v="${h.id}"><em>${L('HABILIDADE', 'ABILITY')}</em><b>${esc(habName(h.id))}</b><small>${esc(habText(h.id))}</small><i>${prv.p} × ${prv.a}</i></button>`;
        }).join('')}</div>
        <p class="px-mut">${L('Os dois jogam habilidades em sequência até ambos passarem.', 'Both sides play abilities in turn until both pass.')}</p>
        <button class="btn" data-pxa="hpick" data-v="">${L('Passar', 'Pass')}</button></div>`);
      const m = $('#pxModal'); if (m) m.classList.add('low');
    }).then(id => { clearTimeout(P3.habT); const m = $('#pxModal'); if (m) m.classList.remove('low'); modal(null); P3.choiceRes = null; if (NETP.on && P3.on) netSend(['h', id || '']); return id || null; });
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
    // rodadas de habilidades: se já está ganhando, passa (o rival ainda pode responder)
    if (m0 > 0 || (m0 === 0 && B.att !== s)) return null;
    if (bm <= 0 && Math.random() < 0.5) return null;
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
    await wait(450);
    await refreshBattle(B);
    await wait(280);
  }

  /* ============ IA ============ */
  async function aiTurn() {
    if (!P3.on) return;
    if (NETP.on) return netTurnA();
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
          ag += elBon(f.gid, u.cid);
          if (G.fx === 'tr' && c.tr === G.tr) ag += G.v;
          if (G.fx === 'owner') ag += G.v;
        }
        sc = 40 + (ag - pg) * 0.6;
        if (PORT.caps.p.length >= 2) sc += 25;
      } else if (!mine.length) {
        sc = 18;
        if (f.owner === 'a') {
          const G = GATES[f.gid], c = CARD()[u.cid];
          if (elBon(f.gid, u.cid) >= 80 || (G.fx === 'tr' && c.tr === G.tr) || G.fx === 'owner') sc += 30;
        }
      } else sc = 70 + (PORT.caps.a.length >= 2 ? 40 : 0); // Captura Dupla
      // caminho bloqueado deixa mais difícil
      const S = SLOTS[slot];
      return sc - Math.hypot(S.x - START.a.x, S.z - START.a.z) * 0.6 + Math.random() * 8;
    };
    for (const slot of fieldSlots()) for (const u of avail) {
      const s = evalTarget(slot, u);
      if (!plan || s > plan.s) plan = { s, slot, u };
    }
    // carta portal
    if (!PORT.gateUsed && PORT.hand.a.length && emptySlots().length && (!plan || plan.s < 30 || Math.random() < 0.55)) {
      PORT.gateUsed = true;
      const { slot, best } = await aiSetGate();
      if (best && best.state === 'tray') {
        const s = evalTarget(slot, best) + 6;
        if (!plan || s > plan.s) plan = { s, slot, u: best };
      }
    }
    if (!plan) { await wait(250); return startTurn('p'); }
    // às vezes o rival sobe no Dragão Titã: a cabeça joga a esfera perto do portal mais próximo da saída (+Poder)
    let ride = false;
    if (P3.titan && !PORT.forceNoRide) {
      let land = -1, bd = 1e9;
      for (const i of fieldSlots()) { const d = Math.hypot(SLOTS[i].x - TIT.L.x, SLOTS[i].z - TIT.L.z); if (d < bd) { bd = d; land = i; } }
      if (land >= 0) {
        let rp = null;
        for (const u of avail) { const s = evalTarget(land, u) + 35; if (!rp || s > rp.s) rp = { s, slot: land, u }; }
        const want = PORT.forceRide || (rp.s >= plan.s - 12 && Math.random() < (PORT.custom ? 0.3 : 0.38));
        if (rp && want && rp.s > 0) {
          const so = solve(rp.u.cid, SHOTS[0], START.a, TIT.aim);
          const e = simulate(so.k, START.a, so.th, so.p * so.k.vmax, obstacles());
          if (e.rode) { ride = true; plan = rp; }
        }
      }
    }
    // às vezes o rival salta numa rampa ou bate direto numa criatura sua
    let alt = null;
    if (!ride) {
      try {
        const foesF = PORT.units.p.filter(x => x.state === 'field' && x.pos);
        if (foesF.length && (PORT.forceHit || Math.random() < (PORT.custom ? 0.2 : 0.26))) alt = aiHitPlan(plan.u, foesF, evalTarget);
        if (!alt && (PORT.forceJump || Math.random() < 0.4)) alt = aiJumpPlan(plan.u, plan.slot, evalTarget);
      } catch (e) { console.warn('portal ai', e); alt = null; }
    }
    if (alt) {
      plan.u = alt.u || plan.u;
      hudMsg(alt.kind === 'hit' ? L('O rival mira direto na sua criatura ' + CARD()[alt.foe.cid].n + '!', 'The rival aims straight at your ' + CARD()[alt.foe.cid].n + '!')
        : L('O rival vai usar a rampa para saltar!', 'The rival will use the ramp to jump!'));
      banner(alt.kind === 'hit' ? L('RIVAL VAI BATER!', 'RIVAL GOES FOR A HIT!') : L('RIVAL VAI SALTAR!', 'RIVAL GOES FOR A JUMP!'), 'turn', alt.kind === 'hit' ? '#ff4a6a' : '#ffd23f');
      const ax0 = PORT.aim.x, az0 = PORT.aim.z, A = alt.aim;
      if (PORT.heroes.a) P3.aiHold = plan.u;
      await tw(620, p => { PORT.aim.x = ax0 + (A.x - ax0) * p; PORT.aim.z = az0 + (A.z - az0) * p; }, eio);
      PORT.lock = -1;
      await wait(260);
      const pn = clamp(alt.p + (Math.random() - 0.5) * 0.02, 0.05, 1);
      PORT.phase = 'roll'; PORT.aimSide = null;
      hudBot();
      const thr = doThrow('a', plan.u, alt.th + (Math.random() - 0.5) * 0.006, pn, SHOTS[0]);
      if (alt.kind !== 'hit') {
        const r = Math.random(), aiAt = r < 0.45 ? 1.0 : r < 0.8 ? 1.0 + (Math.random() < 0.5 ? -1 : 1) * 0.33 : 0.3;
        const setAi = () => { if (P3.roll && P3.roll.side === 'a') P3.roll.aiAt = aiAt; else if (P3.on && PORT.phase === 'roll') setTimeout(setAi, 60); };
        setTimeout(setAi, 50);
      }
      await thr;
      return;
    }
    // mira
    const S = ride ? TIT.aim : SLOTS[plan.slot];
    const shot = ride ? SHOTS[0] : (() => {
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
    hudMsg(ride ? L('O rival mira no Dragão Titã com ', 'The rival aims at the Titan Dragon with ') + CARD()[plan.u.cid].n + '!'
      : L('O rival mira com ', 'The rival aims with ') + CARD()[plan.u.cid].n + ' (' + L(...shot.n) + ')…');
    if (ride) banner(L('RIVAL VAI NO TITÃ!', 'RIVAL GOES FOR THE TITAN!'), 'turn', '#ff5fe0');
    const ax0 = PORT.aim.x, az0 = PORT.aim.z;
    if (PORT.heroes.a) P3.aiHold = plan.u;
    PORT.ride = ride;
    await tw(ride ? 700 : 560, p => { PORT.aim.x = ax0 + (S.x - ax0) * p; PORT.aim.z = az0 + (S.z - az0) * p; }, eio);
    if (!ride) PORT.lock = plan.slot;
    await wait(ride ? 320 : 220);
    const sol = solve(plan.u.cid, shot, START.a, S);
    const noise = (Math.random() + Math.random() + Math.random() - 1.5) * (ride ? 0.025 : 0.06);
    const p = clamp(sol.p + noise, 0.05, 1);
    PORT.lock = -1; PORT.ride = false;
    PORT.phase = 'roll'; PORT.aimSide = null;
    hudBot();
    const thr = doThrow('a', plan.u, sol.th + (Math.random() - 0.5) * (ride ? 0.012 : 0.03), p, shot);
    // tempo de abertura da IA
    const r = Math.random();
    const aiAt = r < 0.45 ? 1.0 : r < 0.8 ? 1.0 + (Math.random() < 0.5 ? -1 : 1) * 0.33 : 0.3;
    const setAi = () => { if (P3.roll && P3.roll.side === 'a') P3.roll.aiAt = aiAt; else if (P3.on && PORT.phase === 'roll') setTimeout(setAi, 60); };
    setTimeout(setAi, 50);
    await thr;
  }

  // procura um arremesso que passe por uma rampa e termine num portal bom
  function aiJumpPlan(u, slot, evalTarget) {
    const k = kin(u.cid, SHOTS[0]), st = START.a, obs = obstacles();
    let best = null;
    for (const R of RAMPS) {
      for (const off of [-0.45, 0, 0.45]) {
        const ax = R.x + off * R.dz, az = R.z - off * R.dx;
        const th = Math.atan2(ax - st.x, az - st.z);
        const ok = [];
        for (let f = 0.34; f <= 1.0001; f += 0.03) {
          const e = simulate(k, st, th, f * k.vmax, obs, null, true);
          if (!e.jumps) { ok.push(null); continue; }
          const sl = slotAt(e.x, e.z);
          if (sl < 0 || !PORT.field[sl]) { ok.push(null); continue; }
          ok.push({ f, sl, e });
        }
        // usa o meio de uma faixa de forças que dão certo (aguenta o erro da mão do rival)
        for (let i = 1; i < ok.length - 1; i++) {
          const a = ok[i - 1], c = ok[i], d = ok[i + 1];
          if (!a || !c || !d || a.sl !== c.sl || d.sl !== c.sl) continue;
          const sc = evalTarget(c.sl, u) + (c.sl === slot ? 6 : 0) + 10 + (c.e.jumps ? JUMP_V * 0.6 : 0);
          if (!best || sc > best.s) best = { s: sc, th, p: clamp(c.f * k.vmax / k.vmax, 0.05, 1), aim: { x: ax, z: az }, kind: 'jump', slot: c.sl };
        }
      }
    }
    if (!best) return null;
    best.p = clamp(best.p, 0.05, 1);
    return best;
  }
  // procura um arremesso forte que acerte em cheio uma criatura do jogador
  function aiHitPlan(u, foes, evalTarget) {
    const k = kin(u.cid, SHOTS[0]), st = START.a, obs = obstacles();
    let best = null;
    for (const foe of foes) {
      const base = Math.atan2(foe.pos.x - st.x, foe.pos.z - st.z);
      for (const da of [0, -0.012, 0.012]) for (const f of [0.62, 0.72, 0.82, 0.92]) {
        const th = base + da;
        const e = simulate(k, st, th, f * k.vmax, obs, null, true);
        const h = (e.hitU || []).find(x => x.u === foe);
        if (!h) continue;
        // precisa acertar também com um pouco de erro de mira
        const e2 = simulate(k, st, th + 0.01, f * k.vmax, obs, null, true), e3 = simulate(k, st, th - 0.01, f * k.vmax, obs, null, true);
        if (!(e2.hitU || []).some(x => x.u === foe) || !(e3.hitU || []).some(x => x.u === foe)) continue;
        const sl = slotAt(e.x, e.z);
        const sc = Math.min(HIT_MAX, 30 + h.v * 7) * 0.5 + uG(foe) * 0.04 + (sl >= 0 && PORT.field[sl] ? evalTarget(sl, u) * 0.6 : -12);
        if (!best || sc > best.s) best = { s: sc, th, p: f, aim: { x: foe.pos.x, z: foe.pos.z }, kind: 'hit', foe };
      }
    }
    return best;
  }

  /* ============ fim de partida ============ */
  function checkOver() {
    let w = null;
    if (PORT.caps.p.length >= 3) w = 'p';
    else if (PORT.caps.a.length >= 3) w = 'a';
    if (!w) return false;
    finishMatch(w);
    return true;
  }
  /* ============ cutscene de vitória: o duelista vencedor e o seu time no centro da arena ============ */
  function vcPillar(x, z, col, h) {
    const T = window.THREE;
    const m = new T.Mesh(new T.CylinderGeometry(0.55, 0.9, h || 9, 24, 1, true), new T.MeshBasicMaterial({ color: new T.Color(col), transparent: true, opacity: 0.42, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
    m.position.set(x, (h || 9) / 2, z); P3.sc.add(m);
    tw(700, p => { m.material.opacity = 0.42 * (1 - p) * (1 - p); m.scale.set(1 - p * 0.8, 1, 1 - p * 0.8); }).then(() => { P3.sc.remove(m); m.geometry.dispose(); m.material.dispose(); });
  }
  function vcShock(col, r) {
    const T = window.THREE;
    const m = new T.Mesh(new T.RingGeometry(0.8, 1.05, 64), new T.MeshBasicMaterial({ color: new T.Color(col), transparent: true, opacity: 0.9, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
    m.rotation.x = -Math.PI / 2; m.position.y = 0.06; P3.sc.add(m);
    tw(1100, p => { m.scale.setScalar(1 + p * (r || 9)); m.material.opacity = 0.9 * (1 - p); }).then(() => { P3.sc.remove(m); m.geometry.dispose(); m.material.dispose(); });
  }
  function vcFrame(dt) {
    const V = P3.vc; if (!V) return;
    const t = P3.t - V.t0, T = window.THREE;
    V.cards.forEach((o, i) => {
      const a = t * 0.7 + i * Math.PI * 2 / V.cards.length;
      o.position.set(Math.sin(a) * 2.6, 3.3 + Math.sin(t * 2 + i * 2) * 0.18, Math.cos(a) * 2.6);
      o.rotation.y = a;
      o.scale.setScalar(Math.min(1, t * 1.5) * 0.5);
    });
    if (V.halo) { V.halo.rotation.z += dt * 0.6; V.halo.material.opacity = 0.5 + Math.sin(t * 3) * 0.2; }
    V.cf = (V.cf || 0) + dt;
    if (V.cf > 0.09 && t > 0.8) {
      V.cf = 0;
      const c = V.win ? rnd(['#ffd166', '#7dffd6', '#5ef0ff', '#ff8ad8', '#ffffff']) : rnd(['#ff5c8a', '#b98cff', '#ffffff']);
      P3.parts.emit(new T.Vector3((Math.random() - 0.5) * 9, 6.5, (Math.random() - 0.5) * 9), c, 4, 0.6, 0.2, { g: 1.6, life: 2.6, drag: 0.99 });
    }
  }
  async function victoryCut(w) {
    if (!P3.on || !P3.sc) return;
    const T = window.THREE, sg = w === 'p' ? 1 : -1, win = w === 'p';
    const col = win ? '#ffd166' : '#ff5c8a';
    PORT.aimSide = null; P3.aiHold = null;
    modal(null); hideBattle();
    const V = P3.vc = { w, sg, win, t0: P3.t + 99, cards: [], objs: [] };
    const ar = $('#pxArena'); if (ar) ar.classList.add('vcut');
    // o campo se esvazia
    const outs = [];
    for (const s of ['p', 'a']) for (const u of PORT.units[s]) if (u.md) outs.push(u);
    const cards = P3.cards.slice();
    await Promise.all([
      ...outs.map(u => shrinkAway(u).catch(() => {})),
      tw(420, p => { for (const c of cards) c.g.scale.setScalar(Math.max(0.01, 1 - p)); }),
    ]);
    if (!P3.on) return;
    for (const c of cards) P3.sc.remove(c.g);
    P3.cards = [];
    for (let i = 0; i < PORT.field.length; i++) PORT.field[i] = null;
    if (P3.held) { P3.sc.remove(P3.held.g); P3.sc.remove(P3.held.ring); P3.held = null; }
    // o vencedor surge no centro
    V.t0 = P3.t;
    P3.camMode = 'vcut';
    flash(win ? '#fff3c0' : '#ffd0dc', 320); shake(0.22, 0.5); sfx('super');
    const h = P3.hum[w];
    if (h && h.root) {
      vcPillar(h.root.position.x, h.root.position.z, col, 10);
      h.root.position.set(0, 0, 0); h.root.rotation.y = sg > 0 ? 0 : Math.PI; h.root.visible = true;
      vcPillar(0, 0, col, 12); vcShock(col, 10);
      P3.parts.emit(new T.Vector3(0, 1, 0), col, 70, 5, 1.2, { g: 3, life: 1.5 });
      try { if (h.ctl) h.ctl.once('win'); } catch (e) {}
    }
    // aura dourada no chão
    const halo = new T.Mesh(new T.RingGeometry(1.4, 1.75, 6), new T.MeshBasicMaterial({ color: new T.Color(col), transparent: true, opacity: 0.6, blending: T.AdditiveBlending, depthWrite: false, side: T.DoubleSide }));
    halo.rotation.x = -Math.PI / 2; halo.position.y = 0.05; P3.sc.add(halo); V.halo = halo; V.objs.push(halo);
    const lt = new T.PointLight(new T.Color(col), 3, 14); lt.position.set(0, 4, 2 * sg); P3.sc.add(lt); V.objs.push(lt);
    vcOverlay(w);
    await wait(650);
    // o time aparece atrás, um por um
    const spots = [[-2.5, 1.6], [2.5, 1.6], [0, 3.1]];
    const us = PORT.units[w];
    for (let i = 0; i < us.length && i < 3; i++) {
      if (!P3.on) return;
      const u = us[i], md = monFor(u), x = spots[i][0], z = -sg * spots[i][1];
      md.root.position.set(x, 0, z); md.root.rotation.y = sg > 0 ? 0 : Math.PI; md.root.scale.setScalar(0.01);
      P3.sc.add(md.root); P3.mons.add(md); V.objs.push(md.root);
      const ec = ELC[els(u.cid)[0]] || col;
      vcPillar(x, z, ec, 8); vcShock(ec, 3);
      P3.parts.emit(new T.Vector3(x, 1, z), ec, 40, 4, 1, { g: 2, life: 1.3 });
      sfx('holo');
      const sc = md.fit * (i === 2 ? 1.75 : 1.5);
      tw(420, p => md.root.scale.setScalar(Math.max(0.01, sc * (p < 0.7 ? p / 0.7 * 1.12 : 1.12 - (p - 0.7) / 0.3 * 0.12))), eio);
      try { if (md.ctl) md.ctl.once('win'); } catch (e) {}
      await wait(300);
    }
    // portais capturados orbitam o vencedor
    for (const gid of PORT.caps[w]) {
      const cm = mkCardMesh(gid, w), o = new T.Group();
      cm.inner.rotation.z = Math.PI; cm.g.rotation.x = Math.PI / 2;
      o.add(cm.g); o.scale.setScalar(0.01); P3.sc.add(o); V.cards.push(o); V.objs.push(o);
    }
    sfx(win ? 'cheer' : 'lose');
    // espera o toque (ou o tempo acabar)
    await new Promise(res => {
      const t0 = Date.now(), el = $('#pxVic');
      const done = () => { clearInterval(iv); if (el) el.removeEventListener('pointerdown', tap); res(); };
      const tap = () => { if (Date.now() - t0 > 900) done(); };
      const iv = setInterval(() => { if (!P3.on || Date.now() - t0 > 5200 * spd()) done(); }, 120);
      if (el) el.addEventListener('pointerdown', tap);
    });
    const el = $('#pxVic'); if (el) el.classList.add('out');
  }
  function vcOverlay(w) {
    const ar = $('#pxArena'); if (!ar) return;
    let el = $('#pxVic'); if (el) el.remove();
    el = document.createElement('div'); el.id = 'pxVic'; el.className = 'px-vic ' + w;
    const win = w === 'p', hero = PORT.heroes[w];
    const nm = w === 'p' ? ((DH().PROF && DH().PROF.nick) || L('Você', 'You')) : (pName() || L('Rival', 'Rival'));
    const team = PORT.units[w].map(u => `<img src="${kSrc(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'" style="--ec:${ELC[els(u.cid)[0]] || '#fff'}">`).join('');
    const caps = PORT.caps[w].map(g => `<i style="--cc:${gateColor(g)}">${esc(gateName(g))}</i>`).join('');
    el.innerHTML = `<div class="vc-lb t"></div><div class="vc-lb b"></div><div class="rays"></div>
      <div class="vc-card">
        <div class="vc-av">${hero ? `<img src="${dSrc(hero)}" alt="" onerror="this.style.visibility='hidden'">` : ''}</div>
        <div class="vc-tx"><small>${win ? L('O CAMPO DE PORTAIS É SEU', 'THE PORTAL FIELD IS YOURS') : L('O RIVAL DOMINOU O CAMPO', 'THE RIVAL RULED THE FIELD')}</small>
          <h2 data-t="${win ? L('VITÓRIA', 'VICTORY') : L('DERROTA', 'DEFEAT')}">${win ? L('VITÓRIA', 'VICTORY') : L('DERROTA', 'DEFEAT')}</h2>
          <p><b>${esc(nm)}</b> · ${PORT.caps.p.length} × ${PORT.caps.a.length} ${L('portais', 'portals')}</p>
          <div class="vc-team">${team}</div><div class="vc-caps">${caps}</div></div>
      </div>
      <div class="vc-tap">${L('Toque para continuar', 'Tap to continue')}</div>`;
    ar.appendChild(el);
  }
  function vcEnd() {
    const V = P3.vc; if (!V) return;
    for (const o of V.objs) { try { P3.sc && P3.sc.remove(o); } catch (e) {} }
    P3.vc = null;
    const el = $('#pxVic'); if (el) el.remove();
    const ar = $('#pxArena'); if (ar) ar.classList.remove('vcut');
  }
  function finishMatch(w) {
    if (PORT.winner) return;
    PORT.phase = 'over'; PORT.winner = w; PORT.turn = null;
    let rw = null;
    if (!PORT.custom) { try { rw = modeResult(w); } catch (e) { console.warn('portal result', e); } }
    P3.camMode = 'over';
    sfx(w === 'p' ? 'win' : 'lose');
    hudAll(); hudTarget();
    victoryCut(w).catch(e => console.warn('portal cutscene', e)).then(() => {
      if (PORT.phase !== 'over' || !P3.on) return;
      setTimeout(() => { const el = $('#pxVic'); if (el) el.remove(); }, 450);
      if (rw) { try { DH().closeModal(); } catch (e) {} window.openModal(rw); return; }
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
    });
  }

  /* ============ ações de botões ============ */
  function onAction(a, v, el) {
    switch (a) {
      case 'pick': togglePick(v); break;
      case 'focus': pvFocus(v); break;
      case 'tocards':
        if (PORT.team.length !== 3) return;
        PORT.gatesSel = PORT.gatesSel.length ? fixGates(PORT.gatesSel) : suggestGates(PORT.team);
        PORT.habsSel = PORT.habsSel.length ? fixHabs(PORT.habsSel) : suggestHabs(PORT.team);
        PORT.phase = 'cards'; sfx('scan'); renderPortal(); break;
      case 'topick': PORT.phase = 'pick'; renderPortal(); break;
      case 'gsel': toggleSel(PORT.gatesSel, v, gTier); break;
      case 'hsel': toggleSel(PORT.habsSel, v, hCor); break;
      case 'gauto': PORT.gatesSel = suggestGates(PORT.team); sfx('click'); renderPortal(); break;
      case 'hauto': PORT.habsSel = suggestHabs(PORT.team); sfx('click'); renderPortal(); break;
      case 'start': modeStart(); break;
      case 'gate': if (PORT.turn === 'p') enterGate(); break;
      case 'gcard': placeGateCard(+v); break;
      case 'ball': selBall(+v); break;
      case 'shot': cycleShot(+v); break;
      case 'act':
        if (P3.eat && performance.now() - P3.eat < 900) { P3.eat = 0; break; }
        P3.eat = 0;
        if (PORT.phase === 'aim') startPower();
        else if (PORT.phase === 'power') release();
        else if (PORT.phase === 'roll') openPress();
        break;
      case 'hpick': if (P3.choiceRes) P3.choiceRes(v || null); break;
      case 'ballc': {
        const pv = ballPref(), b = BALLS.find(x => x.id === v);
        if (!b || (b.lock && !pv.own.includes(b.id))) { sfx('deny'); break; }
        pv.c = b.id; setBallPref(pv); sfx('click');
        if (PORT.phase === 'cards') renderPortal();
        try { window.dispatchEvent(new CustomEvent('dh-ball')); } catch (e) {}
        break;
      }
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
      case 'again': closeIdx(); modal(null); p3dispose(); PORT.phase = 'cards'; startMatch(); break;
      case 'newteam': closeIdx(); modal(null); p3dispose(); PORT.phase = 'pick'; renderPortal(); break;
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
    if (NETP.on) { netQuit(); return; }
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
    else if (b.dataset.a && b.dataset.a !== 'portal' && PV.r) { pvDispose(); }
  }, true);

  /* ============ estilos ============ */
  function injectCSS() {
    if ($('#pxCSS')) return;
    const st = document.createElement('style'); st.id = 'pxCSS';
    st.textContent = `
body.px-live #tbar,body.px-live #tabbar{display:none!important}
body[data-scr=portal] #tabbar{display:none!important}
.px-bot.rolling .px-mid{visibility:hidden}
.px-trl{position:absolute;top:-17px;left:50%;transform:translateX(-50%);font:900 10px "Chakra Petch",sans-serif;letter-spacing:.14em;color:#86c9d7;text-shadow:0 1px 2px #000000;white-space:nowrap}
.px-tray{position:relative}
.px-ball{background:radial-gradient(circle at 34% 26%,rgba(255,255,255,.85) 0 7%,transparent 16%),radial-gradient(circle at 50% 45%,var(--ec) 0 42%,color-mix(in srgb,var(--ec) 45%,#000000) 78%)!important;border-color:color-mix(in srgb,var(--ec) 60%,#ffffff 40%)!important;overflow:visible}
.px-ball::before{content:"";position:absolute;left:-2px;right:-2px;top:50%;height:5px;margin-top:-2.5px;background:#86c9d7;box-shadow:0 0 8px #86c9d7;border-radius:3px;z-index:0}
.px-ball span{inset:9px!important;z-index:1;background:radial-gradient(circle,#253d45,#0a1417);box-shadow:inset 0 0 0 2px #ffffff,0 0 0 2px rgba(0,0,0,.4)!important}
.px-ball span img{object-fit:contain!important;transform:scale(1.15)}
.px-bel{position:absolute;top:-6px;right:-8px;display:flex;gap:1px;z-index:3}
.px-bel u{width:20px;height:20px;border-radius:50%;display:grid;place-items:center;background:var(--ec);color:#122329;border:2px solid #122329;box-shadow:0 0 8px var(--ec)}
.px-bel u .px-eli{width:12px;height:12px;filter:none}
.px-ball b{z-index:3}
.px-ball.on{transform:translateY(-8px) scale(1.14)!important;box-shadow:0 0 0 3px #ffffff,0 0 22px var(--ec)!important}
.px-ball.on::after{content:"";position:absolute;inset:-9px;border-radius:50%;border:3px dashed #ffffff;animation:pxSel 2.4s linear infinite;pointer-events:none}
@keyframes pxSel{to{transform:rotate(360deg)}}
.px-gauge{width:150px!important;height:104px!important;opacity:.55!important}
.px-gauge.vis{opacity:1!important}
.px-gauge .bg{fill:none;stroke:rgba(10,21,25,.75);stroke-width:24;stroke-linecap:round}
.px-gauge .s{fill:none;stroke-width:16!important;transition:stroke .05s}
.px-gauge .z{fill:none;stroke:#ffffff!important;stroke-width:4!important;opacity:.95!important;stroke-linecap:round}
.px-gauge .z.in{stroke:#9edbde!important;stroke-width:6!important;filter:drop-shadow(0 0 4px #9edbde)}
.px-gauge .zs{fill:#ffffff;font:900 13px sans-serif;text-anchor:middle;filter:drop-shadow(0 1px 1px #000000)}
.px-gauge .n{stroke:#ffffff;stroke-width:3.5;stroke-linecap:round;filter:drop-shadow(0 1px 2px #000000)}
.px-gauge .nc{fill:#ffffff;stroke:#122329;stroke-width:2}
.px-gauge span{bottom:4px!important;font:900 12px "Chakra Petch",sans-serif!important;letter-spacing:.1em;color:#dbeef3}
.px-gauge span.on{bottom:-2px!important;font:900 15px "Lilita One","Chakra Petch",sans-serif!important;color:#ffffff}
.px-gauge span b{font-size:24px}
.px-act{position:relative;display:flex!important;flex-direction:column;align-items:center;justify-content:center;gap:2px;min-width:0!important;width:96px;height:96px;padding:0!important;border-radius:50%!important;border:4px solid #122329!important;background:conic-gradient(from -90deg,#6fcfbe calc(var(--pw,0)*360deg),rgba(255,255,255,.18) 0) !important;box-shadow:0 5px 0 #122329,0 10px 22px rgba(0,0,0,.4)!important}
.px-act::before{content:"";position:absolute;inset:7px;border-radius:50%;background:linear-gradient(180deg,#6bceb8,#b34956);z-index:0}
.px-act.aim::before{background:linear-gradient(180deg,#87c7d7,#4a9ab5)}
.px-act.open::before{background:linear-gradient(180deg,#9edcde,#388085)}
.px-act b{position:relative;z-index:1;font:900 15px "Lilita One","Chakra Petch",sans-serif;text-shadow:0 2px 0 rgba(0,0,0,.4)}
.px-aball{position:relative;z-index:1;width:26px;height:26px;border-radius:50%;background:radial-gradient(circle at 34% 28%,#ffffff 0 12%,var(--ec) 32%,color-mix(in srgb,var(--ec) 40%,#000000) 90%);box-shadow:0 0 10px var(--ec),inset 0 -2px 0 rgba(0,0,0,.3)}
.px-aball::after{content:"";position:absolute;left:-1px;right:-1px;top:50%;height:3px;margin-top:-1.5px;background:#86c9d7;border-radius:2px}
.px-act.pw .px-aball{animation:pxSpin .35s linear infinite}
@keyframes pxSpin{to{transform:rotate(360deg)}}
.px-roll{position:absolute;left:50%;top:calc(max(8px,env(safe-area-inset-top,0px)) + 112px);transform:translateX(-50%);display:flex;align-items:center;gap:10px;pointer-events:none;z-index:3}
.px-roll[hidden]{display:none}
.px-spd{display:flex;flex-direction:column;align-items:center;gap:3px}
.px-spd span{font:900 10px "Chakra Petch",sans-serif;letter-spacing:.14em;color:#ffffff;text-shadow:0 1px 2px #000000}
.px-spd div{width:min(46vw,220px);height:14px;border-radius:8px;background:rgba(10,21,25,.7);border:2px solid #ffffff;overflow:hidden;box-shadow:0 2px 8px rgba(0,0,0,.4)}
.px-spd i{display:block;height:100%;width:0;background:linear-gradient(90deg,#9edcde,#6fcfbe 55%,#c6737d);transition:width .06s linear}
.px-roll.a .px-spd i{background:linear-gradient(90deg,#e2b7bc,#cb7e88)}
.px-gemc{display:flex;align-items:center;gap:4px;padding:4px 10px 4px 6px;border-radius:20px;background:rgba(10,21,25,.75);border:2px solid #6fcfbe;color:#6fcfbe;font:900 18px "Lilita One","Chakra Petch",sans-serif;box-shadow:0 0 12px rgba(111,207,190,.4)}
.px-gemc i{width:16px;height:16px;background:#6fcfbe;clip-path:polygon(50% 0,100% 50%,50% 100%,0 50%);box-shadow:0 0 8px #6fcfbe}
.px-gemc small{font:700 10px "Chakra Petch",sans-serif;color:#b8e7df}
.px-gemc.bump{animation:pxBump .35s ease}
@keyframes pxBump{40%{transform:scale(1.3)}}
.px-roll.a .px-gemc{border-color:#d08b93}
.px-steer{position:absolute;left:0;right:0;bottom:calc(max(18px,env(safe-area-inset-bottom,0px)) + 205px);display:flex;align-items:center;justify-content:space-between;padding:0 max(10px,env(safe-area-inset-left,0px));pointer-events:none;z-index:4}
.px-steer[hidden]{display:none}
.px-steer button{pointer-events:auto;width:74px;height:74px;border-radius:50%;border:4px solid #ffffff;background:radial-gradient(circle at 40% 35%,rgba(134,201,215,.55),rgba(40,85,100,.55));color:#ffffff;display:grid;place-items:center;cursor:pointer;touch-action:none;box-shadow:0 0 0 3px rgba(10,21,25,.45),0 0 20px rgba(134,201,215,.5);animation:pxStB 1s ease-in-out infinite alternate;-webkit-user-select:none;user-select:none}
.px-steer button svg{width:38px;height:38px;filter:drop-shadow(0 2px 0 rgba(0,0,0,.4))}
.px-steer button.on{background:radial-gradient(circle,#6fcfbe,#6bceb8);transform:scale(.92);animation:none}
@keyframes pxStB{to{box-shadow:0 0 0 3px rgba(10,21,25,.45),0 0 34px rgba(134,201,215,.95)}}
.px-sthint{opacity:0;transform:translateY(8px);transition:opacity .3s,transform .3s;text-align:center;display:flex;flex-direction:column;gap:2px;padding:6px 12px;border-radius:12px;background:rgba(10,21,25,.72);border:2px solid #86c9d7;max-width:46vw}
.px-sthint.on{opacity:1;transform:none;animation:pxHint 0.8s ease-in-out infinite alternate}
.px-sthint b{font:900 15px "Lilita One","Chakra Petch",sans-serif;color:#ffffff;text-shadow:0 0 10px #86c9d7}
.px-sthint small{font:600 10.5px "Chakra Petch",sans-serif;color:#dbeef3}
@keyframes pxHint{to{transform:scale(1.05)}}
.px-p.gem{color:#6fcfbe!important;font-size:26px!important;text-shadow:0 2px 0 #17443a,0 0 12px #6fcfbe!important}
.px-tgt.ride{border-color:#87b0d7!important;box-shadow:0 0 18px rgba(135,176,215,.45)}
.px-tgt.ride .px-tg-h span{background:#87b0d7;color:#101c24}
.px-tg-ride{font:600 11.5px/1.35 "Chakra Petch",sans-serif;color:#eaf1f8;max-width:210px}
.px-tg-ride b{color:#6fcfbe}
.px-tg-el{display:flex;flex-wrap:wrap;gap:4px;margin:2px 0 4px}
.px-tg-el .px-elc{height:19px}.px-tg-el .px-elc b{font-size:10px}
.px-bel2{display:flex;justify-content:center;gap:4px;margin:2px 0}
.px-bel2 .px-elc{height:19px}.px-bel2 .px-elc b{font-size:10px}
.px-tm{border-left:4px solid var(--ec,#86c9d7)!important}
@media (max-width:640px){
 .px-act{width:84px!important;height:84px!important}.px-act b{font-size:13px}
 .px-gauge{width:128px!important;height:88px!important}
 .px-steer button{width:66px;height:66px}
 .px-ball{width:52px!important;height:52px!important}
 .px-ball span{inset:8px!important}
}
body[data-scr=portal]{padding-bottom:0!important}
.pv-pick{padding-bottom:calc(84px + env(safe-area-inset-bottom,0px))!important}
.px-cards{padding-bottom:calc(84px + env(safe-area-inset-bottom,0px))!important}
.pv-show{position:relative;display:grid;grid-template-columns:minmax(0,1.25fr) minmax(0,1fr);gap:10px;align-items:stretch;border-radius:22px;overflow:hidden;padding:10px;margin:4px 0 10px;background:radial-gradient(90% 80% at 30% 70%,color-mix(in srgb,var(--ec) 38%,transparent),transparent 70%),radial-gradient(60% 60% at 85% 10%,color-mix(in srgb,var(--ec2) 30%,transparent),transparent 70%),linear-gradient(180deg,#182b32,#0c1619);border:2px solid color-mix(in srgb,var(--ec) 70%,#ffffff 10%);box-shadow:0 0 0 3px rgba(10,21,25,.5),0 12px 30px rgba(0,0,0,.45),inset 0 0 40px color-mix(in srgb,var(--ec) 25%,transparent);transition:background .4s,border-color .4s}
.pv-stage{position:relative;min-height:260px;border-radius:16px;overflow:hidden;background:repeating-linear-gradient(0deg,rgba(255,255,255,.04) 0 1px,transparent 1px 22px),repeating-linear-gradient(90deg,rgba(255,255,255,.04) 0 1px,transparent 1px 22px)}
.pv-canvas{position:absolute;inset:0;width:100%!important;height:100%!important;display:block;cursor:grab}
.pv-load{position:absolute;inset:0;display:grid;place-items:center;font:700 13px "Chakra Petch",sans-serif;color:#dbeef3;opacity:.85;animation:pvBlink 1s infinite alternate}
@keyframes pvBlink{to{opacity:.35}}
.pv-hint{position:absolute;left:0;right:0;bottom:6px;text-align:center;font:600 11px "Chakra Petch",sans-serif;color:#ffffff;opacity:.7;text-shadow:0 1px 2px #000000;pointer-events:none}
.pv-flat{position:absolute;inset:10%;width:80%;height:80%;object-fit:contain}
.pv-info{display:flex;flex-direction:column;gap:7px;min-width:0;padding:4px 2px}
.pv-nm b{display:block;font:900 22px/1.05 "Lilita One","Chakra Petch",sans-serif;color:#ffffff;text-shadow:0 2px 0 #122329,0 0 18px var(--ec)}
.pv-nm small{display:inline-block;margin-top:3px;font:700 11px "Chakra Petch",sans-serif;color:var(--tc);text-transform:uppercase;letter-spacing:.05em}
.pv-elrow{display:flex;flex-wrap:wrap;gap:5px}
.px-elc{display:inline-flex;align-items:center;gap:3px;height:22px;padding:0 7px 0 4px;border-radius:12px;background:color-mix(in srgb,var(--ec) 30%,#0f1b1f);border:1.5px solid var(--ec);color:var(--ec);box-shadow:0 0 10px color-mix(in srgb,var(--ec) 55%,transparent)}
.px-elc b{font:800 11px "Chakra Petch",sans-serif;color:#ffffff;text-transform:uppercase;letter-spacing:.03em}
.px-eli{width:15px;height:15px;flex:0 0 auto;filter:drop-shadow(0 0 3px currentColor)}
.pv-pw{display:flex;align-items:baseline;gap:5px}
.pv-pw strong{font:900 28px/1 "Lilita One","Chakra Petch",sans-serif;color:#8cd9ca;text-shadow:0 2px 0 #17443a}
.pv-pw span{font:700 12px "Chakra Petch",sans-serif;color:#8cd9ca;opacity:.85}
.pv-st{display:grid;gap:4px}
.pv-st div{display:grid;grid-template-columns:72px 1fr;align-items:center;gap:6px;font:600 10.5px "Chakra Petch",sans-serif;color:#dbedf3}
.pv-st i{height:7px;border-radius:5px;background:rgba(255,255,255,.12);overflow:hidden}
.pv-st u{display:block;height:100%;border-radius:5px;background:linear-gradient(90deg,var(--ec),var(--ec2))}
.pv-sup{font:700 11px "Chakra Petch",sans-serif;color:#a7e2d7;opacity:.95}
.pv-add{margin-top:auto;appearance:none;border:3px solid #122329;border-radius:14px;padding:10px 8px;font:900 15px "Lilita One","Chakra Petch",sans-serif;color:#ffffff;cursor:pointer;text-shadow:0 2px 0 rgba(0,0,0,.35);box-shadow:0 4px 0 #122329}
.pv-add.go{background:linear-gradient(180deg,#9edcde,#40959a);animation:pvGo 1s infinite alternate}
.pv-add.rm{background:linear-gradient(180deg,#ddacb2,#b9535f)}
.pv-add.full{background:#43565d;opacity:.7}
@keyframes pvGo{to{transform:scale(1.04);box-shadow:0 4px 0 #122329,0 0 18px #9edcde}}
.pv-team{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin:0 0 10px}
.pv-slot{appearance:none;position:relative;height:74px;border-radius:16px;border:2px solid color-mix(in srgb,var(--ec,#86c9d7) 80%,#ffffff 0%);background:radial-gradient(circle at 50% 80%,color-mix(in srgb,var(--ec,#86c9d7) 45%,transparent),transparent 70%),#122329;display:flex;align-items:flex-end;justify-content:center;overflow:hidden;cursor:pointer;padding:0}
.pv-slot img{position:absolute;inset:-4px 0 14px;width:100%;height:calc(100% - 10px);object-fit:contain;filter:drop-shadow(0 4px 6px rgba(0,0,0,.5))}
.pv-slot span{position:relative;z-index:1;width:100%;font:800 11px "Chakra Petch",sans-serif;color:#ffffff;background:rgba(10,21,25,.7);padding:2px 0}
.pv-slot.fo{box-shadow:0 0 0 3px #ffffff,0 0 16px var(--ec)}
.pv-slot.empty{border:2px dashed rgba(255,255,255,.25);background:rgba(16,29,34,.6);cursor:default;align-items:center}
.pv-slot.empty i{font:900 24px "Lilita One",sans-serif;color:rgba(255,255,255,.25);font-style:normal}
.pv-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:10px}
.pv-card{appearance:none;position:relative;border-radius:18px;padding:8px 8px 10px;cursor:pointer;display:flex;flex-direction:column;align-items:center;gap:4px;color:#ffffff;border:2px solid color-mix(in srgb,var(--ec) 55%,#253c45);background:radial-gradient(120% 75% at 50% 18%,color-mix(in srgb,var(--ec) 42%,transparent),transparent 62%),radial-gradient(80% 50% at 90% 0%,color-mix(in srgb,var(--ec2) 30%,transparent),transparent 70%),linear-gradient(180deg,#1b2e35,#101c20);box-shadow:0 4px 0 rgba(10,21,25,.6);transition:transform .12s,box-shadow .12s}
.pv-card:active{transform:scale(.97)}
.pv-card.fo{border-color:#ffffff;box-shadow:0 0 0 3px var(--ec),0 0 22px color-mix(in srgb,var(--ec) 70%,transparent)}
.pv-card.on{background:radial-gradient(120% 75% at 50% 18%,color-mix(in srgb,var(--ec) 60%,transparent),transparent 62%),linear-gradient(180deg,#24414b,#122328)}
.pv-pic{width:100%;height:112px;display:block;position:relative}
.pv-pic::after{content:"";position:absolute;left:18%;right:18%;bottom:2px;height:12px;border-radius:50%;background:radial-gradient(closest-side,color-mix(in srgb,var(--ec) 70%,transparent),transparent);z-index:0}
.pv-pic img{position:relative;z-index:1;width:100%;height:100%;object-fit:contain;filter:drop-shadow(0 6px 8px rgba(0,0,0,.5))}
.pv-els{display:flex;gap:4px;position:absolute;top:8px;left:8px}
.pv-els.in{position:static;margin-top:3px}
.pv-els .px-elc{height:24px;padding:0 4px}
.pv-mn{font:800 15px "Chakra Petch",sans-serif;text-shadow:0 2px 0 rgba(0,0,0,.4)}
.pv-chk{position:absolute;top:6px;right:6px;width:26px;height:26px;border-radius:50%;display:grid;place-items:center;font:900 14px "Lilita One",sans-serif;font-style:normal;color:#122329;background:linear-gradient(180deg,#9edcde,#4a9fa5);border:2px solid #122329}
.pv-dock{position:fixed;left:0;right:0;bottom:0;z-index:30;display:flex;align-items:center;justify-content:center;gap:14px;padding:10px max(14px,env(safe-area-inset-right,0px)) calc(10px + env(safe-area-inset-bottom,0px)) max(14px,env(safe-area-inset-left,0px));background:linear-gradient(0deg,rgba(11,21,25,.98),rgba(16,29,34,.92));border-top:2px solid rgba(134,201,215,.35);box-shadow:0 -8px 24px rgba(0,0,0,.45)}
.pv-dock span{font:700 14px "Chakra Petch",sans-serif;color:#dbeef3;white-space:nowrap}.pv-dock b{color:#8cd9ca;font-size:17px}
.pv-dock .btn{flex:1 1 auto;max-width:320px;min-width:0;margin:0}
body.px-live .pv-dock{display:none}
@media (max-width:640px){
 .pv-show{grid-template-columns:1fr;padding:8px;gap:6px}
 .pv-stage{min-height:min(46vh,330px)}
 .pv-info{display:grid;grid-template-columns:1fr auto;gap:5px 10px;align-items:center}
 .pv-nm{grid-column:1}.pv-pw{grid-column:2;grid-row:1;justify-self:end}
 .pv-elrow{grid-column:1/-1}.pv-st{grid-column:1/-1;grid-template-columns:1fr 1fr;gap:4px 10px}
 .pv-st div{grid-template-columns:62px 1fr}
 .pv-sup{grid-column:1/-1}.pv-add{grid-column:1/-1}
 .pv-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:8px}
 .pv-pic{height:100px}
}
body.px-live{padding:0!important;overflow:hidden}
.px-gp{font:700 14px "Chakra Petch",sans-serif;color:#8cd9ca}.px-gp small{font-size:10px;opacity:.7;color:#d9f0f2}
.px-cards{max-width:1100px}
.px-team{display:flex;flex-wrap:wrap;gap:10px;margin:4px 0 12px}
.px-tm{display:flex;gap:10px;align-items:center;background:linear-gradient(160deg,#1a2c30,#0f1a1d);border:1px solid var(--line,#29393d);border-radius:14px;padding:8px 12px 8px 8px;flex:1 1 220px}
.px-tm img{width:56px;height:56px;border-radius:50%;object-fit:cover;border:2px solid #86c9d7;background:#000000}
.px-tm b{display:block;font:700 14px "Chakra Petch",sans-serif}.px-tm span{font:600 12px "Chakra Petch",sans-serif;color:#8cd9ca}
.px-mst{display:flex;flex-wrap:wrap;gap:2px 8px;margin-top:3px}.px-mst i{font:600 10px monospace;font-style:normal;color:#b3dce6;letter-spacing:-1px}.px-mst u{text-decoration:none;color:#d3e3e7;margin-right:3px;letter-spacing:0;font-family:"Chakra Petch",sans-serif}
.px-rules{background:rgba(17,33,37,.7);border:1px solid var(--line,#29393d);border-radius:14px;padding:10px 14px;margin-bottom:10px;font-size:13px;line-height:1.45}
.px-rules ol{margin:6px 0 0;padding-left:20px}
.btn.sm{padding:3px 10px;font-size:12px;margin-left:8px;min-height:0}
.px-cgrid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px;margin-bottom:12px}
.px-cc{appearance:none;text-align:left;border-radius:12px;border:1px solid var(--cc);background:#111d21;border:1px solid color-mix(in srgb,var(--cc) 45%,transparent);background:linear-gradient(160deg,color-mix(in srgb,var(--cc) 22%,#111d21),#0e171a);color:#eff7fa;padding:9px 10px;cursor:pointer;position:relative;transition:transform .12s,box-shadow .12s}
.px-cc:hover{transform:translateY(-2px)}
.px-cc.on{box-shadow:0 0 0 2px var(--cc),0 8px 22px color-mix(in srgb,var(--cc) 30%,transparent)}
.px-cc em{display:block;font:700 9px "Chakra Petch",sans-serif;letter-spacing:.12em;color:var(--cc);font-style:normal}
.px-cc b{display:block;font:700 13px/1.2 "Chakra Petch",sans-serif;margin:2px 0 3px}
.px-cc small{display:block;font-size:11px;line-height:1.3;opacity:.85}
.px-cc i{display:block;margin-top:5px;font:700 12px "Chakra Petch",sans-serif;font-style:normal;color:#8cd9ca}
.px-arena{position:fixed;inset:0;z-index:60;background:#d7e7ee;overflow:hidden;color:#eff7fa;font-family:"Chakra Petch",sans-serif;user-select:none;-webkit-user-select:none}
.px-stage{position:absolute;inset:0;touch-action:none}
.px-canvas{width:100%!important;height:100%!important;display:block;touch-action:none}
.px-canvas.px-flat{filter:saturate(.5) brightness(.88) contrast(1.06)}
.px-hud{position:absolute;inset:0;pointer-events:none}
.px-hud button,.px-hud .px-modal{pointer-events:auto}
.px-top{position:absolute;top:max(8px,env(safe-area-inset-top,0px));left:max(10px,env(safe-area-inset-left,0px));right:max(54px,env(safe-area-inset-right,0px));display:flex;justify-content:space-between;align-items:flex-start;gap:8px}
.px-pl{display:flex;align-items:center;gap:6px;filter:drop-shadow(0 3px 6px rgba(0,0,0,.35))}
.px-pl.a{flex-direction:row-reverse;text-align:right}
.px-av{width:54px;height:54px;clip-path:polygon(25% 0,100% 0,100% 75%,75% 100%,0 100%,0 25%);background:linear-gradient(135deg,#86c9d7,#357485);padding:3px;flex:none}
.px-pl.a .px-av{background:linear-gradient(135deg,#d08b93,#743038)}
.px-av img{width:100%;height:100%;object-fit:cover;clip-path:inherit;background:#18282c}
.px-pi{display:flex;flex-direction:column;gap:2px;background:linear-gradient(90deg,rgba(18,43,50,.85),rgba(18,43,50,.4));padding:4px 12px 4px 8px;clip-path:polygon(0 0,100% 0,92% 100%,0 100%)}
.px-pl.a .px-pi{background:linear-gradient(270deg,rgba(48,20,23,.85),rgba(48,20,23,.4));padding:4px 8px 4px 12px;clip-path:polygon(0 0,100% 0,100% 100%,8% 100%);align-items:flex-end}
.px-pi b{font:800 13px "Chakra Petch",sans-serif;letter-spacing:.06em;text-transform:uppercase}
.px-pi small{font-size:10px;opacity:.8}
.px-caps{display:flex;gap:4px}
.px-caps i{width:13px;height:17px;border:1.5px solid rgba(255,255,255,.55);border-radius:2px;transform:skewX(-12deg);background:rgba(0,0,0,.35)}
.px-caps i.on{background:var(--cc,#9edbde);border-color:#ffffff;box-shadow:0 0 8px var(--cc,#9edbde)}
.px-turn span{display:inline-block;font:800 12px "Chakra Petch",sans-serif;letter-spacing:.14em;padding:4px 12px;border-radius:4px;background:rgba(14,29,34,.7);border:1px solid #86c9d7;color:#86c9d7}
.px-turn span.a{border-color:#d08b93;color:#ddacb2}
.px-balls{display:flex;flex-wrap:wrap;gap:8px;margin:6px 0 14px}
.px-bs{display:flex;flex-direction:column;align-items:center;gap:4px;width:68px;padding:7px 4px;border-radius:12px;border:2px solid rgba(255,255,255,.18);background:rgba(15,25,29,.55);color:#ffffff;cursor:pointer;font:700 11px "Chakra Petch",sans-serif}
.px-bs i{width:34px;height:34px;border-radius:50%;box-shadow:inset -4px -6px 0 rgba(0,0,0,.28),inset 3px 4px 0 rgba(255,255,255,.35),0 2px 6px rgba(0,0,0,.35);position:relative}
.px-bs i::after{content:"";position:absolute;left:-2px;right:-2px;top:50%;height:4px;margin-top:-2px;background:#86c9d7;box-shadow:0 0 6px #86c9d7}
.px-bs.on{border-color:#86c9d7;background:rgba(134,201,215,.16)}
.px-bs.lk{opacity:.45;cursor:not-allowed}.px-bs.lk small::before{content:"🔒 "}
.px-mut{opacity:.7;font-weight:500}
.px-clock{position:absolute;left:50%;top:44px;transform:translateX(-50%);width:44px;height:44px;border-radius:50%;display:grid;place-items:center;font:900 19px "Chakra Petch",sans-serif;color:#ffffff;background:conic-gradient(#86c9d7 calc(var(--cp,1)*360deg),rgba(14,29,34,.55) 0);box-shadow:0 2px 10px rgba(0,0,0,.35);pointer-events:none}
.px-clock::before{content:"";position:absolute;inset:4px;border-radius:50%;background:rgba(13,23,27,.88);z-index:-1}
.px-clock{isolation:isolate}
.px-clock.hot{background:conic-gradient(#d08b93 calc(var(--cp,1)*360deg),rgba(34,14,16,.6) 0);color:#f1dee0}
.px-clock.beat{animation:pxBeat .35s ease}
@keyframes pxBeat{0%{transform:translateX(-50%) scale(1.35)}100%{transform:translateX(-50%) scale(1)}}
.px-emo{position:absolute;top:calc(max(10px,env(safe-area-inset-top,0px)) + 44px);right:max(10px,env(safe-area-inset-right,0px));width:36px;height:36px;border-radius:50%;border:1px solid rgba(255,255,255,.4);background:rgba(16,29,34,.6);color:#ffffff;cursor:pointer;display:grid;place-items:center;padding:0;z-index:3}
.px-emo svg{width:22px;height:22px}
.px-emo[hidden]{display:none}
.px-quit{position:absolute;top:max(10px,env(safe-area-inset-top,0px));right:max(10px,env(safe-area-inset-right,0px));width:36px;height:36px;border-radius:50%;border:1px solid rgba(255,255,255,.4);background:rgba(16,29,34,.6);color:#ffffff;font-size:16px;cursor:pointer}
.px-msg{position:absolute;top:calc(max(8px,env(safe-area-inset-top,0px)) + 64px);left:50%;transform:translateX(-50%);max-width:min(640px,88vw);text-align:center;font:600 13px/1.35 "Chakra Petch",sans-serif;background:rgba(14,26,30,.72);border:1px solid rgba(134,201,215,.35);border-radius:10px;padding:6px 12px;text-shadow:0 1px 2px #000000}
.px-tgt{position:absolute;right:max(10px,env(safe-area-inset-right,0px));top:calc(max(8px,env(safe-area-inset-top,0px)) + 104px);width:196px;background:linear-gradient(160deg,rgba(74,122,146,.9),rgba(35,58,69,.9));border:2px solid #bedbe9;border-radius:6px;padding:7px 9px;box-shadow:0 8px 24px rgba(0,0,0,.35)}
.px-tgt.p{background:linear-gradient(160deg,rgba(44,102,116,.9),rgba(20,49,58,.9));border-color:#86c9d7}
.px-tgt.only{width:180px;padding:5px}
.px-tg-h{display:flex;justify-content:space-between;align-items:center;font:800 13px "Chakra Petch",sans-serif;text-transform:uppercase}
.px-tg-h span{font-size:9px;letter-spacing:.1em;opacity:.8}
.px-tg-m{display:flex;align-items:center;justify-content:space-between;margin:3px 0 5px}
.px-tg-m img{width:44px;height:44px;border-radius:6px;object-fit:cover;background:#000000;border:1px solid rgba(255,255,255,.4)}
.px-tg-m strong{font:900 30px/1 "Chakra Petch",sans-serif;font-style:italic;color:#ffffff;text-shadow:0 2px 0 #3d6477}
.px-tg-s{display:grid;grid-template-columns:72px 1fr 12px;align-items:center;gap:5px;font:600 10px "Chakra Petch",sans-serif;text-transform:uppercase;margin:2px 0}
.px-tg-s i{height:6px;background:rgba(0,0,0,.4);border-radius:3px;overflow:hidden}.px-tg-s u{display:block;height:100%;background:linear-gradient(90deg,#8cd9ca,#6bceb6)}
.px-tg-s b{text-align:right}
.px-tg-x{font-size:10px;opacity:.85;margin-top:2px}
.px-tg-g{margin-top:5px;border-left:3px solid var(--cc,#b3dce6);background:rgba(0,0,0,.3);padding:3px 6px;border-radius:3px}
.px-tg-g b{display:block;font:700 11px "Chakra Petch",sans-serif;color:var(--cc,#ffffff)}.px-tg-g small{font-size:10px;opacity:.85}
.px-tg-g.q{border-color:#888888}
.px-bot{position:absolute;left:0;right:0;bottom:max(18px,env(safe-area-inset-bottom,0px));display:flex;align-items:flex-end;justify-content:space-between;padding:0 max(10px,env(safe-area-inset-right,0px)) 0 max(10px,env(safe-area-inset-left,0px));gap:8px;transition:opacity .25s,transform .25s}
.px-bot.gating .px-mid,.px-bot.gating .px-right{visibility:hidden}
.px-bot.off{opacity:0;transform:translateY(20px);pointer-events:none}.px-bot.off *{pointer-events:none}
.px-left,.px-right{flex:0 0 auto;display:flex;flex-direction:column;align-items:center;gap:6px}
.px-mid{flex:1 1 auto;display:flex;flex-direction:column;align-items:center;gap:6px;min-width:0}
.px-gbtn{display:flex;align-items:center;gap:7px;padding:8px 12px 8px 9px;border:2px solid #86c9d7;border-radius:10px;background:linear-gradient(180deg,rgba(46,109,124,.92),rgba(22,56,66,.92));color:#ffffff;cursor:pointer;font:800 13px "Chakra Petch",sans-serif;text-transform:uppercase;box-shadow:0 4px 0 rgba(15,39,45,.7)}
.px-gbtn:disabled{opacity:.45;cursor:default}
.px-gbtn.need{animation:pxPulse 1s infinite}.px-gbtn.on{border-color:#8cd9ca;background:linear-gradient(180deg,#287264,#153d35)}
.px-gbtn small{background:#ffffff;color:#1a404a;border-radius:9px;padding:0 6px;font-size:11px}
.px-gi{width:16px;height:21px;border-radius:2px;background:linear-gradient(135deg,#86c9d7,#a9cde2,#d599a0);border:1.5px solid #ffffff}
@keyframes pxPulse{50%{box-shadow:0 0 0 6px rgba(134,201,215,.35),0 4px 0 rgba(15,39,45,.7)}}
.px-tray{display:flex;gap:8px;padding:6px 10px;border-radius:40px;background:linear-gradient(180deg,rgba(44,53,56,.88),rgba(20,26,28,.9));border:2px solid rgba(134,201,215,.5);box-shadow:0 6px 18px rgba(0,0,0,.35)}
.px-ball{position:relative;width:58px;height:58px;border-radius:50%;border:3px solid rgba(255,255,255,.25);background:radial-gradient(circle at 35% 30%,#37565d,#0f1a1d);padding:0;cursor:pointer;transition:transform .12s,border-color .12s}
.px-ball span{position:absolute;inset:4px;border-radius:50%;overflow:hidden;box-shadow:inset 0 0 0 2px var(--ec)}
.px-ball img{width:100%;height:100%;object-fit:cover}
.px-ball b{position:absolute;left:50%;bottom:-8px;transform:translateX(-50%);font:800 11px "Chakra Petch",sans-serif;background:#101e22;border:1px solid var(--ec);border-radius:6px;padding:0 4px;color:#ffffff}
.px-ball kbd{position:absolute;top:-4px;left:-2px;font:700 9px monospace;background:#ffffff;color:#000000;border-radius:4px;padding:0 3px}
.px-ball em{position:absolute;inset:0;display:grid;place-items:center;font:800 9px "Chakra Petch",sans-serif;font-style:normal;text-transform:uppercase;background:rgba(0,0,0,.55);border-radius:50%;text-align:center}
.px-ball.on{border-color:#86c9d7;transform:translateY(-6px) scale(1.06);box-shadow:0 0 0 3px rgba(134,201,215,.35),0 0 18px #86c9d7}
.px-ball.out{filter:grayscale(1);opacity:.5}.px-ball:disabled{cursor:default}
.px-shot{display:flex;align-items:center;gap:4px;background:rgba(14,26,30,.8);border:1px solid rgba(134,201,215,.4);border-radius:8px;padding:2px}
.px-shot button{width:28px;height:28px;border:0;background:rgba(134,201,215,.2);color:#ffffff;border-radius:6px;cursor:pointer}
.px-shot button:disabled{opacity:.4}
.px-shot span{min-width:150px;text-align:center;display:flex;flex-direction:column}
.px-shot b{font:800 13px "Chakra Petch",sans-serif;text-transform:uppercase;color:#86c9d7}.px-shot small{font-size:9.5px;opacity:.8;line-height:1.1}
.px-gauge{width:126px;height:76px;position:relative;opacity:0;transition:opacity .2s}
.px-gauge.vis{opacity:1}
.px-spin{position:absolute;inset:auto 0 6px 0;display:flex;flex-direction:column;align-items:center;gap:4px;font:800 11px "Chakra Petch",sans-serif;color:#ffffff;text-transform:uppercase;letter-spacing:.08em;text-shadow:0 1px 2px rgba(0,0,0,.6)}
.px-spin div{width:100px;height:10px;border-radius:6px;background:rgba(12,21,26,.45);overflow:hidden;border:1.5px solid rgba(255,255,255,.7)}
.px-spin i{display:block;height:100%;background:linear-gradient(90deg,#86c9d7,#8cd9ca);transition:width .08s linear}
.px-spin small{font-size:12px;opacity:.85}
.px-lbox{position:absolute;inset:0;pointer-events:none;z-index:1}
.px-lbox::before,.px-lbox::after{content:"";position:absolute;left:0;right:0;height:0;background:#070a0c;transition:height .35s ease}
.px-lbox::before{top:0}.px-lbox::after{bottom:0}
.px-lbox.on::before,.px-lbox.on::after{height:10vh}
.px-flash{position:absolute;inset:0;pointer-events:none;background:var(--fc,#ffffff);opacity:0;z-index:1}
.px-flash.on{animation:pxFl .32s ease-out}
@keyframes pxFl{0%{opacity:.45}100%{opacity:0}}
.px-cut{position:absolute;left:0;right:0;top:38%;height:min(110px,18vh);pointer-events:none;display:none}
.px-cut.on{display:block}
.px-cut .bar{position:absolute;inset:0;background:linear-gradient(90deg,transparent,var(--cc) 14%,var(--cc) 86%,transparent);box-shadow:0 0 30px var(--cc);animation:pxCutB var(--cd,1.3s) ease forwards}
.px-cut .bar::after{content:"";position:absolute;inset:0;background:repeating-linear-gradient(100deg,rgba(255,255,255,.0) 0 26px,rgba(255,255,255,.22) 26px 30px);animation:pxCutS .5s linear infinite}
.px-cut img{position:absolute;left:6%;top:50%;height:170%;max-height:190px;aspect-ratio:1;object-fit:cover;border-radius:16px;border:3px solid #ffffff;box-shadow:0 8px 24px rgba(0,0,0,.45);animation:pxCutI var(--cd,1.3s) cubic-bezier(.2,.9,.3,1) forwards}
.px-cut b{position:absolute;right:6%;top:50%;max-width:58%;text-align:right;font:italic 900 clamp(22px,4.8vw,54px)/1 "Chakra Petch",sans-serif;color:#ffffff;-webkit-text-stroke:2px rgba(0,0,0,.5);paint-order:stroke fill;text-shadow:0 3px 0 rgba(0,0,0,.3);text-transform:uppercase;animation:pxCutT var(--cd,1.3s) ease forwards}
.px-cut b small{display:block;margin-top:4px;font:800 clamp(11px,1.6vw,16px) "Chakra Petch",sans-serif;letter-spacing:.24em;-webkit-text-stroke:0;opacity:.95}
.px-cut.a img{left:auto;right:6%}.px-cut.a b{right:auto;left:6%;text-align:left}
@keyframes pxCutB{0%{transform:skewY(-5deg) scaleY(0);opacity:.92}12%{transform:skewY(-5deg) scaleY(1)}84%{transform:skewY(-5deg) scaleY(1);opacity:.92}100%{transform:skewY(-5deg) scaleY(0);opacity:0}}
@keyframes pxCutS{to{background-position:60px 0}}
@keyframes pxCutI{0%{transform:translate(-160%,-50%) rotate(-8deg)}18%{transform:translate(0,-50%) rotate(-3deg)}82%{transform:translate(18%,-50%) rotate(-3deg);opacity:1}100%{transform:translate(170%,-50%);opacity:0}}
@keyframes pxCutT{0%{transform:translate(140%,-50%);opacity:0}20%{transform:translate(0,-50%);opacity:1}82%{transform:translate(-6%,-50%);opacity:1}100%{transform:translate(-40%,-50%);opacity:0}}
.px-cut.a img{animation-name:pxCutIa}
@media (max-width:600px){.px-cut img{height:110%;left:4%}.px-cut.a img{right:4%}.px-cut b{right:4%;max-width:52%}.px-cut.a b{left:4%}}.px-cut.a b{animation-name:pxCutTa}
@keyframes pxCutIa{0%{transform:translate(160%,-50%) rotate(8deg)}18%{transform:translate(0,-50%) rotate(3deg)}82%{transform:translate(-18%,-50%) rotate(3deg);opacity:1}100%{transform:translate(-170%,-50%);opacity:0}}
@keyframes pxCutTa{0%{transform:translate(-140%,-50%);opacity:0}20%{transform:translate(0,-50%);opacity:1}82%{transform:translate(6%,-50%);opacity:1}100%{transform:translate(40%,-50%);opacity:0}}
.px-gauge svg{width:100%;height:100%;overflow:visible}
.px-gauge .s{fill:none;stroke:rgba(38,57,62,.9);stroke-width:14}.px-gauge .s.f{stroke:#6bceb8}
.px-gauge .z{fill:none;stroke:#9edbde;stroke-width:18;opacity:.75}
.px-gauge .m{fill:none;stroke:rgba(124,211,194,.0);stroke-width:4}
.px-gauge .n{stroke:#ffffff;stroke-width:3;stroke-linecap:round}
.px-gauge span{position:absolute;left:0;right:0;bottom:-2px;text-align:center;font:800 12px "Chakra Petch",sans-serif;text-shadow:0 1px 3px #000000}
.px-act{min-width:126px;padding:11px 14px;border-radius:12px;border:2px solid #ffffff;background:linear-gradient(180deg,#6bceb8,#b34956);color:#ffffff;font:900 16px "Chakra Petch",sans-serif;text-transform:uppercase;letter-spacing:.04em;cursor:pointer;box-shadow:0 5px 0 #61272e,0 10px 20px rgba(0,0,0,.3)}
.px-act.hot{animation:pxHot .5s infinite alternate}
.px-act:disabled{opacity:.45;cursor:default;animation:none}
@keyframes pxHot{to{transform:scale(1.06);box-shadow:0 5px 0 #61272e,0 0 24px #77d2bf}}
.px-keys{position:absolute;left:0;right:0;bottom:2px;text-align:center;font:600 10.5px "Chakra Petch",sans-serif;color:#ffffff;text-shadow:0 1px 2px #000000;opacity:.85}
@media (hover:none){.px-keys{display:none}.px-ball kbd{display:none}}
.px-banner{position:absolute;left:0;right:0;top:34%;text-align:center;pointer-events:none;opacity:0}
.px-banner span{display:inline-block;font:italic 900 clamp(26px,5.6vw,60px)/1.05 "Chakra Petch",sans-serif;letter-spacing:.03em;color:#ffffff;-webkit-text-stroke:2px var(--bc,#60b1ca);paint-order:stroke fill;text-shadow:0 0 18px var(--bc,#60b1ca),0 4px 0 rgba(0,0,0,.35);padding:0 20px}
.px-banner.on{animation:pxBan 1.4s ease forwards}
.px-banner.big.on{animation:pxBan 1.6s ease forwards}.px-banner.big span{font-size:clamp(34px,7.5vw,84px)}
.px-banner.ok span,.px-banner.bad span{font-size:clamp(20px,3.6vw,36px)}
.px-banner.ok,.px-banner.bad{top:58%}
@keyframes pxBan{0%{opacity:0;transform:translateX(-30%) skewX(-12deg)}12%{opacity:1;transform:none}80%{opacity:1;transform:translateX(2%)}100%{opacity:0;transform:translateX(30%) skewX(12deg)}}
.px-pop{position:absolute;inset:0;pointer-events:none}
.px-p{position:absolute;transform:translate(-50%,-50%);font:900 30px "Chakra Petch",sans-serif;font-style:italic;color:#9edbde;-webkit-text-stroke:1.5px #19494d;paint-order:stroke fill;animation:pxPop 1.3s ease forwards}
.px-p.down{color:#d599a0;-webkit-text-stroke-color:#481e23}
.px-p.hitp{font-size:44px;color:#cb7e88;-webkit-text-stroke:2px #291114;text-shadow:0 0 18px rgba(203,126,136,.8)}
.px-act.noopen{filter:grayscale(.85) brightness(.75)}
@keyframes pxPop{0%{opacity:0;transform:translate(-50%,-20%) scale(.6)}15%{opacity:1;transform:translate(-50%,-60%) scale(1.15)}100%{opacity:0;transform:translate(-50%,-180%) scale(1)}}
.px-battle{position:absolute;left:0;right:0;top:calc(max(8px,env(safe-area-inset-top,0px)) + 100px);display:grid;grid-template-columns:1fr auto 1fr;align-items:center;gap:8px;padding:0 max(12px,3vw);pointer-events:none}
.px-bc{display:flex;align-items:center;gap:8px}
.px-bc.a{flex-direction:row-reverse;text-align:right}
.px-bi{display:flex;gap:3px}
.px-bi img{width:62px;height:76px;object-fit:cover;border-radius:4px;border:2px solid #86c9d7;background:#101e22;box-shadow:0 6px 16px rgba(0,0,0,.4)}
.px-bc.a .px-bi img{border-color:#d08b93}
.px-bn b{display:block;font:800 12px "Chakra Petch",sans-serif;text-transform:uppercase;text-shadow:0 1px 2px #000000}
.px-bn strong{display:block;font:900 40px/1 "Chakra Petch",sans-serif;font-style:italic;color:#ffffff;-webkit-text-stroke:2px #357485;paint-order:stroke fill;text-shadow:0 3px 0 rgba(0,0,0,.3);transition:color .2s}
.px-bc.a .px-bn strong{-webkit-text-stroke-color:#883841}
.px-bn strong.lead{color:#8cd9ca}
.px-vs{font:900 italic 26px "Chakra Petch",sans-serif;color:#8cd9ca;-webkit-text-stroke:1.5px #1b5044;paint-order:stroke fill}
.px-bg{grid-column:1/-1;justify-self:center;text-align:center;background:rgba(14,26,30,.78);border:1px solid var(--cc);border-radius:8px;padding:3px 12px;transition:opacity .3s}
.px-bg b{display:block;font:800 12px "Chakra Petch",sans-serif;color:var(--cc)}.px-bg small{font-size:11px}
.px-bg.off{opacity:.45;text-decoration:line-through}
.px-bl{grid-column:1/-1;justify-self:center;display:flex;flex-direction:column;gap:2px;font-size:11px;text-align:center}
.px-bl div{background:rgba(14,26,30,.6);border-radius:6px;padding:2px 8px}
.px-bl .px-calc{background:linear-gradient(180deg,rgba(10,20,34,.92),rgba(6,12,22,.92));border:1px solid rgba(255,209,102,.45);box-shadow:0 0 18px rgba(255,209,102,.18);padding:6px 12px;font-size:12px;animation:pxCalc .45s cubic-bezier(.2,1.4,.4,1)}
.px-calc p{margin:2px 0;font-variant-numeric:tabular-nums}.px-calc .p b{color:#5ef0ff}.px-calc .a b{color:#ff7a9c}
.px-calc .w{font-weight:800;letter-spacing:.04em;color:#ffd166;font-size:13px;text-shadow:0 0 10px rgba(255,209,102,.5)}
@keyframes pxCalc{from{transform:scale(.7);opacity:0}to{transform:none;opacity:1}}
.px-gtab{display:flex;flex-wrap:wrap;gap:3px;margin-top:5px;justify-content:center}
.px-gtab i{display:inline-flex;align-items:center;gap:2px;font-style:normal;font-size:10px;font-weight:700;padding:1px 4px;border-radius:5px;color:var(--ec);background:rgba(255,255,255,.05);border:1px solid color-mix(in srgb,var(--ec) 35%,transparent)}
.px-gtab i .px-eli{width:10px;height:10px}.px-gtab i.hi{background:color-mix(in srgb,var(--ec) 22%,transparent);box-shadow:0 0 8px color-mix(in srgb,var(--ec) 40%,transparent)}.px-gtab i.z{opacity:.4}
.px-arena.vcut .px-top,.px-arena.vcut .px-msg,.px-arena.vcut .px-tgt,.px-arena.vcut .px-bot,.px-arena.vcut .px-keys,.px-arena.vcut .px-banner,.px-arena.vcut .px-battle,.px-arena.vcut .px-emo,.px-arena.vcut .px-clock{opacity:0!important;pointer-events:none!important;transition:opacity .4s}
.px-vic{position:absolute;inset:0;z-index:30;overflow:hidden;cursor:pointer;--vc:#ffd166;--vc2:#7dffd6}
.px-vic.a{--vc:#ff5c8a;--vc2:#b98cff}
.px-vic.out{opacity:0;transition:opacity .4s}
.px-vic .vc-lb{position:absolute;left:0;right:0;height:11vh;background:#020407;z-index:2;animation:vcLb .6s cubic-bezier(.2,.9,.3,1) both}
.px-vic .vc-lb.t{top:0;transform-origin:top}.px-vic .vc-lb.b{bottom:0;transform-origin:bottom}
.px-vic .vc-lb::after{content:'';position:absolute;left:0;right:0;height:1px;background:linear-gradient(90deg,transparent,var(--vc),transparent);opacity:.7}
.px-vic .vc-lb.t::after{bottom:0}.px-vic .vc-lb.b::after{top:0}
.px-vic .rays{position:absolute;left:50%;top:42%;width:160vmax;height:160vmax;margin:-80vmax 0 0 -80vmax;background:repeating-conic-gradient(from 0deg,color-mix(in srgb,var(--vc) 10%,transparent) 0 6deg,transparent 6deg 18deg);-webkit-mask-image:radial-gradient(closest-side,#000 10%,transparent 70%);mask-image:radial-gradient(closest-side,#000 10%,transparent 70%);animation:vcRay 30s linear infinite,vcIn 1.2s ease both;will-change:transform}
.px-vic .vc-card{position:absolute;left:max(16px,4vw);bottom:calc(11vh + 18px);z-index:3;display:flex;gap:16px;align-items:center;max-width:min(560px,calc(100% - 32px));padding:14px 20px 14px 14px;border-radius:18px;background:linear-gradient(110deg,rgba(6,10,18,.88),rgba(6,10,18,.55) 70%,transparent);border-left:3px solid var(--vc);box-shadow:-8px 0 30px -10px var(--vc);animation:vcCard .8s .35s cubic-bezier(.2,1.3,.4,1) both}
.px-vic .vc-av{flex:0 0 auto;width:86px;height:86px;clip-path:polygon(25% 3%,75% 3%,100% 50%,75% 97%,25% 97%,0 50%);background:linear-gradient(135deg,var(--vc),var(--vc2));padding:3px}
.px-vic .vc-av img{width:100%;height:100%;object-fit:cover;clip-path:inherit;background:#0b1320}
.px-vic .vc-tx small{display:block;font:700 11px/1.2 Inter,sans-serif;letter-spacing:.22em;color:var(--vc2);opacity:.9}
.px-vic h2{position:relative;margin:2px 0 4px;font:italic 900 clamp(38px,8vw,76px)/.95 "Chakra Petch",sans-serif;letter-spacing:.04em;background:linear-gradient(180deg,#fff 10%,var(--vc) 60%,color-mix(in srgb,var(--vc) 60%,#000));-webkit-background-clip:text;background-clip:text;color:transparent;filter:drop-shadow(0 0 18px color-mix(in srgb,var(--vc) 55%,transparent))}
.px-vic h2::after{content:attr(data-t);position:absolute;inset:0;background:linear-gradient(100deg,transparent 35%,rgba(255,255,255,.95) 50%,transparent 65%);background-size:250% 100%;-webkit-background-clip:text;background-clip:text;color:transparent;animation:vcShine 2.6s 1s ease-in-out infinite}
.px-vic p{margin:0 0 8px;font:600 14px Inter,sans-serif;color:#dfe9f1}.px-vic p b{color:#fff}
.px-vic .vc-team{display:flex;gap:6px;margin-bottom:6px}
.px-vic .vc-team img{width:44px;height:44px;border-radius:10px;object-fit:cover;background:#0b1320;border:2px solid var(--ec);box-shadow:0 0 10px color-mix(in srgb,var(--ec) 50%,transparent);animation:vcPop .5s cubic-bezier(.2,1.5,.4,1) both}
.px-vic .vc-team img:nth-child(1){animation-delay:.9s}.px-vic .vc-team img:nth-child(2){animation-delay:1.2s}.px-vic .vc-team img:nth-child(3){animation-delay:1.5s}
.px-vic .vc-caps{display:flex;flex-wrap:wrap;gap:4px}
.px-vic .vc-caps i{font:700 10px Inter,sans-serif;font-style:normal;padding:2px 7px;border-radius:6px;color:#fff;background:color-mix(in srgb,var(--cc) 30%,rgba(0,0,0,.5));border:1px solid var(--cc)}
.px-vic .vc-tap{position:absolute;right:max(16px,4vw);bottom:calc(11vh + 22px);z-index:3;font:700 12px Inter,sans-serif;letter-spacing:.14em;text-transform:uppercase;color:#cfe3f2;animation:vcIn .4s 2s both,vcBl 1.6s 2.4s ease-in-out infinite}
@keyframes vcLb{from{transform:scaleY(0)}to{transform:none}}
@keyframes vcRay{to{transform:rotate(360deg)}}
@keyframes vcIn{from{opacity:0}to{opacity:1}}
@keyframes vcCard{from{opacity:0;transform:translateX(-60px) skewX(-8deg)}to{opacity:1;transform:none}}
@keyframes vcShine{0%{background-position:150% 0}60%,100%{background-position:-60% 0}}
@keyframes vcPop{from{opacity:0;transform:scale(.3) rotate(-10deg)}to{opacity:1;transform:none}}
@keyframes vcBl{0%,100%{opacity:.4}50%{opacity:1}}
@media (max-width:600px){.px-vic .vc-av{width:62px;height:62px}.px-vic .vc-card{gap:10px;padding:10px 12px 10px 10px}.px-vic .vc-tap{left:16px;right:auto;bottom:calc(11vh - 30px)}}
.box.over.pxo{position:relative;overflow:hidden;border:1px solid rgba(143,211,232,.28)}
.box.over.pxo::before{content:'';position:absolute;inset:-40% -20% auto;height:70%;background:radial-gradient(closest-side,rgba(255,209,102,.18),transparent);pointer-events:none}
.box.over.pxo.lose::before{background:radial-gradient(closest-side,rgba(255,92,138,.16),transparent)}
.pxo-head{position:relative;display:grid;grid-template-columns:1fr auto 1fr;align-items:center;gap:10px;margin:2px 0 10px;padding:10px;border-radius:14px;background:linear-gradient(180deg,rgba(255,255,255,.04),rgba(255,255,255,.01));border:1px solid rgba(255,255,255,.07)}
.pxo-s{display:flex;flex-direction:column;align-items:center;gap:5px;min-width:0;opacity:.72}
.pxo-s.wn{opacity:1}
.pxo-s b{font:700 13px Inter,sans-serif;max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.pxo-av{position:relative;width:62px;height:62px;clip-path:polygon(25% 3%,75% 3%,100% 50%,75% 97%,25% 97%,0 50%);background:linear-gradient(135deg,#5ef0ff,#2a6f8a);padding:2px}
.pxo-s.a .pxo-av{background:linear-gradient(135deg,#ff5c8a,#7a2a4a)}
.pxo-s.wn .pxo-av{background:linear-gradient(135deg,#fff3c0,#ffd166 50%,#b8860b);box-shadow:0 0 18px rgba(255,209,102,.6)}
.pxo-av img{width:100%;height:100%;object-fit:cover;clip-path:inherit;background:#0b1320}
.pxo-av em{position:absolute;right:6px;bottom:2px;font-style:normal;color:#ffd166;text-shadow:0 0 6px #000}
.pxo-tm{display:flex;gap:3px}.pxo-tm img{width:28px;height:28px;border-radius:7px;object-fit:cover;background:#0b1320;border:1.5px solid var(--ec)}
.pxo-cp{display:flex;gap:4px}.pxo-cp i{width:12px;height:12px;transform:rotate(45deg);border-radius:2px;border:1px solid rgba(255,255,255,.25)}
.pxo-cp i.on{background:var(--cc);border-color:var(--cc);box-shadow:0 0 8px var(--cc)}
.pxo-vs{display:flex;align-items:center;gap:6px;font:900 30px "Chakra Petch",sans-serif}.pxo-vs span{font-size:16px;opacity:.5}
.pxo.win .pxo-vs b:first-child,.pxo.lose .pxo-vs b:last-child{color:#ffd166;text-shadow:0 0 14px rgba(255,209,102,.6)}
.px-tier{margin:4px 0 10px;padding:8px 10px 2px;border-radius:12px;border:1px solid color-mix(in srgb,var(--tc) 30%,transparent);background:linear-gradient(135deg,color-mix(in srgb,var(--tc) 9%,transparent),transparent 60%)}
.px-tier h4{display:flex;align-items:center;gap:8px;margin:0 0 8px;font-size:13px;letter-spacing:.06em;text-transform:uppercase;color:var(--tc)}
.px-tier h4 i{width:14px;height:14px;transform:rotate(45deg);border-radius:3px;background:var(--tc);box-shadow:0 0 10px var(--tc)}
.px-tier h4 small{font-size:10px;color:#9fb3c2;letter-spacing:0;text-transform:none;font-weight:500}
.px-modal{position:absolute;inset:0;display:grid;place-items:center;background:rgba(10,17,20,.45);padding:16px}
.px-modal.low{place-items:end center;background:transparent;padding-bottom:max(18px,env(safe-area-inset-bottom,0px));pointer-events:none}
.px-modal.low>*{pointer-events:auto}
.px-box{width:min(560px,94vw);background:linear-gradient(180deg,#1f373f,#101d22);border:1px solid rgba(134,201,215,.5);border-radius:16px;padding:16px;text-align:center;box-shadow:0 20px 50px rgba(0,0,0,.5)}
.px-box h3{margin:0 0 8px;font:800 22px "Chakra Petch",sans-serif;color:#86c9d7}
.px-box .row{display:flex;flex-wrap:wrap;gap:8px;justify-content:center;margin-top:10px}
.px-box.over.p h3{color:#9edbde;font-size:32px}.px-box.over.a h3{color:#d599a0;font-size:32px}
.px-box b.p,.px-bsum .p{color:#86c9d7}.px-box b.a,.px-bsum .a{color:#ddacb2}
.px-bsum{font:800 18px "Chakra Petch",sans-serif;margin:0 0 8px}
.px-hand{display:flex;flex-wrap:wrap;gap:8px;justify-content:center;margin-bottom:8px}
.px-hand .px-cc{width:160px}
.px-modal.low .px-box{background:linear-gradient(180deg,rgba(31,55,63,.94),rgba(16,29,34,.94));padding:10px 12px}
.px-modal.low .px-box h3{font-size:17px;margin-bottom:2px}
.px-modal.low .px-box .px-hand{background:none;border:0;padding:0;margin-bottom:6px}
.px-modal.low .px-hand{background:rgba(14,26,30,.82);border:1px solid rgba(140,217,202,.5);border-radius:14px;padding:10px;margin:0}
.px-x{align-self:center;padding:8px 14px;border-radius:10px;border:1px solid #ffffff;background:rgba(0,0,0,.4);color:#ffffff;cursor:pointer;font:700 13px "Chakra Petch",sans-serif}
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
/* v46: decorações de holograma frio no HUD e nas telas de escolha */
@keyframes pxLine{0%{background-position:-200% 0}100%{background-position:200% 0}}
@keyframes pxSheen{0%,60%{transform:translateX(-140%)}100%{transform:translateX(140%)}}
@keyframes pxPulse{0%,100%{box-shadow:0 6px 18px rgba(0,0,0,.35),0 0 0 rgba(143,211,232,0)}50%{box-shadow:0 6px 18px rgba(0,0,0,.35),0 0 18px rgba(143,211,232,.28)}}
@keyframes pxSpin{to{transform:rotate(360deg)}}
@keyframes pxBlink{0%,100%{opacity:.3}50%{opacity:1}}
.px-hud::before{content:'';position:absolute;inset:0;pointer-events:none;z-index:0;background:repeating-linear-gradient(0deg,rgba(160,210,235,.025) 0 1px,transparent 1px 3px),radial-gradient(130% 100% at 50% 50%,transparent 60%,rgba(0,0,0,.45))}
.px-hud::after{content:'';position:absolute;inset:max(6px,env(safe-area-inset-top,0px)) 6px 6px;pointer-events:none;z-index:0;
 background:linear-gradient(#8fd3e8,#8fd3e8) left top/22px 1.5px no-repeat,linear-gradient(#8fd3e8,#8fd3e8) left top/1.5px 22px no-repeat,
 linear-gradient(#8fd3e8,#8fd3e8) right top/22px 1.5px no-repeat,linear-gradient(#8fd3e8,#8fd3e8) right top/1.5px 22px no-repeat,
 linear-gradient(#8fd3e8,#8fd3e8) left bottom/22px 1.5px no-repeat,linear-gradient(#8fd3e8,#8fd3e8) left bottom/1.5px 22px no-repeat,
 linear-gradient(#8fd3e8,#8fd3e8) right bottom/22px 1.5px no-repeat,linear-gradient(#8fd3e8,#8fd3e8) right bottom/1.5px 22px no-repeat;opacity:.45}
.px-turn span{position:relative;overflow:hidden;box-shadow:0 0 14px rgba(143,211,232,.2);text-shadow:0 0 8px currentColor}
.px-turn span::before,.px-turn span::after{content:'';position:absolute;top:50%;width:4px;height:4px;background:currentColor;transform:translateY(-50%) rotate(45deg)}
.px-turn span::before{left:4px}.px-turn span::after{right:4px}
.px-turn{position:relative}
.px-turn::before{content:'';position:absolute;left:50%;top:50%;width:min(340px,60vw);height:1px;transform:translate(-50%,-50%);background:linear-gradient(90deg,transparent,rgba(143,211,232,.5) 25%,transparent 40%,transparent 60%,rgba(143,211,232,.5) 75%,transparent);z-index:-1}
.px-pi{position:relative}
.px-pi::after{content:'';position:absolute;left:0;right:8%;bottom:0;height:1px;background:linear-gradient(90deg,transparent,rgba(143,211,232,.85),transparent);background-size:200% 100%;animation:pxLine 4s linear infinite}
.px-pl.a .px-pi::after{left:8%;right:0;background-image:linear-gradient(90deg,transparent,rgba(208,139,147,.85),transparent)}
.px-av{box-shadow:0 0 14px rgba(143,211,232,.25)}
.px-msg{box-shadow:0 0 0 1px rgba(143,211,232,.12),0 10px 26px rgba(0,0,0,.45)!important}
.px-msg::before{content:'';position:absolute;left:14px;right:14px;top:-1px;height:1px;background:linear-gradient(90deg,transparent,rgba(143,211,232,.85),transparent)}
.px-tray{position:relative;animation:pxPulse 3.6s ease-in-out infinite}
.px-tray::before{content:'';position:absolute;left:18%;right:18%;top:-1px;height:1px;background:linear-gradient(90deg,transparent,rgba(190,235,250,.9),transparent);background-size:200% 100%;animation:pxLine 3.5s linear infinite;pointer-events:none}
.px-gbtn{position:relative;overflow:hidden}
.px-gbtn::after{content:'';position:absolute;inset:0;background:linear-gradient(100deg,transparent 40%,rgba(210,245,255,.22) 50%,transparent 60%);transform:translateX(-140%);animation:pxSheen 4s ease-in-out infinite;pointer-events:none}
.px-act::after{content:'';position:absolute;inset:-9px;border-radius:50%;border:1px dashed rgba(143,211,232,.45);animation:pxSpin 14s linear infinite;pointer-events:none}
.px-shot{box-shadow:inset 0 0 12px rgba(143,211,232,.08)}
.px-clock{text-shadow:0 0 10px rgba(143,211,232,.6)}
.pv-dock::before{content:'';position:absolute;left:0;right:0;top:-1px;height:1px;background:linear-gradient(90deg,transparent,rgba(143,211,232,.7),transparent);background-size:200% 100%;animation:pxLine 6s linear infinite}
.pv-show,.px-tm,.pv-slot{position:relative}
.pv-show::after,.px-rules::after{content:'';position:absolute;left:-1px;top:-1px;width:18px;height:18px;border-left:2px solid #8fd3e8;border-top:2px solid #8fd3e8;border-radius:16px 0 0 0;pointer-events:none}
.px-rules{position:relative}
.pv-show::before{content:'';position:absolute;right:10px;top:10px;width:6px;height:6px;background:#8fd3e8;transform:rotate(45deg);box-shadow:0 0 8px #8fd3e8;animation:pxBlink 2.2s ease-in-out infinite;z-index:3;pointer-events:none}
.pv-card,.px-cc{transition:transform .18s,box-shadow .18s,border-color .18s}
.pv-card:hover,.px-cc:hover{transform:translateY(-2px);box-shadow:0 0 18px color-mix(in srgb,var(--ec,var(--cc,#8fd3e8)) 40%,transparent),0 8px 20px rgba(0,0,0,.4)}
.px-tm::after{content:'';position:absolute;right:10px;bottom:8px;width:5px;height:5px;background:#8fd3e8;transform:rotate(45deg);opacity:.6}
@media(prefers-reduced-motion:reduce){.px-pi::after,.px-tray,.px-tray::before,.px-gbtn::after,.px-act::after,.pv-dock::before,.pv-show::before{animation:none!important}}
`;
    document.head.appendChild(st);
  }


  /* ============ v46: um só modo (esferas) — treino, online, Torre, IA e tutorial ============ */
  const NETP = { on: false, flip: false, rng: null, gid: 0, rep: null, foeBall: null, go: 0 };
  const r2 = v => Math.round(v * 100) / 100, r3 = v => Math.round(v * 1000) / 1000, r4 = v => Math.round(v * 10000) / 10000;
  const pName = () => { const C = PORT.custom || PORT.cfg; return C && C.aiName ? C.aiName : null; };
  const cleanN = (t, n) => Array.from(String(t || '')).filter(ch => { const c = ch.charCodeAt(0); return c >= 32 && !(c >= 127 && c <= 159) && !(c >= 0x200b && c <= 0x200f) && !(c >= 0x2028 && c <= 0x202e) && ch !== '<' && ch !== '>'; }).join('').trim().slice(0, n || 18);
  function closeIdx() { try { DH().closeModal(); } catch (e) {} }
  function seedShuffle(a, R) { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(R() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; }
  function titSet(flip) {
    const s = flip ? -1 : 1;
    TIT.sg = s; TIT.L = { x: -6.4 * s, z: -6.6 * s }; TIT.aim = { x: -(WALL - 0.55) * s, z: 0, ride: true };
  }
  function recEv(R, a) { if (R && R.rec) R.rec.ev.push([r2(R.rt || 0)].concat(a)); }
  const heroIds = () => (DH().AVS || []).map(a => a.id);
  function rndHero(not) { const l = heroIds().filter(id => id !== not); return l.length ? rnd(l) : 'dante'; }
  function okTeam(t) {
    const ok = id => CARD()[id] && CRI().some(c => c.id === id);
    return !!(t && Array.isArray(t.team) && t.team.length === 3 && new Set(t.team).size === 3 && t.team.every(ok)
      && Array.isArray(t.gates) && t.gates.length === 3 && t.gates.every(id => typeof id === 'string' && GATES[id])
      && Array.isArray(t.habs) && t.habs.length === 3 && new Set(t.habs).size === 3 && t.habs.every(id => typeof id === 'string' && HABS[id]));
  }
  function teamLoad() { try { const t = JSON.parse(localStorage.getItem('dh-pteam') || 'null'); if (okTeam(t)) { t.gates = fixGates(t.gates, t.team); t.habs = fixHabs(t.habs, t.team); return t; } } catch (e) {} return null; }
  function teamSave() {
    const t = { team: PORT.team.slice(0, 3), gates: PORT.gatesSel.slice(0, 3), habs: PORT.habsSel.slice(0, 3) };
    if (okTeam(t)) try { localStorage.setItem('dh-pteam', JSON.stringify(t)); } catch (e) {}
    try { if (window.lbUpd) window.lbUpd(); } catch (e) {}
  }
  function teamGet() {
    const t = teamLoad(); if (t) return t;
    const ids = shuffle(CRI().map(c => c.id)).slice(0, 8).sort((a, b) => gPow(b) - gPow(a)).slice(0, 3);
    return { team: ids, gates: suggestGates(ids), habs: suggestHabs(ids) };
  }
  const teamPow = ids => (ids || []).reduce((a, id) => a + gPow(id), 0);
  function randTeam(not) { return shuffle(CRI().map(c => c.id).filter(id => !(not || []).includes(id))).slice(0, 3); }
  function modeInfo() {
    const m = PORT.mode;
    if (m === 'online') return { t: L('Batalha online', 'Online battle'), b: L('Procurar partida ▶', 'Find a match ▶') };
    if (m === 'tower') { const i = PORT.modeArg | 0, f = (DH().TOWER || [])[i]; return { t: L('Torre · Andar ', 'Tower · Floor ') + (i + 1) + (f ? ' · ' + f.n : ''), b: L('Subir o andar ▶', 'Climb ▶') }; }
    return { t: L('Treino', 'Training'), b: L('Entrar na arena ▶', 'Enter the arena ▶') };
  }
  function openPick(mode, arg) {
    closeIdx();
    if (PORT.custom) endCustom('quit', true);
    PORT.mode = mode; PORT.modeArg = arg == null ? null : arg; PORT.cfg = null;
    const t = teamLoad();
    if (t) { PORT.team = t.team.slice(); PORT.gatesSel = t.gates.slice(); PORT.habsSel = t.habs.slice(); }
    openPortalMode();
    if (t) { PORT.phase = 'cards'; renderPortal(); }
  }
  function modeLaunch() {
    closeIdx();
    p3dispose(); pvDispose();
    PORT.phase = 'load';
    const root = $('#pfRoot'); if (root) root.innerHTML = '';
    portalShow('portal');
    startMatch().catch(e => console.warn('portal', e));
  }
  function towerCfg(i) {
    const dh = DH(), f = dh.TOWER[i], TW = dh.TWR;
    try { TW.runs++; window.twSave(); } catch (e) {}
    let pool = CRI().filter(c => f.rv === 'rand' || c.tr === f.rv).map(c => c.id).filter(id => !PORT.team.includes(id));
    if (pool.length < 3) pool = CRI().map(c => c.id).filter(id => !PORT.team.includes(id));
    pool = shuffle(pool);
    const byP = l => l.slice().sort((a, b) => gPow(a) - gPow(b));
    const aiTeam = f.df >= 2 ? byP(pool).slice(-3) : f.df === 1 ? pool.slice(0, 3) : byP(pool.slice(0, 6)).slice(0, 3);
    return { tower: i, aiTeam, aiName: f.n, aiHero: f.hero || rndHero(PORT.heroes.p), aiExtra: f.df * 15 + f.lv * 20 + (f.boss ? 40 : 0),
      aiScale: f.boss ? 1.3 : undefined, bossIdx: f.boss ? 0 : undefined, title: L('ANDAR ', 'FLOOR ') + (i + 1), music: f.boss ? 'boss' : null };
  }
  function modeStart() {
    if (PORT.team.length !== 3 || PORT.gatesSel.length !== 3 || PORT.habsSel.length !== 3) return;
    teamSave();
    const m = PORT.mode;
    if (m === 'online') { NETP.go = 1; try { window.mmStart(); } catch (e) { console.warn('portal', e); } NETP.go = 0; return; }
    PORT.cfg = m === 'tower' ? towerCfg(PORT.modeArg | 0) : null;
    startMatch().catch(e => console.warn('portal', e));
  }
  // cabeçalho do resultado: os dois duelistas, seus times e os portais capturados
  function ovHead(w) {
    try {
      const side = s => {
        const hero = PORT.heroes[s], nm = s === 'p' ? ((DH().PROF && DH().PROF.nick) || L('Você', 'You')) : (pName() || L('Rival', 'Rival'));
        const team = (PORT.units[s] || []).map(u => `<img src="${kSrc(u.cid)}" alt="" onerror="this.src='${pSrc(u.cid)}'" style="--ec:${ELC[els(u.cid)[0]] || '#fff'}">`).join('');
        const caps = [0, 1, 2].map(i => PORT.caps[s][i] ? `<i class="on" style="--cc:${gateColor(PORT.caps[s][i])}" title="${esc(gateName(PORT.caps[s][i]))}"></i>` : '<i></i>').join('');
        return `<div class="pxo-s ${s} ${w === s ? 'wn' : ''}"><div class="pxo-av">${hero ? `<img src="${dSrc(hero)}" alt="" onerror="this.style.visibility='hidden'">` : ''}${w === s ? '<em>★</em>' : ''}</div><b>${esc(nm)}</b><div class="pxo-tm">${team}</div><div class="pxo-cp">${caps}</div></div>`;
      };
      return `<div class="pxo-head">${side('p')}<div class="pxo-vs"><b>${PORT.caps.p.length}</b><span>×</span><b>${PORT.caps.a.length}</b></div>${side('a')}</div>`;
    } catch (e) { return ''; }
  }
  function overHTML(G, w, xp, C) {
    const win = w === 'p', E = s => esc(String(s));
    const st = `<div class="stats"><div><b>${G.st.p.won}</b><span>${L('seus portais', 'your portals')}</span></div><div><b>${G.st.a.won}</b><span>${L('portais do rival', 'rival portals')}</span></div><div><b>${G.round}</b><span>${L('rodadas', 'rounds')}</span></div><div><b>${G.st.p.dmg | 0}</b><span>${L('dano direto', 'direct damage')}</span></div></div>`;
    let why, btns, extra = '';
    if (C.net) {
      why = G.wo === 'ff' ? L(`${E(G.rivalName)} desistiu da partida.`, `${E(G.rivalName)} gave up.`) : G.wo === 'dc' ? L(`${E(G.rivalName)} desconectou. Vitória por W.O.`, `${E(G.rivalName)} disconnected. You win by forfeit.`)
        : win ? L(`Você derrotou ${E(G.rivalName)} no duelo online.`, `You beat ${E(G.rivalName)} online.`) : L(`${E(G.rivalName)} venceu o duelo online.`, `${E(G.rivalName)} won the online duel.`);
      try { extra = window.trLine(G); } catch (e) {}
      btns = `<button class="btn pri" data-a="netre" data-v="${E(DH().NET.foe || '')}">${L('Revanche', 'Rematch')}</button><button class="btn" data-a="online">${L('Lobby online', 'Online lobby')}</button><button class="btn" data-a="menu">Menu</button>`;
    } else if (C.bot) {
      why = win ? L('Você derrotou o Duelista IA.', 'You beat the AI Duelist.') : L('O Duelista IA venceu desta vez.', 'The AI Duelist won this time.');
      extra = `<p class="mut sm">${L('Partida contra a IA: vale XP, missões e Passe, mas não vale troféus.', 'AI match: XP, missions and Pass count, trophies do not.')}</p>`;
      btns = `<button class="btn pri" data-a="battle">${L('Batalhar de novo', 'Battle again')}</button><button class="btn" data-a="menu">Menu</button>`;
    } else {
      why = win ? L('Você dominou o Campo de Portais.', 'You ruled the Portal Field.') : L('O rival dominou o campo desta vez.', 'The rival ruled the field this time.');
      btns = `<button class="btn pri" data-pxa="again">${L('Jogar de novo', 'Play again')}</button><button class="btn" data-pxa="newteam">${L('Trocar time', 'Change team')}</button><button class="btn" data-a="menu">Menu</button>`;
    }
    let xl = ''; try { xl = window.xpLine(xp); } catch (e) {}
    return `<div class="box over pxo ${win ? 'win' : 'lose'}">${ovHead(w)}<h2 class="${win ? 'win' : 'lose'}">${win ? L('Vitória', 'Victory') : L('Derrota', 'Defeat')}</h2><p>${why}</p>${st}${extra}${xl}<div class="row">${btns}</div></div>`;
  }
  function modeResult(w) {
    const dh = DH(), C = PORT.cfg || {};
    let G = { round: PORT.round, st: { p: { won: PORT.caps.p.length, dmg: (PORT.dmgD || {}).p | 0 }, a: { won: PORT.caps.a.length, dmg: (PORT.dmgD || {}).a | 0 } }, rivalName: pName() || 'Rival', portal: true, diff: 1 };
    if (C.net) {
      const g = dh.S && dh.S.g;
      if (!g || !g.portal) return null;
      Object.assign(g, { over: w, round: G.round, st: G.st }); G = g;
      NETP.on = false;
    } else { if (C.bot) G.bot = true; if (C.tut) G.tut = true; if (C.tower != null) G.tower = { f: C.tower }; }
    let xp = null;
    try { xp = window.proResult(G, w); if (xp) xp.pass = window.passMatch(G, w); window.v31After(G, w); } catch (e) { console.warn('portal xp', e); }
    if (C.net) {
      // o rival pode ainda estar vendo a última batalha: fica na sala mais um pouco e limpa o aviso de desconexão
      try { const N = DH().NET; if (N.dcT) { clearTimeout(N.dcT); N.dcT = null; } window.netBanner(''); } catch (e) {}
      try { window.pushLobby(); } catch (e) {}
      const mid0 = DH().NET.mid;
      setTimeout(() => { try { if (DH().NET.mid === mid0) window.netReset(); } catch (e) {} }, 15000);
    }
    if (G.tower) return window.twOver(G, w, xp);
    if (G.tut) return window.tutOver(G, w, xp);
    return overHTML(G, w, xp, C);
  }

  /* ---------- online ---------- */
  function netSend(a) {
    try {
      const N = DH().NET, sz = JSON.stringify(a).length;
      // a sala do claude.ai aceita ~4 KB de presença: guarda só as ações mais novas que cabem
      while (N.acts.length && (N.acts.length > 11 || JSON.stringify(N.acts).length + sz > 2900)) N.acts.shift();
      window.netRec(a);
    } catch (e) { console.warn('portal net', e); }
  }
  function netNextP() {
    const g = DH().S && DH().S.g;
    if (!g || !g.portal || g.over) return Promise.resolve(null);
    return window.netNext(g);
  }
  function netStart(me, fo) {
    if (PORT.custom) endCustom('quit', true);
    const dh = DH(), N = dh.NET, g = dh.S.g;
    Object.assign(NETP, { on: true, flip: !N.host, rng: window.mb32((me.seed ^ fo.seed) | 0), gid: 0, rep: null, foeBall: typeof fo.ball === 'string' ? fo.ball : null, go: 0 });
    PORT.mode = 'online';
    PORT.team = me.team.slice(); PORT.gatesSel = me.gates.slice(); PORT.habsSel = me.habs.slice();
    PORT.cfg = { net: true, aiTeam: fo.team.slice(), aiGates: fo.gates.slice(), aiHabs: fo.habs.slice(), aiHero: heroIds().includes(fo.hero) ? fo.hero : rndHero(me.hero),
      aiName: g.rivalName, hero: me.hero, title: L('DUELO ONLINE!', 'ONLINE DUEL!'), first: N.host ? 'p' : 'a' };
    modeLaunch();
  }
  const RDT = 0.1;
  function recPush(R) { const b = P3.ball; if (!b) return; R.rec.p.push(Math.round(b.position.x * 100), Math.round(b.position.y * 100), Math.round(b.position.z * 100)); R.rec.n++; }
  function netSendThrow(R, u, th, p, S) {
    recPush(R);
    const A = R.rec.p, d = [];
    for (let i = 0; i < A.length; i++) d.push(i < 3 ? A[i] : A[i] - A[i - 3]);
    netSend(['t', { u: u.i, sh: Math.max(0, SHOTS.indexOf(S)), th: r4(th), p: r4(p), tg: R.tg, ax: r2(R.ax || 0), az: r2(R.az || 0), s: d.join(','), ev: R.rec.ev,
      e: { x: r3(R.b.x), z: r3(R.b.z), sl: slotAt(R.b.x, R.b.z), gem: R.gem | 0, q: R.q | 0, pr: R.pressed ? 1 : 0, no: R.noOpen ? 1 : 0 } }]);
  }
  function recFrame(R, dt) {
    R.rt += dt;
    while (R.rt >= R.rec.n * RDT) recPush(R);
  }
  async function netTurnA() {
    PORT.phase = 'wait'; P3.camMode = 'aimA';
    hudMsg(L('Vez de ', '') + (pName() || 'Rival') + L('…', '\'s turn…'));
    hudBot();
    while (P3.on && NETP.on) {
      const a = await netNextP();
      if (!a || !P3.on || !NETP.on || PORT.winner) return;
      if (a[0] === 'g') { await netGate(a); }
      else if (a[0] === 't' && a[1] && typeof a[1] === 'object') { await netReplay(a[1]); return; }
      else console.warn('portal net: ação inesperada', a);
    }
  }
  async function netReplay(rec) {
    const u = PORT.units.a[rec.u | 0];
    const raw = typeof rec.s === 'string' ? rec.s.split(',').map(Number) : [];
    if (!u || u.state !== 'tray' || raw.length < 3 || raw.some(v => !isFinite(v)) || !rec.e) { console.warn('portal net: arremesso inválido', rec); return; }
    const S = SHOTS[rec.sh | 0] || SHOTS[0];
    hudMsg((pName() || 'Rival') + L(' arremessa ', ' throws ') + CARD()[u.cid].n + '…');
    if (PORT.heroes.a) P3.aiHold = u;
    PORT.aimSide = 'a';
    const tx = rec.tg >= 0 && SLOTS[8 - rec.tg] ? SLOTS[8 - rec.tg].x : -(+rec.ax || 0), tz = rec.tg >= 0 && SLOTS[8 - rec.tg] ? SLOTS[8 - rec.tg].z : -(+rec.az || 0);
    const ax0 = PORT.aim.x, az0 = PORT.aim.z;
    await tw(450, q => { PORT.aim.x = ax0 + (tx - ax0) * q; PORT.aim.z = az0 + (tz - az0) * q; }, eio);
    if (rec.tg >= 0 && PORT.field[8 - rec.tg]) PORT.lock = 8 - rec.tg;
    await wait(200);
    if (!P3.on || PORT.winner) return;
    PORT.lock = -1; PORT.phase = 'roll'; PORT.aimSide = null;
    hudBot();
    const E = rec.e;
    NETP.rep = {
      s: (() => { const o = []; let x = 0, y = 0, z = 0; for (let i = 0; i + 2 < raw.length; i += 3) { x += raw[i]; y += raw[i + 1]; z += raw[i + 2]; o.push([-x / 100, y / 100, -z / 100]); } return o; })(),
      ev: (Array.isArray(rec.ev) ? rec.ev : []).filter(Array.isArray),
      e: { x: -(+E.x || 0), z: -(+E.z || 0), sl: E.sl >= 0 ? 8 - E.sl : -1, gem: E.gem | 0, q: E.q | 0, pr: !!E.pr, no: !!E.no },
    };
    await doThrow('a', u, (+rec.th || 0) + Math.PI, clamp(+rec.p || 0.5, 0.04, 1), S);
  }
  function repFrame(R, dt) {
    const T = window.THREE, ball = P3.ball, P = R.rep, S = P.s, N = S.length;
    R.rt += dt;
    const tt = R.rt / RDT, i = Math.min(N - 1, Math.floor(tt)), f = Math.min(1, tt - i);
    const g = k => S[Math.max(0, Math.min(N - 1, k))];
    const p0 = g(i - 1), p1 = g(i), p2 = g(i + 1), p3 = g(i + 2), f2 = f * f, f3 = f2 * f;
    const cr = j => 0.5 * (2 * p1[j] + (p2[j] - p0[j]) * f + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * f2 + (3 * p1[j] - p0[j] - 3 * p2[j] + p3[j]) * f3);
    const x = cr(0), y = Math.max(BR * 0.9, cr(1)), z = cr(2);
    const vx = (p2[0] - p1[0]) / RDT, vz = (p2[2] - p1[2]) / RDT, kk = Math.min(1, dt * 10);
    R.b.vx += (vx - R.b.vx) * kk; R.b.vz += (vz - R.b.vz) * kk;
    R.b.x = x; R.b.z = z; R.y = y;
    ball.position.set(x, y, z);
    const sp = Math.hypot(R.b.vx, R.b.vz);
    if (sp > 0.01) ball.userData.spin.quaternion.premultiply(new T.Quaternion().setFromAxisAngle(new T.Vector3(R.b.vz / sp, 0, -R.b.vx / sp), sp * dt / BR));
    if (sp > 0.7) { R.tr += dt; if (R.tr > 0.025) { R.tr = 0; P3.parts.emit(new T.Vector3(x, 0.12, z), ball.userData.top.material.color, 1, 0.25, 0.2, { g: -0.4, life: 2.2 }); } }
    const sb = $('#pxSpdI'); if (sb) sb.style.width = Math.round(clamp(sp / R.v0, 0, 1) * 100) + '%';
    const end = R.rt >= (N - 1) * RDT;
    while (R.ei < P.ev.length && (end || P.ev[R.ei][0] <= R.rt)) { try { repEvent(R, P.ev[R.ei]); } catch (e) { console.warn('portal rep', e); } R.ei++; }
    if (end) {
      const E = P.e;
      R.b.x = E.x; R.b.z = E.z; R.b.vx = R.b.vz = 0; R.b.stop = true;
      ball.position.set(E.x, BR, E.z);
      R.gem = E.gem; R.q = E.q; R.pressed = E.pr; R.noOpen = E.no; R.forceSlot = E.sl;
      if (P3.ring) P3.ring.g.visible = false;
      const r = R.res; P3.roll = null; P3.btnSteer = 0;
      hudRoll(); r(R);
    }
  }
  function repEvent(R, ev) {
    const T = window.THREE, k = ev[1];
    if (k === 'jump') rollEvent(R, { t: 'jump', i: ((ev[2] | 0) + 2) % 4, first: !!ev[3] });
    else if (k === 'land') rollEvent(R, { t: 'land', h: +ev[4] || 0 });
    else if (k === 'turbo') rollEvent(R, { t: 'turbo', i: 1 - (ev[2] | 0) });
    else if (k === 'bump') rollEvent(R, { t: 'bump', i: (ev[2] | 0) ^ 1, first: !!ev[3] });
    else if (k === 'x') { const u = PORT.units.p[ev[2] | 0]; if (u) onDirectHit(R, { t: 'hit', u, v: +ev[4] || 0, fix: Math.max(0, ev[3] | 0) }); }
    else if (k === 'g') { const G = (P3.gems || []).find(g => g.id === ev[2] && !g.dead && !g.gone); if (G) gemTake(R, G); }
    else if (k === 'q') { R.pressed = true; R.q = ev[2] | 0; qShow(R.q); }
    else if (k === 'r') {
      const TT = P3.titan;
      if (TT) { for (const o of TT.orbs) if (o.got) { o.got = false; o.dead = 0; o.g.scale.setScalar(1); o.g.position.copy(titPosL(o.u, o.off)); } TT.roar = 0.0001; }
      banner(L('RIVAL SUBIU NO TITÃ!', 'RIVAL RIDES THE TITAN!'), 'turn', '#ff5fe0'); sfx('riser'); shake(0.06, 0.3); titRideFx();
    } else if (k === 'o') {
      const TT = P3.titan, o = TT && TT.orbs[ev[2] | 0];
      if (o && !o.got) {
        o.got = true; o.dead = 0; R.gem = (R.gem || 0) + GEM_V;
        const at = o.g.getWorldPosition(new T.Vector3());
        P3.parts.emit(at, '#ffd23f', 16, 3, 0.5, { g: 3, life: 1.3 }); popAt('+' + GEM_V, at, 'up gem'); sfx('holo'); bonusHud(R);
      }
    } else if (k === 'rj') {
      const TT = P3.titan; if (TT) TT.roar = 0.0001;
      R.gem = (R.gem || 0) + TIT.jump; sfx('launch'); shake(0.1, 0.3); titBreath();
      if (P3.ball) popAt('+' + TIT.jump + ' ' + L('TITÃ', 'TITAN'), P3.ball.position.clone().setY(P3.ball.position.y + 0.6), 'up gem');
      bonusHud(R);
    } else if (k === 'rl') { sfx('hit'); shake(0.1, 0.3); }
  }
  async function netPickHab(B) {
    if (!PORT.habs.a.some(h => !h.used)) return null;
    hudMsg((pName() || 'Rival') + L(' está escolhendo uma habilidade…', ' is choosing an ability…'));
    for (;;) {
      const a = await netNextP();
      if (!a || !P3.on) return null;
      if (a[0] === 'h') { const id = a[1] ? String(a[1]) : null; return id && PORT.habs.a.some(h => h.id === id && !h.used) ? id : null; }
      console.warn('portal net: esperava habilidade', a);
    }
  }
  async function netAuto() {
    if (P3.quitOpen) { P3.quitOpen = false; P3.prevModal = null; modal(null); }
    if (PORT.phase === 'gate') exitGate();
    if (PORT.phase === 'aim' && !fieldSlots().length && !PORT.gateUsed && PORT.hand.p.length && emptySlots().length) {
      const e = emptySlots();
      PORT.phase = 'gate'; PORT.gateSlot = e[Math.floor(Math.random() * e.length)];
      await placeGateCard(0);
    }
    if (!P3.on || PORT.turn !== 'p') return;
    if (PORT.phase === 'aim' && fieldSlots().length && tray('p').length) {
      if (!PORT.units.p[PORT.sel] || PORT.units.p[PORT.sel].state !== 'tray') PORT.sel = PORT.units.p.findIndex(u => u.state === 'tray');
      if (PORT.lock < 0 && !PORT.ride) { const f = fieldSlots()[0]; setAim(SLOTS[f].x, SLOTS[f].z); updateLock(); }
      recalcShot(); startPower(); PORT.meter = 0.2 + Math.random() * 0.6;
    }
    if (PORT.phase === 'power') release();
  }
  // sair no meio do online = desistir (o rival vence por W.O.)
  function netQuit(noNav) {
    const dh = DH(), g = dh.S && dh.S.g;
    NETP.on = false;
    if (g && g.portal && !g.over) {
      try { window.netRec(['ff']); } catch (e) {}
      g.over = 'a'; g.quit = 1; g.round = PORT.round;
      g.st = { p: { won: PORT.caps.p.length, dmg: 0 }, a: { won: PORT.caps.a.length, dmg: 0 } };
      try { window.proResult(g, 'a'); } catch (e) {}
      setTimeout(() => { try { window.netReset(); } catch (e) {} }, 4000);
    }
    PORT.cfg = null; PORT.winner = 'a';
    modal(null); p3dispose(); PORT.phase = 'pick';
    if (dh.S) dh.S.g = null;
    if (!noNav) window.show('online');
  }

  /* ---------- liga o jogo principal ao modo das esferas ---------- */
  function coldMenu() {
    const MS = DH().MS; if (!MS || !MS.sc || MS.cold) return;
    MS.cold = true;
    MS.sc.traverse(o => {
      if (o.isHemisphereLight) { o.color.set('#a9c4dc'); o.groundColor.set('#06090d'); o.intensity = 0.7; }
      else if (o.isAmbientLight) o.intensity = 0.12;
      else if (o.isDirectionalLight) { o.color.set('#dbe8f5'); o.intensity = 0.95; }
      else if (o.isPointLight) { o.color.set(o.position.x < 0 ? '#6d8fb3' : '#7fd2e6'); o.intensity *= 0.8; }
    });
    if (MS.ring) MS.ring.material.color.set('#8fd8ee');
    if (MS.sweepR) MS.sweepR.material.color.set('#8fd8ee');
    try { const cv = MS.r && MS.r.domElement; if (cv) cv.style.filter = 'saturate(.62) brightness(.92)'; } catch (e) {}
  }
  function hookIndex() {
    const W = window;
    if (W.__pfHooked || typeof W.show !== 'function') return;
    W.__pfHooked = true;
    // o jogo principal roda dentro de um bloco: cada função chama window.__PFX[nome] no começo
    const PFX = W.__PFX = W.__PFX || {};
    const hook = (name, fn) => { const orig = W[name]; PFX[name] = fn; return function () { PFX['_' + name] = 1; try { return orig ? orig.apply(this, arguments) : undefined; } finally { PFX['_' + name] = 0; } }; };
    const oShow = hook('show', function (scr) {
      if (scr === 'setup' || scr === 'game' || scr === 'build') { openPick('train'); return; }
      if (scr === 'portal') { portalShow('portal'); return; }
      const g = DH().S && DH().S.g;
      if (NETP.on && g && g.portal && !g.over) netQuit(true);
      if (PORT.custom) endCustom('quit', true);
      if (P3.on || $('#pxArena')) { modal(null); p3dispose(); }
      pvDispose();
      return oShow.apply(this, arguments);
    });
    hook('validate', function () { return []; });
    hook('aiTurn', function () {});
    hook('startGame', function () { openPick('train'); });
    hook('newGame', function () { openPick('train'); });
    const oDeckPower = hook('deckPower', function (d) { if (d) return oDeckPower.apply(this, arguments); return teamPow(teamGet().team); });
    const oMmStart = hook('mmStart', function () { if (NETP.go) return oMmStart.apply(this, arguments); openPick('online'); });
    hook('twStart', function (i) {
      const dh = DH(), TW = dh.TWR, TO = dh.TOWER;
      if (!TW || !TO || i > TW.best || i < 0 || i >= TO.length) return;
      openPick('tower', i | 0);
    });
    hook('tutStart', function () {
      try { localStorage.setItem('dh-tut', '1'); } catch (e) {}
      const t = teamGet();
      PORT.mode = 'tut'; PORT.team = t.team.slice(); PORT.gatesSel = t.gates.slice(); PORT.habsSel = t.habs.slice();
      const weak = CRI().map(c => c.id).filter(id => !t.team.includes(id)).sort((a, b) => gPow(a) - gPow(b)).slice(0, 3);
      PORT.cfg = { tut: true, aiTeam: weak, aiName: L('Treinador', 'Trainer'), aiHero: rndHero(DH().S.hero && DH().S.hero.av), aiExtra: -15, title: L('PRIMEIRA BATALHA!', 'FIRST BATTLE!') };
      modeLaunch();
    });
    hook('mmBot', function () {
      const dh = DH(), MM = dh.MM, S = dh.S, PR = dh.PROF;
      if (MM.found && MM.on) return;
      MM.found = true; if (MM.on) W.mmStop(true);
      const t = teamGet(), lv = dh.lvOf(PR.xp).lv, av = rndHero(S.hero.av);
      let o = $('#mm'); if (!o) { o = document.createElement('div'); o.id = 'mm'; document.body.appendChild(o); }
      o.classList.add('found'); sfx('super');
      try { o.innerHTML = dh.vsHTML({ n: PR.nick, lv, pw: teamPow(t.team), h: S.hero.av }, { n: L('Duelista IA', 'AI Duelist'), lv, pw: teamPow(t.team), h: av }); } catch (e) { o.innerHTML = ''; }
      o.innerHTML += `<div class="mm-bot"><b>${L('Ninguém online agora', 'Nobody online right now')}</b><span>${L('Partida contra a IA: vale XP, missões e Passe, não vale troféus.', 'AI match: XP, missions and Pass count, trophies do not.')}</span></div>`;
      setTimeout(() => {
        const x = $('#mm'); if (x) x.remove();
        PORT.mode = 'bot'; PORT.team = t.team.slice(); PORT.gatesSel = t.gates.slice(); PORT.habsSel = t.habs.slice();
        PORT.cfg = { bot: true, aiTeam: randTeam(t.team), aiName: L('Duelista IA', 'AI Duelist'), aiHero: av, aiExtra: lv < 3 ? -10 : lv < 8 ? 10 : 25, title: L('DUELO!', 'DUEL!') };
        modeLaunch();
      }, 2600);
    });
    hook('mySetup', function () {
      const dh = DH(), S = dh.S, PR = dh.PROF, t = teamGet();
      let hsk = ''; try { hsk = dh.hsCur(S.hero.av) || ''; } catch (e) {}
      return { v: dh.DH_VER, pf: 1, n: cleanN(PR.nick), col: PR.col | 0, lv: dh.lvOf(PR.xp).lv, hero: S.hero.av, team: t.team.slice(), gates: t.gates.slice(), habs: t.habs.slice(),
        ball: ballPref().c || 'el', pw: teamPow(t.team), tr: PR.tr | 0, hsk, seed: (Math.random() * 2 ** 31) | 0 };
    });
    hook('okSetup', function (s) { return !!(s && s.pf === 1 && okTeam(s) && Number.isInteger(s.seed)); });
    hook('newGameOnline', function () {
      const dh = DH(), N = dh.NET, S = dh.S, me = N.my, fo = N.fs;
      closeIdx();
      try { W.tutEnd(); } catch (e) {}
      try { if (dh.MM && dh.MM.on) W.mmStop(); } catch (e) {}
      const x = $('#mm'); if (x) x.remove();
      S.g = { net: true, portal: true, over: null, first: N.host ? 'p' : 'a', mid: N.mid, rivalName: cleanN(fo.n) || 'Rival', round: 0, units: [], diff: 1, st: { p: { won: 0, dmg: 0 }, a: { won: 0, dmg: 0 } } };
      try { W.pushLobby(); } catch (e) {}
      netStart(me, fo);
    });
    const oNetWin = hook('netWin', function (why) {
      const dh = DH(), g = dh.S && dh.S.g;
      if (g && g.portal) {
        if (!g.net || g.over || PORT.winner) return;
        g.wo = why;
        const N = dh.NET; if (N.wait) { const w = N.wait; N.wait = null; w.res(null); }
        if (P3.choiceRes) { const r = P3.choiceRes; P3.choiceRes = null; r(null); }
        finishMatch('p');
        return;
      }
      return oNetWin.apply(this, arguments);
    });
    const oNetFf = hook('netForfeit', function () { const g = DH().S && DH().S.g; if (g && g.portal) { netQuit(true); return; } return oNetFf.apply(this, arguments); });
    // vitrine 3D do lobby com luzes frias
    const oMs = hook('msOpen', function () { const r = oMs.apply(this, arguments); try { coldMenu(); } catch (e) {} return r; });
    // Treino (barra de baixo) abre direto o modo das esferas
    document.addEventListener('click', e => {
      const b = e.target.closest('[data-a]');
      if (!b || b.disabled) return;
      const a = b.dataset.a;
      if (a === 'play' || a === 'setup' || a === 'build' || a === 'portal') { e.stopImmediatePropagation(); e.preventDefault(); sfx('click'); openPick('train'); }
    }, true);
    // jogo antigo salvo (tabuleiro hexagonal) não volta mais
    const S = DH().S;
    if (S) {
      if (S.g && !S.g.portal) S.g = null;
      if (['setup', 'game', 'build'].includes(S.screen)) W.show('menu');
      else if (S.screen === 'menu') { try { coldMenu(); } catch (e) {} }
    }
    try { if (W.lbUpd) W.lbUpd(); } catch (e) {}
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
  (function waitBoot() { if (window.__DH && window.__DH.show) { patchGame(); hookIndex(); return; } setTimeout(waitBoot, 50); })();
  window.__PORTAL = { _lock: updateLock, _finish: finishMatch, open: openPortalMode, render: renderPortal, custom: customMatch, PORT, P3, solve, simulate, kin, SHOTS, GATES, HABS, totals, onAction, gPow, gateName, habName, gateText, habText, gateColor, habColor, ELC, SUPER, superName, _demo: superDemo, BALLS, ballPref, ballOwn, ballHTML, _throw: doThrow, RAMPS, TURBOS, START, SLOTS, obstacles, slotAt, NETP, TIT, openPick, teamGet, modeInfo };
})();
