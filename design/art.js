// 프로게이머 키우기 — 직접 그린 벡터 아트. 모든 그림은 굵은 잉크 외곽선 + 평면 색.
const INK = '#1B1235';
const C = { pink: '#FF4D8D', yellow: '#FFD23F', cyan: '#3DDCFF', mint: '#5BE49B', cream: '#FFF6E0', violet: '#7B5CFF', deep: '#2A1E5C', skin: '#FFD9B8', skinShade: '#F4B98F', orange: '#FF8A3D', red: '#FF5A5F' };
const G = (inner, sw = 4) => `<g stroke="${INK}" stroke-width="${sw}" stroke-linejoin="round" stroke-linecap="round">${inner}</g>`;
const svg = (w, h, inner) => `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${inner}</svg>`;

// ───────── 캐릭터 (240×240) ─────────
// 층으로 나눠 그린다: 의자 → 옷(목 포함) → 얼굴 → 표정 → 머리 → 헤드셋 → 액세서리
const NS = 'stroke="none"';
const eye = (x, y, ry = 10.5) => `
  <ellipse cx="${x}" cy="${y}" rx="8.5" ry="${ry}" fill="${INK}" ${NS}/>
  <ellipse cx="${x}" cy="${y + 3}" rx="5.6" ry="${ry * 0.55}" fill="#7B5CFF" ${NS}/>
  <circle cx="${x + 3}" cy="${y - 4}" r="3.2" fill="#fff" ${NS}/><circle cx="${x - 3}" cy="${y + 4.5}" r="1.5" fill="#fff" ${NS}/>`;
const nose = `<path d="M120 121 q2.5 3 -1 5" fill="none" stroke-width="2.5"/>`;
const FACES = {
  idle: `
    <path d="M93 94 Q102 89 111 93" fill="none" stroke-width="4"/><path d="M129 93 Q138 89 147 94" fill="none" stroke-width="4"/>
    ${eye(102, 110)}${eye(138, 110)}${nose}
    <path d="M111 134 Q120 142 129 134" fill="none" stroke-width="3.5"/>`,
  focus: `
    <path d="M92 91 L112 98" fill="none" stroke-width="5"/><path d="M148 91 L128 98" fill="none" stroke-width="5"/>
    ${eye(102, 111, 8.5)}${eye(138, 111, 8.5)}${nose}
    <path d="M112 136 H128" fill="none" stroke-width="3.5"/>
    <path d="M160 84 q5 9 0 13 q-5 -4 0 -13Z" fill="${C.cyan}" stroke-width="2.5"/>`,
  win: `
    <path d="M92 92 Q102 85 112 90" fill="none" stroke-width="4"/><path d="M128 90 Q138 85 148 92" fill="none" stroke-width="4"/>
    <path d="M93 113 Q102 100 111 113" fill="none" stroke-width="5"/><path d="M129 113 Q138 100 147 113" fill="none" stroke-width="5"/>${nose}
    <path d="M107 130 Q120 152 133 130 Z" fill="#8E2A4A" stroke-width="3.5"/><path d="M113 140 Q120 146 127 140 Q120 136 113 140Z" fill="${C.pink}" ${NS}/>
    <path d="M70 70 l-8 -6 M66 82 h-10 M170 70 l8 -6 M174 82 h10" fill="none" stroke="${C.yellow}" stroke-width="4"/>`,
  lose: `
    <path d="M93 98 L111 91" fill="none" stroke-width="4"/><path d="M147 98 L129 91" fill="none" stroke-width="4"/>
    <path d="M93 110 Q102 118 111 110" fill="none" stroke-width="5"/><path d="M129 110 Q138 118 147 110" fill="none" stroke-width="5"/>${nose}
    <path d="M110 139 Q115 132 120 137 Q125 142 130 135" fill="none" stroke-width="3.5"/>
    <path d="M147 117 Q153 129 147 134 Q141 129 147 117Z" fill="${C.cyan}" stroke-width="2.5"/>`,
};
const dark = { Cyan: '#22B8E0', Pink: '#E03A77', Mint: '#3CC27D', Jersey: '#5F43DB', Suit: '#1B1E33', Gold: '#F0B400' };
const CHAIRS = {
  Violet: [C.violet, '#B9A8FF', C.yellow], Pink: [C.pink, '#FFB3CC', C.yellow], Red: [C.red, '#3A1420', '#fff'],
  Black: ['#2B2F45', '#14162A', C.cyan], Throne: [C.yellow, '#8E2A4A', '#fff'],
};
function chair(id) {
  const [main, pad, mark] = CHAIRS[id];
  const extra = id === 'Throne'
    ? `<path d="M86 34 L92 8 L106 26 L120 2 L134 26 L148 8 L154 34 Z" fill="${C.yellow}"/><circle cx="120" cy="20" r="5" fill="${C.red}" stroke-width="3"/>`
    : id === 'Red' ? `<path d="M64 112 V240 M176 112 V240" stroke="#fff" stroke-width="5" fill="none"/>` : '';
  return G(`
    <path d="M58 104 Q32 106 34 144 Q36 168 58 170Z" fill="${main}"/><path d="M182 104 Q208 106 206 144 Q204 168 182 170Z" fill="${main}"/>
    <path d="M54 240 V96 Q54 28 120 28 Q186 28 186 96 V240 Z" fill="${main}"/>
    <path d="M74 240 V106 Q74 52 120 52 Q166 52 166 106 V240" fill="${pad}"/>
    <path d="M84 240 V110 Q84 64 120 64 Q156 64 156 110 V240" fill="none" stroke="${mark}" stroke-width="2.5" stroke-dasharray="5 7" opacity=".7"/>
    <rect x="98" y="35" width="16" height="9" rx="4.5" fill="${INK}" ${NS}/><rect x="126" y="35" width="16" height="9" rx="4.5" fill="${INK}" ${NS}/>
    <path d="M62 60 Q70 40 90 34" fill="none" stroke="#fff" stroke-width="4" opacity=".45"/>${extra}`);
}
const OUTFITS = { Cyan: C.cyan, Pink: C.pink, Mint: C.mint, Jersey: C.violet, Suit: '#2B2F45', Gold: C.yellow };
function outfit(id) {
  const c = OUTFITS[id], d = dark[id];
  const torso = `<path d="M44 254 Q44 198 70 185 Q92 175 104 172 H136 Q148 175 170 185 Q196 198 196 254 Z" fill="${c}"/>
    <path d="M44 254 Q44 198 70 185 Q60 210 64 254Z M196 254 Q196 198 170 185 Q180 210 176 254Z" fill="${d}" ${NS}/>
    <path d="M68 196 Q62 216 64 254 M172 196 Q178 216 176 254" fill="none" stroke-width="3"/>`;
  const neck = `<path d="M107 140 V172 Q120 184 133 172 V140 Z" fill="${C.skinShade}"/>`;
  if (id === 'Jersey') return G(`<g transform="translate(0 -13)">${torso}${neck}
    <path d="M100 170 L120 198 L140 170 L147 174 L120 210 L93 174 Z" fill="${C.yellow}"/>
    <path d="M56 204 L84 182 M184 204 L156 182" stroke="${C.yellow}" stroke-width="7" fill="none"/>
    <rect x="132" y="204" width="26" height="13" rx="4" fill="#fff" stroke-width="2.5"/><path d="M137 211 h16" stroke="${C.pink}" stroke-width="3" fill="none"/>
    <text x="96" y="236" text-anchor="middle" font-family="BHS" font-size="28" fill="#fff" stroke-width="2.5" paint-order="stroke">7</text></g>`);
  if (id === 'Suit') return G(`<g transform="translate(0 -13)">${torso}${neck}
    <path d="M98 170 L120 208 L142 170 Z" fill="#fff"/>
    <path d="M100 166 L96 178 L112 190 L120 178 Z M140 166 L144 178 L128 190 L120 178 Z" fill="#fff"/>
    <path d="M94 172 L80 196 L110 218 L118 254 H88 Q70 214 82 180 Z M146 172 L160 196 L130 218 L122 254 H152 Q170 214 158 180 Z" fill="#3A3F5C"/>
    <path d="M114 182 h12 l-2 9 l5 30 l-9 12 l-9 -12 l5 -30 Z" fill="${C.red}" stroke-width="3"/>
    <path d="M150 212 h14" stroke="#fff" stroke-width="4" fill="none"/></g>`);
  if (id === 'Gold') return G(`<g transform="translate(0 -13)">${torso}${neck}
    <path d="M100 170 L120 204 L140 170 Z" fill="${C.deep}"/>
    <path d="M96 168 Q90 176 96 186 L118 212 L122 204 L104 170 Z M144 168 Q150 176 144 186 L122 212 L118 204 L136 170 Z" fill="#fff"/>
    <path d="M120 208 V254" stroke-width="3" fill="none"/><rect x="116" y="212" width="8" height="10" rx="2" fill="#fff" stroke-width="2.5"/>
    <path d="M74 206 l3 7 l7 1 l-5 5 l1 7 l-6 -4 l-6 4 l1 -7 l-5 -5 l7 -1Z M166 206 l3 7 l7 1 l-5 5 l1 7 l-6 -4 l-6 4 l1 -7 l-5 -5 l7 -1Z" fill="#fff" stroke-width="2.5"/></g>`);
  // 후드티: 목 뒤로 넘긴 후드, 끈, 주머니
  return G(`<g transform="translate(0 -13)"><path d="M86 184 Q78 146 104 142 H136 Q162 146 154 184 Z" fill="${d}"/>${torso}${neck}
    <path d="M96 170 Q120 200 144 170 L152 178 Q120 214 88 178 Z" fill="${d}"/>
    <path d="M108 196 v20 M132 196 v20" stroke-width="3" fill="none"/>
    <rect x="104.5" y="215" width="7" height="10" rx="3" fill="${C.cream}" stroke-width="2.5"/><rect x="128.5" y="215" width="7" height="10" rx="3" fill="${C.cream}" stroke-width="2.5"/>
    <path d="M90 254 Q92 226 102 224 H138 Q148 226 150 254" fill="none" stroke-width="3"/></g>`);
}
const head = () => G(`
  <ellipse cx="78" cy="110" rx="7" ry="9" fill="${C.skin}"/><ellipse cx="162" cy="110" rx="7" ry="9" fill="${C.skin}"/>
  <path d="M78 100 Q78 58 120 58 Q162 58 162 100 Q162 128 146 142 Q134 152 120 152 Q106 152 94 142 Q78 128 78 100Z" fill="${C.skin}"/>
  <path d="M96 140 Q120 156 144 140 Q134 150 120 150 Q106 150 96 140Z" fill="${C.skinShade}" ${NS} opacity=".7"/>`);
const face = (f) => G(FACES[f]);
const HAIRS = { Black: C.deep, Brown: '#7A4A2B', Blonde: '#FFD86B', Pink: '#FF7EB0', Sky: '#6CCBFF' };
const strand = (d) => `<path d="${d}" fill="none" stroke="#000" stroke-opacity=".2" stroke-width="3"/>`;
const shine = (d) => `<path d="${d}" fill="none" stroke="#fff" stroke-opacity=".45" stroke-width="5"/>`;
function hair(gender, id) {
  const c = HAIRS[id];
  if (gender === 'M') return G(`
    <path d="M112 50 Q116 28 136 36 Q126 42 128 52 Z" fill="${c}"/>
    <path d="M74 108 Q64 50 120 46 Q176 50 166 108 Q165 94 158 85 Q150 94 141 79 Q132 95 119 83 Q110 96 99 81 Q91 93 82 87 Q76 96 74 108Z" fill="${c}"/>
    ${strand('M99 81 Q104 68 116 62')}${strand('M141 79 Q142 68 136 60')}${shine('M88 66 Q102 54 120 54')}`);
  return G(`
    <path d="M76 96 Q58 142 66 190 Q80 202 94 188 Q84 152 88 110 Z" fill="${c}"/>
    <path d="M164 96 Q182 142 174 190 Q160 202 146 188 Q156 152 152 110 Z" fill="${c}"/>
    ${strand('M74 150 Q74 172 82 188')}${strand('M166 150 Q166 172 158 188')}
    <path d="M110 50 Q114 30 134 36 Q125 42 128 52 Z" fill="${c}"/>
    <path d="M72 110 Q62 48 120 46 Q178 48 168 110 Q162 88 148 80 Q140 97 120 88 Q102 99 92 83 Q78 92 72 110Z" fill="${c}"/>
    ${strand('M120 88 Q124 74 118 62')}${shine('M86 68 Q100 54 120 54')}
    <path d="M150 74 l2.6 5.2 l5.8 .8 l-4.2 4 l1 5.8 l-5.2 -2.8 l-5.2 2.8 l1 -5.8 l-4.2 -4 l5.8 -.8Z" fill="${C.yellow}" stroke-width="2.5"/>
    <ellipse cx="92" cy="127" rx="8" ry="5" fill="#FF9DB5" ${NS} opacity=".8"/><ellipse cx="148" cy="127" rx="8" ry="5" fill="#FF9DB5" ${NS} opacity=".8"/>`);
}
const HEADSETS = { Yellow: C.yellow, Pink: C.pink, White: '#fff', Cat: '#FF9DC4', Gold: '#FFC400' };
function headset(id) {
  const c = HEADSETS[id];
  const extra = id === 'Cat'
    ? `<path d="M76 56 L70 18 L102 38 Z" fill="${c}"/><path d="M164 56 L170 18 L138 38 Z" fill="${c}"/><path d="M79 44 L77 29 L90 38Z M161 44 L163 29 L150 38Z" fill="#fff" stroke-width="2.5"/>`
    : id === 'Gold' ? `<circle cx="69" cy="110" r="5.5" fill="${C.red}" stroke-width="3"/><circle cx="171" cy="110" r="5.5" fill="${C.red}" stroke-width="3"/>`
    : id === 'White' ? `<path d="M64 100 v20 M176 100 v20" stroke="${C.cyan}" stroke-width="4" fill="none"/>` : '';
  return G(`
    <path d="M69 100 Q64 36 120 34 Q176 36 171 100" fill="none" stroke-width="12"/>
    <path d="M69 100 Q64 36 120 34 Q176 36 171 100" fill="none" stroke="${c}" stroke-width="5.5"/>
    <rect x="84" y="29" width="72" height="12" rx="6" fill="${c}"/>
    <rect x="57" y="88" width="24" height="44" rx="11" fill="${c}"/><rect x="159" y="88" width="24" height="44" rx="11" fill="${c}"/>
    <path d="M62 98 v24 M178 98 v24" stroke="#fff" stroke-opacity=".6" stroke-width="3" fill="none"/>
    <path d="M69 132 Q68 156 86 156" fill="none" stroke-width="3.5"/>
    <rect x="82" y="150" width="14" height="11" rx="5" fill="${INK}"/>${extra}`);
}
const ACCS = {
  Glasses: `<circle cx="102" cy="110" r="14.5" fill="#fff" fill-opacity=".25"/><circle cx="138" cy="110" r="14.5" fill="#fff" fill-opacity=".25"/><path d="M116.5 110 h7 M87.5 108 L80 104 M152.5 108 L160 104" fill="none"/>`,
  Sunglasses: `<path d="M86 100 H118 V112 Q118 124 102 124 Q86 124 86 112Z M122 100 H154 V112 Q154 124 138 124 Q122 124 122 112Z" fill="${INK}"/><path d="M118 104 h4 M86 104 L80 100 M154 104 L160 100" fill="none"/><path d="M92 106 l8 0 M128 106 l8 0" stroke="#fff" stroke-width="3" fill="none"/>`,
  Star: `<path d="M148 120 l3.2 6.4 l7.2 1 l-5.2 5 l1.2 7.2 l-6.4 -3.4 l-6.4 3.4 l1.2 -7.2 l-5.2 -5 l7.2 -1Z" fill="${C.yellow}" stroke-width="2.5"/>`,
  Crown: `<path d="M92 30 L86 4 L105 17 L120 0 L135 17 L154 4 L148 30 Z" fill="${C.yellow}"/><circle cx="120" cy="20" r="4.5" fill="${C.red}" stroke-width="2.5"/><circle cx="102" cy="22" r="3.2" fill="${C.cyan}" stroke-width="2.5"/><circle cx="138" cy="22" r="3.2" fill="${C.cyan}" stroke-width="2.5"/>`,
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
    <path d="M14 26 Q28 20 42 26" fill="none" stroke-width="2.5"/>
    <path d="M13 22 Q10 4 28 4 Q46 4 43 22 Q42 30 28 30 Q14 30 13 22Z" fill="${C.skin}"/>
    <path d="M22 6 v9 M28 5 v10 M34 6 v9" fill="none" stroke-width="2.5"/>`);
}

module.exports = { INK, C, G, svg, character, hand, FACES, CHAIRS, OUTFITS, HAIRS, HEADSETS, ACCS, chair, outfit, head, face, hair, headset, acc };
