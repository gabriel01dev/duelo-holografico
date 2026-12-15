/* Modo História v39 — Capítulo 1: A Floresta do Guardião.
   Mundo aberto em grade (andar, falar, mato alto, loja, baús), treinadores com linha de visão
   e duelos no Campo de Portais (window.__PORTAL.custom). Progresso salvo no aparelho. */
(function () {
  'use strict';

  /* ============ utilidades ============ */
  const DH = () => window.__DH || {};
  const PT = () => window.__PORTAL || {};
  const $ = s => document.querySelector(s);
  const EN = () => window.DH_LANG === 'en';
  const L = (pt, en) => (EN() && en != null ? en : pt);
  const esc = t => String(t == null ? '' : t).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
  const CARD = () => DH().CARD || {};
  const wait = ms => new Promise(r => setTimeout(r, ms));
  const src = p => (window.DH_SRC ? window.DH_SRC(p) : p);
  const kSrc = id => src('art/k/' + id + '.webp');
  const pSrc = id => src('p/' + id + '.webp');
  const dSrc = id => src('art/d_' + id + '.webp');
  const rnd = a => a[Math.floor(Math.random() * a.length)];
  function sfx(k) { try { if (DH().sfx) DH().sfx(k); } catch (e) {} }
  const cn = id => (CARD()[id] ? CARD()[id].n : id);
  const ELC = { fogo: '#ff5a36', agua: '#3b9dff', ar: '#d8f6ff', terra: '#d0954f' };
  const ELN = { fogo: ['Fogo', 'Fire'], agua: ['Água', 'Water'], ar: ['Ar', 'Air'], terra: ['Terra', 'Earth'] };
  const elN = e => L(...(ELN[e] || [e, e]));

  /* ============ mapa (x: oeste→leste, y: norte→sul) ============ */
  const MW = 30, MH = 50;
  const G = [];
  for (let y = 0; y < MH; y++) G.push(Array(MW).fill('T'));
  const rect = (x0, y0, x1, y1, ch) => { for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) if (G[y] && G[y][x] != null) G[y][x] = ch; };
  const put = (x, y, ch) => { if (G[y] && G[y][x] != null) G[y][x] = ch; };
  // clareira do guardião
  rect(5, 1, 24, 10, '.');
  rect(6, 2, 23, 9, '.');
  // trilha da floresta: áreas abertas
  rect(12, 11, 18, 16, '.');
  rect(17, 13, 27, 24, '.');
  rect(5, 20, 23, 24, '.');
  rect(2, 21, 13, 32, '.');
  rect(13, 29, 16, 33, '.');
  // mato alto
  rect(2, 24, 5, 31, '"');
  rect(8, 25, 12, 28, '"');
  rect(9, 20, 13, 21, '"');
  rect(22, 16, 26, 23, '"');
  rect(17, 17, 19, 20, '"');
  rect(7, 6, 10, 8, '"');
  rect(19, 6, 22, 8, '"');
  // caminho
  rect(14, 29, 15, 33, ','); rect(6, 29, 15, 30, ','); rect(6, 22, 7, 30, ',');
  rect(6, 22, 21, 23, ','); rect(20, 14, 21, 23, ','); rect(14, 14, 21, 15, ',');
  rect(14, 4, 15, 15, ',');
  // lago e enfeites da floresta
  rect(9, 31, 12, 32, 'W');
  for (const [x, y] of [[10, 25], [3, 22], [24, 13], [17, 13], [25, 21], [11, 21]]) put(x, y, 'T');
  for (const [x, y] of [[12, 24], [23, 24], [26, 14], [6, 3], [23, 3], [6, 9], [23, 9], [16, 12]]) put(x, y, 'r');
  for (const [x, y] of [[9, 4], [10, 3], [19, 3], [20, 4], [12, 8], [17, 8], [4, 21], [18, 21], [26, 18]]) put(x, y, 'f');
  put(3, 21, 'c'); put(26, 13, 'c'); put(12, 2, 'c');
  put(16, 31, 'S'); put(16, 10, 'S');
  // saída norte bloqueada (capítulo 2)
  rect(14, 0, 15, 0, 'X'); rect(14, 1, 15, 3, ',');
  // vila raiz
  rect(1, 34, 28, 49, 'F');
  rect(2, 35, 27, 48, '.');
  rect(14, 34, 15, 34, ',');
  rect(14, 35, 15, 47, ',');
  rect(4, 41, 8, 43, 'H'); put(6, 44, 'D');          // casa do jogador (porta em 6,44)
  rect(18, 36, 24, 38, 'H'); put(21, 39, 'D');       // casa do Mestre Oren
  rect(20, 43, 24, 45, 'H'); put(22, 46, 'D');       // loja
  rect(16, 40, 21, 40, ','); rect(6, 45, 6, 47, ','); rect(6, 47, 22, 47, ','); put(22, 47, ',');
  rect(3, 36, 7, 38, 'W');
  for (const [x, y] of [[9, 36], [10, 37], [25, 40], [26, 41], [3, 47], [11, 43], [17, 45], [26, 47], [9, 39]]) put(x, y, 'f');
  put(12, 35, 'S'); put(19, 47, 'S');
  const HOUSES = [
    { id: 'home', x0: 4, y0: 41, x1: 8, y1: 43, door: [6, 44], wall: '#f1e3c6', roof: '#d0533a', h: 1.9 },
    { id: 'lab', x0: 18, y0: 36, x1: 24, y1: 38, door: [21, 39], wall: '#dfe8f2', roof: '#3a7bd5', h: 2.3, lab: 1 },
    { id: 'shop', x0: 20, y0: 43, x1: 24, y1: 45, door: [22, 46], wall: '#f6efe0', roof: '#2f9e6a', h: 2.0, shop: 1 },
  ];
  const SIGNS = {
    '12,35': ['Vila Raiz — onde toda jornada começa.', 'Root Village — where every journey begins.'],
    '19,47': ['Loja da Vila: esferas, tônicos e cartas.', 'Village Shop: spheres, tonics and cards.'],
    '16,31': ['↑ Trilha da Floresta · Clareira do Guardião. Cuidado com o mato alto!', '↑ Forest Trail · Guardian\'s Clearing. Beware of tall grass!'],
    '16,10': ['Clareira do Guardião. Só desafie Bran com uma equipe preparada.', 'Guardian\'s Clearing. Only challenge Bran with a ready team.'],
  };
  const tile = (x, y) => (G[y] && G[y][x]) || 'T';
  const SOLID = new Set(['T', 'W', 'F', 'r', 'H', 'S', 'c', 'X']);
  const region = y => (y >= 34 ? 'vila' : y <= 10 ? 'clareira' : 'trilha');
  const REG = { vila: ['Vila Raiz', 'Root Village'], trilha: ['Trilha da Floresta', 'Forest Trail'], clareira: ['Clareira do Guardião', 'Guardian\'s Clearing'] };

  /* ============ dados ============ */
  const STARTERS = ['c1', 'c12', 'c13'];
  const RIVAL_PICK = { c1: 'c12', c12: 'c13', c13: 'c1' };
  const WILD = [['c2', 3], ['c3', 3], ['c9', 2], ['c7', 2], ['c14', 2], ['c15', 1]];
  const WILD_CLEAR = [['c11', 2], ['c10', 2], ['c16', 1]];
  const ITEMS = {
    sphere: { n: ['Esfera Vazia', 'Empty Sphere'], d: ['Captura uma criatura selvagem vencida.', 'Captures a defeated wild creature.'], price: 100, ic: '◓' },
    tonic: { n: ['Tônico de Poder', 'Power Tonic'], d: ['+40 de Poder para a equipe no próximo duelo.', '+40 Power for your team in the next duel.'], price: 150, ic: '⚗' },
    gate: { n: ['Carta de Portal', 'Portal Card'], d: ['Libera uma carta de portal nova.', 'Unlocks a new portal card.'], price: 200, ic: '⬡' },
    hab: { n: ['Carta de Habilidade', 'Ability Card'], d: ['Libera uma habilidade nova.', 'Unlocks a new ability.'], price: 250, ic: '✦' },
  };
  // criaturas à venda: o estoque cresce conforme a história avança
  const SHOP_MON = [
    { id: 'c5', need: null }, { id: 'c8', need: null },
    { id: 'c6', need: 'lyra' }, { id: 'starters', need: 'lyra' },
    { id: 'c4', need: 'bran' }, { id: 'c16', need: 'bran' },
  ];
  const BALL_SHOP = [['ouro', 300], ['arco', 450], ['galaxia', 600]];
  function monPrice(id) { const P = PT(), g = P.gPow ? P.gPow(id) : 450; return Math.max(350, Math.min(900, Math.round(g * 1.25 / 50) * 50)); }
  function shopMons() {
    const out = [];
    for (const m of SHOP_MON) {
      if (m.need && !ST.beaten[m.need]) continue;
      if (m.id === 'starters') { for (const id of STARTERS) if (!out.includes(id)) out.push(id); }
      else if (!out.includes(m.id)) out.push(m.id);
    }
    return out;
  }
  const NPC0 = [
    { id: 'oren', name: ['Mestre Oren', 'Master Oren'], x: 20, y: 41, f: 'up', av: 'dante', role: 'mentor' },
    { id: 'zeca', name: ['Zeca', 'Zeca'], x: 13, y: 35, f: 'right', av: 'kael', role: 'guard' },
    { id: 'lia', name: ['Dona Lia', 'Mrs. Lia'], x: 9, y: 46, f: 'down', av: 'iara', talk: [['Dizem que a Fenda no céu cresce um pouco a cada noite…', 'They say the Rift in the sky grows a little every night…'], ['Se cansar, descanse em casa. Lá você também salva o progresso.', 'If you get tired, rest at home. You can save there too.']] },
    { id: 'nico', name: ['Nico', 'Nico'], x: 25, y: 39, f: 'left', av: 'yumi', talk: [['No mato alto aparecem criaturas selvagens! Vença e use uma Esfera Vazia para capturar.', 'Wild creatures hide in tall grass! Win and use an Empty Sphere to catch one.']] },
    { id: 'teo', name: ['Guarda Téo', 'Ranger Téo'], x: 17, y: 30, f: 'left', av: 'dante', talk: [['Os treinadores da trilha desafiam quem passa na frente deles.', 'Trail trainers challenge anyone who walks in front of them.'], ['Arremesso Forte dá Poder extra; a curva desvia das criaturas no caminho.', 'Power shots add Power; curve shots dodge creatures in the way.']] },
    { id: 'pi', name: ['Pi', 'Pi'], x: 7, y: 26, f: 'down', av: 'kael', trainer: 1, range: 4, team: ['c9'], extra: 0, coins: 120,
      pre: [['Ei! Seus olhos cruzaram os meus. Duelo!', 'Hey! Our eyes met. Duel!']], post: [['Perdi… Seus arremessos são bons.', 'I lost… Nice throws.']] },
    { id: 'tito', name: ['Tito', 'Tito'], x: 14, y: 23, f: 'left', av: 'rafa', trainer: 1, range: 4, team: ['c3', 'c14'], extra: 20, coins: 150,
      pre: [['Eu treino aqui todo dia. Mostre o que sabe!', 'I train here every day. Show me what you\'ve got!']], post: [['Uau. Vou precisar de cartas melhores.', 'Wow. I need better cards.']] },
    { id: 'mara', name: ['Mara', 'Mara'], x: 21, y: 18, f: 'down', av: 'iara', trainer: 1, range: 4, team: ['c11', 'c7', 'c15'], extra: 30, coins: 200,
      pre: [['A clareira fica logo ali. Antes, passe por mim!', 'The clearing is just ahead. Get past me first!']], post: [['Você está pronto para o guardião… talvez.', 'You might be ready for the guardian… maybe.']] },
    { id: 'lyra', rival: 1, x: 14, y: 13, f: 'down', av: 'yumi', trainer: 1, range: 3, extra: 40, coins: 300 },
    { id: 'bran', boss: 1, x: 14, y: 4, f: 'down', av: 'rafa', trainer: 1, range: 2, extra: 60, coins: 500 },
  ];

  /* ============ salvamento ============ */
  const SKEY = 'dh-story-v1';
  function freshSave() {
    return { v: 1, started: false, av: null, x: 6, y: 45, f: 'down', coins: 300, team: [], box: [], items: { sphere: 0, tonic: 0 },
      gates: ['l1', 'l2', 'l3', 'l4'], habs: ['a16', 'a15', 'a6'], dG: ['l1', 'l2', 'l3'], dH: ['a16', 'a15', 'a6'],
      beaten: {}, chests: {}, badge: 0, tonicOn: false, wins: 0, caught: 0, done: false };
  }
  let ST = freshSave();
  function load() {
    try { const s = JSON.parse(localStorage.getItem(SKEY) || 'null'); if (s && s.v === 1) ST = Object.assign(freshSave(), s); } catch (e) {}
  }
  function save(quiet) {
    try { localStorage.setItem(SKEY, JSON.stringify(ST)); } catch (e) {}
    if (!quiet) toast(L('Progresso salvo.', 'Progress saved.'));
  }
  load();

  /* ============ estado da cena ============ */
  const W3 = { on: false, r: null, sc: null, cam: null, host: null, ro: null, view: null, t: 0, tex: [], geo: [],
    pl: null, fol: null, npcs: [], water: null, sun: null, camP: null, camL: null, keys: {}, held: null, busy: false,
    move: null, lastReg: '', bubble: null, grass: null };
  const tw = (x, y) => ({ x: x - MW / 2 + 0.5, z: y - MH / 2 + 0.5 });
  const DIRS = { up: [0, -1], down: [0, 1], left: [-1, 0], right: [1, 0] };
  const ROT = { down: 0, up: Math.PI, left: -Math.PI / 2, right: Math.PI / 2 };
  const npcAt = (x, y) => W3.npcs.find(n => !n.gone && n.x === x && n.y === y);
  const walkable = (x, y) => !SOLID.has(tile(x, y)) && !npcAt(x, y) && x >= 0 && y >= 0 && x < MW && y < MH;

  /* ============ abrir / fechar ============ */
  function openStory() {
    try { if (DH().closeModal) DH().closeModal(); } catch (e) {}
    injectCSS();
    if (DH().show) DH().show('story'); else showScreen();
  }
  function showScreen() {
    for (const el of document.querySelectorAll('section.screen')) el.hidden = el.id !== 's-story';
    try { document.body.dataset.scr = 'story'; if (DH().S) DH().S.screen = 'story'; } catch (e) {}
    renderStory();
  }
  function renderStory() {
    injectCSS();
    const root = $('#stRoot'); if (!root) return;
    document.body.classList.add('st-live');
    if (!$('#stWorld')) {
      root.innerHTML = '';
      if (!ST.started || !ST.av) return renderTitle();
      buildDOM(root);
      build().catch(e => { console.warn('story', e); });
    } else resume();
  }
  function renderTitle() {
    const root = $('#stRoot');
    const avs = DH().AVS || [];
    const cur = ST.av || (DH().S && DH().S.hero && DH().S.hero.av) || 'rafa';
    const has = ST.started;
    root.innerHTML = `<div class="st-title">
      <div class="st-tbg"></div>
      <div class="st-tbox">
        <small>${L('MODO HISTÓRIA', 'STORY MODE')}</small>
        <h1>${L('Capítulo 1', 'Chapter 1')}<b>${L('A Floresta do Guardião', 'The Guardian\'s Forest')}</b></h1>
        <p>${L('Uma fenda se abriu no céu e espalhou criaturas holográficas pelas regiões. Escolha quem vai viver essa jornada.', 'A rift opened in the sky and scattered holographic creatures across the land. Choose who will live this journey.')}</p>
        <div class="st-avs">${avs.map(a => `<button class="st-av ${a.id === cur ? 'on' : ''}" data-sa="av" data-v="${a.id}"><img src="${dSrc(a.id)}" alt=""><b>${esc(a.n.split(' ')[0])}</b></button>`).join('')}</div>
        <div class="st-trow">
          <button class="btn pri big" data-sa="newgame">${has ? L('Novo jogo', 'New game') : L('Começar', 'Start')}</button>
          <button class="btn" data-a="menu">Menu</button>
        </div>
      </div></div>`;
    W3.pickAv = cur;
  }

  function buildDOM(root) {
    root.innerHTML = `<div class="st-world" id="stWorld">
      <div class="st-stage" id="stStage"></div>
      <div class="st-fade" id="stFade"></div>
      <div class="st-top">
        <div class="st-reg" id="stReg"></div>
        <div class="st-coins" id="stCoins"></div>
        <button class="st-mbtn" data-sa="menu" aria-label="Menu">☰</button>
      </div>
      <div class="st-toast" id="stToast" hidden></div>
      <div class="st-pad" id="stPad">
        <button data-dir="up" aria-label="up">▲</button><button data-dir="left" aria-label="left">◀</button><button data-dir="right" aria-label="right">▶</button><button data-dir="down" aria-label="down">▼</button>
      </div>
      <div class="st-ab"><button class="st-b" data-key="b">B</button><button class="st-a" data-key="a">A</button></div>
      <div class="st-dlg" id="stDlg" hidden></div>
      <div class="st-panel" id="stPanel" hidden></div>
      <div class="st-load" id="stLoad">${L('Carregando o mundo…', 'Loading the world…')}</div>
    </div>`;
    const pad = $('#stPad');
    const down = e => { const b = e.target.closest('[data-dir]'); if (!b) return; e.preventDefault(); W3.held = b.dataset.dir; b.classList.add('on'); };
    const up = e => { W3.held = null; for (const b of pad.querySelectorAll('.on')) b.classList.remove('on'); };
    pad.addEventListener('pointerdown', down);
    pad.addEventListener('pointerover', e => { if (e.buttons) down(e); });
    pad.addEventListener('pointerup', up); pad.addEventListener('pointerleave', up); pad.addEventListener('pointercancel', up);
    root.querySelector('.st-ab').addEventListener('pointerdown', e => { const b = e.target.closest('[data-key]'); if (!b) return; e.preventDefault(); press(b.dataset.key); });
    hud();
  }

  /* ============ texturas ============ */
  function canvasTex(w, h, draw) {
    const T = window.THREE, cv = document.createElement('canvas'); cv.width = w; cv.height = h;
    draw(cv.getContext('2d'), w, h);
    const t = new T.CanvasTexture(cv); t.anisotropy = 4; W3.tex.push(t); return t;
  }
  function hash(x, y) { const s = Math.sin(x * 127.1 + y * 311.7) * 43758.5453; return s - Math.floor(s); }
  function groundTex() {
    const P = 32;
    return canvasTex(MW * P, MH * P, (x) => {
      for (let y = 0; y < MH; y++) for (let X = 0; X < MW; X++) {
        const t = tile(X, y), h = hash(X, y);
        let c = '#62a548';
        if (t === ',' || t === 'D') c = '#c9a46a';
        else if (t === 'T') c = '#3f7432';
        else if (t === '"') c = '#4c8f3a';
        else if (t === 'W') c = '#3f8fd0';
        else if (t === 'H') c = '#8a7c66';
        else if (t === 'F' && y >= 34) c = '#62a548';
        else if (region(y) === 'clareira' && t === '.') c = '#6fb054';
        x.fillStyle = c; x.fillRect(X * P, y * P, P, P);
        if (t === '.' || t === 'f' || t === '"' || t === 'F' || t === 'c' || t === 'S' || t === 'r') {
          x.fillStyle = h > 0.5 ? 'rgba(255,255,255,.07)' : 'rgba(0,0,0,.05)';
          if ((X + y) % 2 === 0) x.fillRect(X * P, y * P, P, P);
          for (let i = 0; i < 4; i++) { const a = hash(X + i * 7, y + i * 3); x.fillStyle = 'rgba(40,90,30,.35)'; x.fillRect(X * P + a * 28, y * P + hash(y + i, X) * 28, 2, 4); }
        }
        if (t === ',' || t === 'D') {
          for (let i = 0; i < 5; i++) { const a = hash(X * 3 + i, y * 5 + i); x.fillStyle = i % 2 ? 'rgba(120,90,50,.35)' : 'rgba(255,240,200,.35)'; x.beginPath(); x.arc(X * P + a * P, y * P + hash(y + i * 9, X) * P, 1.6, 0, 7); x.fill(); }
        }
      }
      // bordas suaves do caminho
      x.globalCompositeOperation = 'source-over';
    });
  }
  function signTex(text, bg, fg) {
    return canvasTex(256, 96, (x, w, h) => {
      x.fillStyle = bg; x.fillRect(0, 0, w, h);
      x.strokeStyle = 'rgba(0,0,0,.35)'; x.lineWidth = 8; x.strokeRect(4, 4, w - 8, h - 8);
      x.fillStyle = fg; x.font = "700 52px 'Chakra Petch',sans-serif"; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText(text, w / 2, h / 2 + 2);
    });
  }
  function bubbleTex() {
    return canvasTex(128, 128, (x) => {
      x.fillStyle = '#fff'; x.strokeStyle = '#1b2340'; x.lineWidth = 8;
      x.beginPath(); x.moveTo(24, 16); x.lineTo(104, 16); x.quadraticCurveTo(116, 16, 116, 28); x.lineTo(116, 84); x.quadraticCurveTo(116, 96, 104, 96); x.lineTo(74, 96); x.lineTo(64, 118); x.lineTo(54, 96); x.lineTo(24, 96); x.quadraticCurveTo(12, 96, 12, 84); x.lineTo(12, 28); x.quadraticCurveTo(12, 16, 24, 16); x.fill(); x.stroke();
      x.fillStyle = '#ff3b5c'; x.font = "900 76px 'Chakra Petch',sans-serif"; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('!', 64, 58);
    });
  }

  /* ============ construção da cena ============ */
  function avFor(pref, used) {
    const ids = (DH().AVS || []).map(a => a.id);
    if (ids.includes(pref) && !used.has(pref)) return pref;
    return ids.find(i => !used.has(i)) || pref;
  }
  function avName(id) { const a = (DH().AVS || []).find(x => x.id === id); return a ? a.n.split(' ')[0] : id; }
  function cast() {
    // rival e guardião usam o próprio avatar quando o jogador não é ele
    const used = new Set([ST.av]);
    const r = avFor('yumi', used); used.add(r);
    const b = avFor('rafa', used); used.add(b);
    const others = (DH().AVS || []).map(a => a.id).filter(i => i !== ST.av);
    const out = {};
    for (const n of NPC0) {
      if (n.rival) out[n.id] = r;
      else if (n.boss) out[n.id] = b;
      else out[n.id] = others.includes(n.av) ? n.av : others[(n.id.charCodeAt(0) + n.id.length) % Math.max(1, others.length)] || n.av;
    }
    return out;
  }
  function npcName(n) {
    if (n.rival) return avName(W3.cast.lyra);
    if (n.boss) return avName(W3.cast.bran);
    return L(...n.name);
  }

  async function build() {
    const dh = DH(), T = window.THREE;
    if (!(dh.HAS3 && dh.HAS3() && T)) { $('#stLoad').textContent = L('O Modo História precisa de gráficos 3D (WebGL).', 'Story Mode needs 3D graphics (WebGL).'); return; }
    W3.cast = cast();
    const hm = dh.HERO_MDL || {}, mm = dh.MON_MDL || {};
    try { await dh.need([hm[ST.av], ...Object.values(W3.cast).map(a => hm[a]), ST.team[0] && mm[ST.team[0]]].filter(Boolean), 12000); } catch (e) {}
    const host = $('#stStage'); if (!host || !$('#stWorld')) return;
    W3.host = host;
    W3.r = dh.mkRenderer ? dh.mkRenderer() : new T.WebGLRenderer({ antialias: true });
    W3.r.setClearColor(0x9fd6ff, 1);
    host.appendChild(W3.r.domElement);
    const sc = W3.sc = new T.Scene();
    sc.background = new T.Color('#a9dcff');
    sc.fog = new T.Fog('#a9dcff', 16, 34);
    sc.add(new T.HemisphereLight(0xdfefff, 0x3a4a2e, 0.62));
    const sun = new T.DirectionalLight(0xfff0d8, 0.82);
    sun.castShadow = !!(dh.GFX ? dh.GFX.sh : true);
    const shm = (dh.GFX && dh.GFX.shm) || 1024;
    sun.shadow.mapSize.set(shm, shm);
    Object.assign(sun.shadow.camera, { left: -13, right: 13, top: 13, bottom: -13, near: 1, far: 50 });
    sun.shadow.bias = -0.0008;
    sc.add(sun); sc.add(sun.target); W3.sun = sun;

    // chão
    const gt = groundTex();
    gt.magFilter = T.NearestFilter;
    const ground = new T.Mesh(new T.PlaneGeometry(MW, MH), new T.MeshStandardMaterial({ map: gt, roughness: 0.95 }));
    ground.rotation.x = -Math.PI / 2; ground.receiveShadow = true; sc.add(ground);
    const outer = new T.Mesh(new T.PlaneGeometry(MW + 60, MH + 60), new T.MeshStandardMaterial({ color: '#3f7a33', roughness: 1 }));
    outer.rotation.x = -Math.PI / 2; outer.position.y = -0.02; sc.add(outer);

    // árvores (instanciadas), incluindo um anel fora do mapa
    const trees = [];
    for (let y = -4; y < MH + 4; y++) for (let x = -4; x < MW + 4; x++) {
      const inside = x >= 0 && y >= 0 && x < MW && y < MH;
      if (inside ? tile(x, y) === 'T' : hash(x, y) < 0.7) trees.push([x, y]);
    }
    const trunkG = new T.CylinderGeometry(0.09, 0.14, 0.7, 6);
    const leafG = new T.IcosahedronGeometry(0.62, 0);
    const pineG = new T.ConeGeometry(0.55, 1.4, 7);
    const trunkM = new T.MeshStandardMaterial({ color: '#7a5236', roughness: 0.9 });
    const leafM = new T.MeshStandardMaterial({ color: '#ffffff', roughness: 0.85, flatShading: true });
    const isPine = (x, y) => hash(x * 3, y * 7) < 0.38;
    const nP = trees.filter(([x, y]) => isPine(x, y)).length;
    const trunks = new T.InstancedMesh(trunkG, trunkM, trees.length);
    const leaves = new T.InstancedMesh(leafG, leafM, trees.length - nP);
    const pines = new T.InstancedMesh(pineG, leafM, Math.max(1, nP));
    const m4 = new T.Matrix4(), q = new T.Quaternion(), sv = new T.Vector3(), pv = new T.Vector3(), col = new T.Color();
    let li = 0, pi = 0;
    trees.forEach(([x, y], i) => {
      const p = tw(x, y), j = (hash(x, y) - 0.5) * 0.35, k = (hash(y, x) - 0.5) * 0.35, s = 0.85 + hash(x + 1, y + 2) * 0.45;
      q.setFromAxisAngle(new T.Vector3(0, 1, 0), hash(x, y + 9) * 6);
      m4.compose(pv.set(p.x + j, 0.35 * s, p.z + k), q, sv.set(s, s, s)); trunks.setMatrixAt(i, m4);
      if (isPine(x, y)) {
        m4.compose(pv.set(p.x + j, (0.7 + 0.6) * s, p.z + k), q, sv.set(s, s * 1.1, s)); pines.setMatrixAt(pi, m4);
        pines.setColorAt(pi++, col.set('#2f7a4a').offsetHSL((hash(x, y) - 0.5) * 0.04, 0, (hash(y, x) - 0.5) * 0.08));
      } else {
        m4.compose(pv.set(p.x + j, (0.7 + 0.45) * s, p.z + k), q, sv.set(s * 1.05, s * 0.95, s * 1.05)); leaves.setMatrixAt(li, m4);
        leaves.setColorAt(li++, col.set('#4fa04a').offsetHSL((hash(x, y) - 0.5) * 0.06, 0, (hash(y, x) - 0.5) * 0.1));
      }
    });
    for (const im of [trunks, leaves, pines]) { im.castShadow = true; im.receiveShadow = true; sc.add(im); }

    // mato alto (folhas instanciadas que balançam)
    const gr = [];
    for (let y = 0; y < MH; y++) for (let x = 0; x < MW; x++) if (tile(x, y) === '"') gr.push([x, y]);
    const bladeG = new T.ConeGeometry(0.09, 0.62, 4); bladeG.translate(0, 0.31, 0);
    const grass = new T.InstancedMesh(bladeG, new T.MeshStandardMaterial({ color: '#ffffff', roughness: 0.9, flatShading: true }), gr.length * 6);
    W3.grassBase = [];
    let gi = 0;
    for (const [x, y] of gr) for (let i = 0; i < 6; i++) {
      const p = tw(x, y), ox = (hash(x * 9 + i, y) - 0.5) * 0.8, oz = (hash(x, y * 9 + i) - 0.5) * 0.8, s = 0.7 + hash(i, x + y) * 0.6;
      W3.grassBase.push({ x: p.x + ox, z: p.z + oz, s, r: hash(x + i, y + i) * 6, tx: x, ty: y });
      grass.setColorAt(gi++, col.set('#3e9a3a').offsetHSL((hash(x + i, y) - 0.5) * 0.05, 0, (hash(y + i, x) - 0.5) * 0.12));
    }
    grass.castShadow = true;
    sc.add(grass); W3.grass = grass;
    swayGrass(0);

    // flores
    const fl = [];
    for (let y = 0; y < MH; y++) for (let x = 0; x < MW; x++) if (tile(x, y) === 'f') for (let i = 0; i < 5; i++) fl.push([x, y, i]);
    const flow = new T.InstancedMesh(new T.IcosahedronGeometry(0.07, 0), new T.MeshStandardMaterial({ color: '#fff', roughness: 0.6, emissive: '#222' }), Math.max(1, fl.length));
    fl.forEach(([x, y, i], n) => {
      const p = tw(x, y);
      m4.compose(pv.set(p.x + (hash(x + i, y) - 0.5) * 0.8, 0.09, p.z + (hash(x, y + i) - 0.5) * 0.8), q.identity(), sv.set(1, 1, 1)); flow.setMatrixAt(n, m4);
      flow.setColorAt(n, col.set(['#ff7aa8', '#ffe066', '#ffffff', '#b28cff'][(x + y + i) % 4]));
    });
    sc.add(flow);

    // pedras
    const rk = [];
    for (let y = 0; y < MH; y++) for (let x = 0; x < MW; x++) if (tile(x, y) === 'r') rk.push([x, y]);
    const rocks = new T.InstancedMesh(new T.DodecahedronGeometry(0.42, 0), new T.MeshStandardMaterial({ color: '#9aa1a8', roughness: 0.9, flatShading: true }), Math.max(1, rk.length));
    rk.forEach(([x, y], n) => { const p = tw(x, y); q.setFromAxisAngle(new T.Vector3(0, 1, 0), hash(x, y) * 6); m4.compose(pv.set(p.x, 0.25, p.z), q, sv.set(1.1, 0.75, 1)); rocks.setMatrixAt(n, m4); });
    rocks.castShadow = true; sc.add(rocks);

    // cercas
    const fc = [];
    for (let y = 0; y < MH; y++) for (let x = 0; x < MW; x++) if (tile(x, y) === 'F') fc.push([x, y]);
    const postG = new T.BoxGeometry(0.12, 0.6, 0.12), railG = new T.BoxGeometry(1, 0.08, 0.06);
    const fenceM = new T.MeshStandardMaterial({ color: '#f3e7cf', roughness: 0.8 });
    const posts = new T.InstancedMesh(postG, fenceM, fc.length), rails = new T.InstancedMesh(railG, fenceM, fc.length * 2);
    fc.forEach(([x, y], n) => {
      const p = tw(x, y);
      m4.compose(pv.set(p.x, 0.3, p.z), q.identity(), sv.set(1, 1, 1)); posts.setMatrixAt(n, m4);
      const horiz = tile(x - 1, y) === 'F' || tile(x + 1, y) === 'F';
      q.setFromAxisAngle(new T.Vector3(0, 1, 0), horiz ? 0 : Math.PI / 2);
      m4.compose(pv.set(p.x, 0.42, p.z), q, sv.set(1, 1, 1)); rails.setMatrixAt(n * 2, m4);
      m4.compose(pv.set(p.x, 0.22, p.z), q, sv.set(1, 1, 1)); rails.setMatrixAt(n * 2 + 1, m4);
    });
    posts.castShadow = rails.castShadow = true; sc.add(posts, rails);

    // água
    const wt = canvasTex(128, 128, (x) => { x.fillStyle = '#3a8fd6'; x.fillRect(0, 0, 128, 128); x.strokeStyle = 'rgba(255,255,255,.35)'; x.lineWidth = 3; for (let i = 0; i < 9; i++) { const yy = i * 15 + 4; x.beginPath(); x.moveTo(hash(i, 1) * 60, yy); x.quadraticCurveTo(64, yy - 6, 70 + hash(i, 2) * 50, yy); x.stroke(); } });
    wt.wrapS = wt.wrapT = T.RepeatWrapping; wt.repeat.set(2, 2);
    W3.water = wt;
    for (let y = 0; y < MH; y++) for (let x = 0; x < MW; x++) if (tile(x, y) === 'W') {
      const p = tw(x, y), m = new T.Mesh(new T.PlaneGeometry(1, 1), new T.MeshStandardMaterial({ map: wt, roughness: 0.25, metalness: 0.1, transparent: true, opacity: 0.92 }));
      m.rotation.x = -Math.PI / 2; m.position.set(p.x, 0.02, p.z); sc.add(m);
    }

    // casas
    for (const h of HOUSES) sc.add(mkHouse(h));
    // placas e baús
    for (let y = 0; y < MH; y++) for (let x = 0; x < MW; x++) {
      const t = tile(x, y), p = tw(x, y);
      if (t === 'S') sc.add(mkSign(p));
      if (t === 'c') { const c = mkChest(p, !!ST.chests[x + ',' + y]); c.userData.key = x + ',' + y; sc.add(c); (W3.chests = W3.chests || []).push(c); }
      if (t === 'X' && tile(x - 1, y) !== 'X') sc.add(mkRiftGate(p));
    }
    // pedestal do guardião
    const ped = new T.Mesh(new T.CylinderGeometry(2.2, 2.5, 0.12, 24), new T.MeshStandardMaterial({ color: '#c9b88f', roughness: 0.8 }));
    const pp = tw(14.5, 5); ped.position.set(pp.x, 0.06, pp.z); ped.receiveShadow = true; sc.add(ped);

    // personagens
    W3.bubbleT = bubbleTex();
    W3.pl = mkChar(ST.av, true);
    placeChar(W3.pl, ST.x, ST.y, ST.f);
    W3.npcs = [];
    for (const n of NPC0) {
      if (n.rival && ST.beaten.lyra) continue;
      const c = Object.assign(mkChar(W3.cast[n.id], false), { def: n, x: n.x, y: n.y, f: n.f });
      placeChar(c, n.x, n.y, n.f);
      W3.npcs.push(c);
    }
    refreshFollower();

    // câmera
    W3.cam = new T.PerspectiveCamera(45, 1, 0.1, 200);
    W3.camP = new T.Vector3(); W3.camL = new T.Vector3();
    const fit = () => {
      if (!W3.r || !W3.host) return;
      const w = W3.host.clientWidth || innerWidth, h = W3.host.clientHeight || innerHeight;
      W3.r.setSize(w, h, false);
      W3.cam.aspect = w / Math.max(1, h);
      W3.cam.fov = W3.cam.aspect < 0.8 ? 58 : 45;
      W3.cam.updateProjectionMatrix();
    };
    fit();
    W3.ro = new ResizeObserver(fit); W3.ro.observe(host);
    snapCam();
    try { W3.r.compile(sc, W3.cam); } catch (e) {}
    W3.view = { frame };
    W3.on = true;
    if (dh.VIEWS) dh.VIEWS.add(W3.view);
    if (dh.kick) dh.kick();
    const ld = $('#stLoad'); if (ld) ld.hidden = true;
    W3.lastReg = region(ST.y);
    hud();
    showReg();
    try { if (dh.music) dh.music('menu'); } catch (e) {}
    if (!ST.introDone) { ST.introDone = true; save(true); await intro(); }
  }
  function swayGrass(t) {
    const T = window.THREE, g = W3.grass; if (!g) return;
    const m4 = new T.Matrix4(), q = new T.Quaternion(), e = new T.Euler(), sv = new T.Vector3(), pv = new T.Vector3();
    const px = W3.pl ? W3.pl.x : -9, py = W3.pl ? W3.pl.y : -9;
    W3.grassBase.forEach((b, i) => {
      const near = b.tx === px && b.ty === py;
      const w = Math.sin(t * 1.8 + b.x * 0.7 + b.z * 0.5) * 0.12 + (near ? 0.35 * Math.sin(t * 9) : 0);
      e.set(w, b.r, w * 0.6); q.setFromEuler(e);
      m4.compose(pv.set(b.x, 0, b.z), q, sv.set(b.s, b.s * (near ? 0.75 : 1), b.s)); g.setMatrixAt(i, m4);
    });
    g.instanceMatrix.needsUpdate = true;
  }
  function mkHouse(h) {
    const T = window.THREE, g = new T.Group();
    const a = tw(h.x0, h.y0), b = tw(h.x1, h.y1);
    const w = b.x - a.x + 1, d = b.z - a.z + 1, cx = (a.x + b.x) / 2, cz = (a.z + b.z) / 2;
    const wall = new T.Mesh(new T.BoxGeometry(w - 0.1, h.h, d - 0.1), new T.MeshStandardMaterial({ color: h.wall, roughness: 0.85 }));
    wall.position.set(cx, h.h / 2, cz); wall.castShadow = wall.receiveShadow = true; g.add(wall);
    const sh = new T.Shape(); const rd = d / 2 + 0.25;
    sh.moveTo(-rd, 0); sh.lineTo(rd, 0); sh.lineTo(0, 1.05); sh.lineTo(-rd, 0);
    const rg = new T.ExtrudeGeometry(sh, { depth: w + 0.3, bevelEnabled: false });
    rg.translate(0, 0, -(w + 0.3) / 2); rg.rotateY(Math.PI / 2);
    const roof = new T.Mesh(rg, new T.MeshStandardMaterial({ color: h.roof, roughness: 0.75, flatShading: true }));
    roof.position.set(cx, h.h - 0.02, cz); roof.castShadow = true; g.add(roof);
    const trim = new T.Mesh(new T.BoxGeometry(w + 0.1, 0.12, d + 0.1), new T.MeshStandardMaterial({ color: '#7a5a3a', roughness: 0.8 }));
    trim.position.set(cx, h.h, cz); g.add(trim);
    const dp = tw(h.door[0], h.door[1]);
    const door = new T.Mesh(new T.BoxGeometry(0.62, 1.05, 0.08), new T.MeshStandardMaterial({ color: '#6b4329', roughness: 0.7 }));
    door.position.set(dp.x, 0.53, dp.z - 0.52); g.add(door);
    const knob = new T.Mesh(new T.SphereGeometry(0.04, 8, 6), new T.MeshStandardMaterial({ color: '#ffd166', metalness: 0.7, roughness: 0.3 }));
    knob.position.set(dp.x + 0.2, 0.52, dp.z - 0.47); g.add(knob);
    const winM = new T.MeshStandardMaterial({ color: '#bfe6ff', emissive: '#4a7da8', emissiveIntensity: 0.3, roughness: 0.2 });
    for (const ox of [-1, 1]) {
      const wx = dp.x + ox * Math.min(1.4, w / 2 - 0.6);
      if (Math.abs(wx - dp.x) < 0.7) continue;
      const wi = new T.Mesh(new T.BoxGeometry(0.6, 0.5, 0.06), winM); wi.position.set(wx, h.h * 0.55, cz + d / 2 - 0.03); g.add(wi);
    }
    if (h.shop || h.lab) {
      const s = new T.Mesh(new T.PlaneGeometry(1.6, 0.6), new T.MeshBasicMaterial({ map: h.shop ? signTex(L('LOJA', 'SHOP'), '#2f9e6a', '#fff') : signTex('LAB', '#3a7bd5', '#fff') }));
      s.position.set(dp.x, h.h - 0.4, cz + d / 2 + 0.02); g.add(s);
    }
    if (h.lab) {
      const ant = new T.Mesh(new T.CylinderGeometry(0.04, 0.04, 1.3, 6), new T.MeshStandardMaterial({ color: '#cfd8e6', metalness: 0.6 }));
      ant.position.set(cx + w / 3, h.h + 1.2, cz); g.add(ant);
      const orb = new T.Mesh(new T.SphereGeometry(0.14, 12, 10), new T.MeshBasicMaterial({ color: '#5ef0ff' }));
      orb.position.set(cx + w / 3, h.h + 1.9, cz); g.add(orb); W3.orb = orb;
    }
    return g;
  }
  function mkSign(p) {
    const T = window.THREE, g = new T.Group();
    const m = new T.MeshStandardMaterial({ color: '#9b6a3f', roughness: 0.8 });
    const post = new T.Mesh(new T.BoxGeometry(0.1, 0.7, 0.1), m); post.position.y = 0.35; g.add(post);
    const board = new T.Mesh(new T.BoxGeometry(0.75, 0.45, 0.08), new T.MeshStandardMaterial({ color: '#c99a62', roughness: 0.8 })); board.position.y = 0.75; board.castShadow = true; g.add(board);
    g.position.set(p.x, 0, p.z); return g;
  }
  function mkChest(p, open) {
    const T = window.THREE, g = new T.Group();
    const base = new T.Mesh(new T.BoxGeometry(0.6, 0.36, 0.42), new T.MeshStandardMaterial({ color: '#a8642c', roughness: 0.7 })); base.position.y = 0.18; base.castShadow = true; g.add(base);
    const lid = new T.Mesh(new T.BoxGeometry(0.62, 0.14, 0.44), new T.MeshStandardMaterial({ color: '#ffcf4a', roughness: 0.4, metalness: 0.5 })); lid.position.set(0, 0.43, 0); g.add(lid);
    if (open) { lid.position.set(0, 0.5, -0.2); lid.rotation.x = -1.1; }
    g.userData.lid = lid;
    g.position.set(p.x, 0, p.z); return g;
  }
  function mkRiftGate(p) {
    const T = window.THREE, g = new T.Group();
    const ring = new T.Mesh(new T.TorusGeometry(0.85, 0.12, 8, 24), new T.MeshStandardMaterial({ color: '#7b4bd6', emissive: '#7b4bd6', emissiveIntensity: 0.8 }));
    ring.position.y = 1; g.add(ring);
    const disk = new T.Mesh(new T.CircleGeometry(0.78, 24), new T.MeshBasicMaterial({ color: '#c9b8ff', transparent: true, opacity: 0.55, side: T.DoubleSide }));
    disk.position.y = 1; g.add(disk);
    g.position.set(p.x + 0.5, 0, p.z); W3.rift = g; return g;
  }
  function mkChar(av, isPl) {
    const T = window.THREE, dh = DH();
    const a = (dh.AVS || []).find(x => x.id === av) || (dh.AVS || [])[0];
    let md = null;
    try { if (a && dh.mkHuman) md = dh.mkHuman(a, null, 1, isPl && dh.hsCur ? dh.hsCur(a.id) || '' : ''); } catch (e) { console.warn('story char', e); }
    if (!md) { const m = new T.Mesh(new T.CapsuleGeometry(0.35, 1, 4, 8), new T.MeshStandardMaterial({ color: isPl ? '#5ef0ff' : '#ffb547' })); m.position.y = 0.85; md = { root: new T.Group() }; md.root.add(m); }
    md.root.scale.setScalar(0.62);
    md.root.traverse(o => { if (o.isMesh) o.castShadow = true; });
    const g = new T.Group(); g.add(md.root);
    // sombra simples
    const sh = new T.Mesh(new T.CircleGeometry(0.32, 16), new T.MeshBasicMaterial({ color: '#000', transparent: true, opacity: 0.22, depthWrite: false }));
    sh.rotation.x = -Math.PI / 2; sh.position.y = 0.012; g.add(sh);
    W3.sc.add(g);
    return { g, md, av, x: 0, y: 0, f: 'down', walking: false };
  }
  function placeChar(c, x, y, f) {
    const p = tw(x, y); c.x = x; c.y = y; c.f = f || c.f;
    c.g.position.set(p.x, 0, p.z); c.md.root.rotation.y = ROT[c.f];
  }
  function refreshFollower() {
    const T = window.THREE, dh = DH();
    if (W3.fol) { W3.sc.remove(W3.fol.g); W3.fol = null; }
    const lead = ST.team[0]; if (!lead || !W3.sc) return;
    const mk = () => {
      if (!W3.sc || ST.team[0] !== lead || W3.fol) return;
      let md = null;
      try { md = dh.mkMonster(CARD()[lead], null, 1); } catch (e) {}
      if (!md) return;
      const s = Math.min(0.9 / (md.h || 1.8), 0.6);
      md.root.scale.setScalar(s);
      md.root.traverse(o => { if (o.isMesh) o.castShadow = true; });
      const g = new T.Group(); g.add(md.root); W3.sc.add(g);
      const bx = W3.pl.x - DIRS[W3.pl.f][0], by = W3.pl.y - DIRS[W3.pl.f][1];
      const fx = walkable(bx, by) ? bx : W3.pl.x, fy = walkable(bx, by) ? by : W3.pl.y;
      const p = tw(fx, fy); g.position.set(p.x, 0, p.z);
      W3.fol = { g, md, x: fx, y: fy, cid: lead };
      try { W3.r.compile(W3.sc, W3.cam); } catch (e) {}
    };
    const nm = (dh.MON_MDL || {})[lead];
    if (dh.gReady && dh.gReady(nm)) mk(); else if (dh.need) dh.need([nm], 8000).then(mk);
  }

  /* ============ laço ============ */
  function frame(t, dt) {
    if (!W3.on || !W3.r) return;
    dt = dt || 0.016; W3.t += dt;
    stepMove(dt);
    for (const c of [W3.pl, ...W3.npcs, W3.fol]) if (c && c.md && c.md.ctl && c.md.ctl.update) try { c.md.ctl.update(dt); } catch (e) {}
    if (W3.water) W3.water.offset.x = (W3.t * 0.03) % 1;
    if (W3.orb) W3.orb.position.y += Math.sin(W3.t * 3) * 0.002;
    if (W3.rift) { W3.rift.children[0].rotation.z += dt * 1.5; }
    if (Math.floor(W3.t * 20) !== W3.gT) { W3.gT = Math.floor(W3.t * 20); swayGrass(W3.t); }
    if (W3.bubble) W3.bubble.position.y = 1.65 + Math.sin(W3.t * 10) * 0.04;
    // sol acompanha o jogador (sombra nítida perto da câmera)
    const pp = W3.pl.g.position;
    W3.sun.position.set(pp.x + 6, 14, pp.z + 8); W3.sun.target.position.set(pp.x, 0, pp.z);
    camFrame(dt);
    W3.r.render(W3.sc, W3.cam);
  }
  function camGoal() {
    const p = W3.pl.g.position, port = W3.cam.aspect < 0.8;
    return { P: [p.x, port ? 12.5 : 9.5, p.z + (port ? 8.5 : 7.4)], L: [p.x, 0.3, p.z - (port ? 0.4 : 0.9)] };
  }
  function snapCam() { const g = camGoal(); W3.camP.set(...g.P); W3.camL.set(...g.L); W3.cam.position.copy(W3.camP); W3.cam.lookAt(W3.camL); }
  function camFrame(dt) {
    const g = camGoal(), k = 1 - Math.exp(-dt * 7);
    W3.camP.x += (g.P[0] - W3.camP.x) * k; W3.camP.y += (g.P[1] - W3.camP.y) * k; W3.camP.z += (g.P[2] - W3.camP.z) * k;
    W3.camL.x += (g.L[0] - W3.camL.x) * k; W3.camL.y += (g.L[1] - W3.camL.y) * k; W3.camL.z += (g.L[2] - W3.camL.z) * k;
    W3.cam.position.copy(W3.camP); W3.cam.lookAt(W3.camL);
  }

  /* ============ movimento ============ */
  const STEP = 0.2;
  function wantDir() {
    if (W3.held) return W3.held;
    const k = W3.keys;
    if (k.ArrowUp || k.KeyW) return 'up';
    if (k.ArrowDown || k.KeyS) return 'down';
    if (k.ArrowLeft || k.KeyA) return 'left';
    if (k.ArrowRight || k.KeyD) return 'right';
    return null;
  }
  function anim(c, k) { try { if (c && c.md && c.md.ctl && c.anim !== k) { c.anim = k; c.md.ctl.loop(k); } } catch (e) {} }
  function stepMove(dt) {
    const pl = W3.pl; if (!pl) return;
    if (W3.move) {
      const m = W3.move; m.t += dt / STEP;
      const p = Math.min(1, m.t);
      pl.g.position.set(m.a.x + (m.b.x - m.a.x) * p, 0, m.a.z + (m.b.z - m.a.z) * p);
      if (W3.fol && m.fa) { W3.fol.g.position.set(m.fa.x + (m.fb.x - m.fa.x) * p, 0, m.fa.z + (m.fb.z - m.fa.z) * p); }
      if (p >= 1) {
        W3.move = null;
        arrived().catch(e => console.warn('story', e));
      }
      return;
    }
    if (W3.busy) { anim(pl, 'idle'); if (W3.fol) anim(W3.fol, 'idle'); return; }
    const d = wantDir();
    if (!d) { anim(pl, 'idle'); if (W3.fol) anim(W3.fol, 'idle'); return; }
    if (pl.f !== d) { pl.f = d; pl.md.root.rotation.y = ROT[d]; if (!W3.turnT) { W3.turnT = 0.08; } }
    if (W3.turnT > 0) { W3.turnT -= dt; if (W3.turnT > 0) return; }
    const nx = pl.x + DIRS[d][0], ny = pl.y + DIRS[d][1];
    if (W3.fol && W3.fol.x === nx && W3.fol.y === ny) { /* troca de lugar com a criatura */ }
    else if (!walkable(nx, ny)) {
      anim(pl, 'idle');
      if (!W3.bumpT || W3.t - W3.bumpT > 0.4) { W3.bumpT = W3.t; sfx('deny'); }
      return;
    }
    const a = tw(pl.x, pl.y), b = tw(nx, ny);
    const mv = { a, b, t: 0 };
    if (W3.fol) {
      const fa = tw(W3.fol.x, W3.fol.y);
      mv.fa = fa; mv.fb = a;
      W3.fol.x = pl.x; W3.fol.y = pl.y;
      const ang = Math.atan2(a.x - fa.x, a.z - fa.z);
      if (Math.hypot(a.x - fa.x, a.z - fa.z) > 0.01) W3.fol.md.root.rotation.y = ang;
      anim(W3.fol, 'walk');
    }
    pl.x = nx; pl.y = ny;
    W3.move = mv;
    anim(pl, 'walk');
  }
  async function arrived() {
    const pl = W3.pl;
    ST.x = pl.x; ST.y = pl.y; ST.f = pl.f;
    const reg = region(pl.y);
    if (reg !== W3.lastReg) { W3.lastReg = reg; showReg(); save(true); }
    // sem criatura, o Zeca não deixa sair da vila
    if (!ST.team.length && pl.y <= 34) { await guardStop(); return; }
    if (await checkSight()) return;
    if (tile(pl.x, pl.y) === '"' && ST.team.length && Math.random() < 0.1) { await wildBattle(); return; }
    if (tile(pl.x, pl.y) === 'D') { await door(pl.x, pl.y); }
  }
  async function walkChar(c, path) {
    for (const d of path) {
      c.f = d; c.md.root.rotation.y = ROT[d];
      const a = tw(c.x, c.y); c.x += DIRS[d][0]; c.y += DIRS[d][1]; const b = tw(c.x, c.y);
      anim(c, 'walk');
      const t0 = performance.now();
      await new Promise(res => { const f = () => { const p = Math.min(1, (performance.now() - t0) / (STEP * 1000 * 1.2)); c.g.position.set(a.x + (b.x - a.x) * p, 0, a.z + (b.z - a.z) * p); if (p < 1 && W3.on) requestAnimationFrame(f); else res(); }; f(); });
    }
    anim(c, 'idle');
  }
  async function walkPlayer(d, n) {
    for (let i = 0; i < n; i++) {
      const pl = W3.pl; pl.f = d; pl.md.root.rotation.y = ROT[d];
      const nx = pl.x + DIRS[d][0], ny = pl.y + DIRS[d][1];
      if (!walkable(nx, ny)) break;
      await walkChar(pl, [d]);
      ST.x = pl.x; ST.y = pl.y;
      if (W3.fol) { const fp = tw(pl.x - DIRS[d][0], pl.y - DIRS[d][1]); W3.fol.x = pl.x - DIRS[d][0]; W3.fol.y = pl.y - DIRS[d][1]; W3.fol.g.position.set(fp.x, 0, fp.z); }
    }
  }
  const faceTo = (c, x, y) => { const dx = x - c.x, dy = y - c.y; const d = Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 'right' : 'left') : (dy > 0 ? 'down' : 'up'); c.f = d; c.md.root.rotation.y = ROT[d]; return d; };

  /* ============ interação ============ */
  function press(k) {
    if (!W3.on) return;
    if (W3.dlg) { W3.dlg.next(k); return; }
    if ($('#stPanel') && !$('#stPanel').hidden) { if (k === 'b') closePanel(); return; }
    if (W3.busy || W3.move) return;
    if (k === 'a') interact().catch(e => console.warn('story', e));
    else if (k === 'b' || k === 'menu') openMenu();
  }
  async function interact() {
    const pl = W3.pl, fx = pl.x + DIRS[pl.f][0], fy = pl.y + DIRS[pl.f][1];
    const n = npcAt(fx, fy);
    if (n) { await talkTo(n); return; }
    const t = tile(fx, fy);
    if (t === 'S') { await say([L(...(SIGNS[fx + ',' + fy] || ['…', '…']))]); return; }
    if (t === 'c') { await openChest(fx, fy); return; }
    if (t === 'D') { await door(fx, fy); return; }
    if (t === 'X') { await say([L('Um portal da Fenda brilha aqui. A trilha para o Pântano Nublado abre no Capítulo 2.', 'A Rift portal glows here. The path to the Misty Swamp opens in Chapter 2.')]); return; }
    if (t === 'H') {
      const h = HOUSES.find(o => fx >= o.x0 && fx <= o.x1 && fy >= o.y0 && fy <= o.y1);
      if (h && h.door[0] === fx && h.door[1] === fy + 1) await door(h.door[0], h.door[1]);
      return;
    }
    if (t === 'W') { await say([L('A água é tão clara que dá para ver o fundo.', 'The water is so clear you can see the bottom.')]); return; }
  }
  async function door(x, y) {
    const h = HOUSES.find(o => o.door[0] === x && o.door[1] === y); if (!h) return;
    W3.busy = true;
    try {
      if (h.id === 'home') {
        const r = await ask(L('Sua casa. Descansar e salvar o progresso?', 'Your home. Rest and save your progress?'), [[L('Sim', 'Yes'), 1], [L('Não', 'No'), 0]]);
        if (r) { await fade(true); save(true); await wait(350); await fade(false); await say([L('Você descansou. Progresso salvo!', 'You rested. Progress saved!')]); sfx('ach'); }
      } else if (h.id === 'shop') {
        await say([L('Bem-vindo à Loja da Vila! Dê uma olhada.', 'Welcome to the Village Shop! Take a look.')], { name: L('Lojista Bia', 'Shopkeeper Bia'), av: 'iara' });
        openShop();
      } else if (h.id === 'lab') {
        const o = W3.npcs.find(n => n.def.id === 'oren');
        await talkTo(o);
      }
    } finally { if (!$('#stPanel') || $('#stPanel').hidden) W3.busy = false; }
  }
  async function openChest(x, y) {
    const key = x + ',' + y;
    if (ST.chests[key]) { await say([L('O baú está vazio.', 'The chest is empty.')]); return; }
    W3.busy = true;
    ST.chests[key] = 1;
    const c = (W3.chests || []).find(o => o.userData.key === key);
    if (c) { const lid = c.userData.lid; lid.position.set(0, 0.5, -0.2); lid.rotation.x = -1.1; }
    sfx('ach');
    const loot = { '3,21': ['sphere', 2], '26,13': ['tonic', 1], '12,2': ['coins', 250] }[key] || ['sphere', 1];
    if (loot[0] === 'coins') { ST.coins += loot[1]; await say([L('Você encontrou ' + loot[1] + ' moedas!', 'You found ' + loot[1] + ' coins!')]); }
    else { ST.items[loot[0]] = (ST.items[loot[0]] || 0) + loot[1]; await say([L('Você encontrou ' + loot[1] + '× ' + ITEMS[loot[0]].n[0] + '!', 'You found ' + loot[1] + '× ' + ITEMS[loot[0]].n[1] + '!')]); }
    save(true); hud();
    W3.busy = false;
  }
  async function guardStop() {
    W3.busy = true;
    const z = W3.npcs.find(n => n.def.id === 'zeca');
    if (z) faceTo(z, W3.pl.x, W3.pl.y);
    await say([L('Ei, espera! Sair da vila sem uma criatura é perigoso.', 'Hey, wait! Leaving the village without a creature is dangerous.'), L('O Mestre Oren está na frente do laboratório, à direita. Fale com ele!', 'Master Oren is in front of the lab, to the right. Talk to him!')], who(z));
    await walkPlayer('down', 1);
    W3.busy = false;
  }
  function who(n) { return n ? { name: npcName(n.def), av: W3.cast[n.def.id] } : null; }
  async function talkTo(n) {
    if (!n) return;
    W3.busy = true;
    try {
      faceTo(n, W3.pl.x, W3.pl.y);
      const d = n.def;
      if (d.role === 'mentor') await mentor(n);
      else if (d.role === 'guard') await say([ST.team.length ? L('Boa sorte na trilha! Volte para descansar quando precisar.', 'Good luck on the trail! Come back to rest when you need.') : L('Sem criatura, sem trilha. Fale com o Mestre Oren!', 'No creature, no trail. Talk to Master Oren!')], who(n));
      else if (d.trainer) {
        if (ST.beaten[d.id]) await say(d.boss ? [L('A Insígnia da Raiz é sua. A Fenda ainda tem cinco anéis… nos vemos no próximo capítulo.', 'The Root Badge is yours. The Rift still has five rings… see you next chapter.')] : d.post.map(l => L(...l)), who(n));
        else await challenge(n);
      } else if (d.talk) await say(d.talk.map(l => L(...l)), who(n));
    } finally { W3.busy = false; }
  }
  async function mentor(n) {
    const w = who(n);
    if (!ST.team.length) {
      await say([L('Ah, aí está você! A Fenda no céu está soltando criaturas instáveis pela floresta.', 'Ah, there you are! The Rift in the sky is releasing unstable creatures into the forest.'),
        L('Só uma criatura vencida num Duelo de Portais se estabiliza e pode ser guardada numa Esfera.', 'Only a creature defeated in a Portal Duel becomes stable and can be kept in a Sphere.'),
        L('Escolha sua primeira parceira. Cada uma tem um elemento diferente.', 'Choose your first partner. Each has a different element.')], w);
      const cid = await pickStarter();
      ST.team = [cid];
      ST.items.sphere += 3;
      save(true);
      refreshFollower(); hud();
      sfx('cheer');
      await say([L(cn(cid) + ' agora é sua parceira! Tome também 3 Esferas Vazias.', cn(cid) + ' is now your partner! Take these 3 Empty Spheres too.'),
        L('Minha aprendiz ' + avName(W3.cast.lyra) + ' já foi para a trilha. Ela adora um desafio…', 'My apprentice ' + avName(W3.cast.lyra) + ' already left for the trail. She loves a challenge…'),
        L('No fim da trilha, o guardião ' + avName(W3.cast.bran) + ' protege a clareira. Vença-o e a Fenda perde força.', 'At the end of the trail, guardian ' + avName(W3.cast.bran) + ' protects the clearing. Beat him and the Rift weakens.'),
        L('Dica: aperte B ou o botão ☰ para abrir o menu (equipe, mochila e cartas).', 'Tip: press B or ☰ to open the menu (team, bag and cards).')], w);
    } else if (ST.badge) {
      await say([L('Você venceu o guardião! Estou orgulhoso. Descanse: o Capítulo 2 vem aí.', 'You beat the guardian! I\'m proud of you. Rest: Chapter 2 is coming.')], w);
    } else {
      await say([L('Lembre: mire no portal, solte a força na faixa verde e abra a esfera quando o anel tocar nela.', 'Remember: aim at the portal, release power in the green zone and open the sphere when the ring touches it.'),
        L('Se a equipe estiver fraca, capture criaturas no mato alto ou compre Tônicos na loja.', 'If your team is weak, catch creatures in tall grass or buy Tonics at the shop.')], w);
    }
  }
  function pickStarter() {
    return new Promise(res => {
      panel(`<div class="st-pbox wide"><h3>${L('Escolha sua parceira', 'Choose your partner')}</h3>
        <div class="st-starters">${STARTERS.map(id => { const c = CARD()[id] || {}; const e = (c.el || [])[0]; const gp = PT().gPow ? PT().gPow(id) : '';
          return `<button class="st-starter" data-sa="starter" data-v="${id}" style="--ec:${ELC[e] || '#9ef'}"><img src="${kSrc(id)}" onerror="this.src='${pSrc(id)}'" alt=""><b>${esc(c.n)}</b><small>${esc(elN(e))} · ${gp} ${L('Poder', 'Power')}</small></button>`; }).join('')}</div></div>`, true);
      W3.onStarter = id => { W3.onStarter = null; closePanel(true); res(id); };
    });
  }

  /* ============ treinadores ============ */
  async function checkSight() {
    const pl = W3.pl;
    for (const n of W3.npcs) {
      const d = n.def; if (!d.trainer || ST.beaten[d.id] || n.gone) continue;
      if (d.boss && ST.beaten.lyra !== 1) continue;
      const [fx, fy] = DIRS[n.f];
      const dx = pl.x - n.x, dy = pl.y - n.y;
      const along = dx * fx + dy * fy, lat = Math.abs(dx * fy - dy * fx);
      if (along >= 1 && along <= d.range && lat <= 1) { await spotted(n); return true; }
    }
    return false;
  }
  async function spotted(n) {
    W3.busy = true;
    const T = window.THREE;
    sfx('buzz');
    const b = new T.Sprite(new T.SpriteMaterial({ map: W3.bubbleT, depthTest: false, transparent: true }));
    b.scale.set(0.7, 0.7, 1); b.renderOrder = 30; b.position.y = 1.65; n.g.add(b); W3.bubble = b;
    await wait(700);
    n.g.remove(b); W3.bubble = null;
    // caminha até ficar ao lado do jogador
    const pl = W3.pl, path = [];
    let x = n.x, y = n.y;
    for (let i = 0; i < 8; i++) {
      const dx = pl.x - x, dy = pl.y - y;
      if (Math.abs(dx) + Math.abs(dy) <= 1) break;
      const d = Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? 'right' : 'left') : (dy > 0 ? 'down' : 'up');
      const nx = x + DIRS[d][0], ny = y + DIRS[d][1];
      if (SOLID.has(tile(nx, ny)) || (W3.fol && W3.fol.x === nx && W3.fol.y === ny)) break;
      path.push(d); x = nx; y = ny;
    }
    await walkChar(n, path);
    faceTo(n, pl.x, pl.y); faceTo(pl, n.x, n.y);
    try { await challenge(n); } finally { W3.busy = false; }
  }
  async function challenge(n) {
    const d = n.def, w = who(n);
    if (d.rival) {
      const mine = ST.team[0], pick = RIVAL_PICK[ST.team.find(c => STARTERS.includes(c)) || mine] || 'c12';
      await say([L('Até que enfim! Eu sabia que o Mestre ia te mandar para cá.', 'Finally! I knew the Master would send you here.'), L('Escolhi ' + cn(pick) + ' de propósito. Quero ver você virar esse duelo!', 'I picked ' + cn(pick) + ' on purpose. Let\'s see you turn this duel around!')], w);
      const team = [pick, 'c6', 'c10'];
      const el = (CARD()[pick].el || [])[0];
      const gate = { terra: 'l1', fogo: 'l2', agua: 'l3', ar: 'l4' }[el] || 'l10';
      const r = await duel({ team, extra: d.extra, aiName: npcName(d), aiHero: W3.cast.lyra, aiGates: [gate, 'l10', 'l5'], music: 'boss', title: L('DUELO RIVAL!', 'RIVAL DUEL!') });
      if (r.toMenu) return;
      if (r.win) {
        ST.beaten.lyra = 1; ST.coins += d.coins; save(true); hud();
        await say([L('Tá bom, tá bom… você venceu. Toma ' + d.coins + ' moedas.', 'Fine, fine… you won. Take ' + d.coins + ' coins.'), L('O guardião está na clareira. Não perca para ele, hein? Fica feio para nós dois.', 'The guardian is in the clearing. Don\'t lose to him, ok? It\'d look bad for both of us.'), L('(A Loja da Vila recebeu criaturas novas!)', '(The Village Shop got new creatures!)')], w);
        await walkChar(n, ['left', 'up', 'up']);
        n.gone = true; W3.sc.remove(n.g);
      } else await lost(w);
      return;
    }
    if (d.boss) {
      if (!ST.beaten.lyra) { await say([L('Volte quando tiver passado pela sua rival na entrada da clareira.', 'Come back once you\'ve beaten your rival at the clearing\'s entrance.')], w); return; }
      await say([L('Eu sou ' + npcName(d) + ', guardião desta floresta.', 'I am ' + npcName(d) + ', guardian of this forest.'), L('A Fenda deixou meu Bramblor gigante. Se conseguir vencê-lo, a Insígnia da Raiz é sua.', 'The Rift made my Bramblor giant. Beat it and the Root Badge is yours.')], w);
      const ok = await ask(L('Começar o duelo contra o guardião?', 'Start the duel against the guardian?'), [[L('Duelar!', 'Duel!'), 1], [L('Ainda não', 'Not yet'), 0]], w);
      if (!ok) return;
      const r = await duel({ team: ['c1', 'c3', 'c4'], extra: d.extra, aiName: npcName(d), aiHero: W3.cast.bran, aiGates: ['l1', 'l7', 'l10'], aiHabs: ['a13', 'a16', 'a6'], aiScale: 1.6, bossIdx: 2, title: L('GUARDIÃO DA FLORESTA', 'FOREST GUARDIAN') });
      if (r.toMenu) return;
      if (r.win) {
        ST.beaten.bran = 1; ST.badge = 1; ST.coins += d.coins; ST.done = true; save(true); hud();
        sfx('win');
        await say([L('Incrível… o Bramblor voltou ao tamanho normal. A Fenda perdeu um anel!', 'Incredible… Bramblor is back to normal size. The Rift lost a ring!'), L('Receba a Insígnia da Raiz e ' + d.coins + ' moedas.', 'Take the Root Badge and ' + d.coins + ' coins.'), L('(A Loja da Vila recebeu criaturas raras!)', '(The Village Shop got rare creatures!)')], w);
        await chapterEnd();
      } else await lost(w);
      return;
    }
    await say(d.pre.map(l => L(...l)), w);
    const r = await duel({ team: d.team, extra: d.extra, aiName: npcName(d), aiHero: W3.cast[d.id] });
    if (r.toMenu) return;
    if (r.win) {
      ST.beaten[d.id] = 1; ST.coins += d.coins; save(true); hud();
      await say(d.post.map(l => L(...l)).concat([L('Você ganhou ' + d.coins + ' moedas.', 'You earned ' + d.coins + ' coins.')]), w);
    } else await lost(w);
  }
  async function lost(w) {
    await say([L('Você perdeu o duelo e voltou para casa para recuperar o fôlego.', 'You lost the duel and went home to catch your breath.')]);
    await fade(true);
    placeChar(W3.pl, 6, 45, 'down'); ST.x = 6; ST.y = 45; ST.f = 'down';
    if (W3.fol) { W3.sc.remove(W3.fol.g); W3.fol = null; refreshFollower(); }
    W3.lastReg = 'vila'; snapCam(); save(true);
    await wait(300); await fade(false); showReg();
  }
  async function chapterEnd() {
    sfx('cheer');
    await new Promise(res => {
      panel(`<div class="st-pbox end"><small>${L('CAPÍTULO 1 CONCLUÍDO', 'CHAPTER 1 COMPLETE')}</small><h3>${L('A Floresta do Guardião', 'The Guardian\'s Forest')}</h3>
        <div class="st-badge">◆</div>
        <p>${L('Insígnia da Raiz conquistada. Equipe', 'Root Badge earned. Team')}: ${ST.team.map(cn).map(esc).join(', ')} · ${L('capturas', 'catches')}: ${ST.caught}</p>
        <p class="mut">${L('O Capítulo 2 (Pântano Nublado) chega numa próxima versão. Você pode continuar explorando e capturando.', 'Chapter 2 (Misty Swamp) arrives in a future version. You can keep exploring and catching.')}</p>
        <div class="st-row"><button class="btn pri" data-sa="close">${L('Continuar', 'Continue')}</button></div></div>`, true);
      W3.onClose = res;
    });
  }

  /* ============ duelos ============ */
  function myTeam() { return ST.team.slice(0, 3); }
  async function duel(o) {
    if (!PT().custom) { await say([L('O Campo de Portais não está disponível.', 'The Portal Field is unavailable.')]); return { win: false }; }
    W3.busy = true;
    await flash();
    const extra = (o.extra0 || 0) + (ST.tonicOn ? 40 : 0);
    const tonic = ST.tonicOn; ST.tonicOn = false;
    pause();
    let r;
    try {
      r = await PT().custom({ team: myTeam(), gates: ST.dG, habs: ST.dH, aiTeam: o.team, aiGates: o.aiGates, aiHabs: o.aiHabs, aiHero: o.aiHero == null ? null : o.aiHero,
        aiName: o.aiName, extra, aiExtra: o.extra || 0, aiScale: o.aiScale, bossIdx: o.bossIdx, title: o.title, hero: ST.av });
    } catch (e) { console.warn('story duel', e); r = { win: false, quit: true }; }
    if (r.toMenu) { if (tonic && !r.win) ST.tonicOn = true; save(true); return r; }
    if (r.quit && tonic) ST.tonicOn = true;
    if (r.win) ST.wins++;
    save(true);
    resume();
    W3.busy = false;
    return r;
  }
  async function wildBattle() {
    W3.busy = true;
    try {
      const pool = region(W3.pl.y) === 'clareira' ? WILD_CLEAR : WILD;
      const tot = pool.reduce((a, x) => a + x[1], 0); let r = Math.random() * tot, cid = pool[0][0];
      for (const [id, w] of pool) { r -= w; if (r <= 0) { cid = id; break; } }
      sfx('buzz');
      const res = await duel({ team: [cid], aiName: L('Selvagem: ', 'Wild: ') + cn(cid), aiHero: null, extra: region(W3.pl.y) === 'clareira' ? 20 : -30, title: L(cn(cid).toUpperCase() + ' SELVAGEM!', 'WILD ' + cn(cid).toUpperCase() + '!') });
      if (res.toMenu) return;
      if (res.quit) { await say([L('Você fugiu do duelo.', 'You ran from the duel.')]); return; }
      if (!res.win) { await say([L(cn(cid) + ' fugiu para o mato.', cn(cid) + ' fled into the grass.')]); return; }
      ST.coins += 45; hud();
      const have = ST.team.includes(cid) || ST.box.includes(cid);
      if (ST.items.sphere > 0) {
        const ok = await ask(L(cn(cid) + ' está estável. Usar uma Esfera Vazia para capturar? (' + ST.items.sphere + ' na mochila)', cn(cid) + ' is stable. Use an Empty Sphere to catch it? (' + ST.items.sphere + ' in bag)') + (have ? L(' Você já tem uma.', ' You already have one.') : ''), [[L('Capturar', 'Catch'), 1], [L('Deixar ir', 'Let go'), 0]], { cid });
        if (ok) {
          ST.items.sphere--;
          ST.caught++;
          sfx('ach');
          if (!have) {
            if (ST.team.length < 3) ST.team.push(cid); else ST.box.push(cid);
            await say([L(cn(cid) + ' foi capturada! ', cn(cid) + ' was caught! ') + (ST.team.includes(cid) ? L('Ela entrou na sua equipe.', 'It joined your team.') : L('Ela foi para a reserva (menu › Equipe).', 'It went to storage (menu › Team).'))]);
          } else { ST.coins += 50; await say([L('Repetida! Você trocou a cópia por 50 moedas.', 'Duplicate! You traded the copy for 50 coins.')]); }
          save(true); hud();
        }
      } else await say([L('Você venceu e ganhou 45 moedas. Compre Esferas Vazias na loja para capturar.', 'You won and earned 45 coins. Buy Empty Spheres at the shop to catch.')]);
    } finally { W3.busy = false; }
  }
  function pause() {
    W3.on = false;
    if (W3.view && DH().VIEWS) DH().VIEWS.delete(W3.view);
    W3.keys = {}; W3.held = null;
  }
  function resume() {
    if (!W3.r || !W3.view) return;
    for (const el of document.querySelectorAll('section.screen')) el.hidden = el.id !== 's-story';
    try { document.body.dataset.scr = 'story'; if (DH().S) DH().S.screen = 'story'; } catch (e) {}
    document.body.classList.add('st-live');
    W3.on = true;
    if (DH().VIEWS) DH().VIEWS.add(W3.view);
    if (DH().kick) DH().kick();
    try { if (DH().music) DH().music('menu'); } catch (e) {}
    hud();
  }
  function dispose() {
    pause();
    W3.dlg = null; W3.busy = false; W3.move = null;
    if (W3.ro) { try { W3.ro.disconnect(); } catch (e) {} W3.ro = null; }
    for (const t of W3.tex.splice(0)) { try { t.dispose(); } catch (e) {} }
    if (W3.sc) W3.sc.traverse(o => { if (o.isMesh && !o.userData.shared) { try { o.geometry.dispose(); } catch (e) {} } });
    if (W3.r) { try { W3.r.dispose(); W3.r.forceContextLoss(); } catch (e) {} if (W3.r.domElement && W3.r.domElement.parentNode) W3.r.domElement.parentNode.removeChild(W3.r.domElement); }
    Object.assign(W3, { r: null, sc: null, cam: null, host: null, view: null, pl: null, fol: null, npcs: [], water: null, orb: null, rift: null, chests: [], grass: null });
    const root = $('#stRoot'); if (root) root.innerHTML = '';
    document.body.classList.remove('st-live');
  }

  /* ============ diálogo ============ */
  function say(lines, w) { return dialog(lines, w, null); }
  function ask(text, opts, w) { return dialog([text], w, opts); }
  function dialog(lines, w, opts) {
    return new Promise(res => {
      const el = $('#stDlg'); if (!el) { res(opts ? opts[opts.length - 1][1] : null); return; }
      let i = 0, shown = 0, full = false, timer = null;
      const face = w && w.av ? `<img src="${dSrc(w.av)}" alt="">` : w && w.cid ? `<img src="${kSrc(w.cid)}" alt="">` : '';
      const draw = () => {
        const txt = lines[i] || '';
        const last = i === lines.length - 1;
        el.innerHTML = `${face ? `<div class="st-face">${face}</div>` : ''}<div class="st-dt">${w && w.name ? `<b>${esc(w.name)}</b>` : ''}<p>${esc(txt.slice(0, shown))}</p>
          ${full && last && opts ? `<div class="st-opts">${opts.map((o, k) => `<button class="btn ${k === 0 ? 'pri' : ''}" data-opt="${k}">${esc(o[0])}</button>`).join('')}</div>` : full ? '<i class="st-more">▼</i>' : ''}</div>`;
      };
      const type = () => {
        clearInterval(timer); shown = 0; full = false; draw();
        const txt = lines[i] || '';
        timer = setInterval(() => { shown += 2; if (shown >= txt.length) { shown = txt.length; full = true; clearInterval(timer); } draw(); }, 18);
      };
      const done = v => { clearInterval(timer); el.hidden = true; el.innerHTML = ''; el.onclick = null; W3.dlg = null; res(v); };
      W3.dlg = {
        next(k) {
          if (!full) { shown = (lines[i] || '').length; full = true; clearInterval(timer); draw(); return; }
          if (opts && i === lines.length - 1) { if (k === 'b') done(opts[opts.length - 1][1]); else if (k === 'a') done(opts[0][1]); return; }
          sfx('click');
          if (++i >= lines.length) done(null); else type();
        },
      };
      el.onclick = e => { const b = e.target.closest('[data-opt]'); if (b) { sfx('click'); done(opts[+b.dataset.opt][1]); return; } if (W3.dlg) W3.dlg.next('tap'); };
      el.hidden = false;
      type();
    });
  }

  /* ============ painéis: menu, loja ============ */
  function panel(html, lock) {
    const p = $('#stPanel'); if (!p) return;
    p.innerHTML = html; p.hidden = false; p.dataset.lock = lock ? '1' : '';
    W3.busy = true;
  }
  function closePanel(force) {
    const p = $('#stPanel'); if (!p || p.hidden) return;
    if (p.dataset.lock && !force) return;
    p.hidden = true; p.innerHTML = '';
    W3.busy = !!W3.dlg;
    if (W3.onClose) { const f = W3.onClose; W3.onClose = null; f(); }
  }
  let menuTab = 'team';
  function openMenu(tab) {
    if (tab) menuTab = tab;
    const tabs = [['team', L('Equipe', 'Team')], ['bag', L('Mochila', 'Bag')], ['cards', L('Cartas', 'Cards')]];
    let body = '';
    const P = PT();
    if (menuTab === 'team') {
      const all = ST.team.concat(ST.box);
      body = all.length ? `<p class="mut">${L('Até 3 na equipe. A primeira anda com você e abre os duelos.', 'Up to 3 in the team. The first walks with you.')}</p>
        <div class="st-mons">${all.map(id => { const c = CARD()[id] || {}, on = ST.team.includes(id), lead = ST.team[0] === id;
          return `<button class="st-mon ${on ? 'on' : ''}" data-sa="tm" data-v="${id}"><img src="${kSrc(id)}" onerror="this.src='${pSrc(id)}'" alt=""><b>${esc(c.n)}</b><small>${P.gPow ? P.gPow(id) : ''} ${L('Poder', 'Power')} · ${(c.el || []).map(elN).join('/')}</small>${lead ? `<em>${L('Líder', 'Lead')}</em>` : on ? `<em class="s">${L('Equipe', 'Team')}</em>` : ''}</button>`; }).join('')}</div>
        <p class="mut sm">${L('Toque numa criatura da equipe para torná-la líder; toque de novo para tirar. Toque numa da reserva para colocar.', 'Tap a team creature to make it lead; tap again to remove. Tap one in storage to add it.')}</p>`
        : `<p>${L('Você ainda não tem criaturas. Fale com o Mestre Oren.', 'You have no creatures yet. Talk to Master Oren.')}</p>`;
    } else if (menuTab === 'bag') {
      body = `<div class="st-items">${['sphere', 'tonic'].map(k => `<div class="st-item"><i>${ITEMS[k].ic}</i><div><b>${esc(L(...ITEMS[k].n))} × ${ST.items[k] || 0}</b><small>${esc(L(...ITEMS[k].d))}</small></div>
        ${k === 'tonic' ? (ST.tonicOn ? `<span class="st-tag">${L('Ativo', 'Active')}</span>` : `<button class="btn sm" data-sa="usetonic" ${ST.items.tonic ? '' : 'disabled'}>${L('Usar', 'Use')}</button>`) : ''}</div>`).join('')}
        <div class="st-item"><i>◆</i><div><b>${L('Insígnias', 'Badges')}: ${ST.badge}/6</b><small>${L('Vitórias', 'Wins')}: ${ST.wins} · ${L('Capturas', 'Catches')}: ${ST.caught}</small></div></div></div>
        <h4 class="st-h4">${L('Sua esfera', 'Your sphere')}</h4>${P.ballHTML ? P.ballHTML() : ''}`;
    } else {
      const gc = id => `<button class="st-cc ${ST.dG.includes(id) ? 'on' : ''}" style="--cc:${P.gateColor ? P.gateColor(id) : '#9ef'}" data-sa="dg" data-v="${id}"><em>${L('PORTAL', 'PORTAL')}</em><b>${esc(P.gateName ? P.gateName(id) : id)}</b><small>${esc(P.gateText ? P.gateText(id) : '')}</small></button>`;
      const hc = id => `<button class="st-cc ${ST.dH.includes(id) ? 'on' : ''}" style="--cc:${P.habColor ? P.habColor(id) : '#9ef'}" data-sa="dh" data-v="${id}"><em>${L('HABILIDADE', 'ABILITY')}</em><b>${esc(P.habName ? P.habName(id) : id)}</b><small>${esc(P.habText ? P.habText(id) : '')}</small></button>`;
      body = `<p class="mut">${L('Escolha 3 portais e 3 habilidades para os duelos.', 'Pick 3 portals and 3 abilities for duels.')} (${ST.dG.length}/3 · ${ST.dH.length}/3)</p>
        <div class="st-cgrid">${ST.gates.map(gc).join('')}</div><div class="st-cgrid">${ST.habs.map(hc).join('')}</div>`;
    }
    panel(`<div class="st-pbox wide"><div class="st-ph"><h3>Menu</h3><button class="st-x" data-sa="close" aria-label="close">✕</button></div>
      <div class="st-tabs">${tabs.map(([k, n]) => `<button class="${k === menuTab ? 'on' : ''}" data-sa="mtab" data-v="${k}">${n}</button>`).join('')}</div>
      <div class="st-pbody">${body}</div>
      <div class="st-row"><button class="btn" data-sa="save">${L('Salvar', 'Save')}</button><button class="btn" data-sa="quit">${L('Sair para o menu', 'Quit to menu')}</button></div></div>`);
  }
  function openShop(msg) {
    const P = PT();
    const nextGate = Object.keys(P.GATES || {}).find(id => !ST.gates.includes(id));
    const nextHab = Object.keys(P.HABS || {}).find(id => !ST.habs.includes(id));
    const row = (k, dis, extra) => `<div class="st-item"><i>${ITEMS[k].ic}</i><div><b>${esc(L(...ITEMS[k].n))}</b><small>${esc(L(...ITEMS[k].d))}${extra || ''}</small></div>
      <button class="btn sm pri" data-sa="buy" data-v="${k}" ${dis || ST.coins < ITEMS[k].price ? 'disabled' : ''}>${ITEMS[k].price} ●</button></div>`;
    panel(`<div class="st-pbox"><div class="st-ph"><h3>${L('Loja da Vila', 'Village Shop')}</h3><button class="st-x" data-sa="close" aria-label="close">✕</button></div>
      <div class="st-wallet">${L('Suas moedas', 'Your coins')}: <b>${ST.coins} ●</b></div>
      ${msg ? `<div class="st-msg">${esc(msg)}</div>` : ''}
      <div class="st-tabs">${[['itens', L('Itens', 'Items')], ['mons', L('Criaturas', 'Creatures')], ['balls', L('Esferas', 'Spheres')]].map(([k, n]) => `<button class="${k === shopTab ? 'on' : ''}" data-sa="stab" data-v="${k}">${n}</button>`).join('')}</div>
      ${shopTab === 'mons' ? monShopHTML() : shopTab === 'balls' ? ballShopHTML() : `<div class="st-items">
        ${row('sphere', false, ' · ' + L('tem', 'have') + ' ' + (ST.items.sphere || 0))}
        ${row('tonic', false, ' · ' + L('tem', 'have') + ' ' + (ST.items.tonic || 0))}
        ${row('gate', !nextGate, nextGate ? ' · ' + L('próxima', 'next') + ': ' + (P.gateName ? P.gateName(nextGate) : nextGate) : ' · ' + L('esgotado', 'sold out'))}
        ${row('hab', !nextHab, nextHab ? ' · ' + L('próxima', 'next') + ': ' + (P.habName ? P.habName(nextHab) : nextHab) : ' · ' + L('esgotado', 'sold out'))}
      </div>`}</div>`);
  }
  let shopTab = 'itens';
  const owned = id => ST.team.includes(id) || ST.box.includes(id);
  function monShopHTML() {
    const list = shopMons(), P = PT();
    const next = !ST.beaten.lyra ? L('Vença a rival Lyra para liberar mais criaturas.', 'Beat your rival Lyra to unlock more creatures.') : !ST.beaten.bran ? L('Vença o guardião para liberar mais criaturas.', 'Beat the guardian to unlock more creatures.') : '';
    return `<p class="mut sm">${L('Ganhe moedas vencendo treinadores e criaturas selvagens.', 'Earn coins by beating trainers and wild creatures.')} ${next}</p>
      <div class="st-items">${list.map(id => { const c = CARD()[id] || {}, pr = monPrice(id), have = owned(id);
        return `<div class="st-item st-mitem"><img src="${kSrc(id)}" onerror="this.src='${pSrc(id)}'" alt=""><div><b>${esc(c.n)}</b><small>${P.gPow ? P.gPow(id) : ''} ${L('Poder', 'Power')} · ${(c.el || []).map(elN).join('/')}</small></div>
          ${have ? `<span class="st-tag">${L('Já tem', 'Owned')}</span>` : `<button class="btn sm pri" data-sa="buymon" data-v="${id}" ${ST.coins < pr ? 'disabled' : ''}>${pr} ●</button>`}</div>`; }).join('')}</div>`;
  }
  function ballShopHTML() {
    const P = PT(), pv = P.ballPref ? P.ballPref() : { own: [], c: 'el' };
    const B = id => (P.BALLS || []).find(b => b.id === id) || { n: [id, id] };
    return `<p class="mut sm">${L('Acabamentos especiais para a sua esfera. Também valem no Campo de Portais.', 'Special finishes for your sphere. They also work in the Portal Field.')}</p>
      <div class="st-items">${BALL_SHOP.map(([id, pr]) => { const have = pv.own.includes(id), on = pv.c === id;
        return `<div class="st-item"><i class="st-bi ${id}"></i><div><b>${esc(L(...B(id).n))}</b><small>${on ? L('Equipada', 'Equipped') : have ? L('Sua', 'Yours') : ''}</small></div>
          ${have ? (on ? `<span class="st-tag">${L('Em uso', 'In use')}</span>` : `<button class="btn sm" data-pxa="ballc" data-v="${id}">${L('Usar', 'Use')}</button>`) : `<button class="btn sm pri" data-sa="buyball" data-v="${id}" ${ST.coins < pr ? 'disabled' : ''}>${pr} ●</button>`}</div>`; }).join('')}</div>
      <p class="mut sm">${L('Escolha a cor da esfera em Menu › Mochila.', 'Pick your sphere color in Menu › Bag.')}</p>`;
  }
  function buyMon(id) {
    const pr = monPrice(id);
    if (!shopMons().includes(id) || owned(id) || ST.coins < pr) { sfx('deny'); return; }
    ST.coins -= pr;
    if (ST.team.length < 3) ST.team.push(id); else ST.box.push(id);
    sfx('cheer'); save(true); hud();
    openShop(cn(id) + (ST.team.includes(id) ? L(' entrou na sua equipe!', ' joined your team!') : L(' foi para a reserva (Menu › Equipe).', ' went to storage (Menu › Team).')));
  }
  function buyBall(id) {
    const pr = (BALL_SHOP.find(b => b[0] === id) || [])[1], P = PT();
    if (!pr || ST.coins < pr || !P.ballOwn) { sfx('deny'); return; }
    ST.coins -= pr; P.ballOwn(id);
    try { const v = P.ballPref(); v.c = id; localStorage.setItem('dh-ball', JSON.stringify(v)); } catch (e) {}
    sfx('ach'); save(true); hud();
    openShop(L('Esfera nova equipada!', 'New sphere equipped!'));
  }
  function buy(k) {
    const P = PT(), it = ITEMS[k];
    if (!it || ST.coins < it.price) { sfx('deny'); return; }
    let msg = '';
    if (k === 'gate') { const id = Object.keys(P.GATES || {}).find(i => !ST.gates.includes(i)); if (!id) return; ST.gates.push(id); msg = L('Nova carta: ', 'New card: ') + (P.gateName ? P.gateName(id) : id); }
    else if (k === 'hab') { const id = Object.keys(P.HABS || {}).find(i => !ST.habs.includes(i)); if (!id) return; ST.habs.push(id); msg = L('Nova habilidade: ', 'New ability: ') + (P.habName ? P.habName(id) : id); }
    else { ST.items[k] = (ST.items[k] || 0) + 1; msg = L('Comprou ', 'Bought ') + L(...it.n) + '.'; }
    ST.coins -= it.price;
    sfx('ach'); save(true); hud();
    openShop(msg);
  }
  function toggleDeck(list, id) {
    const i = list.indexOf(id);
    if (i >= 0) { if (list.length <= 1) { sfx('deny'); return; } list.splice(i, 1); }
    else if (list.length < 3) list.push(id);
    else { list.shift(); list.push(id); }
    sfx('click'); save(true); openMenu();
  }
  function toggleTeam(id) {
    const i = ST.team.indexOf(id);
    if (i > 0) { ST.team.splice(i, 1); ST.team.unshift(id); }
    else if (i === 0) { if (ST.team.length <= 1) { sfx('deny'); return; } ST.team.shift(); ST.box.push(id); }
    else { const b = ST.box.indexOf(id); if (b < 0) return; if (ST.team.length >= 3) { ST.box.push(ST.team.pop()); } ST.box.splice(ST.box.indexOf(id), 1); ST.team.push(id); }
    sfx('click'); save(true); refreshFollower(); openMenu();
  }

  /* ============ HUD e efeitos ============ */
  function hud() {
    const c = $('#stCoins'); if (c) c.innerHTML = `<b>${ST.coins}</b> ● ${ST.badge ? '<i title="badge">◆</i>' : ''}${ST.tonicOn ? '<i title="tonic">⚗</i>' : ''}`;
    const r = $('#stReg'); if (r && W3.pl) r.textContent = L(...REG[region(W3.pl.y)]);
  }
  function showReg() {
    hud();
    const t = $('#stToast'); if (!t || !W3.pl) return;
    t.textContent = L(...REG[region(W3.pl.y)]); t.hidden = false; t.classList.remove('on'); void t.offsetWidth; t.classList.add('on');
    clearTimeout(showReg._h); showReg._h = setTimeout(() => { t.hidden = true; }, 2200);
  }
  function toast(m) {
    const t = $('#stToast');
    if (!t) { const g = $('#toast'); if (g) { g.textContent = m; g.classList.add('on'); setTimeout(() => g.classList.remove('on'), 2000); } return; }
    t.textContent = m; t.hidden = false; t.classList.remove('on'); void t.offsetWidth; t.classList.add('on');
    clearTimeout(showReg._h); showReg._h = setTimeout(() => { t.hidden = true; }, 2000);
  }
  function fade(on) { const f = $('#stFade'); if (f) f.classList.toggle('on', on); return wait(320); }
  async function flash() { const f = $('#stFade'); if (!f) return; f.classList.add('flash'); await wait(650); f.classList.remove('flash'); }
  async function intro() {
    W3.busy = true;
    await say([L('Uma fenda se abriu no céu e começou a soltar criaturas holográficas instáveis.', 'A rift opened in the sky and began releasing unstable holographic creatures.'),
      L('Hoje é o seu primeiro dia como duelista. O Mestre Oren está esperando na frente do laboratório.', 'Today is your first day as a duelist. Master Oren is waiting in front of the lab.'),
      L('Ande com as setas/WASD ou o direcional. A (ou Espaço) fala e confirma. B (ou Esc) abre o menu.', 'Move with arrows/WASD or the D-pad. A (or Space) talks and confirms. B (or Esc) opens the menu.')]);
    W3.busy = false;
  }

  /* ============ entrada ============ */
  document.addEventListener('keydown', e => {
    if (!W3.on || !$('#stWorld') || $('#s-story').hidden) return;
    if (e.target && /INPUT|TEXTAREA|SELECT/.test(e.target.tagName)) return;
    const k = e.code;
    if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'KeyW', 'KeyA', 'KeyS', 'KeyD'].includes(k)) { W3.keys[k] = true; e.preventDefault(); }
    if (e.repeat) return;
    if (k === 'Space' || k === 'Enter' || k === 'KeyZ') { e.preventDefault(); press('a'); }
    else if (k === 'Escape' || k === 'KeyX' || k === 'Backspace') { e.preventDefault(); if ($('#stPanel') && !$('#stPanel').hidden) closePanel(); else press('b'); }
    else if (k === 'KeyM') press('menu');
  });
  document.addEventListener('keyup', e => { W3.keys[e.code] = false; });
  window.addEventListener('blur', () => { W3.keys = {}; W3.held = null; });
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-sa]');
    if (!b || b.disabled) return;
    e.preventDefault(); e.stopPropagation();
    const a = b.dataset.sa, v = b.dataset.v;
    switch (a) {
      case 'av': W3.pickAv = v; for (const x of document.querySelectorAll('.st-av')) x.classList.toggle('on', x.dataset.v === v); sfx('click'); break;
      case 'newgame': {
        if (ST.started && !confirm(L('Começar um novo jogo apaga o progresso da história. Continuar?', 'Starting a new game erases your story progress. Continue?'))) return;
        ST = freshSave(); ST.started = true; ST.av = W3.pickAv || 'rafa'; save(true); sfx('scan');
        const root = $('#stRoot'); root.innerHTML = ''; buildDOM(root); build().catch(err => console.warn('story', err)); break;
      }
      case 'continue': { const root = $('#stRoot'); root.innerHTML = ''; buildDOM(root); build().catch(err => console.warn('story', err)); break; }
      case 'menu': press('menu'); break;
      case 'close': closePanel(true); break;
      case 'mtab': openMenu(v); sfx('click'); break;
      case 'tm': toggleTeam(v); break;
      case 'dg': toggleDeck(ST.dG, v); break;
      case 'dh': toggleDeck(ST.dH, v); break;
      case 'usetonic': if (ST.items.tonic > 0 && !ST.tonicOn) { ST.items.tonic--; ST.tonicOn = true; sfx('ach'); save(true); hud(); openMenu(); } break;
      case 'save': save(); break;
      case 'quit': closePanel(true); save(true); try { DH().show('menu'); } catch (er) {} break;
      case 'buy': buy(v); break;
      case 'stab': shopTab = v; sfx('click'); openShop(); break;
      case 'buymon': buyMon(v); break;
      case 'buyball': buyBall(v); break;
      case 'starter': if (W3.onStarter) { sfx('cheer'); W3.onStarter(v); } break;
    }
  }, true);
  window.addEventListener('dh-ball', () => {
    const pn = $('#stPanel'); if (!pn || pn.hidden) return;
    if (pn.querySelector('.st-tabs [data-sa="stab"]')) openShop(); else if (menuTab === 'bag') openMenu();
  });
  // botão "História" do menu principal
  document.addEventListener('click', e => {
    const b = e.target.closest('[data-a="story"]');
    if (!b || b.disabled) return;
    e.stopImmediatePropagation(); e.preventDefault();
    openStory();
  }, true);

  /* ============ estilos ============ */
  function injectCSS() {
    if ($('#stCSS')) return;
    const st = document.createElement('style'); st.id = 'stCSS';
    st.textContent = `
body.st-live #tbar,body.st-live #tabbar{display:none!important}
#s-story{position:fixed;inset:0;z-index:58;background:#0c1222}
#s-story[hidden]{display:none!important}
#stRoot{position:absolute;inset:0}
.st-world{position:absolute;inset:0;overflow:hidden;user-select:none;-webkit-user-select:none;touch-action:none}
.st-stage{position:absolute;inset:0}.st-stage canvas{width:100%!important;height:100%!important;display:block}
.st-load{position:absolute;inset:0;display:grid;place-items:center;color:#fff;font:600 18px var(--disp,sans-serif);background:radial-gradient(#1a2a4a,#0b1222)}
.st-fade{position:absolute;inset:0;background:#000;opacity:0;pointer-events:none;transition:opacity .3s}.st-fade.on{opacity:1}
.st-fade.flash{animation:stFl .65s steps(1) forwards}
@keyframes stFl{0%{opacity:1;background:#fff}15%{opacity:0}30%{opacity:1;background:#fff}45%{opacity:0}60%{opacity:1;background:#000}100%{opacity:1;background:#000}}
.st-top{position:absolute;left:10px;right:10px;top:calc(8px + env(safe-area-inset-top,0px));display:flex;gap:8px;align-items:center;pointer-events:none}
.st-reg,.st-coins{background:rgba(10,16,34,.78);color:#fff;border:1px solid rgba(255,255,255,.18);border-radius:12px;padding:6px 12px;font:600 14px var(--disp,sans-serif)}
.st-coins{margin-left:auto;color:#ffd166}.st-coins b{color:#fff}.st-coins i{font-style:normal;margin-left:6px;color:#7dffa8}
.st-mbtn{pointer-events:auto;width:42px;height:38px;border-radius:12px;border:1px solid rgba(255,255,255,.25);background:rgba(10,16,34,.85);color:#fff;font-size:20px;cursor:pointer}
.st-toast{position:absolute;left:50%;top:22%;transform:translateX(-50%);background:rgba(10,16,34,.86);color:#fff;padding:10px 22px;border-radius:14px;font:700 20px var(--disp,sans-serif);border:1px solid rgba(94,240,255,.5);pointer-events:none}
.st-toast.on{animation:stT 2.2s ease forwards}@keyframes stT{0%{opacity:0;transform:translate(-50%,-10px)}12%{opacity:1;transform:translate(-50%,0)}80%{opacity:1}100%{opacity:0}}
.st-pad{position:absolute;left:calc(14px + env(safe-area-inset-left,0px));bottom:calc(14px + env(safe-area-inset-bottom,0px));width:156px;height:156px;display:grid;grid-template:repeat(3,1fr)/repeat(3,1fr)}
.st-pad button{border:0;background:rgba(10,16,34,.62);color:#fff;font-size:18px;border-radius:12px;cursor:pointer;touch-action:none}
.st-pad button.on{background:rgba(94,240,255,.55)}
.st-pad [data-dir=up]{grid-area:1/2}.st-pad [data-dir=left]{grid-area:2/1}.st-pad [data-dir=right]{grid-area:2/3}.st-pad [data-dir=down]{grid-area:3/2}
.st-ab{position:absolute;right:calc(16px + env(safe-area-inset-right,0px));bottom:calc(22px + env(safe-area-inset-bottom,0px));display:flex;gap:14px;align-items:flex-end}
.st-ab button{width:64px;height:64px;border-radius:50%;border:2px solid rgba(255,255,255,.5);font:800 22px var(--disp,sans-serif);color:#fff;cursor:pointer;touch-action:none}
.st-a{background:linear-gradient(#ff6b6b,#c0304a);transform:translateY(-22px)}.st-b{background:linear-gradient(#5b6a9a,#2e3a64);width:54px!important;height:54px!important}
@media (pointer:fine) and (min-width:900px){.st-pad,.st-ab{opacity:.55}}
.st-dlg{position:absolute;left:50%;bottom:calc(12px + env(safe-area-inset-bottom,0px));transform:translateX(-50%);width:min(760px,calc(100% - 24px));min-height:110px;display:flex;gap:12px;background:linear-gradient(180deg,#fbfdff,#e6eefc);color:#152040;border:4px solid #23305c;border-radius:16px;padding:12px 14px;box-shadow:0 10px 30px rgba(0,0,0,.45);z-index:5;cursor:pointer}
.st-face{width:84px;height:84px;flex:none;border-radius:12px;overflow:hidden;background:#cfdcf5;border:2px solid #23305c}.st-face img{width:100%;height:100%;object-fit:cover}
.st-dt{flex:1;min-width:0}.st-dt b{display:block;font:800 15px var(--disp,sans-serif);color:#3a4fb0;margin-bottom:2px}.st-dt p{margin:0;font:600 17px/1.4 var(--body,sans-serif);min-height:48px}
.st-more{position:absolute;right:14px;bottom:8px;font-style:normal;color:#3a4fb0;animation:stB .8s infinite alternate}@keyframes stB{to{transform:translateY(3px)}}
.st-opts{display:flex;gap:8px;margin-top:8px;flex-wrap:wrap}
.st-panel{position:absolute;inset:0;background:rgba(4,8,20,.6);display:grid;place-items:center;z-index:6;padding:12px}
.st-pbox{background:linear-gradient(180deg,#152245,#0d1630);color:#fff;border:1px solid rgba(94,240,255,.35);border-radius:18px;padding:16px;width:min(460px,100%);max-height:calc(100% - 24px);overflow:auto;box-shadow:0 20px 60px rgba(0,0,0,.5)}
.st-pbox.wide{width:min(760px,100%)}
.st-pbox h3{margin:0 0 8px;font:800 22px var(--disp,sans-serif)}
.st-ph{display:flex;align-items:center;justify-content:space-between}.st-x{background:none;border:0;color:#fff;font-size:22px;cursor:pointer}
.st-tabs{display:flex;gap:6px;margin:6px 0 10px}.st-tabs button{flex:1;padding:8px;border-radius:10px;border:1px solid rgba(255,255,255,.2);background:rgba(255,255,255,.06);color:#cfe;font:700 14px var(--disp,sans-serif);cursor:pointer}.st-tabs .on{background:#1f8aaa;color:#fff}
.st-row{display:flex;gap:8px;justify-content:flex-end;margin-top:12px;flex-wrap:wrap}
.st-pbox .mut{color:#9fb0d6;font-size:14px}.st-pbox .sm{font-size:12px}
.st-items{display:flex;flex-direction:column;gap:8px}
.st-mitem img{width:46px;height:46px;border-radius:10px;object-fit:cover;flex:none}
.st-item>div{flex:1;min-width:0}
.st-h4{margin:14px 0 4px;font:800 14px var(--disp,sans-serif);letter-spacing:.04em}
.st-bi{width:34px;height:34px;border-radius:50%;flex:none;box-shadow:inset -4px -6px 0 rgba(0,0,0,.28),inset 3px 4px 0 rgba(255,255,255,.35)}
.st-bi.ouro{background:linear-gradient(135deg,#fff3b0,#ffc933 45%,#b8860b)}
.st-bi.arco{background:conic-gradient(#ff5a5a,#ffd166,#7dffa8,#5ef0ff,#8e7dff,#ff5fa2,#ff5a5a)}
.st-bi.galaxia{background:radial-gradient(circle at 30% 30%,#fff 0 6%,transparent 7%),radial-gradient(circle at 65% 60%,#fff 0 4%,transparent 5%),#3a2a8a}.st-item{display:flex;align-items:center;gap:10px;background:rgba(255,255,255,.06);border-radius:12px;padding:8px 10px}
.st-item>i{font-style:normal;font-size:24px;width:34px;text-align:center;color:#5ef0ff}.st-item>div{flex:1;min-width:0}.st-item b{display:block}.st-item small{color:#9fb0d6}
.st-tag{color:#7dffa8;font-weight:700}
.st-wallet{margin-bottom:8px;color:#ffd166}.st-msg{background:rgba(125,255,168,.12);color:#7dffa8;border-radius:10px;padding:6px 10px;margin-bottom:8px}
.st-mons{display:grid;grid-template-columns:repeat(auto-fill,minmax(130px,1fr));gap:8px}
.st-mon{position:relative;display:flex;flex-direction:column;align-items:center;gap:2px;background:rgba(255,255,255,.06);border:2px solid transparent;border-radius:12px;padding:6px;color:#fff;cursor:pointer}
.st-mon.on{border-color:#5ef0ff}.st-mon img{width:100%;aspect-ratio:4/5;object-fit:cover;border-radius:8px}.st-mon small{color:#9fb0d6;font-size:11px}
.st-mon em{position:absolute;top:8px;left:8px;background:#ffd166;color:#1b1400;font:800 11px var(--disp,sans-serif);padding:2px 6px;border-radius:6px;font-style:normal}.st-mon em.s{background:#5ef0ff;color:#002}
.st-cgrid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px;margin:8px 0}
.st-cc{display:flex;flex-direction:column;gap:2px;text-align:left;background:rgba(255,255,255,.05);border:2px solid rgba(255,255,255,.12);border-left:5px solid var(--cc);border-radius:10px;padding:8px;color:#fff;cursor:pointer}
.st-cc.on{border-color:var(--cc);background:rgba(255,255,255,.12)}.st-cc em{font:700 10px var(--disp,sans-serif);color:var(--cc);font-style:normal}.st-cc small{color:#9fb0d6;font-size:11px}
.st-starters{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}
.st-starter{display:flex;flex-direction:column;align-items:center;gap:4px;background:rgba(255,255,255,.06);border:2px solid var(--ec);border-radius:14px;padding:8px;color:#fff;cursor:pointer;transition:transform .15s}
.st-starter:hover{transform:translateY(-3px)}.st-starter img{width:100%;aspect-ratio:4/5;object-fit:cover;border-radius:10px}.st-starter small{color:var(--ec)}
.st-pbox.end{text-align:center}.st-pbox.end small{color:#7dffa8;font:800 13px var(--disp,sans-serif)}.st-badge{font-size:64px;color:#7dffa8;text-shadow:0 0 20px #7dffa8;margin:6px 0}
.st-title{position:absolute;inset:0;display:grid;place-items:center;padding:16px;overflow:auto}
.st-tbg{position:absolute;inset:0;background:radial-gradient(ellipse at 70% 10%,rgba(123,75,214,.6),transparent 55%),linear-gradient(180deg,#1b2a5a,#0b1430 60%,#173a2a)}
.st-tbox{position:relative;max-width:720px;width:100%;text-align:center;color:#fff}
.st-tbox small{color:#5ef0ff;font:800 14px var(--disp,sans-serif);letter-spacing:.2em}
.st-tbox h1{margin:6px 0 8px;font:800 40px/1.1 var(--disp,sans-serif)}.st-tbox h1 b{display:block;font-size:26px;color:#ffd166}
.st-tbox p{color:#c4d0ee;max-width:560px;margin:0 auto 14px}
.st-avs{display:flex;gap:8px;justify-content:center;flex-wrap:wrap;margin-bottom:16px}
.st-av{width:104px;display:flex;flex-direction:column;align-items:center;gap:4px;padding:6px;border-radius:14px;border:2px solid rgba(255,255,255,.15);background:rgba(255,255,255,.06);color:#fff;cursor:pointer}
.st-av.on{border-color:#5ef0ff;background:rgba(94,240,255,.15)}.st-av img{width:88px;height:88px;object-fit:cover;border-radius:10px}
.st-trow{display:flex;gap:10px;justify-content:center}
@media (max-width:600px){.st-pad{width:138px;height:138px}.st-ab button{width:58px;height:58px}.st-dlg{bottom:calc(166px + env(safe-area-inset-bottom,0px))}.st-face{width:60px;height:60px}.st-dt p{font-size:15px}.st-tbox h1{font-size:30px}.st-starters{grid-template-columns:repeat(3,1fr);gap:6px}}
`;
    document.head.appendChild(st);
  }

  /* ============ integração com o jogo ============ */
  function patchGame() {
    const dh = DH();
    if (!dh.show || dh._storyPatched) return;
    const orig = dh.show;
    dh.show = function (scr) {
      if (scr === 'story') {
        try { const p = $('#s-portal'); if (p) p.hidden = true; } catch (e) {}
        const r = orig.apply(this, arguments);
        showScreen();
        return r;
      }
      if (W3.r && !(PT().PORT && PT().PORT.custom)) dispose();
      else if (W3.r && scr !== 'portal') dispose();
      document.body.classList.remove('st-live');
      const s = $('#s-story'); if (s) s.hidden = true;
      return orig.apply(this, arguments);
    };
    dh._storyPatched = true;
  }
  (function waitBoot() { if (window.__DH && window.__DH.show && window.__DH._portalPatched) { patchGame(); return; } setTimeout(waitBoot, 60); })();
  window.__STORY = { open: openStory, render: renderStory, get ST() { return ST; }, W3, MAP: G, tile, dispose, save, _press: press, _duel: duel,
    _tp(x, y, f) { placeChar(W3.pl, x, y, f || 'down'); ST.x = x; ST.y = y; ST.f = f || 'down'; if (W3.fol) { const p = tw(x, y + 1); W3.fol.x = x; W3.fol.y = y + 1; W3.fol.g.position.set(p.x, 0, p.z); } W3.lastReg = region(y); snapCam(); hud(); } };
})();
