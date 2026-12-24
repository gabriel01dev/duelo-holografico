// API do Holobeasts (Cloudflare Pages Functions + D1).
// Conta simples (código de amigo + chave secreta do aparelho), Fundadores (100 primeiros),
// clãs com chat, compras de cristais pelo Mercado Pago e a carteira do jogador
// (cristais, skins compradas e Passe Premium ficam no servidor), login com Google ou
// usuário e senha e progresso salvo na nuvem.
// Variável opcional: GOOGLE_CLIENT_ID (ID do cliente OAuth do Google, é público).
// Ligações: DB (D1). Segredo opcional: MP_TOKEN (Access Token de produção do Mercado Pago).

const SITE = 'https://holobeasts.pages.dev';
const FOUNDERS = 100;
const CLAN_MAX = 30;
const PACKS = {
  p1: { cr: 100, price: 4.9, n: '100 cristais' },
  p2: { cr: 550, price: 24.9, n: '550 cristais' },
  p3: { cr: 1200, price: 49.9, n: '1.200 cristais' },
  p4: { cr: 2600, price: 99.9, n: '2.600 cristais' },
};
const CORS = {
  'access-control-allow-origin': '*',
  'access-control-allow-methods': 'GET,POST,OPTIONS',
  'access-control-allow-headers': 'content-type,x-code,x-key,x-painel',
  'access-control-max-age': '86400',
};
const J = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { ...CORS, 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } });
const now = () => Date.now();

const SCHEMA = [
  `CREATE TABLE IF NOT EXISTS players(code TEXT PRIMARY KEY, kh TEXT NOT NULL, nick TEXT, col INTEGER DEFAULT 0, lv INTEGER DEFAULT 1, tr INTEGER DEFAULT 0, fd INTEGER UNIQUE, clan TEXT, cj INTEGER, created INTEGER, seen INTEGER)`,
  `CREATE INDEX IF NOT EXISTS players_clan ON players(clan)`,
  `CREATE TABLE IF NOT EXISTS clans(id TEXT PRIMARY KEY, name TEXT NOT NULL, nk TEXT NOT NULL UNIQUE, tag TEXT, descr TEXT, emb INTEGER DEFAULT 0, col INTEGER DEFAULT 0, owner TEXT, n INTEGER DEFAULT 0, created INTEGER)`,
  `CREATE TABLE IF NOT EXISTS msgs(id INTEGER PRIMARY KEY AUTOINCREMENT, clan TEXT NOT NULL, code TEXT, nick TEXT, k TEXT, t TEXT, ts INTEGER)`,
  `CREATE INDEX IF NOT EXISTS msgs_clan ON msgs(clan, id)`,
  `CREATE TABLE IF NOT EXISTS dels(id INTEGER PRIMARY KEY, clan TEXT, ts INTEGER)`,
  `CREATE TABLE IF NOT EXISTS lim(k TEXT PRIMARY KEY, n INTEGER, exp INTEGER)`,
  `CREATE TABLE IF NOT EXISTS orders(ref TEXT PRIMARY KEY, code TEXT, pack TEXT, ts INTEGER, done INTEGER DEFAULT 0)`,
  `CREATE INDEX IF NOT EXISTS orders_code ON orders(code, done)`,
  `CREATE TABLE IF NOT EXISTS pays(id TEXT PRIMARY KEY, ref TEXT, code TEXT, pack TEXT, cr INTEGER, amount REAL, ack INTEGER DEFAULT 0, ts INTEGER, cred INTEGER DEFAULT 0, rv INTEGER DEFAULT 0)`,
  `CREATE INDEX IF NOT EXISTS pays_code ON pays(code, ack)`,
  `CREATE TABLE IF NOT EXISTS wal(code TEXT PRIMARY KEY, cr INTEGER DEFAULT 0, h TEXT DEFAULT '[]', c TEXT DEFAULT '[]', pr TEXT DEFAULT '', pg TEXT DEFAULT '[]', dy TEXT DEFAULT '{}', mig INTEGER DEFAULT 0, fdg INTEGER DEFAULT 0, v INTEGER DEFAULT 0, up INTEGER)`,
  `CREATE TABLE IF NOT EXISTS txl(id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT, d INTEGER, why TEXT, ts INTEGER)`,
  `CREATE INDEX IF NOT EXISTS txl_code ON txl(code, id)`,
  `CREATE TABLE IF NOT EXISTS keys(kh TEXT PRIMARY KEY, code TEXT NOT NULL, ts INTEGER)`,
  `CREATE INDEX IF NOT EXISTS keys_code ON keys(code)`,
  `CREATE TABLE IF NOT EXISTS ids(kind TEXT NOT NULL, sub TEXT NOT NULL, code TEXT NOT NULL, salt TEXT, ph TEXT, ts INTEGER, PRIMARY KEY(kind, sub))`,
  `CREATE INDEX IF NOT EXISTS ids_code ON ids(code)`,
  `CREATE TABLE IF NOT EXISTS saves(code TEXT PRIMARY KEY, d TEXT, ts INTEGER)`,
  `CREATE TABLE IF NOT EXISTS lses(tok TEXT PRIMARY KEY, code TEXT, st TEXT, nc TEXT, nk TEXT, ts INTEGER)`,
  // v35: dias em que cada jogador abriu o jogo (para medir quem volta), convites e evento semanal
  `CREATE TABLE IF NOT EXISTS act(code TEXT NOT NULL, d INTEGER NOT NULL, PRIMARY KEY(code, d))`,
  `CREATE TABLE IF NOT EXISTS refs(code TEXT PRIMARY KEY, by TEXT NOT NULL, ts INTEGER, ok INTEGER DEFAULT 0)`,
  `CREATE INDEX IF NOT EXISTS refs_by ON refs(by, ok)`,
  `CREATE TABLE IF NOT EXISTS evt(code TEXT NOT NULL, wk INTEGER NOT NULL, pts INTEGER DEFAULT 0, got TEXT DEFAULT '', up INTEGER, PRIMARY KEY(code, wk))`,
  `CREATE INDEX IF NOT EXISTS evt_top ON evt(wk, pts DESC)`,
  // online da versão Godot: fila de partidas, salas e mensagens (retransmitidas pelo servidor)
  `CREATE TABLE IF NOT EXISTS nq(code TEXT PRIMARY KEY, ts INTEGER, tr INTEGER DEFAULT 0, room TEXT, host TEXT)`,
  `CREATE TABLE IF NOT EXISTS nroom(id TEXT PRIMARY KEY, a TEXT NOT NULL, b TEXT NOT NULL, st INTEGER DEFAULT 0, ts INTEGER)`,
  `CREATE INDEX IF NOT EXISTS nroom_b ON nroom(b, st)`,
  `CREATE TABLE IF NOT EXISTS nmsg(id INTEGER PRIMARY KEY AUTOINCREMENT, room TEXT NOT NULL, s INTEGER, d TEXT, ts INTEGER)`,
  `CREATE INDEX IF NOT EXISTS nmsg_room ON nmsg(room, s, id)`,
  // histórico aproximado para quem já existia: o dia em que entrou e o último dia em que foi visto
  `INSERT OR IGNORE INTO act(code,d) SELECT code, CAST((created-10800000)/86400000 AS INTEGER) FROM players WHERE created>0`,
  `INSERT OR IGNORE INTO act(code,d) SELECT code, CAST((seen-10800000)/86400000 AS INTEGER) FROM players WHERE seen>0`,
];
const dayIdx = (t = Date.now()) => Math.floor((t - 10800000) / 86400000); // dia no horário de Brasília
const markAct = (db, code) => db.prepare('INSERT OR IGNORE INTO act(code,d) VALUES(?,?)').bind(code, dayIdx()).run();
let READY = false;
async function ensure(db) {
  if (READY) return;
  await db.batch(SCHEMA.map((q) => db.prepare(q)));
  // colunas novas em tabelas que já existiam (dá erro se já existem: tudo bem)
  for (const q of ['ALTER TABLE pays ADD COLUMN cred INTEGER DEFAULT 0', 'ALTER TABLE pays ADD COLUMN rv INTEGER DEFAULT 0', 'ALTER TABLE nq ADD COLUMN pv INTEGER DEFAULT 1']) {
    try {
      await db.prepare(q).run();
    } catch (e) {}
  }
  READY = true;
}

async function sha(s) {
  const b = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s));
  return [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
}
function rid(n = 8) {
  const A = 'abcdefghijkmnopqrstuvwxyz23456789';
  const r = new Uint8Array(n);
  crypto.getRandomValues(r);
  return [...r].map((x) => A[x % A.length]).join('');
}
// limite simples: no máximo `max` usos da chave `k` por janela de `win` ms
async function limit(db, k, max, win) {
  const t = now();
  const row = await db.prepare('SELECT n, exp FROM lim WHERE k=?').bind(k).first();
  if (!row || row.exp < t) {
    await db.prepare('INSERT INTO lim(k,n,exp) VALUES(?,1,?) ON CONFLICT(k) DO UPDATE SET n=1, exp=excluded.exp').bind(k, t + win).run();
    return true;
  }
  if (row.n >= max) return false;
  await db.prepare('UPDATE lim SET n=n+1 WHERE k=?').bind(k).run();
  return true;
}

// ---------- texto: limpeza e filtro ----------
const ROOTS = ['porra', 'caralh', 'puta', 'puto', 'merda', 'foda', 'fode', 'foder', 'buceta', 'boceta', 'viado', 'arrombad', 'vagabund', 'corno', 'piroca', 'cacete', 'bosta', 'otari', 'retardad', 'nazis', 'hitler', 'estupr', 'pedofil', 'xoxota', 'punhet', 'siriric', 'cuzao', 'desgracad', 'fuck', 'shit', 'bitch', 'nigg', 'putinh', 'putar'];
const SHORT = ['cu', 'cus', 'pnc', 'fdp', 'vsf', 'vtnc', 'tnc', 'pqp', 'krl', 'crl', 'kct', 'pau', 'rola'];
const norm = (s) => String(s || '').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[@4]/g, 'a').replace(/[3]/g, 'e').replace(/[1!]/g, 'i').replace(/[0]/g, 'o').replace(/[$5]/g, 's');
function badWord(w) {
  const n = norm(w).replace(/[^a-z0-9]/g, '');
  return !!n && (SHORT.includes(n) || ROOTS.some((r) => n.startsWith(r)));
}
const hasBad = (s) => (String(s || '').match(/[\p{L}\p{N}@$!]+/gu) || []).some(badWord);
const censor = (s) => String(s).replace(/[\p{L}\p{N}@$!]+/gu, (w) => (badWord(w) ? '*'.repeat(Math.min(8, w.length)) : w));
function clean(s, max) {
  return String(s || '').replace(/[\u0000-\u001f\u007f​-‏‪-‮⁠-⁯]/g, ' ').replace(/\s+/g, ' ').trim().slice(0, max);
}
function noLinks(s) {
  return s
    .replace(/\b(?:https?:\/\/|www\.)\S+/gi, '[link removido]')
    .replace(/\b[a-z0-9-]+\.(?:com|net|org|br|gg|io|me|tv|ly|app|xyz|site|link)(?:\/\S*)?\b/gi, '[link removido]')
    .replace(/(?:\+?55\s*)?\(?\d{2}\)?\s*9?\d{4}[-\s]?\d{4}/g, '[número removido]')
    .replace(/@[a-z0-9_.]{3,}/gi, '[@ removido]');
}

// ---------- conta ----------
async function auth(req, db) {
  const code = String(req.headers.get('x-code') || '');
  const key = String(req.headers.get('x-key') || '');
  if (!/^DH-[A-Z0-9]{6}$/.test(code) || !/^[0-9a-f]{32}$/.test(key)) return null;
  const p = await db.prepare('SELECT * FROM players WHERE code=?').bind(code).first();
  if (!p) return null;
  if (!(await keyOk(db, p, key))) return null;
  const t = now();
  if (t - (Number(p.seen) || 0) > 60000) {
    await db.prepare('UPDATE players SET seen=? WHERE code=?').bind(t, code).run();
    await markAct(db, code);
    p.seen = t;
  }
  return p;
}
async function keyOk(db, p, key) {
  const h = await sha('hb:' + key);
  if (p.kh === h) return true;
  return !!(await db.prepare('SELECT 1 FROM keys WHERE kh=? AND code=?').bind(h, p.code).first());
}
async function body(req, max = 4000) {
  try {
    const t = await req.text();
    if (t.length > max) return {};
    return JSON.parse(t || '{}') || {};
  } catch (e) {
    return {};
  }
}
const ipOf = (req) => req.headers.get('cf-connecting-ip') || '0.0.0.0';

async function reg(req, env, db) {
  const code = String(req.headers.get('x-code') || '');
  const key = String(req.headers.get('x-key') || '');
  if (!/^DH-[A-Z0-9]{6}$/.test(code) || !/^[0-9a-f]{32}$/.test(key)) return J({ ok: false, e: 'dados' }, 400);
  const b = await body(req);
  let nick = clean(b.nick, 18) || 'Duelista';
  if (hasBad(nick)) nick = 'Duelista';
  const col = Math.max(0, Math.min(7, b.col | 0)), lv = Math.max(1, Math.min(999, b.lv | 0)), tr = Math.max(0, Math.min(99999, b.tr | 0));
  const kh = await sha('hb:' + key), t = now();
  let p = await db.prepare('SELECT * FROM players WHERE code=?').bind(code).first();
  const ip = await sha('ip:' + ipOf(req));
  if (p) {
    if (!(await keyOk(db, p, key))) return J({ ok: false, e: 'codigo' }, 401);
    await db.prepare('UPDATE players SET nick=?, col=?, lv=?, tr=?, seen=? WHERE code=?').bind(nick, col, lv, tr, t, code).run();
  } else {
    if (!(await limit(db, 'reg:' + ip, 30, 86400000))) return J({ ok: false, e: 'limite' }, 429);
    try {
      await db.prepare('INSERT INTO players(code,kh,nick,col,lv,tr,created,seen) VALUES(?,?,?,?,?,?,?,?)').bind(code, kh, nick, col, lv, tr, t, t).run();
    } catch (e) {
      return J({ ok: false, e: 'codigo' }, 409);
    }
    p = { code, fd: null, clan: null };
  }
  // fd > 0: número de Fundador; fd < 0: conta de teste que não pode ganhar a vaga
  let fd = p.fd > 0 ? p.fd : null;
  // a vaga só sai para quem já jogou (instalações de teste ou que só abriram o jogo não gastam vaga)
  const jogou = (Number(b.pm) || 0) >= 1 || lv >= 2;
  if (p.fd == null && jogou) {
    const cnt = await db.prepare('SELECT COUNT(*) c FROM players WHERE fd>0').first();
    if ((cnt.c | 0) < FOUNDERS) {
      const lk = 'fdip:' + ip;
      const l = await db.prepare('SELECT n FROM lim WHERE k=?').bind(lk).first();
      if (!l || l.n < 3) {
        const r = await db
          .prepare(`UPDATE players SET fd=(SELECT COALESCE(MAX(fd),0)+1 FROM players) WHERE code=? AND fd IS NULL AND (SELECT COUNT(*) FROM players WHERE fd>0)<?`)
          .bind(code, FOUNDERS)
          .run();
        if (r.meta && r.meta.changes) {
          await db.prepare('INSERT INTO lim(k,n,exp) VALUES(?,1,?) ON CONFLICT(k) DO UPDATE SET n=n+1').bind(lk, 4102444800000).run();
          fd = (await db.prepare('SELECT fd FROM players WHERE code=?').bind(code).first()).fd;
        }
      }
    }
  }
  const left = Math.max(0, FOUNDERS - ((await db.prepare('SELECT COUNT(*) c FROM players WHERE fd>0').first()).c | 0));
  await markAct(db, code);
  // convite: o prêmio sai quando o amigo convidado joga a primeira partida
  const rf = jogou ? await refPay(db, code) : 0;
  return J({ ok: true, fd: fd || null, clan: p.clan || null, left, rf });
}

// ---------- convidar amigos ----------
// O amigo usa o código de quem convidou nos primeiros dias; quando ele joga a primeira partida,
// ele ganha REF_NEW cristais e quem convidou ganha REF_BY (até REF_MAX amigos).
const REF_NEW = 100, REF_BY = 150, REF_MAX = 10, REF_DAYS = 3;
async function refPay(db, code) {
  const r = await db.prepare('SELECT by FROM refs WHERE code=? AND ok=0').bind(code).first();
  if (!r) return 0;
  const u = await db.prepare('UPDATE refs SET ok=1 WHERE code=? AND ok=0').bind(code).run();
  if (!(u.meta && u.meta.changes)) return 0;
  const n = (await db.prepare('SELECT COUNT(*) c FROM refs WHERE by=? AND ok=1').bind(r.by).first()).c | 0;
  const t = now();
  const L = [
    db.prepare('INSERT INTO wal(code,up) VALUES(?,?) ON CONFLICT(code) DO NOTHING').bind(code, t),
    db.prepare('UPDATE wal SET cr=cr+?, v=v+1, up=? WHERE code=?').bind(REF_NEW, t, code),
    db.prepare('INSERT INTO txl(code,d,why,ts) VALUES(?,?,?,?)').bind(code, REF_NEW, 'convite aceito', t),
  ];
  if (n <= REF_MAX)
    L.push(
      db.prepare('INSERT INTO wal(code,up) VALUES(?,?) ON CONFLICT(code) DO NOTHING').bind(r.by, t),
      db.prepare('UPDATE wal SET cr=cr+?, v=v+1, up=? WHERE code=?').bind(REF_BY, t, r.by),
      db.prepare('INSERT INTO txl(code,d,why,ts) VALUES(?,?,?,?)').bind(r.by, REF_BY, 'amigo convidado ' + code, t),
    );
  await db.batch(L);
  return REF_NEW;
}
async function refRoute(req, db, p) {
  if (!(await limit(db, 'rf:' + p.code, 30, 60000))) return J({ ok: false, e: 'limite' }, 429);
  const b = await body(req);
  let e = null, got = 0;
  if (b.c != null) {
    const c = String(b.c || '').toUpperCase().trim();
    const ja = await db.prepare('SELECT 1 FROM refs WHERE code=?').bind(p.code).first();
    const dono = /^DH-[A-Z0-9]{6}$/.test(c) ? await db.prepare("SELECT code,created FROM players WHERE code=? AND kh<>'apagado'").bind(c).first() : null;
    if (ja) e = 'ja';
    else if (!dono) e = 'codigo';
    else if (c === p.code) e = 'proprio';
    else if (now() - (Number(p.created) || 0) > REF_DAYS * 86400000) e = 'antigo';
    else if ((Number(dono.created) || 0) > (Number(p.created) || 0)) e = 'codigo';
    else if (!(await limit(db, 'rfip:' + (await sha('ip:' + ipOf(req))), 3, 30 * 86400000))) e = 'limite';
    else {
      await db.prepare('INSERT INTO refs(code,by,ts,ok) VALUES(?,?,?,0) ON CONFLICT(code) DO NOTHING').bind(p.code, c, now()).run();
      if ((Number(b.pm) || 0) >= 1 || (p.lv | 0) >= 2) got = await refPay(db, p.code);
    }
  }
  const [mine, list] = await db.batch([
    db.prepare('SELECT r.ok, q.nick FROM refs r LEFT JOIN players q ON q.code=r.by WHERE r.code=?').bind(p.code),
    db.prepare('SELECT r.ok, r.ts, q.nick, q.lv FROM refs r LEFT JOIN players q ON q.code=r.code WHERE r.by=? ORDER BY r.ts DESC LIMIT 30').bind(p.code),
  ]);
  const m = (mine.results || [])[0];
  const L = (list.results || []).map((r) => ({ nick: r.nick || 'Duelista', ok: !!r.ok, ts: Number(r.ts) || 0 }));
  return J({
    ok: !e, e, got,
    por: m ? { nick: m.nick || 'Duelista', ok: !!m.ok } : null,
    pode: !m && now() - (Number(p.created) || 0) <= REF_DAYS * 86400000,
    amigos: L, pagos: L.filter((x) => x.ok).length, max: REF_MAX, novo: REF_NEW, por1: REF_BY,
    w: walOut(await walGet(db, p.code)),
  });
}

// ---------- evento semanal ----------
// Os pontos vêm do jogo; o servidor limita quanto pode subir por chamada e por semana,
// guarda o ranking e paga os cristais de cada faixa uma vez por semana.
const EVT_TIERS = [{ p: 15, cr: 50 }, { p: 40, cr: 0 }, { p: 80, cr: 150 }];
const EVT_MAX = 1500;
const weekIdx = (t = now()) => Math.floor((dayIdx(t) + 3) / 7);
async function evtRoute(req, db, p) {
  if (!(await limit(db, 'ev:' + p.code, 40, 60000))) return J({ ok: false, e: 'limite' }, 429);
  const b = await body(req);
  const wk = weekIdx(), t = now();
  await db.prepare('INSERT INTO evt(code,wk,pts,got,up) VALUES(?,?,0,\'\',?) ON CONFLICT(code,wk) DO NOTHING').bind(p.code, wk, t).run();
  let r = await db.prepare('SELECT pts,got,up FROM evt WHERE code=? AND wk=?').bind(p.code, wk).first();
  const want = Math.max(0, Math.min(EVT_MAX, Number(b.pts) | 0));
  if (Number(b.wk) === wk && want > r.pts) {
    // no máximo 60 pontos por minuto desde a última atualização (mais que isso não dá para fazer jogando)
    const cap = r.pts + Math.max(60, Math.floor(((t - (Number(r.up) || t)) / 60000) * 60));
    const np = Math.min(want, cap, EVT_MAX);
    await db.prepare('UPDATE evt SET pts=?, up=? WHERE code=? AND wk=?').bind(np, t, p.code, wk).run();
    r = { ...r, pts: np };
  }
  let got = String(r.got || '').split(',').filter(Boolean).map(Number);
  let cr = 0;
  const tier = Number(b.claim) | 0;
  if (tier >= 1 && tier <= EVT_TIERS.length && !got.includes(tier) && r.pts >= EVT_TIERS[tier - 1].p) {
    const u = await db.prepare('UPDATE evt SET got=? WHERE code=? AND wk=? AND got=?').bind([...got, tier].join(','), p.code, wk, r.got || '').run();
    if (u.meta && u.meta.changes) {
      got = [...got, tier];
      cr = EVT_TIERS[tier - 1].cr;
      if (cr)
        await db.batch([
          db.prepare('INSERT INTO wal(code,up) VALUES(?,?) ON CONFLICT(code) DO NOTHING').bind(p.code, t),
          db.prepare('UPDATE wal SET cr=cr+?, v=v+1, up=? WHERE code=?').bind(cr, t, p.code),
          db.prepare('INSERT INTO txl(code,d,why,ts) VALUES(?,?,?,?)').bind(p.code, cr, 'evento faixa ' + tier, t),
        ]);
    }
  }
  const [top, pos] = await db.batch([
    db.prepare("SELECT e.pts, q.nick, q.col, q.code=? me FROM evt e JOIN players q ON q.code=e.code WHERE e.wk=? AND e.pts>0 AND q.kh<>'apagado' ORDER BY e.pts DESC, e.up ASC LIMIT 20").bind(p.code, wk),
    db.prepare('SELECT COUNT(*)+1 r FROM evt WHERE wk=? AND pts>?').bind(wk, r.pts),
  ]);
  return J({
    ok: true, wk, pts: r.pts, got, cr, rank: r.pts > 0 ? ((pos.results || [])[0] || {}).r | 0 : null,
    top: (top.results || []).map((x) => ({ nick: x.nick || 'Duelista', col: x.col | 0, pts: x.pts | 0, me: !!x.me })),
    w: cr ? walOut(await walGet(db, p.code)) : undefined,
  });
}

// ---------- clãs ----------
const sysMsg = (db, clan, t) => db.prepare('INSERT INTO msgs(clan,code,nick,k,t,ts) VALUES(?,?,?,?,?,?)').bind(clan, '', '', 'sys', t, now());
async function trimMsgs(db, clan) {
  await db.prepare('DELETE FROM msgs WHERE clan=? AND id < (SELECT id FROM msgs WHERE clan=? ORDER BY id DESC LIMIT 1 OFFSET 199)').bind(clan, clan).run();
}
async function clanInfo(db, id) {
  const c = await db.prepare('SELECT id,name,tag,descr,emb,col,owner,n FROM clans WHERE id=?').bind(id).first();
  if (!c) return null;
  const ms = await db.prepare('SELECT code,nick,col,lv,tr,fd,seen FROM players WHERE clan=? ORDER BY tr DESC, cj ASC').bind(id).all();
  const t = now();
  const members = (ms.results || []).map((m) => ({ code: m.code, nick: m.nick, col: m.col, lv: m.lv, tr: m.tr, fd: m.fd > 0 ? m.fd : null, on: t - (m.seen || 0) < 150000 }));
  c.tr = members.reduce((a, m) => a + (m.tr | 0), 0);
  c.n = members.length;
  return { clan: c, members };
}
async function clanLeave(db, p) {
  const id = p.clan;
  await db.prepare('UPDATE players SET clan=NULL, cj=NULL WHERE code=?').bind(p.code).run();
  const left = await db.prepare('SELECT COUNT(*) c FROM players WHERE clan=?').bind(id).first();
  if (!(left.c | 0)) {
    await db.batch([db.prepare('DELETE FROM clans WHERE id=?').bind(id), db.prepare('DELETE FROM msgs WHERE clan=?').bind(id), db.prepare('DELETE FROM dels WHERE clan=?').bind(id)]);
    return;
  }
  const c = await db.prepare('SELECT owner FROM clans WHERE id=?').bind(id).first();
  const st = [db.prepare('UPDATE clans SET n=? WHERE id=?').bind(left.c | 0, id)];
  if (c && c.owner === p.code) {
    const nx = await db.prepare('SELECT code,nick FROM players WHERE clan=? ORDER BY cj ASC LIMIT 1').bind(id).first();
    if (nx) {
      st.push(db.prepare('UPDATE clans SET owner=? WHERE id=?').bind(nx.code, id));
      st.push(sysMsg(db, id, `${p.nick} saiu. ${nx.nick} agora é o líder.`));
    }
  } else st.push(sysMsg(db, id, `${p.nick} saiu do clã.`));
  await db.batch(st);
}

async function clanRoute(path, req, env, db, p) {
  const t = now();
  if (path === 'clans') {
    const q = norm(clean(new URL(req.url).searchParams.get('q'), 20));
    const rs = await db
      .prepare(`SELECT c.id,c.name,c.tag,c.descr,c.emb,c.col,c.n,(SELECT COALESCE(SUM(tr),0) FROM players WHERE clan=c.id) tr FROM clans c WHERE c.nk LIKE ? ORDER BY (c.n<${CLAN_MAX}) DESC, tr DESC, c.n DESC LIMIT 30`)
      .bind('%' + q + '%')
      .all();
    return J({ ok: true, clans: rs.results || [] });
  }
  if (path === 'clan') {
    if (!p.clan) return J({ ok: true, clan: null });
    await db.prepare('UPDATE players SET seen=? WHERE code=?').bind(t, p.code).run();
    const info = await clanInfo(db, p.clan);
    if (!info) {
      await db.prepare('UPDATE players SET clan=NULL WHERE code=?').bind(p.code).run();
      return J({ ok: true, clan: null });
    }
    const ms = await db.prepare('SELECT id,code,nick,k,t,ts FROM msgs WHERE clan=? ORDER BY id DESC LIMIT 60').bind(p.clan).all();
    return J({ ok: true, ...info, msgs: (ms.results || []).reverse() });
  }
  if (path === 'clan/msgs') {
    if (!p.clan) return J({ ok: true, gone: 1 });
    const sp = new URL(req.url).searchParams, after = Math.max(0, parseInt(sp.get('after') || '0', 10) || 0);
    if (sp.get('peek')) {
      const c = await db.prepare("SELECT COUNT(*) c FROM msgs WHERE clan=? AND id>? AND code<>? AND k<>'sys'").bind(p.clan, after, p.code).first();
      return J({ ok: true, n: c.c | 0 });
    }
    await db.prepare('UPDATE players SET seen=? WHERE code=?').bind(t, p.code).run();
    const [ms, dl, on] = await db.batch([
      db.prepare('SELECT id,code,nick,k,t,ts FROM msgs WHERE clan=? AND id>? ORDER BY id ASC LIMIT 60').bind(p.clan, after),
      db.prepare('SELECT id FROM dels WHERE clan=? AND ts>?').bind(p.clan, t - 120000),
      db.prepare('SELECT code FROM players WHERE clan=? AND seen>?').bind(p.clan, t - 150000),
    ]);
    return J({ ok: true, msgs: ms.results || [], del: (dl.results || []).map((x) => x.id), on: (on.results || []).map((x) => x.code) });
  }
  if (req.method !== 'POST') return J({ ok: false, e: 'metodo' }, 405);
  const b = await body(req);
  if (path === 'clan/create') {
    if (p.clan) return J({ ok: false, e: 'ja-tem' });
    const name = clean(b.name, 20), tag = clean(b.tag, 4).toUpperCase(), descr = noLinks(clean(b.descr, 100));
    if (name.length < 3 || !/^[\p{L}\p{N} ._'-]+$/u.test(name)) return J({ ok: false, e: 'nome' });
    if (!/^[A-Z0-9]{2,4}$/.test(tag)) return J({ ok: false, e: 'sigla' });
    if (hasBad(name) || hasBad(tag) || hasBad(descr)) return J({ ok: false, e: 'palavra' });
    if (!(await limit(db, 'cc:' + p.code, 3, 86400000))) return J({ ok: false, e: 'limite' });
    const id = rid(8), nk = norm(name).replace(/\s+/g, ' ');
    try {
      await db.prepare('INSERT INTO clans(id,name,nk,tag,descr,emb,col,owner,n,created) VALUES(?,?,?,?,?,?,?,?,1,?)').bind(id, name, nk, tag, descr, Math.max(0, Math.min(15, b.emb | 0)), Math.max(0, Math.min(7, b.col | 0)), p.code, t).run();
    } catch (e) {
      return J({ ok: false, e: 'nome-em-uso' });
    }
    await db.batch([db.prepare('UPDATE players SET clan=?, cj=?, seen=? WHERE code=?').bind(id, t, t, p.code), sysMsg(db, id, `${p.nick} criou o clã ${name}.`)]);
    return J({ ok: true, id });
  }
  if (path === 'clan/join') {
    if (p.clan) return J({ ok: false, e: 'ja-tem' });
    const id = clean(b.id, 12);
    if (!(await limit(db, 'cj:' + p.code, 10, 3600000))) return J({ ok: false, e: 'limite' });
    const r = await db.prepare(`UPDATE clans SET n=n+1 WHERE id=? AND n<${CLAN_MAX}`).bind(id).run();
    if (!r.meta || !r.meta.changes) {
      const ex = await db.prepare('SELECT id FROM clans WHERE id=?').bind(id).first();
      return J({ ok: false, e: ex ? 'cheio' : 'sem-cla' });
    }
    await db.batch([db.prepare('UPDATE players SET clan=?, cj=?, seen=? WHERE code=?').bind(id, t, t, p.code), sysMsg(db, id, `${p.nick} entrou no clã.`)]);
    return J({ ok: true });
  }
  if (!p.clan) return J({ ok: false, e: 'sem-cla' });
  if (path === 'clan/leave') {
    await clanLeave(db, p);
    return J({ ok: true });
  }
  if (path === 'clan/kick') {
    const c = await db.prepare('SELECT owner FROM clans WHERE id=?').bind(p.clan).first();
    if (!c || c.owner !== p.code) return J({ ok: false, e: 'lider' });
    const tg = await db.prepare('SELECT * FROM players WHERE code=? AND clan=?').bind(String(b.code || ''), p.clan).first();
    if (!tg || tg.code === p.code) return J({ ok: false, e: 'dados' });
    await db.batch([
      db.prepare('UPDATE players SET clan=NULL, cj=NULL WHERE code=?').bind(tg.code),
      db.prepare('UPDATE clans SET n=(SELECT COUNT(*) FROM players WHERE clan=?) WHERE id=?').bind(p.clan, p.clan),
      sysMsg(db, p.clan, `${tg.nick} foi removido do clã.`),
    ]);
    return J({ ok: true });
  }
  if (path === 'clan/msg') {
    const k = b.k === 'duel' ? 'duel' : 'txt';
    let txt;
    if (k === 'duel') {
      txt = String(b.t || '');
      const tg = await db.prepare('SELECT code FROM players WHERE code=? AND clan=?').bind(txt, p.clan).first();
      if (!tg || txt === p.code) return J({ ok: false, e: 'dados' });
    } else {
      txt = censor(noLinks(clean(b.t, 200)));
      if (!txt) return J({ ok: false, e: 'vazio' });
    }
    const last = await db.prepare('SELECT ts FROM msgs WHERE clan=? AND code=? ORDER BY id DESC LIMIT 1').bind(p.clan, p.code).first();
    if (last && t - last.ts < 1200) return J({ ok: false, e: 'rapido' });
    if (!(await limit(db, 'msg:' + p.code, 40, 60000))) return J({ ok: false, e: 'limite' });
    await db.batch([
      db.prepare('INSERT INTO msgs(clan,code,nick,k,t,ts) VALUES(?,?,?,?,?,?)').bind(p.clan, p.code, p.nick, k, txt, t),
      db.prepare('UPDATE players SET seen=? WHERE code=?').bind(t, p.code),
    ]);
    if (Math.random() < 0.1) await trimMsgs(db, p.clan);
    return J({ ok: true });
  }
  if (path === 'clan/del') {
    const id = b.id | 0;
    const m = await db.prepare('SELECT code FROM msgs WHERE id=? AND clan=?').bind(id, p.clan).first();
    if (!m) return J({ ok: false, e: 'dados' });
    const c = await db.prepare('SELECT owner FROM clans WHERE id=?').bind(p.clan).first();
    if (m.code !== p.code && (!c || c.owner !== p.code)) return J({ ok: false, e: 'lider' });
    await db.batch([db.prepare('DELETE FROM msgs WHERE id=?').bind(id), db.prepare('INSERT OR REPLACE INTO dels(id,clan,ts) VALUES(?,?,?)').bind(id, p.clan, t), db.prepare('DELETE FROM dels WHERE ts<?').bind(t - 600000)]);
    return J({ ok: true });
  }
  if (path === 'clan/edit') {
    const c = await db.prepare('SELECT owner FROM clans WHERE id=?').bind(p.clan).first();
    if (!c || c.owner !== p.code) return J({ ok: false, e: 'lider' });
    const descr = noLinks(clean(b.descr, 100));
    if (hasBad(descr)) return J({ ok: false, e: 'palavra' });
    await db.prepare('UPDATE clans SET descr=?, emb=?, col=? WHERE id=?').bind(descr, Math.max(0, Math.min(15, b.emb | 0)), Math.max(0, Math.min(7, b.col | 0)), p.clan).run();
    return J({ ok: true });
  }
  return J({ ok: false, e: 'rota' }, 404);
}

// ---------- online (versão Godot): retransmissão por consulta longa ----------
const NQ_TTL = 12000;
const NET_MAX = 16000;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function netClean(db, t) {
  await db.batch([
    db.prepare('DELETE FROM nmsg WHERE ts<?').bind(t - 3 * 3600000),
    db.prepare('DELETE FROM nroom WHERE ts<?').bind(t - 3 * 3600000),
    db.prepare('DELETE FROM nq WHERE ts<?').bind(t - 120000),
  ]);
}
async function netRoom(db, id, p) {
  const r = await db.prepare('SELECT * FROM nroom WHERE id=?').bind(String(id || '').slice(0, 16)).first();
  if (!r || (r.a !== p.code && r.b !== p.code)) return null;
  r.side = r.a === p.code ? 0 : 1;
  r.foe = r.side ? r.a : r.b;
  return r;
}
async function pubInfo(db, code) {
  const f = await db.prepare('SELECT code,nick,col,lv,tr,fd,clan,seen FROM players WHERE code=?').bind(code).first();
  if (!f) return null;
  return { code: f.code, nick: f.nick || 'Duelista', col: f.col | 0, lv: f.lv | 0, tr: f.tr | 0, fd: f.fd > 0 ? f.fd : null, on: now() - (Number(f.seen) || 0) < 150000 };
}
async function netRoute(path, req, db, p) {
  if (req.method !== 'POST') return J({ ok: false, e: 'metodo' }, 405);
  const b = await body(req, NET_MAX + 200);
  const t = now();
  if (path === 'net/hi') {
    // presença + convites recebidos nos últimos 60 s
    await db.prepare('UPDATE players SET seen=? WHERE code=?').bind(t, p.code).run();
    const rs = await db.prepare('SELECT r.id, r.a, pl.nick, pl.col, pl.lv FROM nroom r JOIN players pl ON pl.code=r.a WHERE r.b=? AND r.st=0 AND r.ts>? ORDER BY r.ts DESC LIMIT 5').bind(p.code, t - 60000).all();
    return J({ ok: true, inv: (rs.results || []).map((x) => ({ room: x.id, code: x.a, nick: x.nick || 'Duelista', col: x.col | 0, lv: x.lv | 0 })) });
  }
  if (path === 'net/who') {
    const L = (Array.isArray(b.codes) ? b.codes : []).filter((c) => typeof c === 'string' && /^DH-[A-Z0-9]{6}$/.test(c)).slice(0, 60);
    if (!L.length) return J({ ok: true, list: [] });
    const rs = await db.prepare(`SELECT code,nick,col,lv,tr,fd,seen FROM players WHERE code IN (${L.map(() => '?').join(',')})`).bind(...L).all();
    return J({ ok: true, list: (rs.results || []).map((f) => ({ code: f.code, nick: f.nick || 'Duelista', col: f.col | 0, lv: f.lv | 0, tr: f.tr | 0, fd: f.fd > 0 ? f.fd : null, on: t - (Number(f.seen) || 0) < 150000 })) });
  }
  if (path === 'net/find') {
    if (Math.random() < 0.05) await netClean(db, t);
    const me = await db.prepare('SELECT * FROM nq WHERE code=?').bind(p.code).first();
    if (me && me.room) {
      await db.prepare('DELETE FROM nq WHERE code=?').bind(p.code).run();
      return J({ ok: true, room: me.room, host: false, foe: await pubInfo(db, me.host) });
    }
    if (!(await limit(db, 'nf:' + p.code, 60, 60000))) return J({ ok: false, e: 'limite' });
    const tr = Math.max(0, b.tr | 0);
    // versão da física da partida: só junta jogadores com a mesma (clientes antigos não mandam = 1)
    const pv = Math.max(1, Math.min(99, b.pv | 0));
    const o = await db.prepare('SELECT code FROM nq WHERE code<>? AND room IS NULL AND ts>? AND COALESCE(pv,1)=? ORDER BY ABS(tr-?) ASC, ts ASC LIMIT 1').bind(p.code, t - NQ_TTL, pv, tr).first();
    if (o) {
      const id = rid(10);
      const r = await db.prepare('UPDATE nq SET room=?, host=? WHERE code=? AND room IS NULL').bind(id, p.code, o.code).run();
      if (r.meta && r.meta.changes) {
        await db.batch([db.prepare('INSERT INTO nroom(id,a,b,st,ts) VALUES(?,?,?,1,?)').bind(id, p.code, o.code, t), db.prepare('DELETE FROM nq WHERE code=?').bind(p.code)]);
        return J({ ok: true, room: id, host: true, foe: await pubInfo(db, o.code) });
      }
    }
    await db.prepare('INSERT INTO nq(code,ts,tr,room,host,pv) VALUES(?,?,?,NULL,NULL,?) ON CONFLICT(code) DO UPDATE SET ts=excluded.ts, tr=excluded.tr, pv=excluded.pv').bind(p.code, t, tr, pv).run();
    const n = await db.prepare('SELECT COUNT(*) c FROM nq WHERE ts>? AND room IS NULL AND COALESCE(pv,1)=?').bind(t - NQ_TTL, pv).first();
    return J({ ok: true, wait: true, n: n.c | 0 });
  }
  if (path === 'net/cancel') {
    await db.prepare('DELETE FROM nq WHERE code=? AND room IS NULL').bind(p.code).run();
    return J({ ok: true });
  }
  if (path === 'net/inv') {
    const to = String(b.to || '');
    if (!/^DH-[A-Z0-9]{6}$/.test(to) || to === p.code) return J({ ok: false, e: 'dados' });
    if (!(await limit(db, 'ni:' + p.code, 20, 600000))) return J({ ok: false, e: 'limite' });
    const f = await pubInfo(db, to);
    if (!f) return J({ ok: false, e: 'sem-jogador' });
    const id = rid(10);
    await db.batch([
      db.prepare('UPDATE nroom SET st=2 WHERE a=? AND b=? AND st=0').bind(p.code, to),
      db.prepare('INSERT INTO nroom(id,a,b,st,ts) VALUES(?,?,?,0,?)').bind(id, p.code, to, t),
    ]);
    return J({ ok: true, room: id, foe: f });
  }
  const r = await netRoom(db, b.room, p);
  if (!r) return J({ ok: false, e: 'sala' });
  if (path === 'net/ans') {
    if (r.side !== 1 || r.st !== 0) return J({ ok: false, e: 'sala' });
    const ok = !!b.ok && t - r.ts < 90000;
    await db.prepare('UPDATE nroom SET st=?, ts=? WHERE id=? AND st=0').bind(ok ? 1 : 3, t, r.id).run();
    return J({ ok: true, st: ok ? 1 : 3, foe: ok ? await pubInfo(db, r.a) : null });
  }
  if (path === 'net/st') return J({ ok: true, st: r.st });
  if (path === 'net/bye') {
    await db.prepare('UPDATE nroom SET st=2 WHERE id=?').bind(r.id).run();
    return J({ ok: true });
  }
  if (path === 'net/tx') {
    if (r.st !== 1) return J({ ok: false, e: 'fechada' });
    const d = JSON.stringify(b.a === undefined ? null : b.a);
    if (d.length > NET_MAX) return J({ ok: false, e: 'grande' });
    if (!(await limit(db, 'nt:' + p.code, 240, 60000))) return J({ ok: false, e: 'limite' });
    const res = await db.prepare('INSERT INTO nmsg(room,s,d,ts) VALUES(?,?,?,?)').bind(r.id, r.side, d, t).run();
    return J({ ok: true, id: res.meta ? res.meta.last_row_id : 0 });
  }
  if (path === 'net/rx') {
    // espera até `w` segundos por mensagens novas do rival
    const after = Math.max(0, Number(b.after) || 0);
    const until = t + Math.max(0, Math.min(20, Number(b.w) || 0)) * 1000;
    const other = 1 - r.side;
    for (;;) {
      const rs = await db.prepare('SELECT id,d FROM nmsg WHERE room=? AND s=? AND id>? ORDER BY id ASC LIMIT 30').bind(r.id, other, after).all();
      const L = rs.results || [];
      if (L.length || now() >= until) {
        const st = L.length ? r.st : ((await db.prepare('SELECT st FROM nroom WHERE id=?').bind(r.id).first()) || { st: 2 }).st;
        return J({ ok: true, st, msgs: L.map((m) => { let v = null; try { v = JSON.parse(m.d); } catch (e) {} return { id: m.id, a: v }; }) });
      }
      await sleep(400);
    }
  }
  return J({ ok: false, e: 'rota' }, 404);
}

// ---------- pagamentos (Mercado Pago, Checkout Pro) ----------
async function mp(env, path, opt = {}) {
  const r = await fetch('https://api.mercadopago.com' + path, {
    ...opt,
    headers: { authorization: 'Bearer ' + env.MP_TOKEN, 'content-type': 'application/json', ...(opt.headers || {}) },
  });
  return r.json().catch(() => ({}));
}
const REF_RE = /^(DH-[A-Z0-9]{6})\.(p[1-4])\.([a-z0-9]{8})$/;
async function credit(db, pay) {
  if (!pay || pay.status !== 'approved' || pay.currency_id !== 'BRL') return false;
  const m = REF_RE.exec(String(pay.external_reference || ''));
  if (!m) return false;
  const P = PACKS[m[2]];
  if (!P || Number(pay.transaction_amount) + 0.001 < P.price) return false;
  const id = String(pay.id);
  await db.batch([
    // primeira compra aprovada do jogador vem com os cristais em dobro
    db.prepare('INSERT INTO pays(id,ref,code,pack,cr,amount,ack,ts,cred,rv) VALUES(?,?,?,?,CASE WHEN EXISTS(SELECT 1 FROM pays WHERE code=? AND cred=1) THEN ? ELSE ? END,?,0,?,0,0) ON CONFLICT(id) DO NOTHING').bind(id, m[0], m[1], m[2], m[1], P.cr, P.cr * 2, Number(pay.transaction_amount), now()),
    db.prepare('UPDATE orders SET done=1 WHERE ref=?').bind(m[0]),
    db.prepare('INSERT INTO wal(code,up) VALUES(?,?) ON CONFLICT(code) DO NOTHING').bind(m[1], now()),
    db.prepare("INSERT INTO txl(code,d,why,ts) SELECT code,cr,'compra '||id,? FROM pays WHERE id=? AND cred=0").bind(now(), id),
    db.prepare('UPDATE wal SET cr=cr+(SELECT cr FROM pays WHERE id=?), v=v+1, up=? WHERE code=? AND EXISTS(SELECT 1 FROM pays WHERE id=? AND cred=0)').bind(id, now(), m[1], id),
    db.prepare('UPDATE pays SET cred=1 WHERE id=?').bind(id),
  ]);
  return true;
}
// reembolso ou contestação: tira os cristais de volta (uma vez só)
async function reverse(db, pay) {
  if (!pay || !['refunded', 'charged_back'].includes(pay.status)) return false;
  const id = String(pay.id);
  await db.batch([
    db.prepare("INSERT INTO txl(code,d,why,ts) SELECT code,-cr,'estorno '||id,? FROM pays WHERE id=? AND cred=1 AND rv=0").bind(now(), id),
    db.prepare('UPDATE wal SET cr=cr-(SELECT cr FROM pays WHERE id=?), v=v+1, up=? WHERE code=(SELECT code FROM pays WHERE id=?) AND EXISTS(SELECT 1 FROM pays WHERE id=? AND cred=1 AND rv=0)').bind(id, now(), id, id),
    db.prepare('UPDATE pays SET rv=1 WHERE id=? AND cred=1').bind(id),
  ]);
  return true;
}
async function payRoute(path, req, env, db, ctx) {
  if (path === 'pay/hook') {
    // aviso do Mercado Pago: sempre confere o pagamento direto na API antes de liberar
    const u = new URL(req.url);
    let id = u.searchParams.get('data.id') || u.searchParams.get('id') || '';
    let type = u.searchParams.get('type') || u.searchParams.get('topic') || '';
    if (req.method === 'POST') {
      const b = await body(req);
      if (b && b.data && b.data.id) id = String(b.data.id);
      if (b && b.type) type = b.type;
    }
    if (env.MP_TOKEN && /^\d{1,20}$/.test(id) && (type === 'payment' || type === '')) {
      const pay = await mp(env, '/v1/payments/' + id);
      if (!(await credit(db, pay))) await reverse(db, pay);
    }
    return new Response('ok', { status: 200 });
  }
  const p = await auth(req, db);
  if (!p) return J({ ok: false, e: 'conta' }, 401);
  const b = req.method === 'POST' ? await body(req) : {};
  if (path === 'pay/new') {
    if (!env.MP_TOKEN) return J({ ok: false, e: 'desligado' });
    const P = PACKS[b.pack];
    if (!P) return J({ ok: false, e: 'pacote' }, 400);
    if (!(await limit(db, 'po:' + p.code, 12, 3600000))) return J({ ok: false, e: 'limite' }, 429);
    const ref = `${p.code}.${b.pack}.${rid(8)}`;
    const pref = await mp(env, '/checkout/preferences', {
      method: 'POST',
      headers: { 'x-idempotency-key': ref },
      body: JSON.stringify({
        items: [{ id: b.pack, title: `Holobeasts - ${P.n}`, description: 'Cristais para usar no jogo Holobeasts', category_id: 'games', quantity: 1, currency_id: 'BRL', unit_price: P.price }],
        external_reference: ref,
        notification_url: SITE + '/api/v1/pay/hook',
        back_urls: { success: SITE + '/obrigado.html', pending: SITE + '/obrigado.html', failure: SITE + '/obrigado.html?f=1' },
        auto_return: 'approved',
        statement_descriptor: 'HOLOBEASTS',
        payment_methods: { installments: 1 },
        metadata: { code: p.code, pack: b.pack },
      }),
    });
    if (!pref || !pref.init_point) return J({ ok: false, e: 'mp' }, 502);
    await db.prepare('INSERT INTO orders(ref,code,pack,ts,done) VALUES(?,?,?,?,0)').bind(ref, p.code, b.pack, now()).run();
    return J({ ok: true, url: pref.init_point });
  }
  if (path === 'pay/claim') {
    let pend = false;
    if (env.MP_TOKEN) {
      const os = await db.prepare('SELECT ref FROM orders WHERE code=? AND done=0 AND ts>? ORDER BY ts DESC LIMIT 3').bind(p.code, now() - 3 * 86400000).all();
      const L = os.results || [];
      if (L.length && (await limit(db, 'ps:' + p.code, 1, 6000))) {
        for (const o of L) {
          const r = await mp(env, '/v1/payments/search?external_reference=' + encodeURIComponent(o.ref));
          for (const pay of (r && r.results) || []) {
            if (!(await credit(db, pay)) && pay && (pay.status === 'pending' || pay.status === 'in_process')) pend = true;
          }
        }
      }
    }
    const rs = await db.prepare('SELECT id,cr,pack FROM pays WHERE code=? AND ack=0 AND cred=1 LIMIT 20').bind(p.code).all();
    return J({ ok: true, items: rs.results || [], pend, w: walOut(await walGet(db, p.code)) });
  }
  if (path === 'pay/ack') {
    const ids = (Array.isArray(b.ids) ? b.ids : []).map(String).filter((x) => /^\d{1,20}$/.test(x)).slice(0, 20);
    if (ids.length) await db.prepare(`UPDATE pays SET ack=1 WHERE code=? AND id IN (${ids.map(() => '?').join(',')})`).bind(p.code, ...ids).run();
    return J({ ok: true });
  }
  return J({ ok: false, e: 'rota' }, 404);
}


// ---------- carteira (cristais, skins compradas e Passe Premium no servidor) ----------
const SEASON = 's1';
const AV_IDS = ['me', 'rafa', 'iara', 'dante', 'yumi', 'kael'];
const SKR = { eclipse: 'r', glacial: 'r', magma: 'e', cristal: 'e', holo: 'l', ouro: 'l', inferno: 'm', galaxia: 'm', tempestade: 'm', espectral: 'm', sakura: 'm', abissal: 'm', solar: 'm', glitch: 'm' };
const HSP = { r: 250, e: 450, l: 750, m: 900 };
const CSP = { r: 120, e: 240, l: 480, m: 600 };
const CHP = { comum: 80, rara: 200, lendaria: 500 };
const PR_PRICE = 500;
const PTIERS = 30;
const HSPREM = ['rafa:glacial', 'iara:cristal', 'dante:magma', 'yumi:eclipse', 'kael:holo', 'dante:ouro'];
const prem = (i) => (i % 5 === 0 ? { hs: HSPREM[i / 5 - 1] } : i % 4 === 0 ? { box: i >= 20 ? 'lendaria' : 'rara' } : { cr: i < 10 ? 30 : i < 20 ? 40 : 50 });
const dsPrice = (p) => Math.round((p * 0.7) / 10) * 10;
// Mítica da semana: uma skin Mítica com 25% de desconto, troca toda segunda-feira (horário de Brasília)
const MYK = ['inferno', 'galaxia', 'tempestade', 'espectral', 'sakura', 'abissal', 'solar', 'glitch'];
const weekMyth = (t = now()) => MYK[Math.floor((Math.floor((t - 3 * 3600000) / 86400000) + 3) / 7) % MYK.length];
const mwPrice = (p) => Math.round((p * 0.75) / 10) * 10;
// ganhos grátis por dia (o jogo roda no aparelho, então o servidor só aceita até estes limites)
const EARN = { mis: { cr: 10, max: 3 }, win: { cr: 25, max: 1 }, lvl: { cr: 25, max: 4 }, dly: { cr: 10, max: 1 } };
const MIG_MAX = 1500;
const dayBR = () => new Date(now() - 3 * 3600000).toISOString().slice(0, 10);
const okH = (x) => typeof x === 'string' && /^[a-z]+:[a-z]+$/.test(x) && AV_IDS.includes(x.split(':')[0]) && SKR[x.split(':')[1]];
const okC = (x) => typeof x === 'string' && /^[a-z][a-z0-9]{0,15}:[a-z]+$/.test(x) && SKR[x.split(':')[1]];
const arr = (t) => {
  try {
    const a = JSON.parse(t || '[]');
    return Array.isArray(a) ? a : [];
  } catch (e) {
    return [];
  }
};
const obj = (t) => {
  try {
    const o = JSON.parse(t || '{}');
    return o && typeof o === 'object' && !Array.isArray(o) ? o : {};
  } catch (e) {
    return {};
  }
};
async function walGet(db, code) {
  await db.prepare('INSERT INTO wal(code,up) VALUES(?,?) ON CONFLICT(code) DO NOTHING').bind(code, now()).run();
  const r = await db.prepare('SELECT * FROM wal WHERE code=?').bind(code).first();
  const pd = await db.prepare('SELECT 1 x FROM pays WHERE code=? AND cred=1 LIMIT 1').bind(code).first();
  return { fp: pd ? 0 : 1, cr: r.cr | 0, h: arr(r.h), c: arr(r.c), pr: r.pr || '', pg: arr(r.pg), dy: obj(r.dy), mig: r.mig | 0, fdg: r.fdg | 0, v: r.v | 0 };
}
const walOut = (w) => ({ fp: w.fp, mw: weekMyth(), cr: w.cr, h: w.h, c: w.c, pr: w.pr === SEASON ? 1 : 0, pg: w.pr === SEASON ? w.pg : [] });
// grava a carteira só se ninguém mexeu nela no meio do caminho (evita gastar duas vezes)
async function walPut(db, code, w0, w, why) {
  const d = w.cr - w0.cr;
  const r = await db
    .prepare('UPDATE wal SET cr=cr+?, h=?, c=?, pr=?, pg=?, dy=?, mig=?, fdg=?, v=v+1, up=? WHERE code=? AND v=?')
    .bind(d, JSON.stringify(w.h), JSON.stringify(w.c), w.pr, JSON.stringify(w.pg), JSON.stringify(w.dy), w.mig, w.fdg, now(), code, w0.v)
    .run();
  if (!(r.meta && r.meta.changes)) return false;
  if (d) await db.prepare('INSERT INTO txl(code,d,why,ts) VALUES(?,?,?,?)').bind(code, d, String(why).slice(0, 40), now()).run();
  return true;
}
async function walTx(db, code, fn) {
  for (let i = 0; i < 4; i++) {
    const w0 = await walGet(db, code);
    const w = JSON.parse(JSON.stringify(w0));
    const r = fn(w);
    if (r && r.e) return { e: r.e, w: w0 };
    if (await walPut(db, code, w0, w, (r && r.why) || '?')) return { w, r: r || {} };
  }
  return { e: 'ocupado' };
}
async function walRoute(path, req, db, p) {
  if (req.method !== 'POST') return J({ ok: false, e: 'metodo' }, 405);
  if (!(await limit(db, 'w:' + p.code, 90, 60000))) return J({ ok: false, e: 'limite' }, 429);
  const b = await body(req);
  if (path === 'wal') {
    const m = b.mig && typeof b.mig === 'object' ? b.mig : null;
    const x = await walTx(db, p.code, (w) => {
      let why = 'sinc';
      if (!w.mig) {
        w.mig = 1;
        if (m) {
          // traz o que o jogador já tinha no aparelho antes da carteira existir (uma vez só)
          w.cr += Math.max(0, Math.min(MIG_MAX, m.cr | 0));
          w.h = [...new Set([...w.h, ...(Array.isArray(m.h) ? m.h : []).filter(okH)])].slice(0, 60);
          w.c = [...new Set([...w.c, ...(Array.isArray(m.c) ? m.c : []).filter(okC)])].slice(0, 400);
          if (m.pr) {
            w.pr = SEASON;
            w.pg = [...new Set([...w.pg, ...(Array.isArray(m.pg) ? m.pg : []).map((t) => t | 0).filter((t) => t >= 1 && t <= PTIERS)])];
          }
          if (m.fd) w.fdg = 1;
          why = 'migração';
        }
      }
      if (p.fd > 0 && !w.fdg) {
        w.fdg = 1;
        w.cr += 500;
        why = 'Fundador';
      }
      return { why };
    });
    if (x.e) return J({ ok: false, e: x.e }, 409);
    return J({ ok: true, w: walOut(x.w) });
  }
  if (path === 'earn') {
    const k = String(b.w || '');
    const E = EARN[k];
    if (!E) return J({ ok: false, e: 'tipo' }, 400);
    let got = 0;
    const x = await walTx(db, p.code, (w) => {
      const d = dayBR();
      if (w.dy.d !== d) w.dy = { d };
      const used = w.dy[k] | 0;
      got = used < E.max ? E.cr : 0;
      if (got) {
        w.dy[k] = used + 1;
        w.cr += got;
      }
      return { why: 'ganho ' + k };
    });
    if (x.e) return J({ ok: false, e: x.e }, 409);
    return J({ ok: true, got, w: walOut(x.w) });
  }
  if (path === 'buy') {
    const k = String(b.k || '');
    const q = k.split(':');
    let fx = null;
    const x = await walTx(db, p.code, (w) => {
      const d = dayBR();
      if (w.dy.d !== d) w.dy = { d };
      let price = 0;
      if (q[0] === 'hs' && q.length === 3 && okH(q[1] + ':' + q[2])) {
        const id = q[1] + ':' + q[2];
        if (w.h.includes(id)) return { e: 'tem' };
        price = HSP[SKR[q[2]]];
        if (q[2] === weekMyth()) price = mwPrice(price);
        else if (b.ds && !w.dy.ds) {
          price = dsPrice(price);
          w.dy.ds = 1;
        }
        w.h.push(id);
      } else if (q[0] === 'cs' && q.length === 3 && okC(q[1] + ':' + q[2])) {
        const id = q[1] + ':' + q[2];
        if (w.c.includes(id)) return { e: 'tem' };
        price = CSP[SKR[q[2]]];
        if (q[2] === weekMyth()) price = mwPrice(price);
        w.c.push(id);
      } else if (q[0] === 'ch' && CHP[q[1]]) {
        const ck = 'ch_' + q[1];
        if (w.dy[ck]) return { e: 'hoje' };
        price = CHP[q[1]];
        w.dy[ck] = 1;
        fx = { box: q[1] };
      } else if (q[0] === 'pr') {
        if (w.pr === SEASON) return { e: 'tem' };
        price = PR_PRICE;
        w.pr = SEASON;
        w.pg = [];
      } else return { e: 'item' };
      if (w.cr < price) return { e: 'cristais' };
      w.cr -= price;
      return { why: 'loja ' + k };
    });
    if (x.e) return J({ ok: false, e: x.e, w: x.w ? walOut(x.w) : undefined }, x.e === 'ocupado' ? 409 : 400);
    return J({ ok: true, fx, w: walOut(x.w) });
  }
  if (path === 'prem') {
    const ts = [...new Set((Array.isArray(b.ts) ? b.ts : []).map((t) => t | 0).filter((t) => t >= 1 && t <= PTIERS))];
    let got = [];
    const x = await walTx(db, p.code, (w) => {
      got = [];
      if (w.pr !== SEASON) return { e: 'premium' };
      for (const t of ts) {
        if (w.pg.includes(t)) continue;
        w.pg.push(t);
        const r = prem(t);
        if (r.cr) {
          w.cr += r.cr;
          got.push({ t, cr: r.cr });
        } else if (r.box) got.push({ t, box: r.box });
        else if (w.h.includes(r.hs)) {
          w.cr += 150;
          got.push({ t, dup: r.hs, cr: 150 });
        } else {
          w.h.push(r.hs);
          got.push({ t, hs: r.hs });
        }
      }
      return { why: 'passe premium' };
    });
    if (x.e) return J({ ok: false, e: x.e, w: x.w ? walOut(x.w) : undefined }, x.e === 'ocupado' ? 409 : 400);
    return J({ ok: true, got, w: walOut(x.w) });
  }
  return J({ ok: false, e: 'rota' }, 404);
}


// ---------- contas: Google, usuário e senha, progresso na nuvem ----------
const SAVE_MAX = 600000;
const UNAME = /^[a-z0-9_.]{3,16}$/;
const PH = /^[0-9a-f]{64}$/;
async function newDevKey(db, code) {
  const r = new Uint8Array(16);
  crypto.getRandomValues(r);
  const k = [...r].map((x) => x.toString(16).padStart(2, '0')).join('');
  await db.prepare('INSERT INTO keys(kh,code,ts) VALUES(?,?,?)').bind(await sha('hb:' + k), code, now()).run();
  return k;
}
async function accInfo(db, code, env) {
  const L = (await db.prepare('SELECT kind,sub FROM ids WHERE code=?').bind(code).all()).results || [];
  const sv = await db.prepare('SELECT ts FROM saves WHERE code=?').bind(code).first();
  const u = L.find((x) => x.kind === 'u');
  return { u: u ? u.sub : null, g: L.some((x) => x.kind === 'g'), sts: sv ? Number(sv.ts) : 0, gon: !!env.GOOGLE_CLIENT_ID };
}
// token do Google (JWT RS256): confere assinatura com as chaves públicas do Google
let GK = { t: 0, k: {} };
async function gKeys(force) {
  if (!force && now() - GK.t < 3600000 && Object.keys(GK.k).length) return GK.k;
  const j = await (await fetch('https://www.googleapis.com/oauth2/v3/certs')).json();
  GK = { t: now(), k: Object.fromEntries((j.keys || []).map((k) => [k.kid, k])) };
  return GK.k;
}
function b64u(x) {
  x = String(x).replace(/-/g, '+').replace(/_/g, '/');
  while (x.length % 4) x += '=';
  return Uint8Array.from(atob(x), (c) => c.charCodeAt(0));
}
async function gVerify(jwt, aud) {
  try {
    const [h, p, sg] = String(jwt || '').split('.');
    if (!sg) return null;
    const td = new TextDecoder();
    const H = JSON.parse(td.decode(b64u(h)));
    const P = JSON.parse(td.decode(b64u(p)));
    if (H.alg !== 'RS256') return null;
    let K = (await gKeys())[H.kid];
    if (!K) K = (await gKeys(true))[H.kid];
    if (!K) return null;
    const key = await crypto.subtle.importKey('jwk', { kty: K.kty, n: K.n, e: K.e, alg: 'RS256', ext: true }, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
    const ok = await crypto.subtle.verify('RSASSA-PKCS1-v1_5', key, b64u(sg), new TextEncoder().encode(h + '.' + p));
    if (!ok) return null;
    if (P.aud !== aud || !['accounts.google.com', 'https://accounts.google.com'].includes(P.iss) || !(P.exp * 1000 > now()) || !P.sub) return null;
    return P;
  } catch (e) {
    return null;
  }
}
async function accRoute(path, req, env, db) {
  if (req.method !== 'POST') return J({ ok: false, e: 'metodo' }, 405);
  const ip = await sha('ip:' + ipOf(req));
  // ---- sem conta no aparelho: entrar com usuário e senha / página do Google
  if (path === 'acc/login') {
    const b = await body(req);
    const u = String(b.u || '').toLowerCase().trim();
    if (!UNAME.test(u) || !PH.test(String(b.ph || ''))) return J({ ok: false, e: 'dados' }, 400);
    if (!(await limit(db, 'li:' + ip, 20, 900000)) || !(await limit(db, 'lu:' + u, 10, 900000))) return J({ ok: false, e: 'limite' }, 429);
    const r = await db.prepare("SELECT code,salt,ph FROM ids WHERE kind='u' AND sub=?").bind(u).first();
    if (!r || r.ph !== (await sha('pw:' + r.salt + ':' + b.ph))) return J({ ok: false, e: 'senha' }, 401);
    const pl = await db.prepare('SELECT code,nick,lv,fd FROM players WHERE code=?').bind(r.code).first();
    if (!pl) return J({ ok: false, e: 'senha' }, 401);
    return J({ ok: true, code: r.code, k: await newDevKey(db, r.code), nick: pl.nick, lv: pl.lv | 0 });
  }
  if (path === 'acc/google') {
    const b = await body(req);
    if (!env.GOOGLE_CLIENT_ID) return J({ ok: false, e: 'desligado' });
    if (!(await limit(db, 'gg:' + ip, 30, 900000))) return J({ ok: false, e: 'limite' }, 429);
    const tok = String(b.tok || '');
    const ls = /^[a-z0-9]{24}$/.test(tok) ? await db.prepare('SELECT * FROM lses WHERE tok=?').bind(tok).first() : null;
    if (!ls || ls.ts < now() - 900000) return J({ ok: false, e: 'expirou' }, 400);
    if (ls.st !== 'wait') return J({ ok: true, st: ls.st });
    const P = await gVerify(b.cred, env.GOOGLE_CLIENT_ID);
    if (!P) return J({ ok: false, e: 'google' }, 401);
    const r = await db.prepare("SELECT code FROM ids WHERE kind='g' AND sub=?").bind(String(P.sub)).first();
    let st = 'linked', nc = null, nk = null;
    if (r && r.code === ls.code) st = 'ok';
    else if (r && (await db.prepare('SELECT 1 FROM players WHERE code=?').bind(r.code).first())) {
      st = 'login';
      nc = r.code;
      nk = await newDevKey(db, r.code);
    } else {
      if (r) await db.prepare("DELETE FROM ids WHERE kind='g' AND sub=?").bind(String(P.sub)).run();
      const had = await db.prepare("SELECT 1 FROM ids WHERE kind='g' AND code=?").bind(ls.code).first();
      if (had) st = 'outra';
      else await db.prepare("INSERT INTO ids(kind,sub,code,ts) VALUES('g',?,?,?)").bind(String(P.sub), ls.code, now()).run();
    }
    await db.prepare('UPDATE lses SET st=?, nc=?, nk=? WHERE tok=?').bind(st, nc, nk, tok).run();
    return J({ ok: true, st });
  }
  // ---- com a conta do aparelho
  const p = await auth(req, db);
  if (!p) return J({ ok: false, e: 'conta' }, 401);
  if (!(await limit(db, 'a:' + p.code, 60, 60000))) return J({ ok: false, e: 'limite' }, 429);
  if (path === 'acc/info') return J({ ok: true, ...(await accInfo(db, p.code, env)) });
  if (path === 'acc/user') {
    // cria (ou troca) o usuário e a senha desta conta
    const b = await body(req);
    const u = String(b.u || '').toLowerCase().trim();
    if (!UNAME.test(u)) return J({ ok: false, e: 'usuario' }, 400);
    if (hasBad(u.replace(/[_.]/g, ' '))) return J({ ok: false, e: 'palavra' }, 400);
    if (!PH.test(String(b.ph || ''))) return J({ ok: false, e: 'dados' }, 400);
    const o = await db.prepare("SELECT code FROM ids WHERE kind='u' AND sub=?").bind(u).first();
    if (o && o.code !== p.code) return J({ ok: false, e: 'em-uso' }, 409);
    const salt = rid(16);
    await db.batch([
      db.prepare("DELETE FROM ids WHERE kind='u' AND code=?").bind(p.code),
      db.prepare("INSERT INTO ids(kind,sub,code,salt,ph,ts) VALUES('u',?,?,?,?,?)").bind(u, p.code, salt, await sha('pw:' + salt + ':' + b.ph), now()),
    ]);
    return J({ ok: true, ...(await accInfo(db, p.code, env)) });
  }
  if (path === 'acc/gstart') {
    if (!env.GOOGLE_CLIENT_ID) return J({ ok: false, e: 'desligado' });
    const tok = rid(24).replace(/[^a-z0-9]/g, 'x');
    await db.batch([
      db.prepare('DELETE FROM lses WHERE ts<?').bind(now() - 3600000),
      db.prepare("INSERT INTO lses(tok,code,st,ts) VALUES(?,?,'wait',?)").bind(tok, p.code, now()),
    ]);
    return J({ ok: true, tok, url: SITE + '/entrar#' + tok });
  }
  if (path === 'acc/gpoll') {
    const b = await body(req);
    const r = await db.prepare('SELECT * FROM lses WHERE tok=? AND code=?').bind(String(b.tok || ''), p.code).first();
    if (!r) return J({ ok: false, e: 'expirou' });
    if (r.st === 'wait') return J({ ok: true, st: 'wait' });
    await db.prepare('DELETE FROM lses WHERE tok=?').bind(r.tok).run();
    if (r.st === 'login') {
      const pl = await db.prepare('SELECT nick,lv FROM players WHERE code=?').bind(r.nc).first();
      return J({ ok: true, st: 'login', code: r.nc, k: r.nk, nick: pl ? pl.nick : '', lv: pl ? pl.lv | 0 : 0 });
    }
    return J({ ok: true, st: r.st, ...(await accInfo(db, p.code, env)) });
  }
  if (path === 'acc/del') {
    const b = await body(req);
    if (b.ok !== 'APAGAR') return J({ ok: false, e: 'confirmar' }, 400);
    if (p.clan) await clanLeave(db, p);
    await db.batch([
      db.prepare('DELETE FROM ids WHERE code=?').bind(p.code),
      db.prepare('DELETE FROM keys WHERE code=?').bind(p.code),
      db.prepare('DELETE FROM saves WHERE code=?').bind(p.code),
      db.prepare('DELETE FROM wal WHERE code=?').bind(p.code),
      db.prepare('DELETE FROM lses WHERE code=?').bind(p.code),
      db.prepare('UPDATE msgs SET code=NULL, nick=? WHERE code=?').bind('Jogador removido', p.code),
      // o número de Fundador fica reservado (não volta para a fila); o resto da linha é apagado
      db.prepare("UPDATE players SET kh='apagado', nick='', clan=NULL, cj=NULL, lv=0, tr=0, seen=? WHERE code=?").bind(now(), p.code),
    ]);
    return J({ ok: true });
  }
  return J({ ok: false, e: 'rota' }, 404);
}
async function saveRoute(path, req, db) {
  const p = await auth(req, db);
  if (!p) return J({ ok: false, e: 'conta' }, 401);
  if (path === 'save/get') {
    const r = await db.prepare('SELECT d,ts FROM saves WHERE code=?').bind(p.code).first();
    return J({ ok: true, d: r ? r.d : null, ts: r ? Number(r.ts) : 0 });
  }
  if (path === 'save/put') {
    if (req.method !== 'POST') return J({ ok: false, e: 'metodo' }, 405);
    if (!(await limit(db, 'sp:' + p.code, 30, 600000))) return J({ ok: false, e: 'limite' }, 429);
    const b = await body(req, SAVE_MAX + 2000);
    const d = typeof b.d === 'string' ? b.d : '';
    if (!d || d.length > SAVE_MAX) return J({ ok: false, e: 'tamanho' }, 413);
    try {
      if (typeof JSON.parse(d) !== 'object') throw 0;
    } catch (e) {
      return J({ ok: false, e: 'dados' }, 400);
    }
    const base = Number(b.base) || 0;
    const t = now();
    // só grava se ninguém salvou depois (outro aparelho): senão o jogo baixa o mais novo
    const r = await db
      .prepare('INSERT INTO saves(code,d,ts) VALUES(?,?,?) ON CONFLICT(code) DO UPDATE SET d=excluded.d, ts=excluded.ts WHERE saves.ts<=?')
      .bind(p.code, d, t, base)
      .run();
    if (!(r.meta && r.meta.changes)) {
      const cur = await db.prepare('SELECT ts FROM saves WHERE code=?').bind(p.code).first();
      return J({ ok: false, e: 'conflito', ts: cur ? Number(cur.ts) : 0 }, 409);
    }
    return J({ ok: true, ts: t });
  }
  return J({ ok: false, e: 'rota' }, 404);
}

// ---------- painel do dono (cabeçalho x-painel = PAINEL_SENHA) ----------
async function admOk(req, env) {
  const k = req.headers.get('x-painel') || '';
  if (!env.PAINEL_SENHA || k.length < 8) return false;
  const [a, b] = await Promise.all([sha('pn:' + k), sha('pn:' + env.PAINEL_SENHA)]);
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}
// aba "Loja" do painel: vendas com dinheiro (Mercado Pago) e o que foi comprado com cristais
async function admLoja(db) {
  const t = now(), H = 3600000, D = 24 * H, OFF = 3 * H;
  const hoje = Math.floor((t - OFF) / D) * D + OFF;
  const OK = 'cred=1 AND rv=0';
  const [tot, pk, dias, ult, itens, lt, ulj, circ, pend] = await db.batch([
    db.prepare(`SELECT COUNT(*) n, COALESCE(SUM(amount),0) v, COUNT(DISTINCT code) quem,
      COALESCE(SUM(CASE WHEN ts>=? THEN amount END),0) vh, COALESCE(SUM(CASE WHEN ts>? THEN amount END),0) v7, COALESCE(SUM(CASE WHEN ts>? THEN amount END),0) v30,
      SUM(ts>=?) nh, (SELECT COUNT(*) FROM pays WHERE rv=1) est, (SELECT COALESCE(SUM(amount),0) FROM pays WHERE rv=1) vest
      FROM pays WHERE ${OK}`).bind(hoje, t - 7 * D, t - 30 * D, hoje),
    db.prepare(`SELECT pack, COUNT(*) n, COALESCE(SUM(amount),0) v, COALESCE(SUM(cr),0) cr FROM pays WHERE ${OK} GROUP BY pack`),
    db.prepare(`SELECT CAST((ts-?)/? AS INTEGER) d, COUNT(*) n, COALESCE(SUM(amount),0) v FROM pays WHERE ${OK} AND ts>=? GROUP BY d`).bind(OFF, D, hoje - 13 * D),
    db.prepare(`SELECT y.pack, y.cr, y.amount, y.ts, y.cred, y.rv, p.nick FROM pays y LEFT JOIN players p ON p.code=y.code ORDER BY y.ts DESC LIMIT 30`),
    db.prepare(`SELECT SUBSTR(why,6) k, COUNT(*) n, COALESCE(SUM(-d),0) cr FROM txl WHERE why LIKE 'loja %' GROUP BY k ORDER BY n DESC, cr DESC LIMIT 25`),
    db.prepare(`SELECT COUNT(*) n, COALESCE(SUM(-d),0) cr, SUM(ts>=?) nh, COUNT(DISTINCT code) quem FROM txl WHERE why LIKE 'loja %'`).bind(hoje),
    db.prepare(`SELECT SUBSTR(x.why,6) k, -x.d cr, x.ts, p.nick FROM txl x LEFT JOIN players p ON p.code=x.code WHERE x.why LIKE 'loja %' ORDER BY x.id DESC LIMIT 30`),
    db.prepare(`SELECT COALESCE(SUM(cr),0) cr FROM wal`),
    db.prepare(`SELECT COUNT(*) n FROM orders WHERE done=0 AND ts>?`).bind(t - 7 * D),
  ]);
  const n = (v) => Number(v) || 0;
  const one = (r) => (r.results || [])[0] || {};
  const x = one(tot), l = one(lt);
  const base = Math.floor((hoje - OFF) / D);
  const dm = Object.fromEntries((dias.results || []).map((r) => [r.d, r]));
  const serie = [];
  for (let i = 13; i >= 0; i--) {
    const r = dm[base - i] || {};
    serie.push({ dia: (base - i) * D + OFF, n: n(r.n), v: n(r.v) });
  }
  const pm = Object.fromEntries((pk.results || []).map((r) => [r.pack, r]));
  return J({
    ok: true, agora: t,
    din: { n: n(x.n), v: n(x.v), quem: n(x.quem), vh: n(x.vh), nh: n(x.nh), v7: n(x.v7), v30: n(x.v30), est: n(x.est), vest: n(x.vest), pend: n(one(pend).n) },
    pacotes: Object.entries(PACKS).map(([k, p]) => ({ k, nome: p.n, preco: p.price, n: n((pm[k] || {}).n), v: n((pm[k] || {}).v) })),
    serie,
    pagos: (ult.results || []).map((r) => ({ nick: r.nick || null, pack: (PACKS[r.pack] || {}).n || r.pack, cr: n(r.cr), v: n(r.amount), ts: n(r.ts), st: r.rv ? 'estornado' : r.cred ? 'aprovado' : 'pendente' })),
    cris: { n: n(l.n), cr: n(l.cr), nh: n(l.nh), quem: n(l.quem), guardados: n(one(circ).cr) },
    itens: (itens.results || []).map((r) => ({ k: r.k, n: n(r.n), cr: n(r.cr) })),
    loja: (ulj.results || []).map((r) => ({ nick: r.nick || null, k: r.k, cr: n(r.cr), ts: n(r.ts) })),
  });
}

// apaga contas de teste escolhidas no painel (pelo apelido + data de criação exata).
// Só vale para quem é nível 1, sem conta salva (Google/usuário), sem vaga de Fundador e sem compras.
async function admLimpar(req, db) {
  const b = await body(req);
  const L = (Array.isArray(b.alvos) ? b.alvos : []).slice(0, 60).filter((x) => x && typeof x.nick === 'string' && Number.isFinite(+x.created));
  let n = 0;
  for (const x of L) {
    const r = await db
      .prepare(`SELECT code FROM players WHERE nick=? AND created=? AND lv<=1 AND (fd IS NULL OR fd<=0)
        AND NOT EXISTS(SELECT 1 FROM ids i WHERE i.code=players.code) AND NOT EXISTS(SELECT 1 FROM pays y WHERE y.code=players.code)`)
      .bind(x.nick, +x.created)
      .first();
    if (!r) continue;
    await db.batch([
      db.prepare('DELETE FROM players WHERE code=?').bind(r.code),
      db.prepare('DELETE FROM wal WHERE code=?').bind(r.code),
      db.prepare('DELETE FROM saves WHERE code=?').bind(r.code),
      db.prepare('DELETE FROM keys WHERE code=?').bind(r.code),
      db.prepare('DELETE FROM txl WHERE code=?').bind(r.code),
    ]);
    n++;
  }
  return J({ ok: true, apagados: n });
}

async function admRoute(path, req, env, db) {
  const ip = await sha('ip:' + ipOf(req));
  const lk = 'adm:' + ip;
  const bl = await db.prepare('SELECT n, exp FROM lim WHERE k=?').bind(lk).first();
  if (bl && bl.exp > now() && bl.n >= 20) return J({ ok: false, e: 'limite' }, 429);
  if (!(await admOk(req, env))) {
    await limit(db, lk, 20, 900000);
    return J({ ok: false, e: 'senha' }, 401);
  }
  if (path === 'adm/loja') return admLoja(db);
  if (path === 'adm/limpar') return req.method === 'POST' ? admLimpar(req, db) : J({ ok: false, e: 'metodo' }, 405);
  if (path !== 'adm/stats') return J({ ok: false, e: 'rota' }, 404);
  const t = now(), H = 3600000, D = 24 * H, OFF = 3 * H; // dias no horário de Brasília
  const hoje = Math.floor((t - OFF) / D) * D + OFF;
  const V = "kh<>'apagado'";
  const [tot, rec, nov, dias, pg] = await db.batch([
    db.prepare(`SELECT COUNT(*) total,
      SUM(seen>?) on10, SUM(seen>?) a24, SUM(seen>?) a7,
      SUM(created>=?) nhoje, SUM(created>?) n7, SUM(fd>0) fd,
      (SELECT COUNT(DISTINCT code) FROM ids) contas, (SELECT COUNT(*) FROM clans) clas,
      (SELECT COUNT(*) FROM refs WHERE ok=1) conv, (SELECT COUNT(*) FROM evt WHERE wk=? AND pts>0) evn
      FROM players WHERE ${V}`).bind(t - 600000, t - D, t - 7 * D, hoje, t - 7 * D, weekIdx(t)),
    db.prepare(`SELECT p.nick, p.lv, p.tr, p.fd, p.created, p.seen, c.name clan, (SELECT COUNT(*) FROM ids i WHERE i.code=p.code) acc
      FROM players p LEFT JOIN clans c ON c.id=p.clan WHERE ${V} ORDER BY p.seen DESC LIMIT 60`),
    db.prepare(`SELECT nick, lv, fd, created, seen FROM players WHERE ${V} ORDER BY created DESC LIMIT 30`),
    db.prepare(`SELECT CAST((created-?)/? AS INTEGER) d, COUNT(*) n FROM players WHERE ${V} AND created>=? GROUP BY d`).bind(OFF, D, hoje - 13 * D),
    db.prepare(`SELECT COUNT(*) n, COALESCE(SUM(amount),0) v FROM pays WHERE cred=1 AND rv=0`),
  ]);
  // quem volta: para cada dia de entrada, quantos abriram o jogo no dia seguinte (D1) e 7+ dias depois (D7)
  const hojeI = dayIdx(t);
  const rt = await db
    .prepare(`SELECT CAST((p.created-?)/? AS INTEGER) c, COUNT(*) n,
      SUM(EXISTS(SELECT 1 FROM act a WHERE a.code=p.code AND a.d=CAST((p.created-?)/? AS INTEGER)+1)) d1,
      SUM(EXISTS(SELECT 1 FROM act a WHERE a.code=p.code AND a.d>=CAST((p.created-?)/? AS INTEGER)+7)) d7
      FROM players p WHERE ${V} AND created>=? GROUP BY c ORDER BY c`)
    .bind(OFF, D, OFF, D, OFF, D, hoje - 27 * D)
    .all();
  const ret = (rt.results || []).map((r) => ({ dia: r.c * D + OFF, n: r.n | 0, d1: r.d1 | 0, d7: r.d7 | 0, ok1: r.c + 1 < hojeI || r.c + 1 === hojeI, ok7: r.c + 7 <= hojeI }));
  const x = (tot.results || [])[0] || {};
  const base = Math.floor((hoje - OFF) / D);
  const dm = Object.fromEntries((dias.results || []).map((r) => [r.d, r.n]));
  const serie = [];
  for (let i = 13; i >= 0; i--) serie.push({ dia: (base - i) * D + OFF, n: dm[base - i] || 0 });
  const pr = (pg.results || [])[0] || {};
  const n = (v) => Number(v) || 0;
  return J({
    ok: true, agora: t,
    res: { total: n(x.total), on10: n(x.on10), a24: n(x.a24), a7: n(x.a7), nhoje: n(x.nhoje), n7: n(x.n7), fd: n(x.fd), fdMax: FOUNDERS, contas: n(x.contas), clas: n(x.clas), conv: n(x.conv), evn: n(x.evn), compras: n(pr.n), valor: n(pr.v) },
    serie,
    ret,
    recentes: (rec.results || []).map((r) => ({ nick: r.nick, lv: n(r.lv), tr: n(r.tr), fd: r.fd > 0 ? r.fd : null, clan: r.clan || null, acc: n(r.acc) > 0, created: n(r.created), seen: n(r.seen) })),
    novos: (nov.results || []).map((r) => ({ nick: r.nick, lv: n(r.lv), fd: r.fd > 0 ? r.fd : null, created: n(r.created), seen: n(r.seen) })),
  });
}

export async function onRequest(ctx) {
  const { request: req, env } = ctx;
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: CORS });
  const db = env.DB;
  if (!db) return J({ ok: false, e: 'sem-db' }, 503);
  const path = new URL(req.url).pathname.replace(/^\/api\/v1\/?/, '').replace(/\/+$/, '');
  try {
    await ensure(db);
    if (path === 'reg') return req.method === 'POST' ? await reg(req, env, db) : J({ ok: false, e: 'metodo' }, 405);
    if (path === 'fd') {
      const c = await db.prepare('SELECT COUNT(*) c FROM players WHERE fd>0').first();
      return J({ ok: true, left: Math.max(0, FOUNDERS - (c.c | 0)) });
    }
    if (path.startsWith('pay/')) return await payRoute(path, req, env, db, ctx);
    if (path === 'cfg') return J({ ok: true, gid: env.GOOGLE_CLIENT_ID || null });
    if (path.startsWith('adm/')) return await admRoute(path, req, env, db);
    if (path.startsWith('acc/')) return await accRoute(path, req, env, db);
    if (path.startsWith('save/')) return await saveRoute(path, req, db);
    if (path === 'wal' || path === 'earn' || path === 'buy' || path === 'prem') {
      const p = await auth(req, db);
      if (!p) return J({ ok: false, e: 'conta' }, 401);
      return await walRoute(path, req, db, p);
    }
    if (path === 'ref' || path === 'evt') {
      if (req.method !== 'POST') return J({ ok: false, e: 'metodo' }, 405);
      const p = await auth(req, db);
      if (!p) return J({ ok: false, e: 'conta' }, 401);
      return path === 'ref' ? await refRoute(req, db, p) : await evtRoute(req, db, p);
    }
    if (path.startsWith('net/')) {
      const p = await auth(req, db);
      if (!p) return J({ ok: false, e: 'conta' }, 401);
      return await netRoute(path, req, db, p);
    }
    if (path === 'clans' || path.startsWith('clan')) {
      const p = await auth(req, db);
      if (!p) return J({ ok: false, e: 'conta' }, 401);
      return await clanRoute(path, req, env, db, p);
    }
    return J({ ok: false, e: 'rota' }, 404);
  } catch (e) {
    return J({ ok: false, e: 'erro' }, 500);
  }
}
