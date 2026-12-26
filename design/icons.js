const { INK, C, G, svg } = require('./art.js');
// 모든 아이콘은 64×64, 잉크 외곽선 4
const I = {
  // ── HUD
  coin: `<circle cx="32" cy="32" r="24" fill="${C.yellow}"/><circle cx="32" cy="32" r="16" fill="#FFE685" stroke-width="3"/>
    <path d="M24 26 l4 13 l4 -10 l4 10 l4 -13 M23 32 h18" fill="none" stroke-width="3"/>`,
  fan: `<path d="M32 54 Q8 38 8 22 Q8 10 20 10 Q28 10 32 18 Q36 10 44 10 Q56 10 56 22 Q56 38 32 54Z" fill="${C.pink}"/>
    <path d="M17 22 Q17 17 22 16" fill="none" stroke="#fff" stroke-width="3.5"/>`,
  power: `<path d="M36 4 L12 36 H28 L24 60 L52 26 H35 Z" fill="${C.cyan}"/>`,
  trophy: `<path d="M18 12 H8 Q8 30 22 32 M46 12 H56 Q56 30 42 32" fill="none"/>
    <path d="M16 8 H48 V24 Q48 40 32 40 Q16 40 16 24Z" fill="${C.yellow}"/>
    <path d="M28 40 h8 v8 h-8z" fill="${C.orange}"/><rect x="18" y="48" width="28" height="9" rx="3" fill="${C.orange}"/>
    <path d="M24 14 v10" stroke="#fff" stroke-width="3.5"/>`,
  star: `<path d="M32 5 L40 23 L59 25 L45 38 L49 58 L32 48 L15 58 L19 38 L5 25 L24 23Z" fill="${C.yellow}"/>
    <path d="M24 30 Q26 26 30 25" fill="none" stroke="#fff" stroke-width="3"/>`,
  // ── 능력치(훈련)
  mechanics: `<path d="M20 60 V34 Q14 26 16 20 Q20 18 24 24 V10 Q24 5 29 5 Q34 5 34 10 V24 Q39 20 42 24 Q47 22 49 27 Q54 26 54 32 V46 Q54 60 42 60Z" fill="${C.skin}"/>
    <path d="M34 24 v8 M42 25 v8 M49 28 v6" fill="none" stroke-width="3"/>
    <path d="M10 6 l5 6 M4 16 l8 2 M44 4 l-3 7" fill="none" stroke="${C.yellow}" stroke-width="4"/>`,
  strategy: `<path d="M6 14 L22 8 L42 14 L58 8 V50 L42 56 L22 50 L6 56Z" fill="${C.cream}"/>
    <path d="M22 8 V50 M42 14 V56" stroke-width="3"/>
    <path d="M12 42 Q20 30 30 34 T46 24" fill="none" stroke="${C.red}" stroke-width="3.5" stroke-dasharray="4 5"/>
    <path d="M45 18 l8 8 M53 18 l-8 8" stroke="${C.red}" stroke-width="4"/>`,
  mental: `<path d="M32 58 Q6 40 6 23 Q6 9 19 9 Q28 9 32 18 Q36 9 45 9 Q58 9 58 23 Q58 40 32 58Z" fill="${C.red}"/>
    <path d="M12 30 h10 l5 -10 l7 20 l6 -14 l4 4 h8" fill="none" stroke="#fff" stroke-width="3.5"/>`,
  teamwork: `<circle cx="18" cy="22" r="10" fill="${C.cyan}"/><path d="M2 58 Q2 36 18 36 Q34 36 34 58Z" fill="${C.cyan}"/>
    <circle cx="46" cy="22" r="10" fill="${C.pink}"/><path d="M30 58 Q30 36 46 36 Q62 36 62 58Z" fill="${C.pink}"/>
    <circle cx="32" cy="18" r="11" fill="${C.yellow}"/><path d="M14 60 Q14 34 32 34 Q50 34 50 60Z" fill="${C.yellow}"/>`,
  focus: `<circle cx="32" cy="32" r="24" fill="${C.cream}"/><circle cx="32" cy="32" r="15" fill="${C.red}" stroke-width="3"/><circle cx="32" cy="32" r="6" fill="${C.cream}" stroke-width="3"/>
    <path d="M32 2 v12 M32 50 v12 M2 32 h12 M50 32 h12" stroke-width="4.5"/>`,
  // ── 장비
  gearMouse: `<path d="M14 30 Q14 6 32 6 Q50 6 50 30 V40 Q50 60 32 60 Q14 60 14 40Z" fill="${C.cream}"/>
    <path d="M14 30 H50 M32 6 V30" stroke-width="3"/><rect x="28" y="13" width="8" height="12" rx="4" fill="${C.pink}" stroke-width="3"/>
    <path d="M22 46 Q32 54 42 46" fill="none" stroke="${C.cyan}" stroke-width="4"/>`,
  gearNote: `<rect x="12" y="6" width="42" height="52" rx="5" fill="${C.violet}"/><rect x="20" y="14" width="26" height="14" rx="3" fill="${C.cream}" stroke-width="3"/>
    <path d="M12 16 h-5 M12 28 h-5 M12 40 h-5 M12 52 h-5" stroke-width="4"/>
    <path d="M22 40 l6 6 M28 40 l-6 6" stroke="${C.yellow}" stroke-width="3.5"/><circle cx="41" cy="43" r="4" fill="none" stroke="${C.yellow}" stroke-width="3.5"/>`,
  gearChair: `<path d="M18 36 V16 Q18 4 32 4 Q46 4 46 16 V36Z" fill="${C.pink}"/><path d="M26 36 V18 Q26 12 32 12 Q38 12 38 18 V36" fill="${C.deep}" stroke-width="3"/>
    <rect x="12" y="34" width="40" height="10" rx="5" fill="${C.pink}"/><path d="M32 44 v8 M18 58 l14 -6 l14 6" fill="none"/>
    <circle cx="16" cy="58" r="3.5" fill="${INK}"/><circle cx="48" cy="58" r="3.5" fill="${INK}"/>`,
  gearHeadset: `<path d="M10 38 V30 Q10 8 32 8 Q54 8 54 30 V38" fill="none" stroke-width="9"/><path d="M10 38 V30 Q10 8 32 8 Q54 8 54 30 V38" fill="none" stroke="${C.yellow}" stroke-width="3.5"/>
    <rect x="4" y="30" width="15" height="24" rx="7" fill="${C.yellow}"/><rect x="45" y="30" width="15" height="24" rx="7" fill="${C.yellow}"/>
    <path d="M12 54 Q14 62 28 60" fill="none" stroke-width="3.5"/><rect x="27" y="55" width="11" height="8" rx="4" fill="${INK}"/>`,
  gearMonitor: `<rect x="4" y="8" width="56" height="38" rx="5" fill="#16102F"/><rect x="10" y="14" width="44" height="26" rx="2" fill="${C.mint}" stroke-width="3"/>
    <path d="M16 34 l8 -9 l7 5 l10 -11 l8 6" fill="none" stroke="#fff" stroke-width="3"/>
    <path d="M26 46 l-3 10 h18 l-3 -10" fill="${C.violet}"/><path d="M18 58 h28" stroke-width="5"/>`,
  // ── 수입
  salary: `<path d="M20 20 Q14 8 22 6 Q32 12 42 6 Q50 8 44 20Z" fill="${C.mint}"/>
    <path d="M20 20 Q4 34 8 48 Q12 60 32 60 Q52 60 56 48 Q60 34 44 20Z" fill="${C.mint}"/>
    <path d="M20 20 H44" stroke-width="4"/><path d="M24 34 l4 13 l4 -10 l4 10 l4 -13 M22 40 h20" fill="none" stroke-width="3"/>`,
  stream: `<rect x="4" y="16" width="40" height="34" rx="7" fill="${C.violet}"/><path d="M44 28 L60 18 V48 L44 38Z" fill="${C.violet}"/>
    <circle cx="16" cy="28" r="5" fill="${C.red}" stroke-width="3"/><path d="M26 28 h10" stroke="#fff" stroke-width="3.5"/>
    <path d="M12 40 h24" stroke="#fff" stroke-width="3.5" opacity=".7"/>
    <path d="M14 8 l4 4 M24 5 v6 M34 8 l-4 4" fill="none" stroke="${C.yellow}" stroke-width="3.5"/>`,
  sponsor: `<rect x="6" y="12" width="52" height="40" rx="6" fill="${C.cream}"/>
    <path d="M14 24 h20 M14 32 h14" stroke-width="3.5"/>
    <path d="M12 44 q5 -8 9 0 t9 0 t8 -2" fill="none" stroke="#3B6BFF" stroke-width="3"/>
    <circle cx="46" cy="40" r="11" fill="${C.red}" stroke-width="3"/><path d="M41 40 l4 4 l7 -8" fill="none" stroke="#fff" stroke-width="3.5"/>`,
  wardrobe: `<path d="M22 8 L8 18 L16 28 L20 25 V56 H44 V25 L48 28 L56 18 L42 8 Q32 18 22 8Z" fill="${C.cyan}"/><path d="M26 34 h12" fill="none" stroke="#fff" stroke-width="3.5"/>`,
  tap: `<path d="M8 30 H56 V50 Q56 58 48 58 H16 Q8 58 8 50Z" fill="${C.orange}"/>
    <path d="M12 14 Q12 8 18 8 H46 Q52 8 52 14 V38 Q52 44 46 44 H18 Q12 44 12 38Z" fill="${C.yellow}"/>
    <path d="M35 12 L24 28 H31 L29 40 L41 23 H33Z" fill="${C.cyan}" stroke-width="3"/>`,
  auto: `${[0, 45, 90, 135].map(r => `<rect x="26" y="2" width="12" height="60" rx="4" fill="${C.violet}" transform="rotate(${r} 32 32)"/>`).join('')}
    <circle cx="32" cy="32" r="21" fill="${C.violet}"/><circle cx="32" cy="32" r="13" fill="${C.cream}" stroke-width="3"/>
    <path d="M28 25 L39 32 L28 39Z" fill="${C.pink}" stroke-width="3"/>`,
  boost: `<path d="M32 4 L38 12 L48 9 L49 19 L59 22 L54 31 L60 40 L50 43 L49 53 L39 51 L32 60 L25 51 L15 53 L14 43 L4 40 L10 31 L5 22 L15 19 L16 9 L26 12Z" fill="${C.pink}"/>
    <circle cx="32" cy="32" r="17" fill="${C.yellow}" stroke-width="3"/>
    <text x="32" y="40" text-anchor="middle" font-family="BHS" font-size="20" fill="${C.ink}" stroke="none">×2</text>`,
  ad: `<rect x="5" y="12" width="54" height="40" rx="9" fill="${C.cream}"/>
    <path d="M26 22 L43 32 L26 42Z" fill="${C.pink}"/>`,
  // ── 탭
  tabTraining: `<rect x="2" y="22" width="10" height="20" rx="3" fill="${C.cyan}"/><rect x="52" y="22" width="10" height="20" rx="3" fill="${C.cyan}"/>
    <rect x="10" y="14" width="11" height="36" rx="4" fill="${C.cyan}"/><rect x="43" y="14" width="11" height="36" rx="4" fill="${C.cyan}"/>
    <rect x="21" y="27" width="22" height="10" fill="${C.cream}"/>`,
  // ── 기타
  crest: `<path d="M32 4 L56 12 V30 Q56 50 32 60 Q8 50 8 30 V12Z" fill="#fff"/>`,
  crestMark: `<path d="M22 24 l6 8 l-6 8 M42 24 l-6 8 l6 8" fill="none" stroke-width="4"/><path d="M26 46 Q32 50 38 46" fill="none" stroke-width="3.5"/>`,
  fist: `<path d="M12 30 Q12 16 24 16 H46 Q56 16 56 28 V40 Q56 54 42 54 H24 Q12 54 12 42Z" fill="${C.skin}"/>
    <path d="M24 16 V30 M34 16 V30 M45 16 V30 M12 34 H40 Q46 34 46 40" fill="none" stroke-width="3"/>
    <path d="M4 12 l6 5 M2 26 h7 M6 50 l5 -5" fill="none" stroke="${C.red}" stroke-width="4"/>`,
  lock: `<rect x="12" y="28" width="40" height="30" rx="7" fill="${C.yellow}"/><path d="M20 28 V20 Q20 8 32 8 Q44 8 44 20 V28" fill="none"/><circle cx="32" cy="42" r="4.5" fill="${INK}"/>`,
};
const icon = (name, size = 64) => svg(64, 64, G(I[name])).replace('width="64" height="64"', `width="${size}" height="${size}"`);
module.exports = { I, icon };
