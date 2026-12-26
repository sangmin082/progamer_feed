// 그림을 다시 뽑을 때: node design/export.js ProGamer/Assets.xcassets/Art  (playwright 필요)
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
const a = require('./art.js'), s = require('./scene.js'), ic = require('./icons.js');
const out = process.argv[2];
const sets = [];
const add = (name, w, h, svg, opaque) => sets.push({ name, w, h, svg, opaque });
['PcBang', 'Bedroom', 'TeamRoom', 'Arena'].forEach((n, i) => add('bg' + n, 390, 270, s.bgs[i](), true));
Object.keys(a.FACES).forEach(f => add('char' + f[0].toUpperCase() + f.slice(1), 240, 240, a.svg(240, 240, a.character(f))));
add('desk', 390, 150, s.desk());
add('hand', 56, 44, a.svg(56, 44, a.hand()));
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
      <div style="position:absolute;left:-112px;top:-60px;transform:scale(5.2);transform-origin:0 0">${a.svg(240, 240, a.character('idle'))}</div></body>`);
    await p.screenshot({ path: process.argv[3] });
    await p.close();
  }
  await b.close();
  console.log(sets.map(x => x.name).join(' '));
})();
