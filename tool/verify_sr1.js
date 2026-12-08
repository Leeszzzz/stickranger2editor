// 用原版 ranger.js 验证 Dart 编码的一代存档。
//
// 用法：
//   node tool/verify_sr1.js <存档字符串>
//   node tool/verify_sr1.js --stdin < saves.txt
//   dart run tool/sr1_probe.dart | node tool/verify_sr1.js --stdin
//
// 它会真的执行游戏的 Sc()（解码）+ md()（每帧防作弊检查），
// 只有 Sc() 返回 0 且 md() 不把渲染缓冲置空，才算「进游戏不卡死」。
//
// 需要 ranger.js（放在 $TEMP/sr1work 或通过 RANGER_JS 环境变量指定）。

const fs = require('fs');
const os = require('os');
const path = require('path');
const vm = require('vm');

function findGameJs() {
  const cands = [
    process.env.RANGER_JS,
    path.join(os.tmpdir(), 'sr1work', 'ranger.js'),
    path.join(os.tmpdir(), 'sr1probe', 'ranger.js'),
    path.join(__dirname, 'ranger.js'),
  ].filter(Boolean);
  for (const c of cands) {
    if (fs.existsSync(c)) return c;
  }
  return null;
}

function ctxStub() {
  return {
    fillRect() {}, fillText() {}, drawImage() {}, putImageData() {},
    getImageData: (x, y, w, h) => ({
      data: new Uint8ClampedArray(Math.max(1, w * h * 4)), width: w, height: h,
    }),
    createImageData: (w, h) => ({
      data: new Uint8ClampedArray(w * h * 4), width: w, height: h,
    }),
    measureText: () => ({ width: 8 }),
    save() {}, restore() {}, translate() {}, rotate() {}, scale() {},
    canvas: { width: 512, height: 384 },
    fillStyle: '', font: '', globalAlpha: 1, globalCompositeOperation: '',
  };
}

function makeSandbox(jsPath) {
  const src = fs.readFileSync(jsPath, 'utf8');
  const sb = {
    console, Math, JSON, Int32Array, Float32Array, Uint8Array, Uint32Array,
    Uint8ClampedArray, Array, String, Object, Date, parseInt, parseFloat,
    isNaN, Number, Boolean, Error, setTimeout, clearTimeout,
    location: { hostname: 'dan-ball.jp' },
  };
  sb.window = sb;
  sb.document = {
    getElementById: () => ({ width: 512, height: 384, getContext: () => ctxStub() }),
    createElement: () => ({ width: 0, height: 0, style: {}, getContext: () => ctxStub() }),
    body: { appendChild() {}, style: {} },
  };
  sb.navigator = { userAgent: 'node' };
  vm.createContext(sb);
  // 裁掉会立即执行的初始化尾巴，只保留数据表与函数。
  vm.runInContext(src.replace(/window\.Init=sd;[\s\S]*$/, ''), sb, { filename: 'ranger.js' });
  return sb;
}

function verify(sandbox, save) {
  const run = (js) => vm.runInContext(js, sandbox);
  // 重置到干净状态，避免上一条用例的残留。
  run(`
    for (var i = 0; i < 41; i++) { r[i] = 0; zc[i] = 0; Ac[i] = 0; }
    for (var i = 0; i < Zc; i++) $c[i] = 0;
    for (var i = 0; i < 8; i++) { dc[i]=ec[i]=fc[i]=gc[i]=Xb[i]=0; bc[i]=0; p[i]=50; }
    Yb = Zb = 0; Fb[0] = Fb[1] = 1; Gb=[1,1]; Wb=[0,0];
    kd();
  `);
  // 解码
  const err = run(`(function(){ Ga=[0,0,0,0,0,0,0,0]; return Sc(${JSON.stringify(save)}, 0); })()`);
  const errText = {
    0: 'ok', 1: 'empty', 2: 'VERSION ERROR', 3: 'DATA ERROR', 4: 'USER ERROR',
  }[err] || `unknown(${err})`;
  if (err !== 0) {
    return { ok: false, stage: 'Sc', detail: errText };
  }
  // 每个字段先收敛到范围再跑 md()（游戏自己也是先 Xd() 再 md()）
  run('Xd();');
  run('Uc();'); // 重算内部校验码，对应游戏每帧流程
  run('E = "SENTINEL";');
  run('md();');
  const e = run('(E === null) ? "null" : "ok"');
  if (e === 'null') {
    return { ok: false, stage: 'md', detail: 'md() 判定非法，游戏会卡死' };
  }
  const info = run(`JSON.stringify({
    level: Fb[0], partyLevel: Fb[1], exp: Yb, gold: Zb,
    jobs: bc.slice(0,4), hp: p.slice(0,4),
    weapons: [r[4], r[5], r[6], r[7]],
    cleared: $c.map((v,i)=>[i,v]).filter(x=>x[1]&2).map(x=>x[0]),
  })`);
  return { ok: true, stage: 'done', info: JSON.parse(info) };
}

function main() {
  const jsPath = findGameJs();
  if (!jsPath) {
    console.error('找不到 ranger.js。请设置 RANGER_JS 环境变量指向它。');
    process.exit(69);
  }
  const args = process.argv.slice(2);
  let inputs = [];
  if (args[0] === '--stdin') {
    inputs = fs.readFileSync(0, 'utf8').split(/\r?\n/).map((s) => s.trim()).filter(Boolean);
  } else if (args.length > 0) {
    inputs = args.map((s) => s.trim()).filter(Boolean);
  } else {
    console.error('用法：node tool/verify_sr1.js <save> | --stdin');
    process.exit(64);
  }

  const sandbox = makeSandbox(jsPath);
  let pass = 0;
  let fail = 0;
  inputs.forEach((save, i) => {
    const r = verify(sandbox, save);
    if (r.ok) {
      pass++;
      const d = r.info;
      console.log(
        `✅ #${i + 1} Lv${d.level} exp=${d.exp} gold=${d.gold} ` +
        `jobs=[${d.jobs}] cleared=${d.cleared.length}关 (len ${save.length})`,
      );
    } else {
      fail++;
      console.log(`❌ #${i + 1} 失败于 ${r.stage}: ${r.detail}`);
      console.log(`   存档：${save.slice(0, 80)}…`);
    }
  });

  console.log(`\n=== ${pass} 通过 / ${fail} 失败 ===`);
  if (fail > 0) {
    console.log('存在会被游戏判非法（卡死）的存档，不要发布。');
    process.exit(1);
  }
  console.log('全部存档通过原版 Sc() + md() 校验。');
}

main();
