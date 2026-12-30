// V2-D 对照脚本用：在 Node 里跑前端 index.html 的规则引擎（scoreDish / filterDishes / mergeAvoid）
// 用法：node tests/v2d-frontend-runner.js <cases.json>
// cases.json = { profiles: [...], dishes: [...] }；结果打到 stdout（JSON）
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const htmlPath = path.join(__dirname, '..', 'frontend', 'index.html');
const html = fs.readFileSync(htmlPath, 'utf8');
const m = html.match(/<script>([\s\S]*?)<\/script>/);
if (!m) { console.error('未找到 script 块'); process.exit(1); }
const code = m[1];

// 万能假 DOM，任何 DOM 操作都不会让它崩（与 tests/t6-logic-verify.js 同款）
const makeAny = () => new Proxy(function () {}, {
  get(t, k) {
    if (k === Symbol.toPrimitive) return () => '';
    if (k === 'length') return 0;
    if (k === 'checked' || k === 'disabled') return false;
    if (k === 'value' || k === 'textContent' || k === 'innerHTML') return '';
    if (typeof k === 'symbol') return undefined;
    return makeAny();
  },
  set() { return true; },
  apply() { return makeAny(); },
});

const store = {};
const localStorage = {
  getItem: (k) => (k in store ? store[k] : null),
  setItem: (k, v) => { store[k] = String(v); },
  removeItem: (k) => { delete store[k]; },
  clear: () => { Object.keys(store).forEach((k) => delete store[k]); },
};

const sandbox = {
  console,
  localStorage,
  structuredClone,
  setTimeout, clearTimeout, setInterval, clearInterval,
  document: {
    getElementById: () => makeAny(),
    querySelectorAll: () => [],
    addEventListener: () => {},
  },
};
sandbox.window = sandbox;
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(
  code + '\n;globalThis.__api = { scoreDish, filterDishes, mergeAvoid, profileMaxScore, gradeOfScore };',
  sandbox,
  { filename: 'index-script.js' }
);

const api = sandbox.__api;
const cases = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));

const out = { results: [], filtered: [], max_scores: [] };
for (const profile of cases.profiles) {
  const avoid = api.mergeAvoid(profile);
  out.results.push(cases.dishes.map((d) => {
    const r = api.scoreDish(d, profile, avoid);
    return {
      score: r.rejected ? 'REJECTED' : r.score,
      hits: r.hits,
      rejected: r.rejected,
    };
  }));
  out.filtered.push(api.filterDishes(cases.dishes, profile).map((d) => d.name));
  out.max_scores.push(api.profileMaxScore(profile));
}
process.stdout.write(JSON.stringify(out));
