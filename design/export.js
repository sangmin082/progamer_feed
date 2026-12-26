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
(async () => {
  const b = await chromium.launch();
  for (const it of sets) {
    const p = await b.newPage({ viewport: { width: it.w, height: it.h }, deviceScaleFactor: 3 });
    const font = 'file://' + path.resolve(__dirname, '../ProGamer/Fonts/BlackHanSans-Regular.ttf');
    await p.setContent(`<style>@font-face{font-family:BHS;src:url(${font})}body{margin:0}svg{display:block}</style>${it.svg}`);
    await p.evaluate(() => document.fonts.ready);
    const dir = path.join(out, it.name + '.imageset');
    fs.mkdirSync(dir, { recursive: true });
    await p.screenshot({ path: path.join(dir, it.name + '.png'), omitBackground: !it.opaque });
    fs.writeFileSync(path.join(dir, 'Contents.json'), JSON.stringify({ images: [{ filename: it.name + '.png', idiom: 'universal' }], info: { author: 'xcode', version: 1 } }, null, 2) + '\n');
    await p.close();
  }
  await b.close();
  console.log(sets.map(x => x.name).join(' '));
})();
