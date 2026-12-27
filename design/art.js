// 프로게이머 키우기 — 직접 그린 벡터 아트. 모든 그림은 굵은 잉크 외곽선 + 평면 색.
const INK = '#1B1235';
const C = { pink: '#FF4D8D', yellow: '#FFD23F', cyan: '#3DDCFF', mint: '#5BE49B', cream: '#FFF6E0', violet: '#7B5CFF', deep: '#2A1E5C', skin: '#FFD9B8', skinShade: '#F4B98F', orange: '#FF8A3D', red: '#FF5A5F' };
const G = (inner, sw = 4) => `<g stroke="${INK}" stroke-width="${sw}" stroke-linejoin="round" stroke-linecap="round">${inner}</g>`;
const svg = (w, h, inner) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${inner}</svg>`;

// ───────── 캐릭터 (240×240) ─────────
const FACES = {
  idle: `
    <ellipse cx="99" cy="120" rx="8.5" ry="11" fill="${INK}" stroke="none"/><circle cx="102" cy="115" r="3.4" fill="#fff" stroke="none"/>
    <ellipse cx="141" cy="120" rx="8.5" ry="11" fill="${INK}" stroke="none"/><circle cx="144" cy="115" r="3.4" fill="#fff" stroke="none"/>
    <path d="M110 142 Q120 150 130 142" fill="none"/>`,
  focus: `
    <path d="M88 104 L110 110" fill="none" stroke-width="5"/><path d="M152 104 L130 110" fill="none" stroke-width="5"/>
    <ellipse cx="99" cy="122" rx="8.5" ry="9" fill="${INK}" stroke="none"/><circle cx="102" cy="118" r="3" fill="#fff" stroke="none"/>
    <ellipse cx="141" cy="122" rx="8.5" ry="9" fill="${INK}" stroke="none"/><circle cx="144" cy="118" r="3" fill="#fff" stroke="none"/>
    <path d="M110 144 H130" fill="none"/><path d="M122 144 Q126 154 132 146" fill="${C.pink}" stroke-width="3"/>`,
  win: `
    <path d="M90 122 Q99 108 108 122" fill="none" stroke-width="5"/><path d="M132 122 Q141 108 150 122" fill="none" stroke-width="5"/>
    <path d="M106 138 Q120 162 134 138 Z" fill="#8E2A4A"/><path d="M113 149 Q120 156 127 149" fill="${C.pink}" stroke="none"/>`,
  lose: `
    <path d="M90 110 L108 116" fill="none" stroke-width="4"/><path d="M150 110 L132 116" fill="none" stroke-width="4"/>
    <path d="M91 126 Q99 120 107 126" fill="none" stroke-width="5"/><path d="M133 126 Q141 120 149 126" fill="none" stroke-width="5"/>
    <path d="M110 150 Q120 141 130 150" fill="none"/>
    <path d="M152 130 Q158 142 152 148 Q146 142 152 130Z" fill="${C.cyan}" stroke-width="2.5"/>`,
};
// 캐릭터는 층으로 나눠 그린다: 의자 → 옷 → 얼굴 → 표정 → 머리 → 헤드셋 → 액세서리
const shade = { Cyan: '#22B8E0', Pink: '#E03A77', Mint: '#3CC27D' };
const CHAIRS = {
  Violet: [C.violet, '#B9A8FF', C.yellow], Pink: [C.pink, '#FFB3CC', C.yellow], Red: [C.red, '#3A1420', '#fff'],
  Black: ['#2B2F45', '#14162A', C.cyan], Throne: [C.yellow, '#8E2A4A', '#fff'],
};
function chair(id) {
  const [main, pad, mark] = CHAIRS[id];
  const extra = id === 'Throne'
    ? `<path d="M84 36 L92 10 L106 28 L120 4 L134 28 L148 10 L156 36 Z" fill="${C.yellow}"/><circle cx="120" cy="22" r="5" fill="${C.red}" stroke-width="3"/>`
    : id === 'Red' ? `<path d="M60 120 V200 M180 120 V200" stroke="#fff" stroke-width="5" fill="none"/>`
    : id === 'Black' ? `<path d="M50 240 V98 Q50 34 120 34 Q190 34 190 98 V240" fill="none" stroke="${C.cyan}" stroke-width="3" transform="translate(12 12) scale(.9)"/>` : '';
  return G(`
    <path d="M50 240 V98 Q50 34 120 34 Q190 34 190 98 V240 Z" fill="${main}"/>
    <path d="M50 104 Q26 108 30 146 Q33 166 50 168" fill="${main}"/>
    <path d="M190 104 Q214 108 210 146 Q207 166 190 168" fill="${main}"/>
    <path d="M72 240 V108 Q72 58 120 58 Q168 58 168 108 V240" fill="${pad}"/>
    <path d="M104 46 h32" stroke="${mark}" stroke-width="6"/>${extra}`);
}
const OUTFITS = { Cyan: C.cyan, Pink: C.pink, Mint: C.mint, Jersey: C.violet, Suit: '#2B2F45', Gold: C.yellow };
function outfit(id) {
  const body = `<path d="M40 240 Q42 190 84 178 L156 178 Q198 190 200 240 Z" fill="${OUTFITS[id]}"/>`;
  if (id === 'Jersey') return G(`${body}
    <path d="M92 178 Q120 204 148 178 L140 176 Q120 192 100 176Z" fill="${C.yellow}"/>
    <path d="M52 204 L78 190 M188 204 L162 190" stroke="${C.yellow}" stroke-width="7" fill="none"/>
    <text x="120" y="234" text-anchor="middle" font-family="BHS" font-size="30" fill="#fff" stroke-width="2.5">7</text>`);
  if (id === 'Suit') return G(`${body}
    <path d="M96 178 L120 214 L144 178 Z" fill="#fff"/>
    <path d="M96 178 L84 196 L112 222 L120 214 Z M144 178 L156 196 L128 222 L120 214 Z" fill="#3A3F5C"/>
    <path d="M114 186 h12 l-2 10 l5 26 l-9 10 l-9 -10 l5 -26 Z" fill="${C.red}" stroke-width="3"/>`);
  if (id === 'Gold') return G(`${body}
    <path d="M96 178 L120 210 L144 178 Z" fill="${C.deep}"/>
    <path d="M96 178 L86 198 L116 240 H124 L154 198 L144 178 L120 210 Z" fill="#FFE685"/>
    <path d="M60 206 l3 7 l7 1 l-5 5 l1 7 l-6 -4 l-6 4 l1 -7 l-5 -5 l7 -1Z M178 206 l3 7 l7 1 l-5 5 l1 7 l-6 -4 l-6 4 l1 -7 l-5 -5 l7 -1Z" fill="#fff" stroke-width="2.5"/>`);
  return G(`${body}
    <path d="M80 182 Q120 212 160 182 Q152 162 120 162 Q88 162 80 182Z" fill="${shade[id]}"/>
    <path d="M108 200 v22" stroke-width="3"/><path d="M132 200 v22" stroke-width="3"/>
    <circle cx="108" cy="225" r="3" fill="${C.cream}" stroke-width="2.5"/><circle cx="132" cy="225" r="3" fill="${C.cream}" stroke-width="2.5"/>`);
}
const head = () => G(`<path d="M70 114 Q70 64 120 64 Q170 64 170 114 Q170 164 120 168 Q70 164 70 114Z" fill="${C.skin}"/>`);
const face = (f) => G(FACES[f]);
const HAIRS = { Black: C.deep, Brown: '#7A4A2B', Blonde: '#FFD86B', Pink: '#FF7EB0', Sky: '#6CCBFF' };
function hair(gender, id) {
  const c = HAIRS[id];
  if (gender === 'M') return G(`
    <path d="M64 110 Q56 46 120 44 Q184 46 176 110 Q174 92 166 80 L152 94 L142 76 L126 92 L112 76 L98 92 L84 78 Q70 90 64 110Z" fill="${c}"/>`);
  return G(`
    <path d="M66 104 Q50 150 60 200 Q72 208 84 196 Q74 160 76 120 Z" fill="${c}"/>
    <path d="M174 104 Q190 150 180 200 Q168 208 156 196 Q166 160 164 120 Z" fill="${c}"/>
    <path d="M64 112 Q56 48 120 46 Q184 48 176 112 Q170 88 152 80 Q142 96 120 86 Q104 100 86 88 Q72 94 64 112Z" fill="${c}"/>
    <path d="M110 50 Q114 28 136 34 Q126 40 130 52" fill="${c}"/>
    <ellipse cx="88" cy="140" rx="9" ry="5.5" fill="#FF9DB5" stroke="none" opacity=".85"/>
    <ellipse cx="152" cy="140" rx="9" ry="5.5" fill="#FF9DB5" stroke="none" opacity=".85"/>`);
}
const HEADSETS = { Yellow: C.yellow, Pink: C.pink, White: '#fff', Cat: '#FF9DC4', Gold: '#FFC400' };
function headset(id) {
  const c = HEADSETS[id];
  const extra = id === 'Cat'
    ? `<path d="M70 52 L66 14 L98 34 Z" fill="${c}"/><path d="M170 52 L174 14 L142 34 Z" fill="${c}"/><path d="M74 40 L73 26 L85 34Z M166 40 L167 26 L155 34Z" fill="#fff" stroke-width="2.5"/>`
    : id === 'Gold' ? `<circle cx="60" cy="118" r="6" fill="${C.red}" stroke-width="3"/><circle cx="180" cy="118" r="6" fill="${C.red}" stroke-width="3"/>`
    : id === 'White' ? `<path d="M54 108 v20 M186 108 v20" stroke="${C.cyan}" stroke-width="4" fill="none"/>` : '';
  return G(`
    <path d="M60 110 Q56 34 120 32 Q184 34 180 110" fill="none" stroke-width="11"/>
    <path d="M60 110 Q56 34 120 32 Q184 34 180 110" fill="none" stroke="${c}" stroke-width="4.5"/>
    <rect x="48" y="96" width="24" height="44" rx="11" fill="${c}"/>
    <rect x="168" y="96" width="24" height="44" rx="11" fill="${c}"/>
    <path d="M60 140 Q60 160 88 158" fill="none"/>
    <rect x="86" y="152" width="14" height="11" rx="5" fill="${INK}"/>${extra}`);
}
const ACCS = {
  Glasses: `<circle cx="99" cy="120" r="15" fill="#fff" fill-opacity=".25"/><circle cx="141" cy="120" r="15" fill="#fff" fill-opacity=".25"/><path d="M114 120 h12 M84 118 L72 114 M156 118 L168 114" fill="none"/>`,
  Sunglasses: `<path d="M82 110 H116 V122 Q116 134 99 134 Q82 134 82 122Z M124 110 H158 V122 Q158 134 141 134 Q124 134 124 122Z" fill="${INK}"/><path d="M116 114 h8 M82 114 L72 110 M158 114 L168 110" fill="none"/><path d="M88 116 l8 0 M130 116 l8 0" stroke="#fff" stroke-width="3" fill="none"/>`,
  Star: `<path d="M153 130 l3.5 7 l8 1 l-6 5.5 l1.5 8 l-7 -4 l-7 4 l1.5 -8 l-6 -5.5 l8 -1Z" fill="${C.yellow}" stroke-width="2.5"/>`,
  Crown: `<path d="M90 30 L84 2 L104 16 L120 -2 L136 16 L156 2 L150 30 Z" fill="${C.yellow}" transform="translate(0 6)"/><circle cx="120" cy="24" r="4.5" fill="${C.red}" stroke-width="2.5"/><circle cx="100" cy="27" r="3.5" fill="${C.cyan}" stroke-width="2.5"/><circle cx="140" cy="27" r="3.5" fill="${C.cyan}" stroke-width="2.5"/>`,
};
const acc = (id) => G(ACCS[id]);
// 한 장으로 합친 캐릭터 (앱 아이콘·미리보기용)
function character(o = {}) {
  const { f = 'idle', gender = 'M', chairId = 'Violet', outfitId = 'Cyan', hairId = 'Black', headsetId = 'Yellow', accId } = o;
  return chair(chairId) + outfit(outfitId) + head() + face(f) + hair(gender, hairId) + headset(headsetId) + (accId ? acc(accId) : '');
}
// 손 (56×44): 소매 + 주먹
function hand(id = 'Cyan') {
  return G(`<path d="M10 44 Q8 22 22 16 L36 16 Q48 22 46 44 Z" fill="${OUTFITS[id]}"/>
    <path d="M13 22 Q10 4 28 4 Q46 4 43 22 Q42 30 28 30 Q14 30 13 22Z" fill="${C.skin}"/>
    <path d="M22 6 v9 M28 5 v10 M34 6 v9" fill="none" stroke-width="2.5"/>`);
}

module.exports = { INK, C, G, svg, character, hand, FACES, CHAIRS, OUTFITS, HAIRS, HEADSETS, ACCS, chair, outfit, head, face, hair, headset, acc };
