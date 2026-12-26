// 그림을 다시 뽑을 때: node design/export.js ProGamer/Assets.xcassets/Art  (playwright 필요)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const a = require('./art.js'), s = require('./scene.js'), ic = require('./icons.js');
const out = process.argv[2];
const sets = [];
const add = (name, w, h, svg, opaque) => sets.push({ name, w, h, svg, opaque });
['PcBang', 'Bedroom', 'TeamRoom', 'Arena'].forEach((n, i) => add('bg' + n, 390, 270, s.bgs[i](), true));
const L = (name, inner) => add(name, 240, 240, a.svg(240, 240, inner));
// 미리보기: 240 그림에서 필요한 부분만 잘라 96×96으로
const T = (name, box, inner) => add(name, 96, 96, `<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="${box}">${inner}</svg>`);
const cap = f => f[0].toUpperCase() + f.slice(1);
L('chHead', a.head());
Object.keys(a.FACES).forEach(f => L('chFace' + cap(f), a.face(f)));
Object.keys(a.CHAIRS).forEach(k => { L('chChair' + k, a.chair(k)); T('thChair' + k, '10 0 220 220', a.chair(k)); });
Object.keys(a.OUTFITS).forEach(k => { L('chOutfit' + k, a.outfit(k)); T('thOutfit' + k, '55 130 130 130', a.outfit(k)); add('chHand' + k, 56, 44, a.svg(56, 44, a.hand(k))); });
['M', 'F'].forEach(g => Object.keys(a.HAIRS).forEach(k => { L('chHair' + g + k, a.hair(g, k)); T('thHair' + g + k, '40 12 160 160', a.head() + a.face('idle') + a.hair(g, k)); }));
Object.keys(a.HEADSETS).forEach(k => { L('chHeadset' + k, a.headset(k)); T('thHeadset' + k, '30 4 180 180', a.head() + a.headset(k)); });
Object.keys(a.ACCS).forEach(k => { L('chAcc' + k, a.acc(k)); T('thAcc' + k, '50 0 140 174', a.head() + a.face('idle') + a.acc(k)); });
T('thAccNone', '50 0 140 174', a.head() + a.face('idle'));
add('desk', 390, 150, s.desk());
add('mouse', 30, 24, s.mouse());
Object.keys(ic.I).forEach(k => add('ic' + k[0].toUpperCase() + k.slice(1), 64, 64, ic.icon(k)));
// 그림 속 글자(PC방, WORLDS 등)에 쓰는 글꼴. 빈 페이지에서는 file:// 글꼴을 못 읽으므로 base64로 넣는다.
const font = fs.readFileSync(path.resolve(__dirname, '../ProGamer/Fonts/BlackHanSans-Regular.ttf')).toString('base64');
(async () => {
  const b = await chromium.launch();
  for (const it of sets) {
    const p = await b.newPage({ viewport: { width: it.w, height: it.h }, deviceScaleFactor: 3 });
    await p.setContent(`<style>@font-face{font-family:BHS;src:url(data:font/ttf;base64,${font})}body{margin:0}svg{display:block}</style>${it.svg}`);
    await p.evaluate(() => document.fonts.load('20px BHS').then(() => document.fonts.ready));
    const dir = path.join(out, it.name + '.imageset');
    fs.mkdirSync(dir, { recursive: true });
    await p.screenshot({ path: path.join(dir, it.name + '.png'), omitBackground: !it.opaque });
    fs.writeFileSync(path.join(dir, 'Contents.json'), JSON.stringify({ images: [{ filename: it.name + '.png', idiom: 'universal' }], info: { author: 'xcode', version: 1 } }, null, 2) + '\n');
    await p.close();
  }
  // 앱 아이콘: 선수 얼굴을 크게
  if (process.argv[3]) {
    const p = await b.newPage({ viewport: { width: 1024, height: 1024 }, deviceScaleFactor: 1 });
    await p.setContent(`<body style="margin:0;width:1024px;height:1024px;overflow:hidden;background:radial-gradient(circle at 50% 42%, #8A6CFF 0%, #4A32B8 55%, #2A1E5C 100%)">
      <div style="position:absolute;left:-112px;top:-60px;transform:scale(5.2);transform-origin:0 0">${a.svg(240, 240, a.character())}</div></body>`);
    await p.screenshot({ path: process.argv[3] });
    await p.close();
  }
  await b.close();
  console.log(sets.map(x => x.name).join(' '));
})();
