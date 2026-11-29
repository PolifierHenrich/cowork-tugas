// =============================================================================
// Cowork Tugas — Generator Layar (plugin pengembangan Figma)
//
// Yang dilakukan plugin ini di file "Cowork Tugas – UI Design":
//   1. Mengganti palet warna menjadi biru kontras (semua layar lama ikut berubah).
//   2. Membuat layar-layar yang belum ada di halaman "Screens".
// Aman dijalankan berulang: layar dengan nama yang sama akan dibuat ulang.
// =============================================================================

const SCREEN_W = 412;
const SCREEN_H = 917;

// Komponen dari halaman "Design System" (ID di file ini).
const COMP = {
  button: '3:109',
  input: '3:123',
  cardTugas: '4:6',
  rowBagian: '4:44',
  avatar: { p: '3:112', s: '3:114', e: '3:116', g: '3:118' },
  badge: { done: '3:88', rev: '3:91', soon: '3:94', todo: '3:97' },
  nav: { Beranda: '4:66', Tugas: '4:90', Panggilan: '4:114', Profil: '4:138' },
};
const IC = {
  home: '2:9', tasks: '2:15', phone: '2:18', user: '2:22', users: '2:27', plus: '2:30',
  bell: '2:34', search: '2:38', back: '2:41', chev: '2:44', cal: '2:48', clock: '2:52',
  msg: '2:56', clip: '2:59', check: '2:62', checkc: '2:66', alert: '2:70', video: '2:74',
  dots: '2:77', qr: '2:83', mail: '2:87', lock: '2:91', eye: '2:95', pen: '2:98',
  send: '2:101', file: '2:105',
};
// Ikon tambahan (dibuat langsung dari SVG).
const SVG = {
  mic: '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>',
  micOff: '<path d="m3 3 18 18"/><path d="M9 5a3 3 0 0 1 6 0v5M15 13.5A3 3 0 0 1 9 12V9"/><path d="M5 11a7 7 0 0 0 11.5 5.4M19 11c0 .9-.2 1.8-.5 2.6M12 18v3"/>',
  speaker: '<path d="M4 9v6h4l5 4V5L8 9z"/><path d="M16.5 8.5a5 5 0 0 1 0 7M19 6a8.5 8.5 0 0 1 0 12"/>',
  ticks: '<path d="m2 12 5 5L17 7"/><path d="m11 16 1 1L22 7"/>',
  smile: '<circle cx="12" cy="12" r="9"/><path d="M9 10h.01M15 10h.01M8.5 14.5a4.5 4.5 0 0 0 7 0"/>',
  hash: '<path d="M5 9h14M5 15h14M10 3 8 21M16 3l-2 18"/>',
  pin: '<path d="M15 4.5 19.5 9l-4 4-1 5-4.5-4.5-5 5M9.5 9.5l5-5"/>',
  play: '<path d="M7 4v16l13-8z"/>',
  flip: '<path d="M20 11a8 8 0 0 0-14.9-4M4 13a8 8 0 0 0 14.9 4"/><path d="M4 4v4h4M20 20v-4h-4"/>',
  share: '<path d="M12 3v12M7 8l5-5 5 5"/><path d="M5 14v5a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-5"/>',
};

// Palet v3: biru yang lebih lembut di mata, netral sedikit hangat,
// latar gelap navy (bukan hitam pekat) untuk layar panggilan, teks tetap kontras.
const PALETTE = {
  'bg/app': '#F5F6FA', 'bg/card': '#FFFFFF', 'bg/subtle': '#EEF0F6',
  'brand/primary': '#4C6FFF', 'brand/primary-pressed': '#3A57D6', 'brand/soft': '#ECF0FF', 'brand/on-primary': '#FFFFFF',
  'text/primary': '#141826', 'text/secondary': '#5B6178', 'text/muted': '#9399AD', 'border/default': '#E3E6EF',
  'status/done': '#16A37B', 'status/done-bg': '#E1F6EF',
  'status/revision': '#E5484D', 'status/revision-bg': '#FDECEC',
  'status/soon': '#C77700', 'status/soon-bg': '#FFF3DC',
  'status/todo': '#5B6178', 'status/todo-bg': '#EEF0F5',
  'accent/sky': '#14A3C7', 'accent/sky-bg': '#E0F5FA',
  'accent/peach': '#F2765A', 'accent/peach-bg': '#FEEDE8',
  'surface/dark': '#12162A', 'surface/dark-2': '#1E2440',
};
const SHORT = {
  app: 'bg/app', card: 'bg/card', subtle: 'bg/subtle', pri: 'brand/primary', soft: 'brand/soft', onp: 'brand/on-primary',
  tp: 'text/primary', ts: 'text/secondary', tm: 'text/muted', bd: 'border/default',
  done: 'status/done', doneb: 'status/done-bg', rev: 'status/revision', revb: 'status/revision-bg',
  soon: 'status/soon', soonb: 'status/soon-bg', todo: 'status/todo', todob: 'status/todo-bg',
  sky: 'accent/sky', skyb: 'accent/sky-bg', pea: 'accent/peach', peab: 'accent/peach-bg',
  dark: 'surface/dark', dark2: 'surface/dark-2',
};
const STYLE_NAMES = {
  dis: 'Display', h1: 'Heading/H1', h2: 'Heading/H2', ti: 'Title',
  br: 'Body/Regular', bm: 'Body/Medium', cap: 'Caption', sm: 'Small',
};

const hex = (h) => {
  const n = parseInt(h.replace('#', ''), 16);
  return { r: ((n >> 16) & 255) / 255, g: ((n >> 8) & 255) / 255, b: (n & 255) / 255 };
};

async function run() {
  // ---------------------------------------------------------------- fondasi
  const FONT = 'Plus Jakarta Sans';
  await Promise.all(['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold'].map((s) => figma.loadFontAsync({ family: FONT, style: s })));

  // 1) Palet warna
  const collections = await figma.variables.getLocalVariableCollectionsAsync();
  const tokens = collections.find((c) => c.name === 'Tokens');
  if (!tokens) throw new Error('Koleksi variable "Tokens" tidak ditemukan.');
  let colorVars = await figma.variables.getLocalVariablesAsync('COLOR');
  for (const name of ['surface/dark', 'surface/dark-2']) {
    if (!colorVars.find((v) => v.name === name)) {
      const v = figma.variables.createVariable(name, tokens, 'COLOR');
      v.scopes = ['FRAME_FILL', 'SHAPE_FILL'];
    }
  }
  colorVars = await figma.variables.getLocalVariablesAsync('COLOR');
  const V = {};
  for (const v of colorVars) {
    if (PALETTE[v.name]) v.setValueForMode(tokens.defaultModeId, hex(PALETTE[v.name]));
    V[v.name] = v;
  }
  const floatVars = await figma.variables.getLocalVariablesAsync('FLOAT');
  for (const v of floatVars) V[v.name] = v;
  const effectStyles = await figma.getLocalEffectStylesAsync();
  const floatShadow = effectStyles.find((s) => s.name === 'Shadow/Floating');
  const cardShadow = effectStyles.find((s) => s.name === 'Shadow/Card');
  if (floatShadow) {
    floatShadow.effects = [{ type: 'DROP_SHADOW', color: { r: 0.3, g: 0.44, b: 1, a: 0.28 }, offset: { x: 0, y: 8 }, radius: 20, spread: 0, visible: true, blendMode: 'NORMAL' }];
  }
  const textStyles = await figma.getLocalTextStylesAsync();
  const S = {};
  for (const [k, name] of Object.entries(STYLE_NAMES)) {
    const st = textStyles.find((s) => s.name === name);
    if (!st) throw new Error(`Text style "${name}" tidak ditemukan.`);
    S[k] = st.id;
  }

  // Cari komponen berdasarkan NAMA (bukan ID), supaya plugin juga jalan di file salinan.
  const dsPage = figma.root.children.find((p) => p.name === 'Design System');
  if (!dsPage) throw new Error('Halaman "Design System" tidak ditemukan.');
  await dsPage.loadAsync();
  const comps = dsPage.findAllWithCriteria({ types: ['COMPONENT', 'COMPONENT_SET'] });
  const byName = (name, parentName) => {
    const n = comps.find((c) => c.name === name && (!parentName || (c.parent && c.parent.name === parentName)));
    if (!n) throw new Error(`Komponen "${parentName ? parentName + ' › ' : ''}${name}" tidak ditemukan di Design System.`);
    return n.id;
  };
  COMP.button = byName('Button');
  COMP.input = byName('Input');
  COMP.cardTugas = byName('Card/Tugas');
  COMP.rowBagian = byName('Row/Bagian');
  COMP.avatar = { p: byName('Color=Purple', 'Avatar'), s: byName('Color=Sky', 'Avatar'), e: byName('Color=Peach', 'Avatar'), g: byName('Color=Green', 'Avatar') };
  COMP.badge = { done: byName('Status=Selesai', 'Badge/Status'), rev: byName('Status=Revisi', 'Badge/Status'), soon: byName('Status=Segera', 'Badge/Status'), todo: byName('Status=Belum', 'Badge/Status') };
  COMP.nav = { Beranda: byName('Active=Beranda', 'Bottom Nav'), Tugas: byName('Active=Tugas', 'Bottom Nav'), Panggilan: byName('Active=Panggilan', 'Bottom Nav'), Profil: byName('Active=Profil', 'Bottom Nav') };
  const ICON_NAMES = {
    home: 'home', tasks: 'tasks', phone: 'phone', user: 'user', users: 'users', plus: 'plus', bell: 'bell', search: 'search',
    back: 'arrow-left', chev: 'chevron-right', cal: 'calendar', clock: 'clock', msg: 'message', clip: 'paperclip', check: 'check',
    checkc: 'check-circle', alert: 'alert', video: 'video', dots: 'dots', qr: 'qr', mail: 'mail', lock: 'lock', eye: 'eye',
    pen: 'pencil', send: 'send', file: 'file',
  };
  for (const [k, n] of Object.entries(ICON_NAMES)) IC[k] = byName('icon/' + n);

  // ---------------------------------------------------------------- helper
  const paint =(k) => figma.variables.setBoundVariableForPaint({ type: 'SOLID', color: { r: 0, g: 0, b: 0 } }, 'color', V[SHORT[k] || k]);
  const white = (opacity) => ({ type: 'SOLID', color: { r: 1, g: 1, b: 1 }, opacity });
  const N = async (id) => {
    const n = await figma.getNodeByIdAsync(id);
    if (!n) throw new Error(`Node ${id} tidak ditemukan. Apakah komponen di Design System dihapus?`);
    return n;
  };
  const rad = (n, k) => { for (const c of ['topLeftRadius', 'topRightRadius', 'bottomLeftRadius', 'bottomRightRadius']) n.setBoundVariable(c, V[k]); };
  const T = async (chars, style, col = 'tp') => {
    const t = figma.createText();
    await t.setTextStyleIdAsync(S[style]);
    t.characters = chars;
    t.fills = [paint(col)];
    return t;
  };
  const box = (dir, opts = {}, fill, radius) => {
    const f = figma.createFrame();
    f.layoutMode = dir;
    f.primaryAxisSizingMode = 'AUTO';
    f.counterAxisSizingMode = 'AUTO';
    f.fills = fill ? [paint(fill)] : [];
    f.clipsContent = false;
    Object.assign(f, opts);
    if (radius) rad(f, radius);
    return f;
  };
  const fixed = (f, w, h) => { f.resize(w, h); f.primaryAxisSizingMode = 'FIXED'; f.counterAxisSizingMode = 'FIXED'; return f; };
  const add = (p, c, fill) => { p.appendChild(c); if (fill) c.layoutSizingHorizontal = 'FILL'; return c; };
  const wrapT = async (p, chars, style, col) => { const t = await T(chars, style, col); p.appendChild(t); t.layoutSizingHorizontal = 'FILL'; t.textAutoResize = 'HEIGHT'; return t; };
  const growT = async (p, chars, style, col, lines) => { const t = await T(chars, style, col); p.appendChild(t); t.layoutGrow = 1; t.textAutoResize = 'HEIGHT'; if (lines) { t.maxLines = lines; t.textTruncation = 'ENDING'; } return t; };
  const grow = (p) => { const s = box('HORIZONTAL', { name: 'spacer' }); fixed(s, 1, 1); p.appendChild(s); s.layoutGrow = 1; return s; };
  const gapv = (p, h) => { const g = box('VERTICAL', { name: 'gap' }); fixed(g, 1, h); p.appendChild(g); return g; };
  const abs = (p, n, x, y) => { p.appendChild(n); n.layoutPositioning = 'ABSOLUTE'; n.x = x; n.y = y; return n; };
  const recolor = (node, col) => { for (const n of node.findAll((n) => 'strokes' in n && n.strokes.length)) n.strokes = [paint(col)]; };
  const I = async (id, col = 'tp', sz = 20) => { const i = (await N(id)).createInstance(); i.resize(sz, sz); recolor(i, col); return i; };
  const SV = (key, col = 'tp', sz = 20) => {
    const n = figma.createNodeFromSvg(`<svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${SVG[key]}</svg>`);
    n.resize(sz, sz); n.fills = []; n.name = `icon/${key}`; recolor(n, col); return n;
  };
  const icon = async (k, col, sz) => (IC[k] ? I(IC[k], col, sz) : SV(k, col, sz));
  const SP = (inst, map) => { const p = {}; for (const k of Object.keys(inst.componentProperties)) { const b = k.split('#')[0]; if (b in map) p[k] = map[b]; } inst.setProperties(p); };
  const circ = async (k, bg = 'card', col = 'tp', sz = 44) => {
    const b = box('HORIZONTAL', { name: 'icon-button', primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER' }, bg);
    fixed(b, sz, sz); b.cornerRadius = sz / 2; b.appendChild(await icon(k, col, Math.round(sz * 0.45))); return b;
  };
  const tile = async (content, bg, fg, sz = 48, r = 14, isIcon = true) => {
    const b = box('HORIZONTAL', { name: 'tile', primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER' }, bg);
    fixed(b, sz, sz); b.cornerRadius = r;
    if (isIcon) b.appendChild(await icon(content, fg, Math.round(sz * 0.45)));
    else { const t = await T(content, sz >= 64 ? 'h1' : 'bm', fg); if (sz >= 96) t.fontSize = Math.round(sz * 0.3); b.appendChild(t); }
    return b;
  };
  const av = async (v, ini, sz) => {
    const a = (await N(COMP.avatar[v])).createInstance(); SP(a, { Initials: ini });
    if (sz) { a.resize(sz, sz); if (sz >= 64) { const t = a.findOne((n) => n.type === 'TEXT'); if (t) t.fontSize = Math.round(sz * 0.3); } }
    return a;
  };
  const avDot = async (v, ini, sz = 44, online = false) => {
    const f = figma.createFrame(); f.name = 'avatar'; f.fills = []; f.clipsContent = false; f.resize(sz, sz);
    f.appendChild(await av(v, ini, sz));
    if (online) { const d = figma.createEllipse(); d.resize(12, 12); d.fills = [paint('done')]; d.strokes = [paint('card')]; d.strokeWeight = 2; d.x = sz - 12; d.y = sz - 12; f.appendChild(d); }
    return f;
  };
  const stack = async (list, stroke) => { const s = box('HORIZONTAL', { name: 'avatar-stack', itemSpacing: -10 }); for (const [v, i] of list) { const a = await av(v, i); if (stroke) a.strokes = [paint(stroke)]; s.appendChild(a); } return s; };
  const btn = async (type, label) => { const set = await N(COMP.button); const c = set.children.find((c) => c.name === 'Type=' + type); const b = c.createInstance(); SP(b, { Label: label }); return b; };
  const inp = async (label, value, iconId, filled) => { const i = (await N(COMP.input)).createInstance(); const m = { Label: label, Value: value }; if (iconId) m.Icon = iconId; SP(i, m); if (filled) { const v = i.findOne((n) => n.type === 'TEXT' && n.name === 'value'); if (v) v.fills = [paint('tp')]; } return i; };
  const chip = async (label, bg, fg, stroke) => { const c = box('HORIZONTAL', { name: 'chip', paddingTop: 6, paddingBottom: 6, paddingLeft: 12, paddingRight: 12, counterAxisAlignItems: 'CENTER', itemSpacing: 6 }, bg, 'radius/full'); if (stroke) { c.strokes = [paint('bd')]; c.strokeWeight = 1; } c.appendChild(await T(label, 'cap', fg)); return c; };
  const card = (dir = 'VERTICAL', o = {}) => box(dir, Object.assign({ itemSpacing: 12, paddingTop: 16, paddingBottom: 16, paddingLeft: 16, paddingRight: 16 }, o), 'card', 'radius/lg');
  const tabs = async (parent, labels, active) => {
    const t = box('HORIZONTAL', { name: 'tabs', itemSpacing: 4, paddingTop: 4, paddingBottom: 4, paddingLeft: 4, paddingRight: 4 }, 'card', 'radius/full'); add(parent, t, 1);
    for (const l of labels) { const on = l === active; const it = box('HORIZONTAL', { name: 'tab/' + l, primaryAxisAlignItems: 'CENTER', paddingTop: 10, paddingBottom: 10 }, on ? 'pri' : null, 'radius/full'); t.appendChild(it); it.layoutGrow = 1; it.appendChild(await T(l, 'bm', on ? 'onp' : 'ts')); }
    return t;
  };

  // Halaman & section
  const page = figma.root.children.find((p) => p.name === 'Screens');
  if (!page) throw new Error('Halaman "Screens" tidak ditemukan.');
  await figma.setCurrentPageAsync(page);
  const section = (name) => { const s = page.children.find((n) => n.type === 'SECTION' && n.name === name); if (!s) throw new Error(`Section "${name}" tidak ditemukan.`); return s; };

  const screen = async (name, secName, index, { gap = 16, bg = 'app', pb = 24, pad = 24, sbc = 'tp' } = {}) => {
    const sec = section(secName);
    for (const old of sec.children.filter((c) => c.name === name)) old.remove();
    const needW = 80 + (index + 1) * SCREEN_W + index * 80;
    if (sec.width < needW) sec.resizeWithoutConstraints(needW, sec.height);
    const s = box('VERTICAL', { name, itemSpacing: gap, paddingTop: 12, paddingLeft: pad, paddingRight: pad, paddingBottom: pb }, bg);
    fixed(s, SCREEN_W, SCREEN_H); s.clipsContent = true;
    sec.appendChild(s); s.x = 40 + index * 492; s.y = 60;
    const sb = box('HORIZONTAL', { name: 'status-bar' }); add(s, sb, 1); sb.appendChild(await T('9:41', 'bm', sbc));
    return s;
  };
  const topbar = async (s, title, sub, right = [], center) => {
    const b = box('HORIZONTAL', { name: 'top-bar', itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(s, b, 1);
    b.appendChild(await circ('back'));
    const c = box('VERTICAL', { name: 'title' }); b.appendChild(c); c.layoutGrow = 1; if (center) c.counterAxisAlignItems = 'CENTER';
    c.appendChild(await T(title, 'ti')); if (sub) c.appendChild(await T(sub, 'cap', 'ts'));
    for (const r of right) b.appendChild(typeof r === 'string' ? await circ(r) : r);
    return b;
  };
  const nav = async (s, active) => { const n = (await N(COMP.nav[active])).createInstance(); abs(s, n, 0, SCREEN_H - 84); return n; };
  const overlay = (s) => { const o = figma.createRectangle(); o.name = 'overlay'; o.resize(SCREEN_W, SCREEN_H); o.fills = [{ type: 'SOLID', color: { r: 0.04, g: 0.05, b: 0.08 }, opacity: 0.5 }]; abs(s, o, 0, 0); return o; };
  const sheet = (s) => {
    const sh = box('VERTICAL', { name: 'bottom-sheet', itemSpacing: 14, paddingTop: 12, paddingBottom: 28, paddingLeft: 24, paddingRight: 24 }, 'card');
    sh.topLeftRadius = 28; sh.topRightRadius = 28;
    abs(s, sh, 0, 0); sh.resize(SCREEN_W, 100); sh.counterAxisSizingMode = 'FIXED'; sh.primaryAxisSizingMode = 'AUTO';
    const hr = box('HORIZONTAL', { name: 'handle-row', primaryAxisAlignItems: 'CENTER' }); add(sh, hr, 1);
    const h = figma.createRectangle(); h.resize(40, 5); h.cornerRadius = 3; h.fills = [paint('bd')]; hr.appendChild(h);
    return sh;
  };
  const placeSheet = (sh) => { sh.y = SCREEN_H - sh.height; };
  const fab = async (s, k, label) => {
    const f = box('HORIZONTAL', { name: 'fab', itemSpacing: 8, paddingTop: 14, paddingBottom: 14, paddingLeft: 18, paddingRight: 22, counterAxisAlignItems: 'CENTER' }, 'pri', 'radius/full');
    if (floatShadow) await f.setEffectStyleIdAsync(floatShadow.id);
    f.appendChild(await icon(k, 'onp', 20)); f.appendChild(await T(label, 'bm', 'onp'));
    abs(s, f, 0, 0); f.x = SCREEN_W - 24 - f.width; f.y = SCREEN_H - 24 - f.height; return f;
  };
  const sectionHead = async (p, title, action) => { const r = box('HORIZONTAL', { name: 'section-head', counterAxisAlignItems: 'CENTER' }); add(p, r, 1); r.appendChild(await T(title, 'ti')); grow(r); if (action) r.appendChild(await T(action, 'cap', 'pri')); return r; };
  const listRow = async (p, left, title, sub, right = []) => {
    const r = box('HORIZONTAL', { name: 'row', itemSpacing: 12, paddingTop: 10, paddingBottom: 10, counterAxisAlignItems: 'CENTER' }); add(p, r, 1);
    r.appendChild(left);
    const c = box('VERTICAL', { itemSpacing: 2, name: 'text' }); r.appendChild(c); c.layoutGrow = 1;
    const t = await T(title, 'bm'); c.appendChild(t); t.layoutSizingHorizontal = 'FILL'; t.textAutoResize = 'HEIGHT'; t.maxLines = 1; t.textTruncation = 'ENDING';
    if (sub) { const st = await T(sub, 'cap', 'ts'); c.appendChild(st); st.layoutSizingHorizontal = 'FILL'; st.textAutoResize = 'HEIGHT'; st.maxLines = 1; st.textTruncation = 'ENDING'; }
    for (const x of right) r.appendChild(x);
    return r;
  };

  // ---------------------------------------------------------- helper chat
  // Gaya chat = WhatsApp (gelembung, centang dibaca, input bulat)
  //           + Discord (pesan dikelompokkan per pengirim, nama berwarna, reaksi,
  //             mention disorot, embed kartu tugas, pesan sistem).
  const bubble = async (text, { out = false, time = '10.21', ticks = false, reply } = {}) => {
    const b = box('VERTICAL', { name: out ? 'bubble/keluar' : 'bubble/masuk', itemSpacing: 4, paddingTop: 8, paddingBottom: 6, paddingLeft: 12, paddingRight: 12 }, out ? 'pri' : 'card');
    b.cornerRadius = 18; if (out) b.topRightRadius = 4; else b.topLeftRadius = 4;
    if (reply) {
      const q = box('HORIZONTAL', { name: 'balasan', itemSpacing: 8, paddingTop: 6, paddingBottom: 6, paddingLeft: 8, paddingRight: 10 });
      q.fills = [out ? white(0.16) : paint('subtle')]; q.cornerRadius = 10;
      const bar = figma.createRectangle(); bar.resize(3, 30); bar.cornerRadius = 2; bar.fills = [paint(out ? 'onp' : 'pri')]; q.appendChild(bar);
      const qc = box('VERTICAL', { itemSpacing: 2 }); q.appendChild(qc);
      qc.appendChild(await T(reply[0], 'sm', out ? 'onp' : 'pri')); qc.appendChild(await T(reply[1], 'cap', out ? 'onp' : 'ts'));
      b.appendChild(q);
    }
    const t = await T(text, 'br', out ? 'onp' : 'tp'); t.textAutoResize = 'WIDTH_AND_HEIGHT';
    b.appendChild(t); if (t.width > 236) { t.resize(236, t.height); t.textAutoResize = 'HEIGHT'; }
    const meta = box('HORIZONTAL', { name: 'meta', itemSpacing: 4, primaryAxisAlignItems: 'MAX', counterAxisAlignItems: 'CENTER' }); add(b, meta, 1);
    const tt = await T(time, 'sm', out ? 'onp' : 'tm'); if (out) tt.opacity = 0.8; meta.appendChild(tt);
    if (ticks) meta.appendChild(SV('ticks', out ? 'onp' : 'pri', 14));
    return b;
  };
  const fileBubble = async (name, meta, kind = 'PDF', bg = 'peab', fg = 'pea') => {
    const b = box('HORIZONTAL', { name: 'bubble/file', itemSpacing: 10, paddingTop: 10, paddingBottom: 10, paddingLeft: 10, paddingRight: 14, counterAxisAlignItems: 'CENTER' }, 'card');
    b.cornerRadius = 18;
    b.appendChild(await tile(kind, bg, fg, 40, 12, false));
    const c = box('VERTICAL', { itemSpacing: 2 }); b.appendChild(c);
    c.appendChild(await T(name, 'bm')); c.appendChild(await T(meta, 'cap', 'ts'));
    return b;
  };
  const reactions = async (list) => {
    const r = box('HORIZONTAL', { name: 'reaksi', itemSpacing: 6 });
    for (const [e, n, mine] of list) {
      const c = box('HORIZONTAL', { name: 'reaksi-item', itemSpacing: 4, paddingTop: 3, paddingBottom: 3, paddingLeft: 8, paddingRight: 8, counterAxisAlignItems: 'CENTER' }, mine ? 'soft' : 'card', 'radius/full');
      c.strokes = [paint(mine ? 'pri' : 'bd')]; c.strokeWeight = 1;
      c.appendChild(await T(e, 'cap')); c.appendChild(await T(String(n), 'sm', mine ? 'pri' : 'ts')); r.appendChild(c);
    }
    return r;
  };
  const msgGroup = async (parent, { v, ini, name, nameCol = 'tp', role, time, items }) => {
    const row = box('HORIZONTAL', { name: 'pesan/' + name, itemSpacing: 10 }); add(parent, row, 1);
    row.appendChild(await av(v, ini, 36));
    const col = box('VERTICAL', { itemSpacing: 4, name: 'isi' }); row.appendChild(col); col.layoutGrow = 1;
    const hd = box('HORIZONTAL', { itemSpacing: 6, counterAxisAlignItems: 'CENTER', name: 'pengirim' }); col.appendChild(hd);
    hd.appendChild(await T(name, 'bm', nameCol));
    if (role) { const rc = box('HORIZONTAL', { paddingTop: 1, paddingBottom: 1, paddingLeft: 6, paddingRight: 6 }, 'soft', 'radius/full'); rc.appendChild(await T(role, 'sm', 'pri')); hd.appendChild(rc); }
    hd.appendChild(await T(time, 'sm', 'tm'));
    for (const it of items) { col.appendChild(it); if (it.name === 'embed/tugas') it.layoutSizingHorizontal = 'FILL'; }
    return row;
  };
  const myGroup = async (parent, items) => {
    const row = box('HORIZONTAL', { name: 'pesan/saya', primaryAxisAlignItems: 'MAX' }); add(parent, row, 1);
    const col = box('VERTICAL', { itemSpacing: 4, counterAxisAlignItems: 'MAX', name: 'isi' }); row.appendChild(col);
    for (const it of items) col.appendChild(it);
    return row;
  };
  const systemMsg = async (parent, iconKey, text, bg, fg) => {
    const r = box('HORIZONTAL', { name: 'pesan-sistem', primaryAxisAlignItems: 'CENTER' }); add(parent, r, 1);
    const p = box('HORIZONTAL', { itemSpacing: 6, paddingTop: 6, paddingBottom: 6, paddingLeft: 10, paddingRight: 12, counterAxisAlignItems: 'CENTER' }, bg, 'radius/full');
    p.appendChild(await icon(iconKey, fg, 14)); p.appendChild(await T(text, 'sm', fg)); r.appendChild(p); return r;
  };
  const dateDivider = async (parent, label) => {
    const r = box('HORIZONTAL', { name: 'pemisah-tanggal', itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(parent, r, 1);
    const l1 = figma.createRectangle(); l1.resize(10, 1); l1.fills = [paint('bd')]; r.appendChild(l1); l1.layoutGrow = 1;
    r.appendChild(await T(label, 'sm', 'tm'));
    const l2 = figma.createRectangle(); l2.resize(10, 1); l2.fills = [paint('bd')]; r.appendChild(l2); l2.layoutGrow = 1;
    return r;
  };
  const taskEmbed = async ({ statusText, statusCol, statusIcon, title, sub, file, actions }) => {
    const e = box('VERTICAL', { name: 'embed/tugas', itemSpacing: 8, paddingTop: 12, paddingBottom: 12, paddingLeft: 14, paddingRight: 12 }, 'card');
    e.cornerRadius = 14; e.strokes = [paint(statusCol)]; e.strokeLeftWeight = 4; e.strokeTopWeight = 0; e.strokeRightWeight = 0; e.strokeBottomWeight = 0;
    const h = box('HORIZONTAL', { itemSpacing: 6, counterAxisAlignItems: 'CENTER' }); e.appendChild(h);
    h.appendChild(await icon(statusIcon, statusCol, 16)); h.appendChild(await T(statusText, 'sm', statusCol));
    await wrapT(e, title, 'bm'); await wrapT(e, sub, 'cap', 'ts');
    if (file) { const f = box('HORIZONTAL', { itemSpacing: 8, paddingTop: 8, paddingBottom: 8, paddingLeft: 10, paddingRight: 10, counterAxisAlignItems: 'CENTER' }, 'subtle', 'radius/md'); add(e, f, 1); f.appendChild(await icon('file', 'ts', 16)); await growT(f, file, 'cap', 'tp', 1); }
    if (actions) { const a = box('HORIZONTAL', { itemSpacing: 8, name: 'aksi' }); e.appendChild(a); for (const [l, bg, fg] of actions) a.appendChild(await chip(l, bg, fg)); }
    return e;
  };
  const typing = async (parent, who) => {
    const r = box('HORIZONTAL', { name: 'sedang-mengetik', itemSpacing: 8, counterAxisAlignItems: 'CENTER' }); add(parent, r, 1);
    const d = box('HORIZONTAL', { itemSpacing: 4, paddingTop: 10, paddingBottom: 10, paddingLeft: 12, paddingRight: 12 }, 'card'); d.cornerRadius = 14;
    for (const o of [1, 0.6, 0.3]) { const e = figma.createEllipse(); e.resize(6, 6); e.fills = [paint('ts')]; e.opacity = o; d.appendChild(e); }
    r.appendChild(d); r.appendChild(await T(`${who} sedang mengetik…`, 'cap', 'ts')); return r;
  };
  const chatInput = async (s, placeholder) => {
    const bar = box('HORIZONTAL', { name: 'input-chat', itemSpacing: 10, paddingTop: 12, paddingBottom: 20, paddingLeft: 16, paddingRight: 16, counterAxisAlignItems: 'CENTER' }, 'card');
    bar.topLeftRadius = 24; bar.topRightRadius = 24; if (cardShadow) await bar.setEffectStyleIdAsync(cardShadow.id);
    abs(s, bar, 0, 0); bar.resize(SCREEN_W, 76); bar.counterAxisSizingMode = 'AUTO'; bar.primaryAxisSizingMode = 'FIXED';
    bar.appendChild(await circ('plus', 'subtle', 'tp', 40));
    const f = box('HORIZONTAL', { name: 'kolom', itemSpacing: 10, paddingTop: 11, paddingBottom: 11, paddingLeft: 14, paddingRight: 14, counterAxisAlignItems: 'CENTER' }, 'subtle', 'radius/full'); bar.appendChild(f); f.layoutGrow = 1;
    await growT(f, placeholder, 'br', 'tm', 1); f.appendChild(SV('smile', 'ts', 20)); f.appendChild(await icon('clip', 'ts', 20));
    bar.appendChild(await circ('mic', 'pri', 'onp', 44));
    bar.y = SCREEN_H - bar.height; return bar;
  };
  // Kontrol panggilan: mic, video, bagikan layar, CHAT (dengan badge), keluar.
  const callControls = async (ctr, chatActive = false) => {
    for (const k of ['mic', 'video', 'share']) { const b = await circ(k, null, 'onp', 52); b.fills = [white(0.12)]; ctr.appendChild(b); }
    const chatBtn = await circ('msg', chatActive ? 'pri' : null, 'onp', 52); if (!chatActive) chatBtn.fills = [white(0.12)]; chatBtn.name = 'tombol-chat';
    if (!chatActive) {
      const badge = box('HORIZONTAL', { name: 'badge', paddingLeft: 6, paddingRight: 6, paddingTop: 1, paddingBottom: 1 }, 'rev', 'radius/full');
      badge.appendChild(await T('3', 'sm', 'onp')); badge.strokes = [paint('dark2')]; badge.strokeWeight = 2; abs(chatBtn, badge, 32, -2);
    }
    ctr.appendChild(chatBtn);
    ctr.appendChild(await circ('phone', 'rev', 'onp', 56));
  };
  // Petak peserta video.
  const videoTile = async (v, ini, name, { h = 120, avSize = 48, speaking = false, muted = false } = {}) => {
    const t = box('VERTICAL', { name: 'peserta/' + name, primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER' }, 'dark2', 'radius/lg');
    t.resize(120, h); t.primaryAxisSizingMode = 'FIXED';
    if (speaking) { t.strokes = [paint('done')]; t.strokeWeight = 3; }
    t.appendChild(await av(v, ini, avSize));
    const nm = box('HORIZONTAL', { itemSpacing: 4, paddingTop: 4, paddingBottom: 4, paddingLeft: 7, paddingRight: 9, counterAxisAlignItems: 'CENTER' });
    nm.fills = [{ type: 'SOLID', color: { r: 0, g: 0, b: 0 }, opacity: 0.45 }]; nm.cornerRadius = 10;
    nm.appendChild(SV(muted ? 'micOff' : 'mic', muted ? 'rev' : 'onp', 12)); nm.appendChild(await T(name, 'sm', 'onp'));
    abs(t, nm, 8, h - 30);
    return t;
  };
  const groupHeader = async (s, activeTab) => {
    await topbar(s, 'Kelompok 3 Basis Data', '4 anggota · 2 online', ['phone', 'video']);
    await tabs(s, ['Chat', 'Tugas', 'File'], activeTab);
  };

  const built = [];
  const done = (n) => built.push(n);

  // ======================================================== 2 · Utama
  {
    const s = await screen('B5 · Beranda (kosong)', '2 · Utama', 4, { pb: 100 });
    const hd = box('HORIZONTAL', { name: 'header', itemSpacing: 12, counterAxisAlignItems: 'CENTER' }); add(s, hd, 1);
    hd.appendChild(await av('p', 'RS', 48));
    const g = box('VERTICAL', { itemSpacing: 2 }); hd.appendChild(g); g.layoutGrow = 1;
    g.appendChild(await T('Selamat datang,', 'cap', 'ts')); g.appendChild(await T('Rizki Siregar', 'h2'));
    hd.appendChild(await circ('bell'));
    grow(s);
    s.counterAxisAlignItems = 'CENTER';
    const ill = figma.createFrame(); ill.name = 'ilustrasi'; ill.fills = []; ill.resize(240, 190); s.appendChild(ill);
    const e = figma.createEllipse(); e.resize(170, 170); e.x = 35; e.y = 10; e.fills = [paint('soft')]; ill.appendChild(e);
    const c = await tile('users', 'pri', 'onp', 80, 26); ill.appendChild(c); c.x = 80; c.y = 55;
    const t1 = await tile('tasks', 'doneb', 'done', 44, 14); ill.appendChild(t1); t1.x = 6; t1.y = 120;
    const t2 = await tile('msg', 'skyb', 'sky', 44, 14); ill.appendChild(t2); t2.x = 190; t2.y = 18;
    const h = await wrapT(s, 'Belum ada grup', 'h1'); h.textAlignHorizontal = 'CENTER';
    const b = await wrapT(s, 'Buat grup untuk tugas kelompokmu, atau gabung lewat kode undangan dari teman.', 'br', 'ts'); b.textAlignHorizontal = 'CENTER';
    grow(s);
    add(s, await btn('Primary', 'Buat grup baru'), 1);
    add(s, await btn('Soft', 'Gabung dengan kode'), 1);
    await nav(s, 'Beranda'); done(s.name);
  }

  // ======================================================== 3 · Grup
  {
    const s = await screen('C1 · Buat grup', '3 · Grup', 0, { gap: 18 });
    await topbar(s, 'Grup baru');
    s.counterAxisAlignItems = 'CENTER';
    const pic = figma.createFrame(); pic.name = 'foto-grup'; pic.fills = []; pic.resize(104, 104); s.appendChild(pic);
    const tl = await tile('BD', 'peab', 'pea', 96, 30, false); pic.appendChild(tl); tl.x = 4; tl.y = 4;
    const ed = await circ('pen', 'pri', 'onp', 36); ed.strokes = [paint('app')]; ed.strokeWeight = 3; pic.appendChild(ed); ed.x = 68; ed.y = 68;
    const f = box('VERTICAL', { name: 'form', itemSpacing: 14 }); add(s, f, 1);
    add(f, await inp('Nama grup', 'Kelompok 3 Basis Data', IC.users, true), 1);
    add(f, await inp('Mata kuliah (opsional)', 'Basis Data — Kelas B', IC.file, true), 1);
    add(f, await inp('Deskripsi (opsional)', 'Tugas besar ERD & SQL semester 5', IC.pen, true), 1);
    const cl = box('VERTICAL', { name: 'pilih-warna', itemSpacing: 10 }); add(s, cl, 1);
    cl.appendChild(await T('Warna grup', 'cap', 'ts'));
    const row = box('HORIZONTAL', { itemSpacing: 12, name: 'warna' }); cl.appendChild(row);
    for (const [k, sel] of [['pea', true], ['pri', false], ['sky', false], ['done', false], ['soon', false], ['rev', false]]) {
      const e = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER', name: 'warna/' + k }, k); fixed(e, 40, 40); e.cornerRadius = 20;
      if (sel) { e.strokes = [paint('tp')]; e.strokeWeight = 3; e.appendChild(await icon('check', 'onp', 18)); }
      row.appendChild(e);
    }
    grow(s);
    add(s, await btn('Primary', 'Buat grup'), 1); done(s.name);
  }
  {
    const s = await screen('C2 · Gabung grup', '3 · Grup', 1);
    await topbar(s, 'Gabung grup');
    const hd = box('VERTICAL', { itemSpacing: 6, name: 'judul' }); add(s, hd, 1);
    await wrapT(hd, 'Masukkan kode undangan', 'h1');
    await wrapT(hd, 'Minta kode 8 karakter dari ketua atau anggota grup.', 'br', 'ts');
    const code = box('HORIZONTAL', { name: 'kode', primaryAxisAlignItems: 'SPACE_BETWEEN' }); add(s, code, 1);
    const ch = ['B', 'D', '3', 'X', '7', 'K', '', ''];
    for (let k = 0; k < 8; k++) {
      const b = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER', name: 'karakter' }, 'card', 'radius/md'); fixed(b, 38, 52);
      b.strokes = [paint(k === 6 ? 'pri' : 'bd')]; b.strokeWeight = k === 6 ? 2 : 1.5;
      if (ch[k]) b.appendChild(await T(ch[k], 'ti')); code.appendChild(b);
    }
    await dateDivider(s, 'atau');
    const qr = card('HORIZONTAL', { counterAxisAlignItems: 'CENTER' }); add(s, qr, 1);
    qr.appendChild(await tile('qr', 'soft', 'pri', 48, 14));
    const qc = box('VERTICAL', { itemSpacing: 2 }); qr.appendChild(qc); qc.layoutGrow = 1;
    qc.appendChild(await T('Scan kode QR', 'ti')); qc.appendChild(await T('Arahkan kamera ke QR grup temanmu', 'cap', 'ts'));
    qr.appendChild(await icon('chev', 'tm', 20));
    s.appendChild(await T('Undangan untukmu', 'ti', 'ts'));
    const inv = card('VERTICAL'); add(s, inv, 1);
    await listRow(inv, await tile('PW', 'soft', 'pri', 44, 14, false), 'Proyek Pemrograman Web', 'Diundang oleh Dina · 5 anggota');
    const ia = box('HORIZONTAL', { itemSpacing: 8, name: 'aksi' }); add(inv, ia, 1);
    const b1 = await btn('Soft', 'Tolak'); ia.appendChild(b1); b1.layoutGrow = 1;
    const b2 = await btn('Primary', 'Terima'); ia.appendChild(b2); b2.layoutGrow = 1;
    grow(s);
    add(s, await btn('Primary', 'Gabung'), 1); done(s.name);
  }
  {
    const s = await screen('C3 · Scan QR', '3 · Grup', 2, { gap: 20, bg: 'dark', sbc: 'onp' });
    const tb = box('HORIZONTAL', { name: 'top-bar', counterAxisAlignItems: 'CENTER', itemSpacing: 10 }); add(s, tb, 1);
    const bk = await circ('back', null, 'onp'); bk.fills = [white(0.12)]; tb.appendChild(bk);
    const tt = await T('Scan kode QR', 'ti', 'onp'); tb.appendChild(tt); tt.layoutGrow = 1; tt.textAlignHorizontal = 'CENTER';
    const fl = await circ('flip', null, 'onp'); fl.fills = [white(0.12)]; tb.appendChild(fl);
    grow(s);
    s.counterAxisAlignItems = 'CENTER';
    const vf = figma.createFrame(); vf.name = 'bingkai-scan'; vf.fills = []; vf.resize(260, 260); s.appendChild(vf);
    for (const [x, y, c] of [[0, 0, 'tl'], [200, 0, 'tr'], [0, 200, 'bl'], [200, 200, 'br']]) {
      const r = figma.createRectangle(); r.resize(60, 60); r.x = x; r.y = y; r.fills = []; r.strokes = [paint('pri')]; r.strokeAlign = 'INSIDE';
      r.strokeTopWeight = c[0] === 't' ? 5 : 0; r.strokeBottomWeight = c[0] === 'b' ? 5 : 0; r.strokeLeftWeight = c[1] === 'l' ? 5 : 0; r.strokeRightWeight = c[1] === 'r' ? 5 : 0;
      vf.appendChild(r);
    }
    const q = await icon('qr', 'onp', 150); q.opacity = 0.25; vf.appendChild(q); q.x = 55; q.y = 55;
    const ln = figma.createRectangle(); ln.resize(220, 3); ln.x = 20; ln.y = 128; ln.cornerRadius = 2; ln.fills = [paint('pri')]; vf.appendChild(ln);
    const hint = await T('Arahkan kamera ke kode QR grup', 'br', 'onp'); hint.opacity = 0.85; s.appendChild(hint);
    grow(s);
    const sh = card('VERTICAL', { itemSpacing: 12, paddingTop: 20, paddingBottom: 20, paddingLeft: 20, paddingRight: 20 }); rad(sh, 'radius/xl'); add(s, sh, 1);
    await wrapT(sh, 'Tidak bisa scan?', 'ti');
    await wrapT(sh, 'Masukkan kode undangan 8 karakter secara manual.', 'cap', 'ts');
    add(sh, await btn('Soft', 'Masukkan kode'), 1); done(s.name);
  }
  {
    const s = await screen('C4 · Info grup', '3 · Grup', 3);
    await topbar(s, 'Info grup', null, ['dots']);
    const hd = card('VERTICAL', { counterAxisAlignItems: 'CENTER', paddingTop: 20, paddingBottom: 20 }); add(s, hd, 1);
    hd.appendChild(await tile('BD', 'peab', 'pea', 80, 26, false));
    hd.appendChild(await T('Kelompok 3 Basis Data', 'h2'));
    hd.appendChild(await T('Basis Data — Kelas B · 4 anggota', 'cap', 'ts'));
    const acts = box('HORIZONTAL', { itemSpacing: 24, name: 'aksi' }); hd.appendChild(acts);
    for (const [k, l] of [['phone', 'Suara'], ['video', 'Video'], ['plus', 'Undang'], ['search', 'Cari']]) {
      const a = box('VERTICAL', { itemSpacing: 6, counterAxisAlignItems: 'CENTER' }); a.appendChild(await circ(k, 'soft', 'pri', 48)); a.appendChild(await T(l, 'cap', 'ts')); acts.appendChild(a);
    }
    const code = box('HORIZONTAL', { name: 'kode-undangan', itemSpacing: 10, paddingTop: 14, paddingBottom: 14, paddingLeft: 16, paddingRight: 16, counterAxisAlignItems: 'CENTER' }, 'pri', 'radius/lg'); add(s, code, 1);
    const cc = box('VERTICAL', { itemSpacing: 2 }); code.appendChild(cc); cc.layoutGrow = 1;
    const cl = await T('Kode undangan', 'cap', 'onp'); cl.opacity = 0.8; cc.appendChild(cl); cc.appendChild(await T('BD3X-7K2A', 'h2', 'onp'));
    code.appendChild(await circ('share', 'card', 'pri', 40)); code.appendChild(await circ('qr', 'card', 'pri', 40));
    await sectionHead(s, 'Anggota (4)', 'Kelola');
    const ml = card('VERTICAL', { itemSpacing: 0, paddingTop: 6, paddingBottom: 6 }); add(s, ml, 1);
    for (const [v, i, n, sub, online, role] of [['p', 'RS', 'Rizki Siregar (kamu)', 'Ketua grup', true, 'Ketua'], ['s', 'DN', 'Dina Maharani', 'Online', true], ['e', 'AN', 'Andi Pratama', 'Terakhir dilihat 10.20', false], ['g', 'SR', 'Sari Wulandari', 'Online', true]]) {
      await listRow(ml, await avDot(v, i, 40, online), n, sub, [role ? await chip(role, 'soft', 'pri') : await icon('dots', 'tm', 20)]);
    }
    grow(s);
    const lv = box('HORIZONTAL', { name: 'keluar', primaryAxisAlignItems: 'CENTER', paddingTop: 16, paddingBottom: 16 }, 'revb', 'radius/full'); add(s, lv, 1);
    lv.appendChild(await T('Keluar dari grup', 'bm', 'rev')); done(s.name);
  }
  {
    const s = await screen('C5 · Undang anggota', '3 · Grup', 4);
    await topbar(s, 'Undang anggota', 'Kelompok 3 Basis Data');
    const qc = card('HORIZONTAL', { itemSpacing: 16, counterAxisAlignItems: 'CENTER', paddingTop: 18, paddingBottom: 18 }); add(s, qc, 1);
    const qb = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER', name: 'qr' }, 'soft', 'radius/md'); fixed(qb, 104, 104); qb.appendChild(await icon('qr', 'pri', 80)); qc.appendChild(qb);
    const qt = box('VERTICAL', { itemSpacing: 6 }); qc.appendChild(qt); qt.layoutGrow = 1;
    qt.appendChild(await T('Kode undangan', 'cap', 'ts')); qt.appendChild(await T('BD3X-7K2A', 'h2', 'pri'));
    const qa = box('HORIZONTAL', { itemSpacing: 8 }); qt.appendChild(qa); qa.appendChild(await chip('Salin link', 'soft', 'pri')); qa.appendChild(await chip('Bagikan', 'pri', 'onp'));
    await sectionHead(s, 'Dari kontakmu', '24 teman');
    add(s, await inp('Cari kontak', 'Ketik nama atau nomor', IC.search), 1);
    const list = card('VERTICAL', { itemSpacing: 0, paddingTop: 6, paddingBottom: 6 }); add(s, list, 1);
    for (const [v, i, n, sub, state] of [['s', 'DN', 'Dina Maharani', 'Sudah di grup', 'in'], ['g', 'BU', 'Budi Santoso', '+62 813-xxxx-2210', 'invite'], ['p', 'NA', 'Nadia Azzahra', '+62 857-xxxx-0912', 'sent']]) {
      const right = state === 'invite' ? await chip('Undang', 'pri', 'onp') : state === 'sent' ? await chip('Diundang', 'subtle', 'ts') : await icon('check', 'done', 20);
      await listRow(list, await av(v, i, 40), n, sub, [right]);
    }
    const wa = card('HORIZONTAL', { counterAxisAlignItems: 'CENTER' }); add(s, wa, 1);
    await listRow(wa, await tile('send', 'doneb', 'done', 44, 14), 'Ajak teman lewat WhatsApp', 'Untuk yang belum memakai aplikasi', [await icon('chev', 'tm', 20)]);
    done(s.name);
  }

  // ======================================================== 4 · Chat
  {
    const s = await screen('D1 · Pesan', '4 · Chat', 0, { gap: 14, pb: 100 });
    const hd = box('HORIZONTAL', { name: 'header', itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(s, hd, 1);
    hd.appendChild(await T('Pesan', 'h1')); grow(hd); hd.appendChild(await circ('search')); hd.appendChild(await circ('pen', 'pri', 'onp'));
    const ch = box('HORIZONTAL', { name: 'filter', itemSpacing: 8 }); add(s, ch, 1);
    ch.appendChild(await chip('Semua', 'pri', 'onp')); ch.appendChild(await chip('Grup', 'card', 'ts', true)); ch.appendChild(await chip('Pribadi', 'card', 'ts', true)); ch.appendChild(await chip('Belum dibaca · 4', 'card', 'ts', true));
    const pinned = box('HORIZONTAL', { name: 'disematkan', itemSpacing: 6, counterAxisAlignItems: 'CENTER' }); add(s, pinned, 1);
    pinned.appendChild(SV('pin', 'tm', 14)); pinned.appendChild(await T('DISEMATKAN', 'sm', 'tm'));
    const unread = async (n) => { const b = box('HORIZONTAL', { paddingLeft: 7, paddingRight: 7, paddingTop: 2, paddingBottom: 2, primaryAxisAlignItems: 'CENTER' }, 'pri', 'radius/full'); b.appendChild(await T(n, 'sm', 'onp')); return b; };
    const chatRow = async (parent, left, name, last, time, n, mentioned) => {
      const r = box('HORIZONTAL', { name: 'chat/' + name, itemSpacing: 12, paddingTop: 10, paddingBottom: 10, counterAxisAlignItems: 'CENTER' }); add(parent, r, 1);
      r.appendChild(left);
      const c = box('VERTICAL', { itemSpacing: 3 }); r.appendChild(c); c.layoutGrow = 1;
      const top = box('HORIZONTAL', { counterAxisAlignItems: 'CENTER', itemSpacing: 8 }); add(c, top, 1);
      await growT(top, name, 'bm', 'tp', 1); top.appendChild(await T(time, 'sm', n ? 'pri' : 'tm'));
      const bot = box('HORIZONTAL', { counterAxisAlignItems: 'CENTER', itemSpacing: 8 }); add(c, bot, 1);
      await growT(bot, last, 'cap', 'ts', 1);
      if (mentioned) { const m = box('HORIZONTAL', { paddingLeft: 6, paddingRight: 6, paddingTop: 2, paddingBottom: 2 }, 'soonb', 'radius/full'); m.appendChild(await T('@', 'sm', 'soon')); bot.appendChild(m); }
      if (n) bot.appendChild(await unread(n));
    };
    const l1 = card('VERTICAL', { itemSpacing: 0, paddingTop: 4, paddingBottom: 4 }); add(s, l1, 1);
    await chatRow(l1, await tile('BD', 'peab', 'pea', 48, 16, false), 'Kelompok 3 Basis Data', 'Andi: Bab 3 udah aku upload ya', '10.21', '3', true);
    await chatRow(l1, await tile('PW', 'soft', 'pri', 48, 16, false), 'Proyek Pemrograman Web', 'Sari: Tugas baru — Presentasi SIM', '09.58', '1');
    s.appendChild(await T('SEMUA PESAN', 'sm', 'tm'));
    const l2 = card('VERTICAL', { itemSpacing: 0, paddingTop: 4, paddingBottom: 4 }); add(s, l2, 1);
    await chatRow(l2, await avDot('s', 'DN', 48, true), 'Dina Maharani', 'Oke nanti malam aku kirim revisinya', '09.40');
    await chatRow(l2, await avDot('e', 'AN', 48, false), 'Andi Pratama', 'Kamu: Siap, makasih!', 'Kemarin');
    await chatRow(l2, await tile('ST', 'doneb', 'done', 48, 16, false), 'Statistika A', 'Kuis Bab 1 ditandai selesai', 'Senin');
    await chatRow(l2, await avDot('g', 'SR', 48, true), 'Sari Wulandari', 'Pesan suara · 0:24', 'Minggu');
    await nav(s, 'Beranda'); done(s.name);
  }
  {
    const s = await screen('D2 · Ruang grup — Chat', '4 · Chat', 1, { gap: 12, pb: 96 });
    await groupHeader(s, 'Chat');
    const m = box('VERTICAL', { name: 'pesan', itemSpacing: 12 }); add(s, m, 1);
    await dateDivider(m, 'Hari ini');
    await systemMsg(m, 'checkc', 'Andi menyelesaikan Bab 3 — Implementasi SQL', 'doneb', 'done');
    await msgGroup(m, {
      v: 'e', ini: 'AN', name: 'Andi', nameCol: 'pea', time: '10.21',
      items: [await bubble('Bab 3 udah aku upload ya, tolong dicek', { time: '10.21' }), await fileBubble('bab3_implementasi.sql', 'SQL · 12 KB'), await reactions([['👍', 3, true], ['🔥', 1]])],
    });
    await myGroup(m, [
      await bubble('Mantap! Nanti malam call jam 8 buat bahas revisi Bab 2?', { out: true, time: '10.24', ticks: true, reply: ['Andi', 'Bab 3 udah aku upload ya…'] }),
    ]);
    const hl = box('HORIZONTAL', { name: 'mention-sorot', paddingTop: 8, paddingBottom: 8, paddingLeft: 10, paddingRight: 6 }, 'soonb', 'radius/md');
    hl.strokes = [paint('soon')]; hl.strokeLeftWeight = 3; hl.strokeTopWeight = 0; hl.strokeRightWeight = 0; hl.strokeBottomWeight = 0; add(m, hl, 1);
    await msgGroup(hl, { v: 's', ini: 'DN', name: 'Dina', nameCol: 'sky', role: 'Bab 2', time: '10.26', items: [await bubble('@Rizki siap! Aku perbaiki ERD-nya dulu ya', { time: '10.26' })] });
    await typing(m, 'Sari');
    await chatInput(s, 'Kirim pesan ke Kelompok 3'); done(s.name);
  }
  {
    const s = await screen('D3 · Chat pribadi', '4 · Chat', 2, { gap: 12, pb: 96 });
    const b = box('HORIZONTAL', { name: 'top-bar', itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(s, b, 1);
    b.appendChild(await circ('back')); b.appendChild(await avDot('s', 'DN', 44, true));
    const c = box('VERTICAL', { itemSpacing: 0 }); b.appendChild(c); c.layoutGrow = 1;
    c.appendChild(await T('Dina Maharani', 'ti')); c.appendChild(await T('Online', 'cap', 'done'));
    b.appendChild(await circ('phone')); b.appendChild(await circ('video'));
    const m = box('VERTICAL', { name: 'pesan', itemSpacing: 10 }); add(s, m, 1);
    await dateDivider(m, 'Hari ini');
    await msgGroup(m, {
      v: 's', ini: 'DN', name: 'Dina', nameCol: 'sky', time: '09.30',
      items: [
        await bubble('Rizki, ERD versi 2 udah aku upload di tugas ya', { time: '09.30' }),
        await taskEmbed({ statusText: 'MENUNGGU DICEK', statusCol: 'soon', statusIcon: 'clock', title: 'Bab 2 — Desain ERD', sub: 'Laporan Perancangan ERD · Kelompok 3', file: 'bab2_erd_v2.pdf · 1,2 MB', actions: [['Oke', 'pri', 'onp'], ['Perlu revisi', 'revb', 'rev'], ['Buka', 'subtle', 'tp']] }),
      ],
    });
    await myGroup(m, [
      await bubble('Oke aku cek sekarang', { out: true, time: '09.34', ticks: true }),
      await bubble('Udah bagus! Kardinalitasnya udah lengkap', { out: true, time: '09.41', ticks: true }),
    ]);
    // Pesan suara ala WhatsApp
    const vn = box('HORIZONTAL', { name: 'bubble/suara', itemSpacing: 10, paddingTop: 10, paddingBottom: 10, paddingLeft: 10, paddingRight: 14, counterAxisAlignItems: 'CENTER' }, 'card'); vn.cornerRadius = 18; vn.topLeftRadius = 4;
    vn.appendChild(await circ('play', 'soft', 'pri', 36));
    const wave = box('HORIZONTAL', { name: 'gelombang', itemSpacing: 3, counterAxisAlignItems: 'CENTER' }); vn.appendChild(wave);
    for (const h of [8, 14, 20, 12, 24, 16, 10, 22, 18, 8, 14, 20, 10, 6, 12, 18]) { const r = figma.createRectangle(); r.resize(3, h); r.cornerRadius = 2; r.fills = [paint(h > 15 ? 'pri' : 'tm')]; wave.appendChild(r); }
    vn.appendChild(await T('0:24', 'sm', 'ts'));
    await msgGroup(m, { v: 's', ini: 'DN', name: 'Dina', nameCol: 'sky', time: '09.45', items: [vn, await reactions([['❤️', 1, true]])] });
    await chatInput(s, 'Tulis pesan'); done(s.name);
  }

  // ======================================================== 5 · Tugas
  {
    const s = await screen('E1 · Buat tugas', '5 · Tugas', 0, { gap: 14 });
    await topbar(s, 'Tugas baru', 'Kelompok 3 Basis Data');
    add(s, await inp('Judul tugas', 'Laporan Perancangan ERD', IC.pen, true), 1);
    add(s, await inp('Deadline', 'Jumat, 5 Des 2026 · 23:59', IC.cal, true), 1);
    const d = box('VERTICAL', { name: 'deskripsi', itemSpacing: 8 }); add(s, d, 1);
    d.appendChild(await T('Deskripsi', 'cap', 'ts'));
    const ta = box('VERTICAL', { paddingTop: 14, paddingBottom: 14, paddingLeft: 16, paddingRight: 16 }, 'card', 'radius/md'); ta.strokes = [paint('bd')]; ta.strokeWeight = 1.5; add(d, ta, 1);
    await wrapT(ta, 'Buat ERD lengkap dengan kardinalitas, lalu implementasikan tabelnya dalam SQL.', 'br');
    await sectionHead(s, 'Bagian tugas', '3 bagian');
    const parts = box('VERTICAL', { name: 'bagian', itemSpacing: 8 }); add(s, parts, 1);
    for (const [n, title, v, ini] of [['1', 'Bab 1 — Pendahuluan', 'p', 'RS'], ['2', 'Bab 2 — Desain ERD', 's', 'DN'], ['3', 'Bab 3 — Implementasi SQL', 'e', 'AN']]) {
      const r = box('HORIZONTAL', { name: 'bagian/' + n, itemSpacing: 12, paddingTop: 10, paddingBottom: 10, paddingLeft: 14, paddingRight: 12, counterAxisAlignItems: 'CENTER' }, 'card', 'radius/md'); r.strokes = [paint('bd')]; r.strokeWeight = 1; add(parts, r, 1);
      r.appendChild(await tile(n, 'soft', 'pri', 28, 8, false)); await growT(r, title, 'bm', 'tp', 1); r.appendChild(await av(v, ini, 32)); r.appendChild(await icon('chev', 'tm', 18));
    }
    const addp = box('HORIZONTAL', { name: 'tambah-bagian', itemSpacing: 6, primaryAxisAlignItems: 'CENTER', paddingTop: 12, paddingBottom: 12 }, null, 'radius/md'); addp.strokes = [paint('pri')]; addp.strokeWeight = 1.5; addp.dashPattern = [6, 4]; add(s, addp, 1);
    addp.appendChild(await icon('plus', 'pri', 18)); addp.appendChild(await T('Tambah bagian', 'bm', 'pri'));
    const at = box('HORIZONTAL', { name: 'lampiran', itemSpacing: 8 }); add(s, at, 1);
    const fc = box('HORIZONTAL', { itemSpacing: 6, paddingTop: 8, paddingBottom: 8, paddingLeft: 12, paddingRight: 12, counterAxisAlignItems: 'CENTER' }, 'card', 'radius/full'); fc.strokes = [paint('bd')]; fc.strokeWeight = 1;
    fc.appendChild(await icon('clip', 'ts', 16)); fc.appendChild(await T('panduan_tugas.pdf', 'cap')); at.appendChild(fc);
    grow(s);
    add(s, await btn('Primary', 'Simpan tugas'), 1); done(s.name);
  }
  const dimDetail = async (s) => {
    await topbar(s, 'Detail tugas', null, ['dots'], true);
    const pc = await N(COMP.rowBagian);
    for (const [t, sub, st] of [['Bab 1 — Pendahuluan', 'Rizki', 'done'], ['Bab 2 — Desain ERD', 'Dina · dikerjakan Andi', 'done'], ['Bab 3 — Implementasi SQL', 'Andi', 'soon'], ['Bab 4 — Kesimpulan', 'Sari', 'todo']]) {
      const r = pc.createInstance(); add(s, r, 1); SP(r, { Title: t, Subtitle: sub, Status: COMP.badge[st] });
    }
    overlay(s);
  };
  {
    const s = await screen('E2 · Bagian selesai (Oke / Revisi)', '5 · Tugas', 1);
    await dimDetail(s);
    const sh = sheet(s); sh.counterAxisAlignItems = 'CENTER';
    sh.appendChild(await tile('checkc', 'doneb', 'done', 64, 22));
    const h = await wrapT(sh, 'Bab 2 selesai dikerjakan', 'h2'); h.textAlignHorizontal = 'CENTER';
    const b = await wrapT(sh, 'Andi menandai Bab 2 — Desain ERD (bagian Dina) sebagai selesai. Cek hasilnya, lalu beri tanggapan.', 'br', 'ts'); b.textAlignHorizontal = 'CENTER';
    const f = box('HORIZONTAL', { name: 'file', itemSpacing: 12, paddingTop: 12, paddingBottom: 12, paddingLeft: 12, paddingRight: 14, counterAxisAlignItems: 'CENTER' }, 'subtle', 'radius/md'); add(sh, f, 1);
    f.appendChild(await tile('PDF', 'peab', 'pea', 40, 12, false));
    const fc = box('VERTICAL', { itemSpacing: 2 }); f.appendChild(fc); fc.layoutGrow = 1; fc.appendChild(await T('bab2_erd_v2.pdf', 'bm')); fc.appendChild(await T('PDF · 1,2 MB · diunggah Andi', 'cap', 'ts'));
    f.appendChild(await icon('eye', 'ts', 20));
    const a = box('HORIZONTAL', { itemSpacing: 12, name: 'aksi' }); add(sh, a, 1);
    const r1 = await btn('Soft', 'Perlu revisi'); a.appendChild(r1); r1.layoutGrow = 1;
    const r2 = await btn('Primary', 'Oke, sudah pas'); a.appendChild(r2); r2.layoutGrow = 1;
    placeSheet(sh); done(s.name);
  }
  {
    const s = await screen('E3 · Minta revisi', '5 · Tugas', 2);
    await dimDetail(s);
    const sh = sheet(s);
    sh.appendChild(await T('Minta revisi', 'h2'));
    const p = box('HORIZONTAL', { name: 'bagian', itemSpacing: 10, paddingTop: 10, paddingBottom: 10, paddingLeft: 12, paddingRight: 12, counterAxisAlignItems: 'CENTER' }, 'subtle', 'radius/md'); add(sh, p, 1);
    p.appendChild(await av('s', 'DN', 32)); const pc = box('VERTICAL', { itemSpacing: 2 }); p.appendChild(pc); pc.appendChild(await T('Bab 2 — Desain ERD', 'bm')); pc.appendChild(await T('Dikerjakan Andi · bagian Dina', 'cap', 'ts'));
    sh.appendChild(await T('Catatan revisi', 'cap', 'ts'));
    const ta = box('VERTICAL', { name: 'catatan', itemSpacing: 8, paddingTop: 14, paddingBottom: 12, paddingLeft: 14, paddingRight: 14, primaryAxisAlignItems: 'SPACE_BETWEEN' }, 'card', 'radius/md'); ta.strokes = [paint('pri')]; ta.strokeWeight = 2; add(sh, ta, 1);
    ta.resize(ta.width, 128); ta.layoutSizingHorizontal = 'FILL'; ta.layoutSizingVertical = 'FIXED';
    await wrapT(ta, 'Kardinalitas relasi peminjaman–anggota belum ada. Tolong tambahkan 1:N ya.', 'br');
    const cnt = box('HORIZONTAL', { primaryAxisAlignItems: 'MAX' }); add(ta, cnt, 1); cnt.appendChild(await T('72/300', 'sm', 'tm'));
    const hint = box('HORIZONTAL', { itemSpacing: 8, name: 'petunjuk' }); add(sh, hint, 1);
    hint.appendChild(await icon('alert', 'soon', 16)); await growT(hint, 'Catatan wajib diisi supaya temanmu tahu apa yang perlu diperbaiki.', 'cap', 'ts');
    const a = box('HORIZONTAL', { itemSpacing: 12, name: 'aksi' }); add(sh, a, 1);
    const r1 = await btn('Outline', 'Batal'); a.appendChild(r1); r1.layoutGrow = 1;
    const r2 = await btn('Primary', 'Kirim revisi'); a.appendChild(r2); r2.layoutGrow = 1;
    placeSheet(sh); done(s.name);
  }
  {
    const s = await screen('E4 · Tugas selesai', '5 · Tugas', 3);
    for (const [x, y, c, r] of [[40, 120, 'pea', 10], [330, 90, 'sky', 8], [90, 300, 'soon', 8], [350, 260, 'pri', 12], [60, 520, 'done', 8], [320, 480, 'pea', 8], [200, 70, 'pri', 6], [150, 200, 'rev', 6], [280, 170, 'done', 10]]) {
      const e = figma.createEllipse(); e.resize(r, r); e.fills = [paint(c)]; abs(s, e, x, y);
    }
    const tb = box('HORIZONTAL', { name: 'top-bar' }); add(s, tb, 1); grow(tb); tb.appendChild(await circ('dots'));
    grow(s);
    s.counterAxisAlignItems = 'CENTER';
    const big = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER', name: 'centang-besar' }, 'doneb'); fixed(big, 168, 168); big.cornerRadius = 84;
    const inner = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER' }, 'done'); fixed(inner, 116, 116); inner.cornerRadius = 58;
    inner.appendChild(await icon('check', 'onp', 60)); big.appendChild(inner); s.appendChild(big);
    gapv(s, 4);
    const h = await wrapT(s, 'Tugas selesai! 🎉', 'dis'); h.textAlignHorizontal = 'CENTER';
    const b = await wrapT(s, 'Laporan Perancangan ERD ditandai selesai oleh Rizki. Kerja bagus, tim!', 'br', 'ts'); b.textAlignHorizontal = 'CENTER';
    const sum = card('HORIZONTAL', { primaryAxisAlignItems: 'SPACE_BETWEEN', paddingLeft: 24, paddingRight: 24 }); add(s, sum, 1);
    for (const [n, l] of [['4', 'Bagian'], ['4', 'Anggota'], ['2', 'Revisi'], ['1 hari', 'Lebih awal']]) {
      const c = box('VERTICAL', { itemSpacing: 2, counterAxisAlignItems: 'CENTER' }); c.appendChild(await T(n, 'h2', 'pri')); c.appendChild(await T(l, 'cap', 'ts')); sum.appendChild(c);
    }
    s.appendChild(await stack([['p', 'RS'], ['s', 'DN'], ['e', 'AN'], ['g', 'SR']]));
    grow(s);
    add(s, await btn('Primary', 'Kembali ke grup'), 1);
    add(s, await btn('Soft', 'Lihat arsip tugas'), 1); done(s.name);
  }
  {
    const s = await screen('E5 · Ruang grup — File', '5 · Tugas', 4, { gap: 14 });
    await groupHeader(s, 'File');
    const ch = box('HORIZONTAL', { name: 'filter', itemSpacing: 8 }); add(s, ch, 1);
    ch.appendChild(await chip('Semua · 6', 'pri', 'onp')); ch.appendChild(await chip('Dokumen', 'card', 'ts', true)); ch.appendChild(await chip('Gambar', 'card', 'ts', true)); ch.appendChild(await chip('Kode', 'card', 'ts', true));
    const fileList = async (title, rows) => {
      await sectionHead(s, title);
      const l = card('VERTICAL', { itemSpacing: 0, paddingTop: 6, paddingBottom: 6 }); add(s, l, 1);
      for (const [ext, bg, fg, name, meta] of rows) await listRow(l, await tile(ext, bg, fg, 44, 12, false), name, meta, [await icon('dots', 'tm', 20)]);
    };
    await fileList('Laporan Perancangan ERD', [
      ['PDF', 'peab', 'pea', 'bab2_erd_v2.pdf', 'Bab 2 · Andi · 1,2 MB · versi 2'],
      ['DOC', 'skyb', 'sky', 'bab1_pendahuluan.docx', 'Bab 1 · Rizki · 84 KB'],
      ['SQL', 'doneb', 'done', 'bab3_implementasi.sql', 'Bab 3 · Andi · 12 KB'],
      ['PNG', 'soft', 'pri', 'erd_final.png', 'Bab 2 · Dina · 640 KB'],
    ]);
    await fileList('Lampiran dari dosen', [
      ['PDF', 'peab', 'pea', 'panduan_tugas_ERD.pdf', 'Rizki · 320 KB'],
      ['PPT', 'soonb', 'soon', 'template_presentasi.pptx', 'Sari · 2,1 MB'],
    ]);
    await fab(s, 'plus', 'Unggah file'); done(s.name);
  }

  // ======================================================== 6 · Panggilan
  {
    const s = await screen('F1 · Panggilan masuk', '6 · Panggilan', 0, { gap: 16, bg: 'pri', sbc: 'onp', pb: 48 });
    for (const [w, x, y] of [[300, 200, -90], [220, -90, 620]]) { const e = figma.createEllipse(); e.resize(w, w); e.fills = [white(0.08)]; abs(s, e, x, y); }
    s.counterAxisAlignItems = 'CENTER';
    gapv(s, 40);
    const lbl = await T('VIDEO CALL GRUP MASUK', 'sm', 'onp'); lbl.opacity = 0.8; s.appendChild(lbl);
    const rings = figma.createFrame(); rings.name = 'cincin'; rings.fills = []; rings.resize(220, 220); s.appendChild(rings);
    for (const [sz, o] of [[220, 0.08], [176, 0.14]]) { const e = figma.createEllipse(); e.resize(sz, sz); e.x = (220 - sz) / 2; e.y = (220 - sz) / 2; e.fills = [white(o)]; rings.appendChild(e); }
    const t = await tile('BD', 'card', 'pea', 128, 40, false); rings.appendChild(t); t.x = 46; t.y = 46;
    s.appendChild(await T('Kelompok 3 Basis Data', 'h1', 'onp'));
    const sub = await T('Andi memulai video call', 'br', 'onp'); sub.opacity = 0.85; s.appendChild(sub);
    s.appendChild(await stack([['p', 'RS'], ['s', 'DN'], ['e', 'AN']], 'pri'));
    const topic = box('HORIZONTAL', { name: 'topik', itemSpacing: 8, paddingTop: 10, paddingBottom: 10, paddingLeft: 14, paddingRight: 16, counterAxisAlignItems: 'CENTER' }, null, 'radius/full'); topic.fills = [white(0.15)];
    topic.appendChild(await icon('tasks', 'onp', 16)); topic.appendChild(await T('Topik: revisi Laporan ERD', 'cap', 'onp')); s.appendChild(topic);
    grow(s);
    const ctr = box('HORIZONTAL', { name: 'kontrol', primaryAxisAlignItems: 'SPACE_BETWEEN', paddingLeft: 24, paddingRight: 24 }); add(s, ctr, 1);
    for (const [k, bg, l] of [['phone', 'rev', 'Tolak'], ['msg', null, 'Pesan'], ['video', 'done', 'Terima']]) {
      const c = box('VERTICAL', { itemSpacing: 8, counterAxisAlignItems: 'CENTER' }); const b = await circ(k, bg || 'card', 'onp', 72); if (!bg) b.fills = [white(0.15)];
      c.appendChild(b); const lt = await T(l, 'cap', 'onp'); c.appendChild(lt); ctr.appendChild(c);
    }
    done(s.name);
  }
  {
    const s = await screen('F2 · Video call grup', '6 · Panggilan', 1, { gap: 12, bg: 'dark', sbc: 'onp', pad: 16 });
    const tb = box('HORIZONTAL', { name: 'top-bar', itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(s, tb, 1);
    const bk = await circ('back', null, 'onp'); bk.fills = [white(0.12)]; tb.appendChild(bk);
    const tc = box('VERTICAL', { itemSpacing: 2 }); tb.appendChild(tc); tc.layoutGrow = 1;
    tc.appendChild(await T('Kelompok 3 Basis Data', 'ti', 'onp'));
    const tr = box('HORIZONTAL', { itemSpacing: 6, counterAxisAlignItems: 'CENTER' }); tc.appendChild(tr);
    const rec = figma.createEllipse(); rec.resize(8, 8); rec.fills = [paint('rev')]; tr.appendChild(rec); const tm = await T('12:04', 'cap', 'onp'); tm.opacity = 0.8; tr.appendChild(tm);
    const tk = box('HORIZONTAL', { itemSpacing: 6, paddingTop: 8, paddingBottom: 8, paddingLeft: 12, paddingRight: 14, counterAxisAlignItems: 'CENTER' }, 'pri', 'radius/full');
    tk.appendChild(await icon('tasks', 'onp', 16)); tk.appendChild(await T('Tugas', 'cap', 'onp')); tb.appendChild(tk);
    const grid = box('VERTICAL', { name: 'peserta', itemSpacing: 10 }); add(s, grid, 1);
    const people = [['p', 'RS', 'Rizki (kamu)', 'pri', false, true], ['s', 'DN', 'Dina', 'sky', true, false], ['e', 'AN', 'Andi', 'pea', false, false], ['g', 'SR', 'Sari', 'done', false, true]];
    for (let r = 0; r < 2; r++) {
      const row = box('HORIZONTAL', { itemSpacing: 10 }); add(grid, row, 1);
      for (let c = 0; c < 2; c++) {
        const [v, ini, name, col, speaking, muted] = people[r * 2 + c];
        const t = box('VERTICAL', { name: 'peserta/' + name, primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER' }, 'dark2', 'radius/lg'); row.appendChild(t); t.resize(150, 250); t.layoutSizingVertical = 'FIXED'; t.layoutGrow = 1;
        if (speaking) { t.strokes = [paint('pri')]; t.strokeWeight = 3; }
        t.appendChild(await av(v, ini, 76));
        const nm = box('HORIZONTAL', { itemSpacing: 4, paddingTop: 5, paddingBottom: 5, paddingLeft: 8, paddingRight: 10, counterAxisAlignItems: 'CENTER' }); nm.fills = [{ type: 'SOLID', color: { r: 0, g: 0, b: 0 }, opacity: 0.45 }]; nm.cornerRadius = 12;
        nm.appendChild(SV(muted ? 'micOff' : 'mic', muted ? 'rev' : 'onp', 14)); nm.appendChild(await T(name, 'sm', 'onp'));
        abs(t, nm, 10, 214);
      }
    }
    const disc = box('HORIZONTAL', { name: 'sedang-dibahas', itemSpacing: 10, paddingTop: 10, paddingBottom: 10, paddingLeft: 12, paddingRight: 12, counterAxisAlignItems: 'CENTER' }, null, 'radius/lg'); disc.fills = [white(0.08)]; add(s, disc, 1);
    disc.appendChild(await tile('PDF', 'peab', 'pea', 36, 10, false));
    const dc = box('VERTICAL', { itemSpacing: 2 }); disc.appendChild(dc); dc.layoutGrow = 1;
    dc.appendChild(await T('Dibahas: Bab 2 — Desain ERD', 'cap', 'onp')); dc.appendChild(await T('Status: Perlu revisi', 'sm', 'rev'));
    disc.appendChild(await icon('chev', 'onp', 18));
    grow(s);
    const ctr = box('HORIZONTAL', { name: 'kontrol', primaryAxisAlignItems: 'SPACE_BETWEEN', counterAxisAlignItems: 'CENTER', paddingTop: 12, paddingBottom: 12, paddingLeft: 18, paddingRight: 18 }, 'dark2', 'radius/xl'); add(s, ctr, 1);
    await callControls(ctr);
    done(s.name);
  }
  {
    const s = await screen('F3 · Panggilan suara', '6 · Panggilan', 2, { gap: 14, pb: 48 });
    await topbar(s, 'Panggilan suara', null, ['dots'], true);
    s.counterAxisAlignItems = 'CENTER';
    grow(s);
    const rings = figma.createFrame(); rings.name = 'cincin'; rings.fills = []; rings.resize(240, 240); s.appendChild(rings);
    for (const [sz, o] of [[240, 0.5], [196, 1]]) { const e = figma.createEllipse(); e.resize(sz, sz); e.x = (240 - sz) / 2; e.y = (240 - sz) / 2; e.fills = [paint('soft')]; e.opacity = o; rings.appendChild(e); }
    const a = await av('s', 'DN', 140); rings.appendChild(a); a.x = 50; a.y = 50;
    s.appendChild(await T('Dina Maharani', 'h1'));
    s.appendChild(await T('03:12', 'ti', 'pri'));
    s.appendChild(await T('Terhubung · suara jernih', 'cap', 'ts'));
    grow(s);
    const grid = card('HORIZONTAL', { primaryAxisAlignItems: 'SPACE_BETWEEN', paddingTop: 20, paddingBottom: 20, paddingLeft: 20, paddingRight: 20 }); add(s, grid, 1);
    for (const [k, l] of [['micOff', 'Bisukan'], ['speaker', 'Speaker'], ['video', 'Video'], ['tasks', 'Tugas']]) {
      const c = box('VERTICAL', { itemSpacing: 8, counterAxisAlignItems: 'CENTER' }); c.appendChild(await circ(k, 'subtle', 'tp', 56)); c.appendChild(await T(l, 'cap', 'ts')); grid.appendChild(c);
    }
    s.appendChild(await circ('phone', 'rev', 'onp', 72)); done(s.name);
  }

  // ------------------------------------------- Konsep Discord: call + chat
  {
    // Layar terbagi: video di atas, panel chat di bawah (seperti teks di voice channel Discord).
    const s = await screen('F4 · Video call + chat', '6 · Panggilan', 3, { gap: 0, bg: 'dark', sbc: 'onp', pad: 0, pb: 0 });
    const sb = s.children[0]; sb.paddingLeft = 20; sb.paddingBottom = 6;
    const top = box('VERTICAL', { name: 'area-video', itemSpacing: 10, paddingTop: 4, paddingBottom: 14, paddingLeft: 16, paddingRight: 16 }); add(s, top, 1);
    const tb = box('HORIZONTAL', { name: 'top-bar', itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(top, tb, 1);
    const bk = await circ('back', null, 'onp', 40); bk.fills = [white(0.12)]; tb.appendChild(bk);
    const tc = box('VERTICAL', { itemSpacing: 2 }); tb.appendChild(tc); tc.layoutGrow = 1;
    tc.appendChild(await T('Kelompok 3 Basis Data', 'ti', 'onp'));
    const tr = box('HORIZONTAL', { itemSpacing: 6, counterAxisAlignItems: 'CENTER' }); tc.appendChild(tr);
    const rec = figma.createEllipse(); rec.resize(8, 8); rec.fills = [paint('rev')]; tr.appendChild(rec);
    const tm = await T('12:04 · 4 orang', 'cap', 'onp'); tm.opacity = 0.75; tr.appendChild(tm);
    const ppl = await circ('users', null, 'onp', 40); ppl.fills = [white(0.12)]; tb.appendChild(ppl);
    const big = await videoTile('s', 'DN', 'Dina · sedang bicara', { h: 176, avSize: 72, speaking: true });
    add(top, big, 1); big.layoutSizingVertical = 'FIXED';
    const row = box('HORIZONTAL', { name: 'peserta-lain', itemSpacing: 8 }); add(top, row, 1);
    for (const [v, i, n, muted] of [['p', 'RS', 'Kamu', true], ['e', 'AN', 'Andi', false], ['g', 'SR', 'Sari', true]]) {
      const t = await videoTile(v, i, n, { h: 84, avSize: 36, muted }); row.appendChild(t); t.layoutGrow = 1;
    }
    const ctr = box('HORIZONTAL', { name: 'kontrol', primaryAxisAlignItems: 'SPACE_BETWEEN', counterAxisAlignItems: 'CENTER', paddingLeft: 6, paddingRight: 6 }); add(top, ctr, 1);
    await callControls(ctr, true);
    // Panel chat
    const panel = box('VERTICAL', { name: 'panel-chat', itemSpacing: 12, paddingTop: 10, paddingBottom: 96, paddingLeft: 16, paddingRight: 16 }, 'app');
    panel.topLeftRadius = 28; panel.topRightRadius = 28; panel.clipsContent = true;
    add(s, panel, 1); panel.layoutSizingVertical = 'FILL';
    const hr = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER' }); add(panel, hr, 1);
    const h = figma.createRectangle(); h.resize(40, 5); h.cornerRadius = 3; h.fills = [paint('bd')]; hr.appendChild(h);
    await tabs(panel, ['Chat', 'Tugas', 'Peserta'], 'Chat');
    await msgGroup(panel, { v: 'e', ini: 'AN', name: 'Andi', nameCol: 'pea', time: '20.14', items: [await bubble('Yang direvisi relasi yang mana?', { time: '20.14' })] });
    const emb = await taskEmbed({ statusText: 'PERLU REVISI', statusCol: 'rev', statusIcon: 'alert', title: 'Bab 2 — Desain ERD', sub: 'Catatan Sari: kardinalitas peminjaman belum ada', actions: [['Buka tugas', 'soft', 'pri'], ['Tandai selesai', 'subtle', 'tp']] });
    add(panel, emb, 1);
    await myGroup(panel, [await bubble('Relasi peminjaman, aku share layar ya', { out: true, time: '20.15', ticks: true })]);
    await chatInput(s, 'Chat selama panggilan');
    done(s.name);
  }
  {
    // Membuka chat saat panggilan: video mengecil jadi jendela mengambang (PiP).
    const s = await screen('F5 · Chat + video mengambang', '6 · Panggilan', 4, { gap: 12, pb: 96 });
    const banner = box('HORIZONTAL', { name: 'kembali-ke-panggilan', itemSpacing: 10, paddingTop: 10, paddingBottom: 10, paddingLeft: 14, paddingRight: 14, counterAxisAlignItems: 'CENTER' }, 'done', 'radius/md'); add(s, banner, 1);
    banner.appendChild(await icon('phone', 'onp', 18));
    await growT(banner, 'Ketuk untuk kembali ke panggilan', 'cap', 'onp', 1);
    banner.appendChild(await T('12:04', 'sm', 'onp'));
    await groupHeader(s, 'Chat');
    const m = box('VERTICAL', { name: 'pesan', itemSpacing: 12 }); add(s, m, 1);
    await systemMsg(m, 'video', 'Andi memulai video call · 4 bergabung', 'soft', 'pri');
    await msgGroup(m, { v: 'g', ini: 'SR', name: 'Sari', nameCol: 'done', time: '20.10', items: [await bubble('Aku masuk call 5 menit lagi ya', { time: '20.10' })] });
    await msgGroup(m, { v: 'e', ini: 'AN', name: 'Andi', nameCol: 'pea', time: '20.12', items: [await fileBubble('erd_revisi_v3.png', 'Gambar · 640 KB', 'PNG', 'soft', 'pri'), await reactions([['👀', 2, true]])] });
    await myGroup(m, [await bubble('Oke, kita bahas ini di call', { out: true, time: '20.13', ticks: true })]);
    await chatInput(s, 'Kirim pesan ke Kelompok 3');
    // Jendela video mengambang
    const pip = box('VERTICAL', { name: 'video-mengambang', itemSpacing: 8, paddingTop: 12, paddingBottom: 10, paddingLeft: 10, paddingRight: 10, counterAxisAlignItems: 'CENTER' }, 'dark2', 'radius/lg');
    pip.strokes = [paint('done')]; pip.strokeWeight = 2; if (floatShadow) await pip.setEffectStyleIdAsync(floatShadow.id);
    abs(s, pip, 0, 0); pip.resize(150, 210); pip.primaryAxisSizingMode = 'FIXED'; pip.counterAxisSizingMode = 'FIXED';
    const top = box('HORIZONTAL', { counterAxisAlignItems: 'CENTER' }); add(pip, top, 1); grow(top);
    const cnt = box('HORIZONTAL', { paddingLeft: 6, paddingRight: 6, paddingTop: 2, paddingBottom: 2 }); cnt.fills = [white(0.15)]; cnt.cornerRadius = 8; cnt.appendChild(await T('+3', 'sm', 'onp')); top.appendChild(cnt);
    grow(pip);
    pip.appendChild(await av('s', 'DN', 64));
    pip.appendChild(await T('Dina bicara', 'sm', 'onp'));
    grow(pip);
    const pc = box('HORIZONTAL', { itemSpacing: 10 }); pip.appendChild(pc);
    const m1 = await circ('micOff', null, 'onp', 34); m1.fills = [white(0.15)]; pc.appendChild(m1);
    pc.appendChild(await circ('phone', 'rev', 'onp', 34));
    pip.x = SCREEN_W - 16 - 150; pip.y = 232;
    done(s.name);
  }
  {
    // Ruang suara grup ala voice channel Discord.
    const s = await screen('F6 · Ruang suara grup', '6 · Panggilan', 5, { gap: 16, bg: 'dark', sbc: 'onp' });
    const tb = box('HORIZONTAL', { name: 'top-bar', itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(s, tb, 1);
    const bk = await circ('back', null, 'onp'); bk.fills = [white(0.12)]; tb.appendChild(bk);
    const tc = box('VERTICAL', { itemSpacing: 2 }); tb.appendChild(tc); tc.layoutGrow = 1;
    const ch = box('HORIZONTAL', { itemSpacing: 4, counterAxisAlignItems: 'CENTER' }); tc.appendChild(ch);
    const sp = SV('speaker', 'onp', 14); sp.opacity = 0.7; ch.appendChild(sp); const cl = await T('RUANG SUARA', 'sm', 'onp'); cl.opacity = 0.7; ch.appendChild(cl);
    tc.appendChild(await T('Diskusi Laporan ERD', 'ti', 'onp'));
    const inv = await circ('plus', null, 'onp'); inv.fills = [white(0.12)]; tb.appendChild(inv);
    const topic = box('HORIZONTAL', { name: 'sedang-dibahas', itemSpacing: 12, paddingTop: 12, paddingBottom: 12, paddingLeft: 12, paddingRight: 14, counterAxisAlignItems: 'CENTER' }, 'dark2', 'radius/lg'); add(s, topic, 1);
    topic.appendChild(await tile('tasks', 'pri', 'onp', 40, 12));
    const tcol = box('VERTICAL', { itemSpacing: 2 }); topic.appendChild(tcol); tcol.layoutGrow = 1;
    const tl = await T('Sedang dibahas', 'sm', 'onp'); tl.opacity = 0.7; tcol.appendChild(tl);
    tcol.appendChild(await T('Bab 2 — Desain ERD', 'bm', 'onp'));
    topic.appendChild((await N(COMP.badge.rev)).createInstance());
    const grid = box('HORIZONTAL', { name: 'peserta', layoutWrap: 'WRAP', itemSpacing: 12, counterAxisSpacing: 18, primaryAxisAlignItems: 'CENTER' }); add(s, grid, 1);
    const people = [['s', 'DN', 'Dina', 'sky', true, false], ['p', 'RS', 'Rizki', 'pri', false, true], ['e', 'AN', 'Andi', 'pea', true, false], ['g', 'SR', 'Sari', 'done', false, true], ['p', 'BU', 'Budi', 'soon', false, false]];
    for (const [v, i, n, col, speaking, muted] of people) {
      const c = box('VERTICAL', { name: 'peserta/' + n, itemSpacing: 6, counterAxisAlignItems: 'CENTER' }); c.resize(108, 100); c.counterAxisSizingMode = 'FIXED'; c.primaryAxisSizingMode = 'AUTO';
      const f = figma.createFrame(); f.name = 'avatar'; f.fills = []; f.clipsContent = false; f.resize(76, 76);
      if (speaking) { const ring = figma.createEllipse(); ring.resize(84, 84); ring.x = -4; ring.y = -4; ring.fills = []; ring.strokes = [paint('done')]; ring.strokeWeight = 3; f.appendChild(ring); }
      const a = await av(v, i, 76); f.appendChild(a);
      if (muted) { const mb = await circ('micOff', 'rev', 'onp', 26); mb.strokes = [paint('dark')]; mb.strokeWeight = 3; f.appendChild(mb); mb.x = 52; mb.y = 52; }
      c.appendChild(f); c.appendChild(await T(n, 'bm', col));
      grid.appendChild(c);
    }
    const invite = box('VERTICAL', { name: 'undang', itemSpacing: 6, counterAxisAlignItems: 'CENTER' }); invite.resize(108, 100); invite.counterAxisSizingMode = 'FIXED'; invite.primaryAxisSizingMode = 'AUTO';
    const ic = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER', counterAxisAlignItems: 'CENTER' }); fixed(ic, 76, 76); ic.cornerRadius = 38; ic.strokes = [{ type: 'SOLID', color: { r: 1, g: 1, b: 1 }, opacity: 0.35 }]; ic.strokeWeight = 2; ic.dashPattern = [6, 5];
    ic.appendChild(await icon('plus', 'onp', 28)); invite.appendChild(ic); const it = await T('Undang', 'bm', 'onp'); it.opacity = 0.7; invite.appendChild(it); grid.appendChild(invite);
    // Pratinjau chat di ruang suara
    const chat = box('VERTICAL', { name: 'chat-ruang-suara', itemSpacing: 10, paddingTop: 14, paddingBottom: 14, paddingLeft: 14, paddingRight: 14 }, 'dark2', 'radius/lg'); add(s, chat, 1);
    const chh = box('HORIZONTAL', { counterAxisAlignItems: 'CENTER', itemSpacing: 6 }); add(chat, chh, 1);
    chh.appendChild(await icon('msg', 'onp', 16)); chh.appendChild(await T('Chat ruang suara', 'bm', 'onp')); grow(chh);
    const nb = box('HORIZONTAL', { paddingLeft: 7, paddingRight: 7, paddingTop: 1, paddingBottom: 1 }, 'rev', 'radius/full'); nb.appendChild(await T('3 baru', 'sm', 'onp')); chh.appendChild(nb);
    for (const [v, i, n, col, msg] of [['e', 'AN', 'Andi', 'pea', 'Aku share layar ERD-nya ya'], ['g', 'SR', 'Sari', 'done', 'Sip, kardinalitasnya pakai 1:N']]) {
      const r = box('HORIZONTAL', { itemSpacing: 10, counterAxisAlignItems: 'CENTER' }); add(chat, r, 1);
      r.appendChild(await av(v, i, 28));
      const rc = box('VERTICAL', { itemSpacing: 1 }); r.appendChild(rc); rc.layoutGrow = 1;
      rc.appendChild(await T(n, 'sm', col)); const mt = await T(msg, 'cap', 'onp'); mt.opacity = 0.9; rc.appendChild(mt);
    }
    const open = box('HORIZONTAL', { primaryAxisAlignItems: 'CENTER', paddingTop: 10, paddingBottom: 10 }, 'pri', 'radius/full'); add(chat, open, 1); open.appendChild(await T('Buka chat', 'bm', 'onp'));
    grow(s);
    const ctr = box('HORIZONTAL', { name: 'kontrol', primaryAxisAlignItems: 'SPACE_BETWEEN', counterAxisAlignItems: 'CENTER', paddingTop: 12, paddingBottom: 12, paddingLeft: 18, paddingRight: 18 }, 'dark2', 'radius/xl'); add(s, ctr, 1);
    await callControls(ctr);
    done(s.name);
  }

  return built;
}

run()
  .then((built) => figma.closePlugin(`Selesai: palet diperbarui + ${built.length} layar dibuat.`))
  .catch((e) => figma.closePlugin(`Gagal: ${e && e.message ? e.message : e}`));
