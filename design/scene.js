const { INK, C, G, svg } = require('./art.js');
const W = 390, H = 270;
const glow = (id, color, blur = 6) => `<filter id="${id}" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="${blur}"/></filter>`;
const stars = (pts, color = '#fff') => pts.map(([x, y, r = 1.6]) => `<circle cx="${x}" cy="${y}" r="${r}" fill="${color}" stroke="none"/>`).join('');

// 0: PC방 — 어두운 방, 줄지어 선 모니터 불빛, 네온 간판
function bgPcBang() {
  const booth = (x) => `
    <rect x="${x}" y="150" width="70" height="80" fill="#1A1240"/>
    <rect x="${x + 10}" y="120" width="50" height="34" rx="4" fill="#16102F"/>
    <rect x="${x + 14}" y="124" width="42" height="26" rx="2" fill="${C.cyan}" stroke="none" opacity=".9"/>
    <path d="M${x + 18} 140 l8 -8 l6 5 l10 -9" fill="none" stroke="#fff" stroke-width="2" opacity=".8"/>`;
  return svg(W, H, `<defs>${glow('g0', C.pink, 7)}
      <linearGradient id="w0" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2B1F66"/><stop offset="1" stop-color="#1D1548"/></linearGradient></defs>
    <rect width="${W}" height="${H}" fill="url(#w0)"/>
    <g opacity=".35" stroke="#3B2D80" stroke-width="2">${[60, 120, 180, 240, 300, 360].map(x => `<path d="M${x} 0 V270"/>`).join('')}<path d="M0 92 H390"/></g>
    <g filter="url(#g0)" opacity=".9"><rect x="22" y="22" width="112" height="50" rx="10" fill="none" stroke="${C.pink}" stroke-width="6"/></g>
    <rect x="22" y="22" width="112" height="50" rx="10" fill="#1D1548" stroke="${C.pink}" stroke-width="4"/>
    <text x="78" y="60" font-family="BHS" font-size="34" text-anchor="middle" fill="${C.pink}">PC방</text>
    ${G(`
      <rect x="262" y="26" width="104" height="58" rx="6" fill="${C.cream}"/>
      <text x="314" y="50" font-family="BHS" font-size="15" text-anchor="middle" fill="${INK}" stroke="none">1시간 1,000원</text>
      <text x="314" y="72" font-family="BHS" font-size="15" text-anchor="middle" fill="${C.red}" stroke="none">라면 3,500원</text>
      ${booth(-18)}${booth(326)}
    `, 3.5)}
    <rect y="226" width="${W}" height="44" fill="#140E33"/>`);
}

// 1: 자취방 — 창밖 밤하늘, 포스터, 선반
function bgBedroom() {
  return svg(W, H, `<defs><linearGradient id="w1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5B49C2"/><stop offset="1" stop-color="#3F3096"/></linearGradient>
      <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#14103A"/><stop offset="1" stop-color="#3B2A8A"/></linearGradient></defs>
    <rect width="${W}" height="${H}" fill="url(#w1)"/>
    <g opacity=".25" fill="#7A69E0">${[[30, 110], [90, 40], [200, 20], [350, 120], [330, 30], [20, 200]].map(([x, y]) => `<path d="M${x} ${y} l5 -10 l5 10 l-5 10z"/>`).join('')}</g>
    ${G(`
      <rect x="22" y="24" width="104" height="96" rx="8" fill="url(#sky)"/>
      ${stars([[40, 44], [60, 70, 1.2], [98, 40, 1.4], [108, 84, 1.2], [78, 54, 1]])}
      <circle cx="96" cy="52" r="12" fill="${C.yellow}" stroke-width="3"/>
      <path d="M22 120 v-18 h14 v-16 h16 v22 h12 v-30 h18 v24 h14 v-12 h16 v30z" fill="#1B1445" stroke-width="3"/>
      ${[[40, 108], [58, 96], [58, 108], [86, 86], [86, 100], [104, 104]].map(([x, y]) => `<rect x="${x}" y="${y}" width="5" height="5" fill="${C.yellow}" stroke="none"/>`).join('')}
      <path d="M74 24 V120 M22 72 H126" stroke-width="4"/>
      <rect x="16" y="118" width="116" height="10" rx="4" fill="${C.cream}"/>
      <!-- 포스터 -->
      <g transform="rotate(4 318 70)"><rect x="278" y="22" width="80" height="100" rx="4" fill="${C.pink}"/>
        <path d="M318 44 l8 18 l20 2 l-15 13 l5 20 l-18 -11 l-18 11 l5 -20 l-15 -13 l20 -2z" fill="${C.yellow}" stroke-width="3"/>
        <text x="318" y="116" font-family="BHS" font-size="13" text-anchor="middle" fill="${C.cream}" stroke="none">CHAMPION</text></g>
      <!-- 선반 -->
      <rect x="258" y="154" width="120" height="9" rx="3" fill="#8A5A3C"/>
      <rect x="270" y="126" width="12" height="28" fill="${C.mint}"/><rect x="282" y="120" width="11" height="34" fill="${C.yellow}"/><rect x="293" y="130" width="14" height="24" fill="${C.cyan}"/>
      <path d="M340 154 v-12 q-10 -4 -8 -16 q8 2 8 10 q0 -14 10 -18 q4 12 -4 20 q8 -6 14 -2 q-4 10 -14 8 v10z" fill="${C.mint}" stroke-width="3"/>
      <rect x="332" y="146" width="24" height="9" rx="2" fill="${C.orange}" stroke-width="3"/>
    `, 3.5)}
    <!-- 전구 줄 -->
    <path d="M130 10 Q200 34 272 12" fill="none" stroke="${INK}" stroke-width="2.5"/>
    ${[[150, 17, C.yellow], [176, 24, C.pink], [202, 26, C.cyan], [228, 23, C.mint], [254, 17, C.yellow]].map(([x, y, c]) => `<circle cx="${x}" cy="${y + 5}" r="5" fill="${c}" stroke="${INK}" stroke-width="2.5"/>`).join('')}
    <rect y="226" width="${W}" height="44" fill="#2A1E6E"/>`);
}

// 2: 팀 연습실 — 팀 깃발, 전술 보드, LED
function bgTeamRoom() {
  return svg(W, H, `<defs>${glow('g2', C.cyan, 5)}<linearGradient id="w2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1E2A6B"/><stop offset="1" stop-color="#141B4A"/></linearGradient></defs>
    <rect width="${W}" height="${H}" fill="url(#w2)"/>
    <g opacity=".5">${[0, 1, 2, 3, 4, 5, 6].map(i => `<path d="M${i * 65 - 10} 0 l40 0 l-60 270 l-40 0z" fill="#22307A"/>`).join('')}</g>
    <g filter="url(#g2)"><path d="M0 14 H390" stroke="${C.cyan}" stroke-width="5"/></g><path d="M0 14 H390" stroke="#C9F6FF" stroke-width="2.5"/>
    ${G(`
      <!-- 팀 깃발 -->
      <g transform="translate(132 -2)">
      <path d="M150 28 h90 v84 l-45 22 l-45 -22z" fill="${C.violet}"/>
      <path d="M195 46 l22 10 v22 q0 18 -22 28 q-22 -10 -22 -28 v-22z" fill="${C.yellow}" stroke-width="3"/>
      <path d="M186 84 l6 -22 l12 0 l-6 14 l10 0 l-18 22 l4 -14z" fill="${INK}" stroke="none"/>
      <path d="M140 28 h110" stroke-width="6"/></g>
      <!-- 전술 보드 -->
      <rect x="14" y="34" width="108" height="76" rx="6" fill="${C.cream}"/>
      <g transform="translate(-4 -6)">
      <circle cx="46" cy="64" r="7" fill="none" stroke="${C.red}" stroke-width="3"/><circle cx="96" cy="94" r="7" fill="none" stroke="${C.red}" stroke-width="3"/>
      <path d="M40 96 l10 10 M50 96 l-10 10 M84 58 l10 10 M94 58 l-10 10" stroke="#3B6BFF" stroke-width="3"/>
      <path d="M54 68 Q74 74 88 88" fill="none" stroke="${INK}" stroke-width="2.5" stroke-dasharray="5 5"/><path d="M88 88 l-9 -1 l5 -7z" fill="${INK}" stroke="none"/></g>
    `, 3.5)}
    <rect y="226" width="${W}" height="44" fill="#0F1438"/>`);
}

// 3: 경기장 — 조명, 관중, 대형 스크린
function bgArena() {
  const crowd = (y, n, r, color, off = 0) => Array.from({ length: n }, (_, i) => `<circle cx="${off + i * (W / (n - 1))}" cy="${y + (i % 3) * 3}" r="${r}" fill="${color}" stroke="none"/>`).join('');
  return svg(W, H, `<defs>${glow('g3', C.yellow, 10)}<linearGradient id="w3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#150B3A"/><stop offset="1" stop-color="#3A1466"/></linearGradient>
      <linearGradient id="beam" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs>
    <rect width="${W}" height="${H}" fill="url(#w3)"/>
    <path d="M40 0 l-70 220 h120z" fill="url(#beam)" opacity=".5"/><path d="M350 0 l70 220 h-120z" fill="url(#beam)" opacity=".5"/>
    <path d="M150 0 l-60 200 h90z" fill="url(#beam)" opacity=".28"/><path d="M240 0 l60 200 h-90z" fill="url(#beam)" opacity=".28"/>
    ${G(`<rect x="10" y="16" width="112" height="50" rx="8" fill="#0E0828"/>
      <rect x="16" y="22" width="100" height="38" rx="4" fill="${C.violet}" stroke-width="3"/>
      <text x="66" y="50" font-family="BHS" font-size="23" text-anchor="middle" fill="${C.yellow}" stroke="none">WORLDS</text>
      <rect x="318" y="20" width="58" height="24" rx="12" fill="${C.red}" stroke-width="3"/>
      <circle cx="332" cy="32" r="4" fill="#fff" stroke="none"/><text x="354" y="38" font-family="BHS" font-size="14" text-anchor="middle" fill="#fff" stroke="none">LIVE</text>`, 3.5)}
    ${crowd(128, 22, 10, '#241050')}${crowd(146, 19, 13, '#1B0B40', 6)}${crowd(170, 16, 17, '#12072E', -6)}
    <rect y="176" width="${W}" height="94" fill="#12072E"/>
    ${[[30, 118, C.pink], [72, 112, C.cyan], [118, 122, C.yellow], [278, 118, C.mint], [322, 110, C.pink], [366, 120, C.cyan], [20, 150, C.yellow], [360, 148, C.yellow], [96, 144, C.mint], [300, 142, C.cyan]].map(([x, y, c]) => `<rect x="${x}" y="${y}" width="4" height="13" rx="2" fill="${c}"/>`).join('')}
    ${[[150, 44, C.pink, 20], [160, 104, C.yellow, -30], [300, 96, C.cyan, 40], [350, 60, C.mint, -15], [24, 90, C.cyan, 60], [280, 100, C.yellow, 10]].map(([x, y, c, r]) => `<rect x="${x}" y="${y}" width="9" height="5" fill="${c}" transform="rotate(${r} ${x} ${y})"/>`).join('')}`);
}

// 책상 전경 (390×150, 위쪽은 투명). 책상 윗면은 y=92부터.
function desk(screen = C.mint) {
  return svg(W, 150, `<defs>${glow('gd', C.pink, 4)}</defs>${G(`
    <!-- 보조 모니터 (왼쪽) -->
    <path d="M40 96 h26 l6 -14 h-38z" fill="#3A2C7A"/>
    <path d="M8 18 l92 10 v52 l-92 6z" fill="#16102F"/>
    <path d="M14 25 l80 8.5 v41 l-80 5z" fill="${screen}" stroke-width="2.5"/>
    <path d="M22 66 l14 -16 l12 9 l18 -20 l20 14" fill="none" stroke="#fff" stroke-width="3" opacity=".9"/>
    <circle cx="28" cy="38" r="4" fill="#fff" stroke="none" opacity=".9"/><path d="M38 37 h20" stroke="#fff" stroke-width="3" opacity=".9"/>
    <!-- 책상 -->
    <path d="M-6 92 h402 v20 h-402z" fill="#5B43B8"/>
    <path d="M-6 112 h402 v44 h-402z" fill="#3A2C7A"/>
    <!-- 키보드 -->
    <path d="M104 86 h112 l8 22 h-128z" fill="#16102F"/>
    ${[0, 1, 2].map(r => Array.from({ length: 9 - r }, (_, i) => `<rect x="${110 + r * 3 + i * (11.4 + r * 0.5)}" y="${89 + r * 5.6}" width="8" height="4" rx="1" fill="${[C.pink, C.yellow, C.cyan, C.mint][(i + r) % 4]}" stroke="none"/>`).join('')).join('')}
    <!-- 마우스패드와 마우스 -->
    <path d="M236 94 h62 l6 14 h-74z" fill="${C.pink}"/>
    <!-- 음료 캔 -->
    <rect x="334" y="62" width="24" height="38" rx="5" fill="${C.mint}"/><path d="M334 72 h24 M334 90 h24" stroke-width="2.5"/>
    <path d="M343 78 l8 0 l-5 6 l5 0 l-9 8 l2 -7 l-4 0z" fill="${C.yellow}" stroke-width="2"/>
    <ellipse cx="346" cy="62" rx="12" ry="3.5" fill="#B8F5D4" stroke-width="2.5"/>
  `, 3.5)}
  <g filter="url(#gd)"><path d="M0 114 H390" stroke="${C.pink}" stroke-width="4"/></g><path d="M0 114 H390" stroke="#FFC2D9" stroke-width="2"/>`);
}
// 마우스 (30×22)
function mouse() { return svg(30, 24, G(`<path d="M4 22 Q2 4 15 3 Q28 4 26 22 Z" fill="${C.cream}"/><path d="M15 4 v8" stroke-width="2.5"/>`, 3)); }

module.exports = { bgs: [bgPcBang, bgBedroom, bgTeamRoom, bgArena], desk, mouse, W, H };
