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
function character(face = 'idle', hoodie = C.cyan, hoodieShade = '#22B8E0') {
  return G(`
    <!-- 의자 -->
    <path d="M50 240 V98 Q50 34 120 34 Q190 34 190 98 V240 Z" fill="${C.pink}"/>
    <path d="M50 104 Q26 108 30 146 Q33 166 50 168" fill="${C.pink}"/>
    <path d="M190 104 Q214 108 210 146 Q207 166 190 168" fill="${C.pink}"/>
    <path d="M72 240 V108 Q72 58 120 58 Q168 58 168 108 V240" fill="${C.deep}"/>
    <path d="M104 46 h32" stroke="${C.yellow}" stroke-width="6"/>
    <!-- 후드티 -->
    <path d="M40 240 Q42 190 84 178 L156 178 Q198 190 200 240 Z" fill="${hoodie}"/>
    <path d="M80 182 Q120 212 160 182 Q152 162 120 162 Q88 162 80 182Z" fill="${hoodieShade}"/>
    <path d="M108 200 v22" stroke-width="3"/><path d="M132 200 v22" stroke-width="3"/>
    <circle cx="108" cy="225" r="3" fill="${C.cream}" stroke-width="2.5"/><circle cx="132" cy="225" r="3" fill="${C.cream}" stroke-width="2.5"/>
    <!-- 얼굴 -->
    <path d="M70 114 Q70 64 120 64 Q170 64 170 114 Q170 164 120 168 Q70 164 70 114Z" fill="${C.skin}"/>
    <ellipse cx="86" cy="138" rx="9" ry="5.5" fill="#FF9DB5" stroke="none" opacity=".85"/>
    <ellipse cx="154" cy="138" rx="9" ry="5.5" fill="#FF9DB5" stroke="none" opacity=".85"/>
    <!-- 머리카락 -->
    <path d="M64 112 Q56 48 120 46 Q184 48 176 112 Q170 88 152 80 Q142 96 120 86 Q104 100 86 88 Q72 94 64 112Z" fill="${C.deep}"/>
    <path d="M110 50 Q114 28 136 34 Q126 40 130 52" fill="${C.deep}"/>
    <!-- 헤드셋 -->
    <path d="M60 110 Q56 34 120 32 Q184 34 180 110" fill="none" stroke-width="11"/>
    <path d="M60 110 Q56 34 120 32 Q184 34 180 110" fill="none" stroke="${C.yellow}" stroke-width="4.5"/>
    <rect x="48" y="96" width="24" height="44" rx="11" fill="${C.yellow}"/>
    <rect x="168" y="96" width="24" height="44" rx="11" fill="${C.yellow}"/>
    <path d="M60 140 Q60 160 88 158" fill="none"/>
    <rect x="86" y="152" width="14" height="11" rx="5" fill="${INK}"/>
    ${FACES[face]}
  `);
}
// 손 (56×44): 소매 + 주먹
function hand(hoodie = C.cyan) {
  return G(`<path d="M10 44 Q8 22 22 16 L36 16 Q48 22 46 44 Z" fill="${hoodie}"/>
    <path d="M13 22 Q10 4 28 4 Q46 4 43 22 Q42 30 28 30 Q14 30 13 22Z" fill="${C.skin}"/>
    <path d="M22 6 v9 M28 5 v10 M34 6 v9" fill="none" stroke-width="2.5"/>`);
}

module.exports = { INK, C, G, svg, character, hand, FACES };
