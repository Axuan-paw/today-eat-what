// V4 前端 Alpha 交互测试（模拟用户点击，不依赖浏览器/第三方库）
// 由 tests/v4-alpha-test.py 启动 mock LLM 后端后调用：
//   ALPHA_BASE=http://127.0.0.1:PORT ALPHA_TOKEN=... node tests/v4-frontend-alpha.js
// 覆盖：保存偏好（含旧缓存 portionSize="medium"）→ 对话推荐 → 条件提示 → 收起/展开
//       → 换一批（防重复 + 多轮上下文）→ 不感兴趣 → 就吃这个 → 追问解释。
const fs = require('fs');
const vm = require('vm');

const BASE = process.env.ALPHA_BASE || 'http://127.0.0.1:8000';
const TOKEN = process.env.ALPHA_TOKEN || '';
const HTML_PATH = 'D:/projects/today-eat-what/frontend/index.html';

const html = fs.readFileSync(HTML_PATH, 'utf8');
const m = html.match(/<script>([\s\S]*?)<\/script>/);
if (!m) { console.error('未找到 script 块'); process.exit(1); }
const code = m[1];

const results = [];
function ok(name, pass, note = '') {
  results.push({ name, pass: !!pass });
  console.log((pass ? 'PASS' : 'FAIL') + ' | ' + name + (note ? ' | ' + note : ''));
}
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// ---------- 轻量 DOM 桩 ----------
class FakeClassList {
  constructor(el) { this.el = el; }
  _set() { return new Set(String(this.el.className || '').split(/\s+/).filter(Boolean)); }
  add(c) { const s = this._set(); String(c).split(/\s+/).filter(Boolean).forEach((x) => s.add(x)); this.el.className = [...s].join(' '); }
  remove(c) { const s = this._set(); s.delete(c); this.el.className = [...s].join(' '); }
  contains(c) { return this._set().has(c); }
  toggle(c, force) { const has = this.contains(c); const on = force === undefined ? !has : !!force; if (on) this.add(c); else this.remove(c); return on; }
}
class El {
  constructor(tag = 'div', id = '') {
    this.tagName = String(tag).toUpperCase();
    this.id = id;
    this.className = '';
    this.style = {};
    this.attrs = {};
    this.children = [];
    this.parentNode = null;
    this.listeners = {};
    this.hidden = false;
    this.disabled = false;
    this.value = '';
    this.placeholder = '';
    this.style = {};
    this.classList = new FakeClassList(this);
    this._text = '';
    this._html = '';
    this.scrollTop = 0;
    this.scrollHeight = 0;
    this.options = [];
    this.dataset = {};
  }
  get textContent() { return this._text; }
  set textContent(v) { this._text = String(v == null ? '' : v); if (this._text === '') this.children = []; }
  get innerHTML() { return this._html; }
  set innerHTML(v) { this._html = String(v == null ? '' : v); this.children = []; }
  appendChild(ch) { if (!ch) return ch; if (ch.parentNode) ch.parentNode.removeChild(ch); ch.parentNode = this; this.children.push(ch); return ch; }
  removeChild(ch) { const i = this.children.indexOf(ch); if (i >= 0) this.children.splice(i, 1); if (ch) ch.parentNode = null; return ch; }
  addEventListener(type, fn) { (this.listeners[type] = this.listeners[type] || []).push(fn); }
  fire(type, ev) { (this.listeners[type] || []).forEach((fn) => fn(ev || { target: this })); }
  setAttribute(k, v) { this.attrs[k] = String(v); if (k === 'class') this.className = String(v); if (k === 'id') this.id = String(v); }
  getAttribute(k) {
    if (k === 'class') return this.className;
    if (k === 'id') return this.id;
    return Object.prototype.hasOwnProperty.call(this.attrs, k) ? this.attrs[k] : null;
  }
  removeAttribute(k) { delete this.attrs[k]; }
  focus() {}
  scrollIntoView() {}
  querySelectorAll() { return []; }
  querySelector() { return null; }
  closest(sel) {
    let cur = this;
    while (cur) {
      if (sel === '[data-skip]' && cur.getAttribute('data-skip') != null) return cur;
      if (sel === '[data-dish]' && cur.getAttribute('data-dish') != null) return cur;
      if (sel === '.rec-card' && cur.classList.contains('rec-card')) return cur;
      cur = cur.parentNode;
    }
    return null;
  }
}
function findAll(root, pred, out = []) {
  for (const ch of (root.children || [])) {
    if (pred(ch)) out.push(ch);
    findAll(ch, pred, out);
  }
  return out;
}
function byClass(root, cls) { return findAll(root, (e) => e.classList && e.classList.contains(cls)); }
function decodeEntities(s) {
  return String(s || '').replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&amp;/g, '&');
}
function namesFromHtml(h) {
  const out = [];
  const re = /data-dish="([^"]*)"/g;
  let mm;
  while ((mm = re.exec(String(h || '')))) out.push(decodeEntities(mm[1]));
  return out;
}

const elMap = new Map();
const makeAny = () => new Proxy(function () {}, {
  get(t, k) {
    if (k === Symbol.toPrimitive) return () => '';
    if (k === 'length') return 0;
    if (k === 'checked' || k === 'disabled' || k === 'hidden') return false;
    if (k === 'value' || k === 'textContent' || k === 'innerHTML') return '';
    if (typeof k === 'symbol') return undefined;
    return makeAny();
  },
  set() { return true; },
  apply() { return makeAny(); },
});
function getEl(id) {
  if (!elMap.has(id)) elMap.set(id, new El('div', id));
  return elMap.get(id);
}
const localStore = {};
const localStorage = {
  getItem: (k) => (k in localStore ? localStore[k] : null),
  setItem: (k, v) => { localStore[k] = String(v); },
  removeItem: (k) => { delete localStore[k]; },
  clear: () => { Object.keys(localStore).forEach((k) => delete localStore[k]); },
};
const fetchLog = [];
let allowFetch = false;
const wrappedFetch = async (url, options = {}) => {
  if (!allowFetch) throw new Error('offline (alpha init stub)');
  const full = String(url);
  let body = null;
  try { body = options && options.body ? JSON.parse(options.body) : null; } catch (e) { body = options && options.body; }
  const entry = { url: full.replace(BASE, ''), method: (options && options.method) || 'GET', body, status: null };
  fetchLog.push(entry);
  const res = await fetch(full, options);
  entry.status = res.status;
  return res;
};

const sandbox = {
  console,
  localStorage,
  structuredClone,
  setTimeout, clearTimeout, setInterval, clearInterval,
  fetch: wrappedFetch,
  AbortController,
  alert: () => {},
  confirm: () => false,
  navigator: { userAgent: 'node-alpha' },
  location: { reload: () => {} },
  document: {
    getElementById: (id) => getEl(id),
    querySelectorAll: () => [],
    querySelector: () => null,
    createElement: (tag) => new El(tag),
    addEventListener: () => {},
    body: new El('body'),
  },
  addEventListener: () => {},
};
sandbox.window = sandbox;
sandbox.globalThis = sandbox;
sandbox.API_BASE = BASE;
vm.createContext(sandbox);
vm.runInContext(
  code + '\n;globalThis.__api = { state, store, applyState, saveProfile, sendChat, recCardHtml, intentNoteText, recommendationNames, chooseDish, recordFeedback, markCardSkipped, renderAll, restoreAuth, loadRecentShown, rememberShown, getChatTurns: () => chatTurns, getLastRecContext: () => lastRecContext, getCurrentUser: () => currentUser, setStateCurrent: (d) => { state.current = d; } };',
  sandbox,
  { filename: 'index-script.js' }
);
const api = sandbox.__api;

async function main() {
  await sleep(120); // 等 init() 的离线 stub 分支跑完
  allowFetch = true;
  localStorage.setItem('today-eat-what:token', TOKEN);
  localStorage.removeItem('today-eat-what:recent-shown');
  await api.restoreAuth();
  ok('登录态恢复：restoreAuth 识别临时用户', !!api.getCurrentUser() && api.getCurrentUser().username.length > 0,
    'user=' + (api.getCurrentUser() && api.getCurrentUser().username));
  const st = await api.store.load();
  api.applyState(st);
  ok('初始化状态：拉到 2000 道菜单 + 画像', api.state.dishes.length === 2000 && !!api.state.profile,
    'dishes=' + api.state.dishes.length);

  // ---------- 1. 保存偏好（旧缓存 portionSize="medium" 也能保存成功） ----------
  const p = api.state.profile;
  p.cuisine = '不限';
  p.taste = [];
  p.goals = [];
  p.avoidHard = ['香菜'];
  p.avoidSoft = [];
  p.budget = 35;
  p.mood = '平静';
  p.headcount = 1;
  p.diningCompanions = [];
  p.meal_period = '午餐';
  p.portionSize = 'medium'; // 模拟旧版本 localStorage 缓存
  await api.saveProfile();
  const msg1 = getEl('profileMsg').textContent;
  const profAfterSave = await (await fetch(BASE + '/api/profile', { headers: { Authorization: 'Bearer ' + TOKEN } })).json();
  ok('偏好保存：portionSize="medium" 旧缓存被归一为「中」，保存成功并有成功提示',
    msg1.includes('偏好已保存') && String(profAfterSave.portionSize) === '中' && Number(profAfterSave.budget) === 35
    && (profAfterSave.avoidHard || []).includes('香菜'),
    'msg=' + msg1 + ' portionSize=' + profAfterSave.portionSize);

  // ---------- 2. 首次对话推荐（带临时条件） ----------
  const log = getEl('chatLog');
  api.state.history = [];
  await api.sendChat('预算30以内，想吃粤菜，清淡一点，不要花生，两个人吃');
  let boxes = byClass(log, 'chat-rec-box');
  const notes = byClass(log, 'chat-intent-note');
  const firstBox = boxes[0];
  const firstWrap = firstBox ? byClass(firstBox, 'chat-cards')[0] : null;
  const firstNames = firstWrap ? namesFromHtml(firstWrap.innerHTML) : [];
  const ctx1 = api.getLastRecContext();
  ok('首次对话：生成推荐卡片（3+1）与临时条件提示（不修改长期偏好）',
    boxes.length === 1 && firstNames.length >= 1 && firstNames.length <= 4
    && notes.length === 1 && notes[0].textContent.includes('已按你说的临时筛选') && notes[0].textContent.includes('不修改长期偏好'),
    'cards=' + firstNames.length + ' note=' + (notes[0] ? notes[0].textContent : '无'));
  ok('前后端契约：lastRecContext.dish_name == 第一张卡（top[0]）',
    !!ctx1 && ctx1.dish_name === firstNames[0], 'ctx=' + (ctx1 && ctx1.dish_name) + ' top0=' + firstNames[0]);
  ok('卡片含「就吃这个」与「不感兴趣」按钮',
    /data-dish="/.test(firstWrap.innerHTML) && /data-skip="/.test(firstWrap.innerHTML) && firstWrap.innerHTML.includes('不感兴趣'));
  const turns1 = api.getChatTurns();
  ok('多轮内存：记录 user/assistant 两轮且带上菜名', turns1.length === 2 && turns1[0].role === 'user' && turns1[1].role === 'assistant'
    && firstNames.some((n) => turns1[1].content.includes(n)), 'turns=' + turns1.length);
  const profAfterChat = await (await fetch(BASE + '/api/profile', { headers: { Authorization: 'Bearer ' + TOKEN } })).json();
  ok('临时条件不写回长期画像（预算=35、忌口=香菜，无花生/粤菜）',
    Number(profAfterChat.budget) === 35 && (profAfterChat.avoidHard || []).join(',') === '香菜' && profAfterChat.cuisine === '不限',
    'budget=' + profAfterChat.budget + ' avoid=' + JSON.stringify(profAfterChat.avoidHard));

  // ---------- 3. 收起 / 展开推荐 ----------
  const bar1 = byClass(firstBox, 'chat-rec-bar')[0];
  const toggleBtn = byClass(bar1, 'chat-rec-toggle')[0];
  toggleBtn.fire('click');
  const collapsedOk = firstWrap.hidden === true && toggleBtn.textContent === '展开推荐 ▼';
  toggleBtn.fire('click');
  const expandedOk = firstWrap.hidden === false && toggleBtn.textContent === '收起推荐 ▲';
  ok('推荐卡「收起 / 展开」可用', collapsedOk && expandedOk, 'collapsed=' + collapsedOk + ' expanded=' + expandedOk);

  // ---------- 4. 换一批（真实点击按钮，不重复 + 多轮上下文） ----------
  const beforeReqCount = fetchLog.filter((x) => x.url === '/api/chat/recommend').length;
  const anotherBtn = byClass(bar1, 'chat-rec-another')[0];
  anotherBtn.fire('click');
  for (let i = 0; i < 80; i++) {
    if (fetchLog.filter((x) => x.url === '/api/chat/recommend').length > beforeReqCount && getEl('chatSend').disabled === false) break;
    await sleep(100);
  }
  await sleep(150);
  boxes = byClass(log, 'chat-rec-box');
  const secondBox = boxes[1];
  const secondWrap = secondBox ? byClass(secondBox, 'chat-cards')[0] : null;
  const secondNames = secondWrap ? namesFromHtml(secondWrap.innerHTML) : [];
  const reqs = fetchLog.filter((x) => x.url === '/api/chat/recommend');
  const lastReq = reqs[reqs.length - 1];
  ok('换一批：再次请求并返回新一批卡片，且与上一批不重复',
    reqs.length >= 2 && boxes.length === 2 && secondNames.length >= 1 && secondNames.every((n) => !firstNames.includes(n)),
    'first=' + firstNames.join('/') + ' second=' + secondNames.join('/'));
  ok('多轮上下文：换一批请求带 conversation（含上一轮推荐菜名）且带 recentShown',
    !!lastReq && lastReq.body.message === '换一批' && Array.isArray(lastReq.body.opts.conversation)
    && lastReq.body.opts.conversation.length >= 2 && JSON.stringify(lastReq.body.opts).includes(firstNames[0])
    && Array.isArray(lastReq.body.opts.recentShown) && lastReq.body.opts.recentShown.includes(firstNames[0]),
    'convLen=' + (lastReq && lastReq.body.opts.conversation ? lastReq.body.opts.conversation.length : -1));
  const fbAfterAnother = fetchLog.filter((x) => x.url === '/api/chat/feedback' && x.body && x.body.action === 'another');
  ok('换一批：同时记录 another 反馈', fbAfterAnother.length >= 1);
  const ctx2 = api.getLastRecContext();

  // ---------- 5. 不感兴趣 ----------
  const skipName = secondNames[0];
  const fakeSkipBtn = new El('button');
  fakeSkipBtn.setAttribute('data-skip', skipName);
  const fakeCard = new El('article'); fakeCard.className = 'rec-card';
  fakeCard.appendChild(fakeSkipBtn);
  secondWrap.fire('click', { target: fakeSkipBtn });
  await sleep(250);
  const fbSkip = fetchLog.filter((x) => x.url === '/api/chat/feedback' && x.body && x.body.action === 'skip' && x.body.dish_name === skipName);
  ok('不感兴趣：卡片置灰、按钮变「已跳过」并落 skip 反馈',
    fakeCard.classList.contains('skipped') && fakeSkipBtn.disabled === true && fakeSkipBtn.textContent === '已跳过' && fbSkip.length === 1,
    'dish=' + skipName);

  // ---------- 6. 就吃这个 ----------
  const pickName = secondNames[1] || secondNames[0];
  const fakePickBtn = new El('button');
  fakePickBtn.setAttribute('data-dish', pickName);
  const fakeCard2 = new El('article'); fakeCard2.className = 'rec-card';
  fakeCard2.appendChild(fakePickBtn);
  secondWrap.fire('click', { target: fakePickBtn });
  await sleep(350);
  const fbAccept = fetchLog.filter((x) => x.url === '/api/chat/feedback' && x.body && x.body.action === 'accept' && x.body.dish_name === pickName);
  const histReq = fetchLog.filter((x) => x.url === '/api/history' && x.method === 'POST' && x.body && x.body.name === pickName);
  ok('就吃这个：选中菜品、写入历史并落 accept 反馈',
    api.state.current && api.state.current.name === pickName && fbAccept.length === 1 && histReq.length === 1,
    'pick=' + pickName + ' current=' + (api.state.current && api.state.current.name));

  // ---------- 7. 追问解释（不返回新卡片） ----------
  const boxesBeforeExplain = byClass(log, 'chat-rec-box').length;
  await api.sendChat('这个辣不辣');
  const boxesAfterExplain = byClass(log, 'chat-rec-box').length;
  const aiMsgs = byClass(log, 'chat-msg').filter((e) => e.classList.contains('ai'));
  const lastAi = aiMsgs[aiMsgs.length - 1];
  const badges = lastAi ? byClass(lastAi, 'chat-badge') : [];
  const texts = lastAi ? byClass(lastAi, 'chat-text') : [];
  const explainReq = fetchLog.filter((x) => x.url === '/api/chat/recommend' && x.body && x.body.message === '这个辣不辣').pop();
  ok('追问「这个辣不辣」：走解释（不新增推荐卡），显示解释 badge 与菜名/菜品信息',
    boxesAfterExplain === boxesBeforeExplain && !!explainReq
    && explainReq.body.opts.lastRecommendation && explainReq.body.opts.lastRecommendation.dish_name === ctx2.dish_name
    && badges.length === 1 && /解释/.test(badges[0].textContent)
    && texts.length === 1 && texts[0].textContent.includes(ctx2.dish_name),
    'badge=' + (badges[0] && badges[0].textContent) + ' reply=' + (texts[0] && texts[0].textContent.slice(0, 40)));

  // ---------- 8. 无上一轮上下文时问为什么 ----------
  // 不清 lastRecContext：先验证同一上下文可连续追问「多少钱」
  await api.sendChat('这个多少钱');
  const boxesAfterPrice = byClass(log, 'chat-rec-box').length;
  const aiMsgs2 = byClass(log, 'chat-msg').filter((e) => e.classList.contains('ai'));
  const lastAi2 = aiMsgs2[aiMsgs2.length - 1];
  const texts2 = lastAi2 ? byClass(lastAi2, 'chat-text') : [];
  ok('连续追问「这个多少钱」仍指向上一轮菜，不新增卡片',
    boxesAfterPrice === boxesBeforeExplain && texts2.length === 1 && texts2[0].textContent.includes(ctx2.dish_name)
    && /参考价|元/.test(texts2[0].textContent),
    'reply=' + (texts2[0] && texts2[0].textContent.slice(0, 40)));
}

main().then(() => {
  const passed = results.filter((r) => r.pass).length;
  console.log('\n合计 ' + passed + '/' + results.length + ' 通过');
  process.exit(passed === results.length ? 0 : 1);
}).catch((e) => {
  console.error('ALPHA 脚本异常：', e && e.stack ? e.stack : e);
  process.exit(1);
});
