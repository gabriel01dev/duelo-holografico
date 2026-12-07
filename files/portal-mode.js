/* Campo de Portais v36 — arena 3D, estilingue, transformação e habilidades do duelo principal. */
(function () {
  'use strict';

  const PH = { pick: 'pick', skills: 'skills', place: 'place', throw: 'throw', resolve: 'resolve', over: 'over' };
  const PORT = {
    phase: PH.pick,
    team: [],
    aiTeam: [],
    loadout: {}, // cid -> [atq ids]
    aiLoadout: {},
    hand: { p: [], a: [] },
    deck: { p: [], a: [] },
    board: [],
    units: { p: [], a: [] },
    scores: { p: 0, a: 0 },
    selectedMon: null,
    selectedCard: null,
    skillCid: null,
    busy: false,
    msg: '',
    lastBattle: null,
  };

  const P3 = {
    host: null, r: null, sc: null, cam: null, view: null,
    pads: [], ball: null, mon: null, sling: null, traj: null,
    lights: null, parts: null, orbit: 0, dragging: false,
    pull: 0, aim: { x: 0, z: -1 }, ro: null, running: false,
  };

  function DH() { return window.__DH || {}; }
  function $(s) { return document.querySelector(s); }
  function esc(t) {
    if (typeof DH().esc === 'function') return DH().esc(t);
    return String(t == null ? '' : t).replace(/[&<>"']/g, c => ({
      '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
    }[c]));
  }
  function sleep(ms) {
    if (typeof DH().sleep === 'function') return DH().sleep(ms);
    const spd = DH().getSPD ? DH().getSPD() : 1;
    return new Promise(r => setTimeout(r, Math.max(16, ms * spd)));
  }
  function shuffle(arr) {
    if (typeof DH().shuffle === 'function') return DH().shuffle(arr.slice());
    const a = arr.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(Math.random() * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  }
  function toast(t) {
    const el = $('#toast');
    if (!el) return;
    el.textContent = t;
    el.classList.add('on');
    clearTimeout(toast._h);
    toast._h = setTimeout(() => el.classList.remove('on'), 2200);
  }
  function sfx(k) { try { if (typeof DH().sfx === 'function') DH().sfx(k); } catch (e) {} }
  function CRI() { return DH().CRI || []; }
  function CARD() { return DH().CARD || {}; }
  function ATQ() { return DH().ATQ || Object.values(CARD()).filter(c => c && c.t === 'atq'); }
  function EQ() { return (DH().EQ && DH().EQ.length) ? DH().EQ : Object.values(CARD()).filter(c => c && c.t === 'eq'); }
  function LOCS() { return (DH().LOCS && DH().LOCS.length) ? DH().LOCS : Object.values(CARD()).filter(c => c && c.t === 'loc'); }
  function EL() { return DH().EL || { fogo: { n: 'Fogo', c: '#ff5a36' }, agua: { n: 'Água', c: '#3b9dff' }, ar: { n: 'Ar', c: '#bfefff' }, terra: { n: 'Terra', c: '#c98c47' } }; }
  function TR() {
    return DH().TR || {
      vale: { n: 'Guardiões do Vale', c: '#74e08f' }, sombra: { n: 'Legião das Sombras', c: '#b98cff' },
      dunas: { n: 'Nômades das Dunas', c: '#ffb547' }, abismo: { n: 'Abismo', c: '#2be0c8' }, neutra: { n: 'Neutra', c: '#9ab' },
    };
  }
  function has3() { return !!(DH().HAS3 && DH().HAS3() && window.THREE); }
  function kSrc(id) {
    const p = 'art/k/' + id + '.webp';
    return window.DH_SRC ? window.DH_SRC(p) : p;
  }
  function pSrc(id) {
    const p = 'p/' + id + '.webp';
    return window.DH_SRC ? window.DH_SRC(p) : p;
  }

  function portalShow(scr) {
    const ids = ['menu', 'build', 'hero', 'setup', 'game', 'online', 'col', 'pass', 'tower', 'shop', 'portal'];
    for (const id of ids) {
      const el = $('#s-' + id);
      if (el) el.hidden = id !== scr;
    }
    try {
      document.body.dataset.scr = scr;
      if (DH().S) DH().S.screen = scr;
    } catch (e) {}
    window.scrollTo(0, 0);
    if (scr === 'portal') renderPortal();
    else p3dispose();
  }

  function openPortalMode() {
    p3dispose();
    PORT.phase = PH.pick;
    PORT.team = [];
    PORT.aiTeam = [];
    PORT.loadout = {};
    PORT.aiLoadout = {};
    PORT.busy = false;
    PORT.msg = 'Escolha 3 criaturas para o seu time.';
    PORT.selectedMon = null;
    PORT.selectedCard = null;
    PORT.skillCid = null;
    PORT.lastBattle = null;
    portalShow('portal');
    sfx('click');
  }

  /* ---------- loadouts / skills ---------- */
  function defaultLoadout(cid) {
    const opt = DH().optAttacks;
    if (typeof opt === 'function') {
      const full = opt([cid]) || [];
      return full.slice(0, 10);
    }
    return ATQ().slice(0, 10).map(a => a.id);
  }
  function bpOf(ids) {
    return ids.reduce((s, id) => s + ((CARD()[id] && CARD()[id].bp) || 0), 0);
  }
  function toggleSkill(cid, aid) {
    const list = PORT.loadout[cid] || (PORT.loadout[cid] = defaultLoadout(cid).slice());
    const i = list.indexOf(aid);
    if (i >= 0) {
      list.splice(i, 1);
      sfx('click');
      renderPortal();
      return;
    }
    const a = CARD()[aid];
    if (!a) return;
    if (list.length >= 10) { toast('No máximo 10 habilidades por criatura.'); sfx('deny'); return; }
    if (bpOf(list) + a.bp > 18) { toast('Limite de 18 pontos de construção nesta criatura.'); sfx('deny'); return; }
    const copies = list.filter(x => x === aid).length;
    if (copies >= 2) { toast('No máximo 2 cópias desta habilidade.'); sfx('deny'); return; }
    list.push(aid);
    sfx('click');
    renderPortal();
  }

  function togglePick(cid) {
    if (PORT.phase !== PH.pick || PORT.busy) return;
    const i = PORT.team.indexOf(cid);
    if (i >= 0) {
      PORT.team.splice(i, 1);
      delete PORT.loadout[cid];
    } else if (PORT.team.length < 3) {
      PORT.team.push(cid);
      PORT.loadout[cid] = defaultLoadout(cid);
    } else {
      toast('Já escolheu 3 criaturas.');
      sfx('deny');
      return;
    }
    sfx('click');
    renderPortal();
  }

  function goSkills() {
    if (PORT.team.length !== 3) { toast('Escolha exatamente 3 criaturas.'); sfx('deny'); return; }
    for (const cid of PORT.team) {
      if (!PORT.loadout[cid] || !PORT.loadout[cid].length) PORT.loadout[cid] = defaultLoadout(cid);
    }
    PORT.phase = PH.skills;
    PORT.skillCid = PORT.team[0];
    PORT.msg = 'Monte as habilidades de cada criatura (como no duelo principal).';
    sfx('scan');
    renderPortal();
  }

  function makePortalDeck() {
    const eqs = EQ().map(c => ({ kind: 'arma', id: c.id }));
    const locs = LOCS().map(c => ({ kind: 'mapa', id: c.id }));
    return shuffle(eqs.concat(locs));
  }

  async function startPortalMatch() {
    if (PORT.team.length !== 3) { toast('Escolha exatamente 3 criaturas.'); sfx('deny'); return; }
    for (const cid of PORT.team) {
      if (!PORT.loadout[cid] || PORT.loadout[cid].length < 3) {
        toast('Cada criatura precisa de ao menos 3 habilidades.');
        sfx('deny');
        PORT.phase = PH.skills;
        PORT.skillCid = cid;
        renderPortal();
        return;
      }
    }
    const pool = CRI().map(c => c.id).filter(id => !PORT.team.includes(id));
    PORT.aiTeam = shuffle(pool).slice(0, 3);
    while (PORT.aiTeam.length < 3) {
      const rest = CRI().map(c => c.id).filter(id => !PORT.aiTeam.includes(id));
      if (!rest.length) break;
      PORT.aiTeam.push(rest.pop());
    }
    PORT.aiLoadout = {};
    for (const cid of PORT.aiTeam) PORT.aiLoadout[cid] = defaultLoadout(cid);

    const deck = makePortalDeck();
    PORT.deck = { p: deck.slice(0, 12), a: deck.slice(12, 24) };
    PORT.hand = { p: [], a: [] };
    for (let i = 0; i < 4; i++) {
      if (PORT.deck.p.length) PORT.hand.p.push(PORT.deck.p.pop());
      if (PORT.deck.a.length) PORT.hand.a.push(PORT.deck.a.pop());
    }
    PORT.board = Array.from({ length: 9 }, () => ({ card: null, monP: null, monA: null, capturedBy: null }));
    PORT.units = {
      p: PORT.team.map(cid => ({ cid, alive: true, cell: null, ball: true })),
      a: PORT.aiTeam.map(cid => ({ cid, alive: true, cell: null, ball: true })),
    };
    PORT.scores = { p: 0, a: 0 };
    PORT.selectedMon = null;
    PORT.selectedCard = null;
    PORT.phase = PH.place;
    PORT.msg = 'Coloque uma carta de portal no tabuleiro.';
    PORT.busy = false;
    sfx('scan');
    renderPortal();
    await p3ensure();
    p3sync();
  }

  function cardOf(ref) { return ref ? CARD()[ref.id] : null; }
  function describePortalCard(ref) {
    const c = cardOf(ref);
    if (!c) return '';
    if (ref.kind === 'arma') {
      const f = c.fx || {};
      const bits = [];
      if (f.pod) bits.push('+' + f.pod + ' Poder');
      if (f.atk) bits.push('+' + f.atk + ' ataque');
      if (f.el) bits.push(EL()[f.el] ? EL()[f.el].n : f.el);
      return bits.join(', ') || 'Bônus de arma';
    }
    const f = c.fx || {};
    const bits = [];
    if (f.elAtk) bits.push((EL()[f.elAtk[0]] ? EL()[f.elAtk[0]].n : f.elAtk[0]) + ' +' + f.elAtk[1]);
    if (f.tribe) bits.push((TR()[f.tribe[0]] ? TR()[f.tribe[0]].n : f.tribe[0]) + ' +' + f.tribe[1]);
    if (f.atkAll) bits.push('ataques +' + f.atkAll);
    return bits.join(', ') || 'Vantagem de terreno';
  }

  function drawOne(side) {
    if (PORT.hand[side].length >= 5) return;
    if (!PORT.deck[side].length) PORT.deck[side] = makePortalDeck().slice(0, 8);
    if (PORT.deck[side].length) PORT.hand[side].push(PORT.deck[side].pop());
  }
  function placeCard(side, handIdx, cellIdx) {
    const hand = PORT.hand[side];
    if (handIdx < 0 || handIdx >= hand.length) return false;
    const cell = PORT.board[cellIdx];
    if (!cell || cell.card) return false;
    cell.card = hand.splice(handIdx, 1)[0];
    drawOne(side);
    return true;
  }
  function living(side) { return PORT.units[side].filter(u => u.alive); }
  function unitAt(side, cellIdx) { return PORT.units[side].find(u => u.alive && u.cell === cellIdx) || null; }
  function clearUnitCell(unit) {
    if (unit.cell == null) return;
    const cell = PORT.board[unit.cell];
    if (cell) {
      if (PORT.units.p.includes(unit)) cell.monP = null;
      if (PORT.units.a.includes(unit)) cell.monA = null;
    }
    unit.cell = null;
  }

  /* ---------- combat via main system ---------- */
  async function portalDuel(atkSide, atkUnit, defSide, defUnit, cellIdx) {
    const dh = DH();
    const cell = PORT.board[cellIdx];
    const locId = (cell.card && cell.card.kind === 'mapa') ? cell.card.id : (LOCS()[0] && LOCS()[0].id);
    const gearAtk = (cell.card && cell.card.kind === 'arma') ? cell.card.id : null;

    const savedG = dh.S.g;
    const savedScr = dh.S.screen;
    const mk = dh.makeUnits;
    const cP = atkSide === 'p' ? atkUnit.cid : defUnit.cid;
    const cA = atkSide === 'a' ? atkUnit.cid : defUnit.cid;
    const uP = mk ? mk('p', [cP], [gearAtk], (dh.S.hero && dh.S.hero.wp) || 'w1', {})[0]
      : { uid: 'p0', side: 'p', cid: cP, gid: gearAtk, e: CARD()[cP].e, max: CARD()[cP].e, m: CARD()[cP].m, pos: 0, alive: true, gearUp: !!gearAtk, moved: false, bf: {} };
    const uA = mk ? mk('a', [cA], [gearAtk], 'w1', {})[0]
      : { uid: 'a0', side: 'a', cid: cA, gid: gearAtk, e: CARD()[cA].e, max: CARD()[cA].e, m: CARD()[cA].m, pos: 1, alive: true, gearUp: !!gearAtk, moved: false, bf: {} };
    if (gearAtk) { uP.gearUp = true; uA.gearUp = true; }

    const loadP = (PORT.loadout[cP] || defaultLoadout(cP)).slice();
    const loadA = (PORT.aiLoadout[cA] || defaultLoadout(cA)).slice();
    const hero = (dh.S.hero && dh.S.hero.av) || 'rafa';
    const wp = (dh.S.hero && dh.S.hero.wp) || 'w1';

    dh.S.g = {
      round: 1, active: 'p', loc: locId, combatDone: false, idle: 0, sel: null, log: [], over: null,
      busy: false, aiRun: false, combat: null, rivalName: 'IA dos Portais',
      units: [uP, uA],
      p: { hero, w: wp, all: loadP.slice(), atk: shuffle(loadP), disc: [], hand: [], locs: [locId], li: 0, mug: [] },
      a: { hero: 'dante', w: 'w1', all: loadA.slice(), atk: shuffle(loadA), disc: [], hand: [], locs: [locId], li: 0, mug: [] },
      st: { p: { won: 0, dmg: 0 }, a: { won: 0, dmg: 0 } },
      diff: 1, portalDuel: true, portalResult: null, nomug: 1,
    };
    if (typeof dh.draw === 'function') { dh.draw('p'); dh.draw('a'); }
    else {
      while (dh.S.g.p.hand.length < 3 && dh.S.g.p.atk.length) dh.S.g.p.hand.push(dh.S.g.p.atk.pop());
      while (dh.S.g.a.hand.length < 3 && dh.S.g.a.atk.length) dh.S.g.a.hand.push(dh.S.g.a.atk.pop());
    }

    PORT.phase = PH.resolve;
    PORT.busy = true;
    PORT.msg = 'Batalha no portal! Escolha as habilidades.';
    p3setActive(false);
    renderPortal();

    try {
      if (typeof dh.need === 'function' && has3()) {
        const mm = dh.MON_MDL || {};
        await dh.need([mm[cP], mm[cA], 'weapons'].filter(Boolean), 8000);
      }
      const A = atkSide === 'p' ? uP : uA;
      const D = atkSide === 'p' ? uA : uP;
      await dh.runCombat(A, D);
    } catch (e) {
      console.warn('portal duel', e);
    }

    const result = dh.S.g && dh.S.g.portalResult;
    const pAlive = dh.S.g && dh.S.g.units ? dh.S.g.units.filter(u => u.side === 'p' && u.alive && u.e > 0).length : 0;
    const winSide = result || (pAlive ? 'p' : 'a');

    dh.S.g = savedG;
    try { if (typeof dh.closeArena === 'function') dh.closeArena(); } catch (e) {}
    dh.S.screen = 'portal';
    document.body.dataset.scr = 'portal';
    portalShow('portal');

    const winner = winSide === 'p' ? (atkSide === 'p' ? atkUnit : defUnit) : (atkSide === 'a' ? atkUnit : defUnit);
    const loser = winSide === 'p' ? (atkSide === 'p' ? defUnit : atkUnit) : (atkSide === 'a' ? defUnit : atkUnit);
    loser.alive = false;
    clearUnitCell(loser);
    if (winSide === 'p') cell.monA = null; else cell.monP = null;
    winner.cell = cellIdx;
    winner.ball = false;
    if (winSide === 'p') cell.monP = winner.cid; else cell.monA = winner.cid;

    if (!cell.capturedBy) {
      cell.capturedBy = winSide;
      PORT.scores[winSide]++;
    } else if (cell.capturedBy !== winSide) {
      PORT.scores[cell.capturedBy] = Math.max(0, PORT.scores[cell.capturedBy] - 1);
      cell.capturedBy = winSide;
      PORT.scores[winSide]++;
    }

    PORT.msg = (CARD()[winner.cid]?.n || 'Monstro') + ' venceu o duelo e capturou o portal!';
    sfx(winSide === 'p' ? 'cheer' : 'deny');
    PORT.busy = false;
    PORT.lastBattle = null;
    p3sync();
    p3setActive(true);
    renderPortal();
    return winSide;
  }

  async function landMonster(side, unit, cellIdx) {
    const cell = PORT.board[cellIdx];
    if (!cell || !cell.card) {
      PORT.msg = 'O monstro não encontrou um portal!';
      return null;
    }
    clearUnitCell(unit);
    unit.cell = cellIdx;
    unit.ball = false;
    if (side === 'p') cell.monP = unit.cid; else cell.monA = unit.cid;

    await p3transform(side, unit, cellIdx);

    const foeSide = side === 'p' ? 'a' : 'p';
    const foe = unitAt(foeSide, cellIdx);
    if (foe) return await portalDuel(side, unit, foeSide, foe, cellIdx);
    PORT.msg = (side === 'p' ? 'Você' : 'A IA') + ' ocupou o portal ' + (cardOf(cell.card)?.n || '') + '.';
    return null;
  }

  function checkPortalOver() {
    const pAlive = living('p').length;
    const aAlive = living('a').length;
    let winner = null;
    if (PORT.scores.p >= 3) winner = 'p';
    else if (PORT.scores.a >= 3) winner = 'a';
    else if (aAlive === 0) winner = 'p';
    else if (pAlive === 0) winner = 'a';
    if (!winner) return false;
    PORT.phase = PH.over;
    PORT.busy = false;
    PORT.msg = winner === 'p' ? 'Vitória! Você dominou o Campo de Portais.' : 'Derrota… a IA capturou o campo.';
    sfx(winner === 'p' ? 'cheer' : 'deny');
    renderPortal();
    return true;
  }

  function afterPlayerThrow() {
    if (PORT.phase === PH.over) return;
    PORT.phase = PH.place;
    PORT.selectedMon = null;
    PORT.selectedCard = null;
    PORT.msg = 'Turno da IA…';
    renderPortal();
    setTimeout(() => aiTurn(), 400);
  }

  async function aiTurn() {
    if (PORT.phase === PH.over || PORT.busy) return;
    PORT.busy = true;
    const empties = PORT.board.map((c, i) => (!c.card ? i : -1)).filter(i => i >= 0);
    if (empties.length && PORT.hand.a.length) {
      let bestIdx = 0, bestScore = -1;
      PORT.hand.a.forEach((ref, hi) => {
        const c = cardOf(ref);
        let sc = 1;
        if (ref.kind === 'arma' && c) sc += (c.fx?.pod || 0) + (c.fx?.atk || 0);
        if (ref.kind === 'mapa' && c) {
          for (const u of living('a')) {
            const cr = CARD()[u.cid];
            if (c.fx?.tribe && cr && c.fx.tribe[0] === cr.tr) sc += 20;
            if (c.fx?.elAtk && cr && (cr.el || []).includes(c.fx.elAtk[0])) sc += 15;
          }
        }
        if (sc > bestScore) { bestScore = sc; bestIdx = hi; }
      });
      const mid = empties.filter(i => [1, 3, 4, 5, 7].includes(i));
      const cell = (mid.length ? mid : empties)[Math.floor(Math.random() * (mid.length || empties.length))];
      placeCard('a', bestIdx, cell);
      PORT.msg = 'A IA colocou um portal.';
      sfx('flip');
      p3sync();
      renderPortal();
      await sleep(600);
    }

    const mons = living('a');
    const targets = PORT.board.map((c, i) => (c.card ? i : -1)).filter(i => i >= 0);
    if (mons.length && targets.length) {
      let unit = mons[0], cellIdx = targets[0], best = -1e9;
      for (const u of mons) {
        for (const ti of targets) {
          const foe = unitAt('p', ti);
          let sc = (CARD()[u.cid]?.pod || 50) + Math.random() * 10;
          if (foe) sc += 20;
          if (!PORT.board[ti].capturedBy) sc += 8;
          if (PORT.board[ti].capturedBy === 'p') sc += 15;
          if (sc > best) { best = sc; unit = u; cellIdx = ti; }
        }
      }
      PORT.msg = 'A IA arremessa ' + (CARD()[unit.cid]?.n || 'um monstro') + '!';
      renderPortal();
      await p3throw(unit, cellIdx, 'a');
      await landMonster('a', unit, cellIdx);
      if (checkPortalOver()) return;
    }

    PORT.busy = false;
    if (PORT.phase === PH.over) return;
    PORT.phase = PH.place;
    PORT.msg = 'Sua vez: coloque uma carta de portal.';
    PORT.selectedMon = null;
    PORT.selectedCard = null;
    p3sync();
    renderPortal();
  }

  /* ---------- 3D arena ---------- */
  function padPos(i) {
    const col = i % 3, row = Math.floor(i / 3);
    return { x: (col - 1) * 2.2, z: (row - 1) * 2.2 };
  }

  function p3dispose() {
    P3.running = false;
    if (P3.ro) { try { P3.ro.disconnect(); } catch (e) {} P3.ro = null; }
    if (P3.view && DH().VIEWS) DH().VIEWS.delete(P3.view);
    if (P3.r && P3.r.domElement && P3.r.domElement.parentNode) P3.r.domElement.parentNode.removeChild(P3.r.domElement);
    P3.host = null; P3.r = null; P3.sc = null; P3.cam = null; P3.view = null;
    P3.pads = []; P3.ball = null; P3.mon = null; P3.sling = null; P3.traj = null;
  }

  async function p3ensure() {
    const host = $('#pfStage');
    if (!host) return false;
    if (!has3()) {
      host.innerHTML = '<div class="pf-no3d">3D indisponível neste dispositivo — o modo segue em tabuleiro simplificado.</div>';
      return false;
    }
    if (P3.host === host && P3.r) return true;
    p3dispose();
    P3.host = host;
    host.innerHTML = '';
    const T = window.THREE;
    const mk = DH().mkRenderer;
    P3.r = mk ? mk() : new T.WebGLRenderer({ antialias: !/Android|iPhone/i.test(navigator.userAgent), alpha: true });
    P3.r.shadowMap.enabled = true;
    P3.r.domElement.className = 'pf-canvas';
    host.appendChild(P3.r.domElement);

    P3.sc = new T.Scene();
    P3.sc.fog = new T.FogExp2(0x050c11, 0.035);
    const hemi = new T.HemisphereLight(0xaaccff, 0x1a1020, 0.75);
    const sun = new T.DirectionalLight(0xfff2d0, 0.95);
    sun.position.set(4, 10, 3);
    sun.castShadow = true;
    sun.shadow.mapSize.set(1024, 1024);
    const fill = new T.DirectionalLight(0x4ff0ff, 0.35);
    fill.position.set(-5, 4, -2);
    P3.sc.add(hemi, sun, fill);
    P3.lights = { sun, fill };

    // floor
    const floor = new T.Mesh(
      new T.CircleGeometry(8.5, 48),
      new T.MeshStandardMaterial({ color: 0x0a1b28, metalness: 0.4, roughness: 0.55, emissive: 0x042030, emissiveIntensity: 0.35 })
    );
    floor.rotation.x = -Math.PI / 2;
    floor.receiveShadow = true;
    P3.sc.add(floor);
    const ring = new T.Mesh(
      new T.RingGeometry(7.6, 8.2, 64),
      new T.MeshBasicMaterial({ color: 0x4ff0ff, transparent: true, opacity: 0.35, side: T.DoubleSide })
    );
    ring.rotation.x = -Math.PI / 2;
    ring.position.y = 0.02;
    P3.sc.add(ring);

    // portal pads
    P3.pads = [];
    for (let i = 0; i < 9; i++) {
      const g = new T.Group();
      const pos = padPos(i);
      g.position.set(pos.x, 0.04, pos.z);
      const plate = new T.Mesh(
        new T.BoxGeometry(1.7, 0.08, 1.7),
        new T.MeshStandardMaterial({ color: 0x123040, metalness: 0.55, roughness: 0.35, emissive: 0x0a2030, emissiveIntensity: 0.4 })
      );
      plate.castShadow = true;
      plate.receiveShadow = true;
      plate.userData.cell = i;
      g.add(plate);
      const edge = new T.Mesh(
        new T.EdgesGeometry(new T.BoxGeometry(1.72, 0.09, 1.72)),
        new T.LineBasicMaterial({ color: 0x4ff0ff, transparent: true, opacity: 0.55 })
      );
      // EdgesGeometry with LineBasic needs LineSegments
      const edges = new T.LineSegments(new T.EdgesGeometry(new T.BoxGeometry(1.72, 0.09, 1.72)), new T.LineBasicMaterial({ color: 0x4ff0ff, transparent: true, opacity: 0.55 }));
      g.add(edges);
      const icon = new T.Mesh(
        new T.SphereGeometry(0.18, 12, 12),
        new T.MeshBasicMaterial({ color: 0x4ff0ff, transparent: true, opacity: 0.15 })
      );
      icon.position.y = 0.25;
      g.add(icon);
      P3.sc.add(g);
      P3.pads.push({ g, plate, icon, edges, i, label: null });
    }

    // slingshot at player edge (near camera / +z)
    const sling = new T.Group();
    sling.position.set(0, 0.2, 5.2);
    const poleL = new T.Mesh(new T.CylinderGeometry(0.06, 0.08, 1.4, 8), new T.MeshStandardMaterial({ color: 0x8a5a2b }));
    const poleR = poleL.clone();
    poleL.position.set(-0.55, 0.7, 0);
    poleR.position.set(0.55, 0.7, 0);
    const band = new T.Mesh(new T.BoxGeometry(1.0, 0.04, 0.04), new T.MeshBasicMaterial({ color: 0x4ff0ff }));
    band.position.set(0, 1.15, 0);
    sling.add(poleL, poleR, band);
    P3.sc.add(sling);
    P3.sling = { g: sling, band };

    // trajectory line
    const trajGeo = new T.BufferGeometry();
    const traj = new T.Line(trajGeo, new T.LineBasicMaterial({ color: 0x4ff0ff, transparent: true, opacity: 0.7 }));
    traj.visible = false;
    P3.sc.add(traj);
    P3.traj = traj;

    P3.cam = new T.PerspectiveCamera(42, 1, 0.1, 80);
    P3.cam.position.set(0, 7.5, 9.5);
    P3.cam.lookAt(0, 0, 0);

    const fit = () => {
      const w = host.clientWidth || 640, h = host.clientHeight || 420;
      P3.r.setSize(w, h, false);
      P3.cam.aspect = w / Math.max(1, h);
      P3.cam.updateProjectionMatrix();
    };
    fit();
    P3.ro = new ResizeObserver(fit);
    P3.ro.observe(host);

    P3.view = {
      frame: (t, dt) => {
        if (!P3.r || !P3.sc) return;
        P3.orbit += (dt || 0.016) * 0.15;
        const o = P3.orbit;
        if (!P3.dragging) {
          P3.cam.position.x = Math.sin(o) * 1.2;
          P3.cam.position.y = 7.2 + Math.sin(o * 0.7) * 0.25;
          P3.cam.lookAt(0, 0.2, 0);
        }
        for (const p of P3.pads) {
          const pulse = 0.35 + Math.sin((t || 0) * 4 + p.i) * 0.12;
          if (p.edges && p.edges.material) p.edges.material.opacity = pulse;
        }
        P3.r.render(P3.sc, P3.cam);
      },
    };
    if (DH().VIEWS) DH().VIEWS.add(P3.view);
    if (typeof DH().kick === 'function') DH().kick();
    P3.running = true;

    // preload team models in background
    try {
      if (typeof DH().need === 'function') {
        const mm = DH().MON_MDL || {};
        const names = [...PORT.team, ...PORT.aiTeam].map(id => mm[id]).filter(Boolean);
        DH().need(names, 12000);
      }
    } catch (e) {}

    bindSlingshot();
    return true;
  }

  function p3setActive(on) {
    if (!P3.view || !DH().VIEWS) return;
    if (on) DH().VIEWS.add(P3.view); else DH().VIEWS.delete(P3.view);
  }

  function p3sync() {
    if (!P3.pads.length) return;
    const T = window.THREE;
    for (const p of P3.pads) {
      const cell = PORT.board[p.i];
      const mat = p.plate.material;
      if (!cell.card) {
        mat.color.set(0x123040);
        mat.emissive.set(0x0a2030);
        p.icon.material.opacity = 0.12;
        p.icon.material.color.set(0x4ff0ff);
      } else if (cell.card.kind === 'arma') {
        mat.color.set(0x3a2a12);
        mat.emissive.set(0x4a3010);
        p.icon.material.opacity = 0.85;
        p.icon.material.color.set(0xffd166);
      } else {
        mat.color.set(0x12322a);
        mat.emissive.set(0x0a3020);
        p.icon.material.opacity = 0.85;
        p.icon.material.color.set(0x7dffa8);
      }
      if (cell.capturedBy === 'p') mat.emissive.set(0x0a4050);
      if (cell.capturedBy === 'a') mat.emissive.set(0x401020);

      // tokens
      ['tokP', 'tokA'].forEach(k => { if (p[k]) { P3.sc.remove(p[k]); p[k] = null; } });
      if (cell.monP) {
        const m = new T.Mesh(new T.SphereGeometry(0.28, 14, 14), new T.MeshStandardMaterial({ color: 0x4ff0ff, emissive: 0x1a6070, metalness: 0.6, roughness: 0.3 }));
        m.position.set(-0.35, 0.45, 0.35);
        p.g.add(m);
        p.tokP = m;
      }
      if (cell.monA) {
        const m = new T.Mesh(new T.SphereGeometry(0.28, 14, 14), new T.MeshStandardMaterial({ color: 0xff5c8a, emissive: 0x501020, metalness: 0.6, roughness: 0.3 }));
        m.position.set(0.35, 0.45, 0.35);
        p.g.add(m);
        p.tokA = m;
      }
    }
  }

  function makeBallMesh(cid, side) {
    const T = window.THREE;
    const col = side === 'p' ? 0x4ff0ff : 0xff5c8a;
    const g = new T.Group();
    const core = new T.Mesh(
      new T.SphereGeometry(0.42, 20, 20),
      new T.MeshStandardMaterial({ color: col, metalness: 0.85, roughness: 0.25, emissive: col, emissiveIntensity: 0.35 })
    );
    core.castShadow = true;
    const ring = new T.Mesh(
      new T.TorusGeometry(0.5, 0.04, 8, 24),
      new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.55 })
    );
    ring.rotation.x = Math.PI / 2;
    g.add(core, ring);
    g.userData.cid = cid;
    return g;
  }

  async function p3throw(unit, cellIdx, side) {
    await p3ensure();
    if (!P3.sc) {
      await sleep(400);
      return;
    }
    const T = window.THREE;
    if (P3.ball) { P3.sc.remove(P3.ball); P3.ball = null; }
    const ball = makeBallMesh(unit.cid, side);
    const start = side === 'p' ? new T.Vector3(0, 1.2, 5.0) : new T.Vector3(0, 1.2, -5.0);
    const pad = padPos(cellIdx);
    const end = new T.Vector3(pad.x, 0.45, pad.z);
    ball.position.copy(start);
    P3.sc.add(ball);
    P3.ball = ball;
    sfx('whoosh');

    const steps = 36;
    for (let i = 0; i <= steps; i++) {
      const t = i / steps;
      const ease = t * t * (3 - 2 * t);
      ball.position.x = start.x + (end.x - start.x) * ease;
      ball.position.z = start.z + (end.z - start.z) * ease;
      // arc + bounce
      const arc = Math.sin(Math.PI * t) * (2.2 + Math.min(2.5, start.distanceTo(end) * 0.25));
      const bounce = t > 0.72 ? Math.abs(Math.sin((t - 0.72) / 0.28 * Math.PI * 2)) * 0.45 * (1 - (t - 0.72) / 0.28) : 0;
      ball.position.y = 0.45 + arc * (t < 0.72 ? 1 : 0) + bounce;
      ball.rotation.x += 0.35;
      ball.rotation.y += 0.25;
      await sleep(22);
    }
    // roll settle
    for (let i = 0; i < 8; i++) {
      ball.rotation.x += 0.2;
      ball.position.y = 0.42;
      await sleep(30);
    }
    sfx('boom');
  }

  async function p3transform(side, unit, cellIdx) {
    await p3ensure();
    if (!P3.sc || !has3()) return;
    const T = window.THREE;
    const pad = padPos(cellIdx);
    sfx('riser');
    // open ball into monster
    if (P3.ball) {
      const ball = P3.ball;
      await sleep(200);
      for (let i = 0; i <= 12; i++) {
        const p = i / 12;
        ball.scale.setScalar(1 + p * 1.4);
        if (ball.children[0] && ball.children[0].material) ball.children[0].material.opacity = 1 - p;
        await sleep(28);
      }
      P3.sc.remove(ball);
      P3.ball = null;
    }

    let monRoot = null;
    try {
      if (typeof DH().mkMonster === 'function' && CARD()[unit.cid]) {
        const md = DH().mkMonster(CARD()[unit.cid], null, side === 'p' ? 1 : -1);
        if (md && md.root) {
          monRoot = md.root;
          monRoot.position.set(pad.x, 0, pad.z);
          monRoot.scale.setScalar(0.01);
          P3.sc.add(monRoot);
          if (md.ctl && md.ctl.once) try { md.ctl.once('win'); } catch (e) {}
        }
      }
    } catch (e) { console.warn('mkMonster portal', e); }

    if (!monRoot) {
      monRoot = new T.Mesh(
        new T.CapsuleGeometry(0.35, 0.9, 6, 10),
        new T.MeshStandardMaterial({ color: side === 'p' ? 0x4ff0ff : 0xff5c8a, emissive: 0x102030, metalness: 0.4, roughness: 0.5 })
      );
      monRoot.position.set(pad.x, 0.7, pad.z);
      monRoot.scale.setScalar(0.01);
      P3.sc.add(monRoot);
    }

    // flash
    const flash = new T.PointLight(side === 'p' ? 0x4ff0ff : 0xff5c8a, 2.5, 6);
    flash.position.set(pad.x, 1.2, pad.z);
    P3.sc.add(flash);
    sfx('roar');
    const tween = DH().tween;
    if (typeof tween === 'function') {
      await tween(520, p => {
        const s = 0.01 + p * 0.99;
        monRoot.scale.setScalar(s * (1 + Math.sin(p * Math.PI) * 0.12));
        flash.intensity = 2.5 * (1 - p);
      });
    } else {
      for (let i = 0; i <= 16; i++) {
        const p = i / 16;
        monRoot.scale.setScalar(0.01 + p * 0.99);
        flash.intensity = 2.5 * (1 - p);
        await sleep(28);
      }
    }
    monRoot.scale.setScalar(1);
    P3.sc.remove(flash);
    // keep brief then remove detailed mon (board uses tokens); store ref to remove later
    setTimeout(() => { try { if (monRoot.parent) monRoot.parent.remove(monRoot); } catch (e) {} p3sync(); }, 1200);
    P3.mon = monRoot;
  }

  function updateTraj(force, dirX, dirZ) {
    if (!P3.traj || !window.THREE) return;
    const T = window.THREE;
    const n = 16;
    const pts = [];
    const start = new T.Vector3(0, 1.2, 5.0);
    const dist = 2 + force * 6.5;
    const end = new T.Vector3(dirX * dist, 0.45, 5.0 - Math.abs(dirZ) * dist - force * 2);
    // aim toward board center-ish
    end.x = dirX * (1.5 + force * 3.2);
    end.z = 5.0 - (2.5 + force * 5.5);
    end.z = Math.max(-3.2, Math.min(3.2, end.z));
    end.x = Math.max(-3.2, Math.min(3.2, end.x));
    for (let i = 0; i <= n; i++) {
      const t = i / n;
      const x = start.x + (end.x - start.x) * t;
      const z = start.z + (end.z - start.z) * t;
      const y = start.y + (end.y - start.y) * t + Math.sin(Math.PI * t) * (1.2 + force * 1.6);
      pts.push(new T.Vector3(x, y, z));
    }
    P3.traj.geometry.setFromPoints(pts);
    P3.traj.visible = force > 0.08;
    return end;
  }

  function nearestPad(x, z) {
    let best = 0, bd = 1e9;
    for (let i = 0; i < 9; i++) {
      if (!PORT.board[i].card) continue;
      const p = padPos(i);
      const d = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z);
      if (d < bd) { bd = d; best = i; }
    }
    return best;
  }

  function bindSlingshot() {
    const stage = $('#pfStage');
    const hint = $('#pfAimTip');
    if (!stage || stage._sling) return;
    stage._sling = true;
    let ox = 0, oy = 0, cx = 0, cy = 0;

    function pt(e) {
      const r = stage.getBoundingClientRect();
      const t = e.touches ? e.touches[0] : e;
      return { x: t.clientX - r.left, y: t.clientY - r.top, r };
    }
    function start(e) {
      if (PORT.busy || PORT.phase !== PH.throw || PORT.selectedMon == null) return;
      e.preventDefault();
      P3.dragging = true;
      const p = pt(e);
      ox = cx = p.x; oy = cy = p.y;
      stage.classList.add('pull');
    }
    function move(e) {
      if (!P3.dragging) return;
      e.preventDefault();
      const p = pt(e);
      cx = p.x; cy = p.y;
      const dx = cx - ox, dy = cy - oy;
      // pull back = positive force when dragging down/toward player
      const force = Math.min(1, Math.hypot(dx, dy) / 140);
      const dirX = Math.max(-1, Math.min(1, dx / 120));
      const dirZ = -1;
      P3.pull = force;
      updateTraj(force, dirX, dirZ);
      if (P3.sling && P3.sling.band) P3.sling.band.position.z = force * 0.8;
      if (hint) hint.textContent = 'Força ' + Math.round(force * 100) + '% · solte para arremessar';
    }
    async function end(e) {
      if (!P3.dragging) return;
      P3.dragging = false;
      stage.classList.remove('pull');
      if (P3.traj) P3.traj.visible = false;
      if (P3.sling && P3.sling.band) P3.sling.band.position.z = 0;
      const dx = cx - ox, dy = cy - oy;
      const force = Math.min(1, Math.hypot(dx, dy) / 140);
      if (force < 0.12) {
        if (hint) hint.textContent = 'Puxe o estilingue para trás e solte';
        return;
      }
      const dirX = Math.max(-1, Math.min(1, dx / 120));
      const endPos = updateTraj(force, dirX, -1) || { x: 0, z: 0 };
      const targets = PORT.board.map((c, i) => (c.card ? i : -1)).filter(i => i >= 0);
      if (!targets.length) { toast('Não há portais no campo.'); return; }
      let cellIdx = nearestPad(endPos.x, endPos.z);
      if (!PORT.board[cellIdx].card) cellIdx = targets[Math.floor(Math.random() * targets.length)];
      // force biases toward farther rows
      if (force > 0.7) {
        const far = targets.filter(i => Math.floor(i / 3) <= 1);
        if (far.length) cellIdx = far[Math.floor(Math.random() * far.length)];
      }
      const unit = PORT.units.p[PORT.selectedMon];
      if (!unit || !unit.alive) return;
      PORT.busy = true;
      if (hint) hint.textContent = 'Arremesso!';
      await p3throw(unit, cellIdx, 'p');
      await landMonster('p', unit, cellIdx);
      if (PORT.phase === PH.over) return;
      PORT.busy = false;
      afterPlayerThrow();
    }
    stage.addEventListener('pointerdown', start);
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', end);
    stage.addEventListener('touchstart', start, { passive: false });
    window.addEventListener('touchmove', move, { passive: false });
    window.addEventListener('touchend', end);
  }

  /* ---------- UI interactions ---------- */
  function onSelectHand(idx) {
    if (PORT.busy || PORT.phase !== PH.place) return;
    PORT.selectedCard = idx;
    PORT.msg = 'Toque numa casa vazia do tabuleiro (ou na placa 3D) para colocar o portal.';
    sfx('click');
    renderPortal();
  }
  async function onSelectCell(idx) {
    if (PORT.busy) return;
    const cell = PORT.board[idx];
    if (PORT.phase === PH.place) {
      if (PORT.selectedCard == null) { toast('Escolha uma carta da mão primeiro.'); sfx('deny'); return; }
      if (cell.card) { toast('Essa casa já tem um portal.'); sfx('deny'); return; }
      if (!placeCard('p', PORT.selectedCard, idx)) { sfx('deny'); return; }
      PORT.selectedCard = null;
      PORT.phase = PH.throw;
      PORT.msg = 'Escolha um monstro e puxe o estilingue para arremessar.';
      sfx('flip');
      p3sync();
      renderPortal();
      return;
    }
    if (PORT.phase === PH.throw) {
      if (!cell.card) { toast('Só é possível cair em um portal.'); sfx('deny'); return; }
      if (PORT.selectedMon == null) { toast('Escolha um monstro na bancada.'); sfx('deny'); return; }
      const unit = PORT.units.p[PORT.selectedMon];
      if (!unit || !unit.alive) return;
      PORT.busy = true;
      await p3throw(unit, idx, 'p');
      await landMonster('p', unit, idx);
      if (PORT.phase === PH.over) return;
      PORT.busy = false;
      afterPlayerThrow();
    }
  }
  function onSelectMon(idx) {
    if (PORT.busy || PORT.phase !== PH.throw) return;
    const unit = PORT.units.p[idx];
    if (!unit || !unit.alive) return;
    PORT.selectedMon = idx;
    PORT.msg = 'Puxe o estilingue na borda da arena (arraste para trás) ou toque num portal.';
    sfx('click');
    renderPortal();
  }

  function monChip(cid, side, idx, selected) {
    const c = CARD()[cid];
    if (!c) return '';
    const dead = side === 'pick' || side === 'skills' ? false : !PORT.units[side]?.[idx]?.alive;
    const clickable = side === 'pick' || side === 'skills' || (side === 'p' && PORT.phase === PH.throw && !dead);
    const els = (c.el || []).map(e => `<i style="--ec:${EL()[e]?.c || '#fff'}" title="${EL()[e]?.n || e}"></i>`).join('');
    const attrs = clickable
      ? `data-a="pfmon" data-v="${side === 'pick' || side === 'skills' ? cid : idx}"`
      : 'disabled';
    return `<button type="button" class="pf-mon ${selected ? 'on' : ''} ${dead ? 'dead' : ''}" ${attrs}>
      <span class="pf-pic"><img src="${kSrc(cid)}" alt="" loading="lazy" onerror="this.src='${pSrc(cid)}'"></span>
      <span class="pf-mn">${esc(c.n)}</span>
      <span class="pf-ms">Pod ${c.pod} · ${esc(TR()[c.tr]?.n || '')}</span>
      <span class="pf-els">${els}</span>
    </button>`;
  }

  function handHTML(side) {
    return PORT.hand[side].map((ref, i) => {
      const c = cardOf(ref);
      const on = side === 'p' && PORT.selectedCard === i;
      return `<button type="button" class="pf-card ${ref.kind} ${on ? 'on' : ''}" data-a="pfhand" data-v="${i}" ${side !== 'p' || PORT.phase !== PH.place ? 'disabled' : ''}>
        <em>${ref.kind === 'arma' ? 'ARMA' : 'MAPA'}</em>
        <b>${esc(c?.n || '?')}</b>
        <small>${esc(describePortalCard(ref))}</small>
      </button>`;
    }).join('');
  }

  function boardHTML() {
    return PORT.board.map((cell, i) => {
      const c = cell.card ? cardOf(cell.card) : null;
      const cap = cell.capturedBy;
      return `<button type="button" class="pf-cell ${cell.card ? 'has' : 'empty'} ${cap ? 'cap-' + cap : ''}" data-a="pfcell" data-v="${i}">
        ${c ? `<span class="pf-kind">${cell.card.kind === 'arma' ? '⚔' : '🗺'}</span><b>${esc(c.n)}</b><small>${esc(describePortalCard(cell.card))}</small>` : '<span class="pf-ph">Portal vazio</span>'}
        <span class="pf-toks">
          ${cell.monP ? `<img class="tok p" src="${kSrc(cell.monP)}" alt="">` : ''}
          ${cell.monA ? `<img class="tok a" src="${kSrc(cell.monA)}" alt="">` : ''}
        </span>
        ${cap ? `<i class="pf-flag ${cap}"></i>` : ''}
      </button>`;
    }).join('');
  }

  function skillsHTML() {
    const cid = PORT.skillCid || PORT.team[0];
    const list = PORT.loadout[cid] || [];
    const atqs = ATQ();
    return `<div class="pf-skills">
      <div class="bhead"><h2>Habilidades do time</h2><button class="btn" data-a="pfbackpick">Voltar</button><button class="btn" data-a="menu">Menu</button></div>
      <p class="pf-lead">Escolha até 10 ataques (máx. 18 PC) para cada criatura. Na batalha do portal você usa a mesma mão de habilidades do duelo principal — inclusive Supremo (transformação reforçada com carga).</p>
      <div class="pf-skill-tabs">${PORT.team.map(id => `<button class="chip ${id === cid ? 'on' : ''}" data-a="pfsktab" data-v="${id}">${esc(CARD()[id]?.n || id)}</button>`).join('')}</div>
      <div class="pf-sel">Selecionadas: <b>${list.length}/10</b> · PC <b>${bpOf(list)}/18</b></div>
      <div class="pf-skill-list">${list.map(id => {
        const a = CARD()[id];
        return `<button class="pf-skill on" data-a="pfsk" data-v="${id}"><b>${esc(a?.n || id)}</b><small>${a?.bp || 0} PC</small></button>`;
      }).join('') || '<span class="mut">Nenhuma ainda</span>'}</div>
      <h3>Biblioteca de ataques</h3>
      <div class="pf-skill-lib">${atqs.map(a => {
        const n = list.filter(x => x === a.id).length;
        return `<button class="pf-skill ${n ? 'in' : ''}" data-a="pfsk" data-v="${a.id}"><b>${esc(a.n)}</b><small>${a.bp} PC · ${n}/2</small></button>`;
      }).join('')}</div>
      <div class="pf-actions"><button class="btn pri big" data-a="pfstart">Entrar no campo</button></div>
    </div>`;
  }

  function renderPortal() {
    const root = $('#pfRoot');
    if (!root) return;
    if (PORT.phase === PH.pick) {
      root.innerHTML = `
        <div class="pf-pick">
          <div class="bhead"><h2>Campo de Portais</h2><button class="btn" data-a="menu">Menu</button></div>
          <p class="pf-lead">Monte um time de <b>3 criaturas</b>. Depois configure as habilidades e dispute na arena 3D — capture <b>3 portais</b> ou derrote o time rival.</p>
          <div class="pf-sel">Selecionadas: <b>${PORT.team.length}/3</b></div>
          <div class="pf-grid pick">${CRI().map(c => monChip(c.id, 'pick', 0, PORT.team.includes(c.id))).join('')}</div>
          <div class="pf-actions"><button class="btn pri big" data-a="pfskills" ${PORT.team.length === 3 ? '' : 'disabled'}>Montar habilidades</button></div>
        </div>`;
      return;
    }
    if (PORT.phase === PH.skills) {
      root.innerHTML = skillsHTML();
      return;
    }

    root.innerHTML = `
      <div class="pf-play">
        <div class="bhead">
          <h2>Campo de Portais</h2>
          <div class="pf-score"><span class="p">Você ${PORT.scores.p}</span><span class="vs">×</span><span class="a">IA ${PORT.scores.a}</span></div>
          <button class="btn" data-a="pfquit">Sair</button>
        </div>
        <p class="pf-msg" id="pfMsg">${esc(PORT.msg)}</p>
        <div class="pf-stage3">
          <div class="pf-side a">
            <h3>IA</h3>
            <div class="pf-bench">${PORT.units.a.map((u, i) => monChip(u.cid, 'a', i, false)).join('')}</div>
            <div class="pf-hand ai">${handHTML('a')}</div>
          </div>
          <div class="pf-mid">
            <div class="pf-stage" id="pfStage"></div>
            <div class="pf-board pf-board-mini" id="pfBoard">${boardHTML()}</div>
            <div class="pf-aim ${PORT.phase === PH.throw ? 'show' : ''}" id="pfAim">
              <span id="pfAimTip">Puxe o estilingue na arena 3D (arraste para trás) e solte</span>
            </div>
          </div>
          <div class="pf-side p">
            <h3>Você</h3>
            <div class="pf-bench">${PORT.units.p.map((u, i) => monChip(u.cid, 'p', i, PORT.selectedMon === i)).join('')}</div>
            <div class="pf-hand">${handHTML('p')}</div>
          </div>
        </div>
        ${PORT.phase === PH.over ? `<div class="pf-over"><h3>${PORT.scores.p >= 3 || living('a').length === 0 ? 'Vitória!' : 'Derrota'}</h3><p>${esc(PORT.msg)}</p><div class="row"><button class="btn pri" data-a="portal">Jogar de novo</button><button class="btn" data-a="menu">Menu</button></div></div>` : ''}
      </div>`;

    // restore 3D if in play phases
    if (PORT.phase === PH.place || PORT.phase === PH.throw || PORT.phase === PH.resolve) {
      p3ensure().then(() => { p3sync(); p3setActive(true); });
    }
  }

  function handleAction(a, v) {
    if (a === 'portal') { openPortalMode(); return true; }
    if (a === 'pfskills') { goSkills(); return true; }
    if (a === 'pfbackpick') { PORT.phase = PH.pick; PORT.msg = 'Escolha 3 criaturas para o seu time.'; renderPortal(); return true; }
    if (a === 'pfsktab') { PORT.skillCid = v; renderPortal(); sfx('click'); return true; }
    if (a === 'pfsk') { toggleSkill(PORT.skillCid || PORT.team[0], v); return true; }
    if (a === 'pfstart') { startPortalMatch(); return true; }
    if (a === 'pfquit') {
      const m = $('#modal');
      if (!m) { portalShow('menu'); return true; }
      m.hidden = false;
      m.innerHTML = `<div class="box"><h2>Sair do Campo de Portais?</h2><p>A partida atual será perdida.</p><div class="row"><button class="btn pri" data-a="menu">Sair para o menu</button><button class="btn" data-a="close">Continuar</button></div></div>`;
      return true;
    }
    if (a === 'pfhand') { onSelectHand(+v); return true; }
    if (a === 'pfcell') { onSelectCell(+v); return true; }
    if (a === 'pfmon') {
      if (PORT.phase === PH.pick) togglePick(v);
      else if (PORT.phase === PH.skills) { PORT.skillCid = v; renderPortal(); sfx('click'); }
      else if (PORT.phase === PH.throw) onSelectMon(+v);
      return true;
    }
    return false;
  }

  document.addEventListener('click', e => {
    const b = e.target.closest('[data-a]');
    if (!b || b.disabled) return;
    const a = b.dataset.a;
    if (!a || (a !== 'portal' && !a.startsWith('pf'))) return;
    if (handleAction(a, b.dataset.v)) {
      if (a.startsWith('pf')) e.stopImmediatePropagation();
    }
  }, true);

  function patchGame() {
    const dh = DH();
    if (!dh.show || dh._portalPatched) return;
    const origShow = dh.show;
    dh.show = function (scr) {
      if (scr === 'portal') { portalShow('portal'); return; }
      p3dispose();
      const p = $('#s-portal');
      if (p) p.hidden = true;
      return origShow.apply(this, arguments);
    };
    dh.openPortalMode = openPortalMode;
    dh.PORT = PORT;
    dh._portalPatched = true;
  }
  function waitBoot() {
    if (window.__DH && window.__DH.show) { patchGame(); return; }
    setTimeout(waitBoot, 50);
  }
  waitBoot();
  window.__PORTAL = { open: openPortalMode, render: renderPortal, PORT, handleAction, P3 };
})();
