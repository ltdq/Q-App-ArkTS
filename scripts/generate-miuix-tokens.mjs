#!/usr/bin/env node
// 从 design/miuix-tokens.json 生成 ArkUI 颜色资源与类型化 token。
// 用法：node scripts/generate-miuix-tokens.mjs [--check]
import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const tokens = JSON.parse(readFileSync(join(root, 'design/miuix-tokens.json'), 'utf8'));
const check = process.argv.includes('--check');

const snake = (name) => name.replace(/[A-Z]/g, (c) => '_' + c.toLowerCase());
const resourceName = (name) => 'miuix_' + snake(name);

const derivedColors = [
  ['cardFill', tokens.glass.cardFillLight, tokens.glass.cardFillDark],
  ['sheetFill', tokens.glass.sheetFillLight, tokens.glass.sheetFillDark],
  ['dialogFill', tokens.glass.dialogFillLight, tokens.glass.dialogFillDark],
  ['barFill', tokens.glass.barFillLight, tokens.glass.barFillDark],
  ['searchFieldFill', tokens.glass.searchFieldFillLight, tokens.glass.searchFieldFillDark],
  ['segmentedTrackFill', tokens.glass.segmentedTrackFillLight, tokens.glass.segmentedTrackFillDark],
  ['segmentedIndicatorFill', tokens.glass.segmentedIndicatorFillLight, tokens.glass.segmentedIndicatorFillDark],
  ['navigationIndicatorFill', tokens.glass.navigationIndicatorFillLight, tokens.glass.navigationIndicatorFillDark],
  ['scrim', tokens.glass.scrim, tokens.glass.scrim],
  ['glassStroke', tokens.glass.glassStrokeLight, tokens.glass.glassStrokeDark],
  ['glassHighlight', tokens.glass.glassHighlightLight, tokens.glass.glassHighlightDark],
  ['press', tokens.glass.pressLight, tokens.glass.pressDark]
];

const colorEntries = [
  ...Object.keys(tokens.colors.light).map((name) => ({ name, light: tokens.colors.light[name], dark: tokens.colors.dark[name] })),
  ...derivedColors.map(([name, light, dark]) => ({ name, light, dark }))
];


// 供纯 ArkTS 自绘层使用的 Canvas 颜色表（由同一份 token 生成，禁止手改）。
function canvasColor(value) {
  if (typeof value !== 'string') return String(value);
  const text = value.trim();
  if (!text.startsWith('#')) return text;
  const hex = text.slice(1);
  if (hex.length === 8) {
    const a = parseInt(hex.slice(0, 2), 16);
    const r = parseInt(hex.slice(2, 4), 16);
    const g = parseInt(hex.slice(4, 6), 16);
    const b = parseInt(hex.slice(6, 8), 16);
    return `rgba(${r}, ${g}, ${b}, ${(a / 255).toFixed(6)})`;
  }
  if (hex.length === 6) {
    const r = parseInt(hex.slice(0, 2), 16);
    const g = parseInt(hex.slice(2, 4), 16);
    const b = parseInt(hex.slice(4, 6), 16);
    return `rgba(${r}, ${g}, ${b}, 1.000000)`;
  }
  return text;
}

function canvasPalette(name, theme) {
  const rows = colorEntries.map((entry) => `  ${entry.name}: '${canvasColor(theme === 'light' ? entry.light : entry.dark)}',`).join('\n');
  return `export const ${name}: MiuixCanvasColorScheme = {\n${rows}\n};`;
}

function canvasColorSource() {
  const fields = colorEntries.map((entry) => `  ${entry.name}: string;`).join('\n');
  return `// 由 scripts/generate-miuix-tokens.mjs 从 design/miuix-tokens.json 生成，请勿手改。
// 供纯 ArkTS 自绘 Miuix 渲染层使用的颜色表；颜色已转换为 Canvas 可用的 rgba() 字符串。

export interface MiuixCanvasColorScheme {
${fields}
}

${canvasPalette('MiuixCanvasColorsLight', 'light')}

${canvasPalette('MiuixCanvasColorsDark', 'dark')}
`;
}

function colorResource(entries, theme) {
  return JSON.stringify({ color: entries.map((entry) => ({ name: resourceName(entry.name), value: theme === 'light' ? entry.light : entry.dark })) }, null, 2) + '\n';
}

const colorFile = colorResource(colorEntries, 'light');
const darkColorFile = colorResource(colorEntries, 'dark');

function textStyleLines() {
  return Object.entries(tokens.typography).map(([name, style]) =>
    `  static readonly ${name}: MiuixTextStyle = new MiuixTextStyle(${style.size}, ${style.weight}, ${style.lineHeight});`
  ).join('\n');
}

function numberClass(className, values, docs) {
  const fields = Object.entries(values).map(([name, value]) => `  static readonly ${name}: number = ${value};`).join('\n');
  return `// ${docs}\nexport class ${className} {\n${fields}\n}`;
}

function shadowClass(values) {
  const fields = Object.entries(values).map(([name, shadow]) =>
    `  static readonly ${name}: MiuixShadow = new MiuixShadow(${shadow.alpha}, ${shadow.offsetX}, ${shadow.offsetY}, ${shadow.radius});`
  ).join('\n');
  return fields;
}

const springClass = Object.entries(tokens.motion.spring).map(([name, spring]) =>
  `  static readonly ${name}: MiuixSpring = new MiuixSpring(${spring.response}, ${spring.damping});`
).join('\n');

const appLines = Object.entries(tokens.app)
  .filter(([, value]) => typeof value === 'number' || typeof value === 'string')
  .map(([name, value]) => {
    if (typeof value === 'number') return `  static readonly ${name}: number = ${value};`;
    return `  static readonly ${name}: string = '${String(value).replace(/'/g, "\\'")}';`;
  }).join('\n');

const colorInterface = colorEntries.map((entry) => `  ${entry.name}: Resource;`).join('\n');
const colorValues = colorEntries.map((entry) => `  ${entry.name}: $r('app.color.${resourceName(entry.name)}')`).join(',\n');

const out = `// 由 scripts/generate-miuix-tokens.mjs 从 design/miuix-tokens.json 生成，请勿手改。
// 修改设计 token 后运行：node scripts/generate-miuix-tokens.mjs

export const MIUIX_TOKENS_UPSTREAM: string = '${tokens.meta.upstream.repository}@${tokens.meta.upstream.commit}';

export interface MiuixColorScheme {
${colorInterface}
}

// 颜色资源来自 resources/base 与 resources/dark 的 miuix_color.json，自动跟随系统深浅色。
export const MiuixColors: MiuixColorScheme = {
${colorValues}
};

export class MiuixTextStyle {
  readonly size: number;
  readonly weight: number;
  readonly lineHeight: number;

  constructor(size: number, weight: number, lineHeight: number) {
    this.size = size;
    this.weight = weight;
    this.lineHeight = lineHeight;
  }
}

// 与 Miuix TextStyles 完全一致；lineHeight 为 0 表示使用系统默认行高。
export class MiuixTypography {
${textStyleLines()}
}

export class MiuixShadow {
  readonly alpha: number;
  readonly offsetX: number;
  readonly offsetY: number;
  readonly radius: number;

  constructor(alpha: number, offsetX: number, offsetY: number, radius: number) {
    this.alpha = alpha;
    this.offsetX = offsetX;
    this.offsetY = offsetY;
    this.radius = radius;
  }
}

${numberClass('MiuixShape', tokens.shape, 'Miuix 形状/圆角 token（vp）。')}

${numberClass('MiuixSizes', tokens.size, 'Miuix 组件尺寸 token（vp）。')}

${numberClass('MiuixSpacing', tokens.spacing, 'Q&A 应用布局间距 token（vp）。')}

export class MiuixGlass {
  static readonly cardFillAlphaLight: number = ${tokens.glass.cardFillAlphaLight};
  static readonly cardFillAlphaDark: number = ${tokens.glass.cardFillAlphaDark};
  static readonly panelMaterialAlpha: number = ${tokens.glass.panelMaterialAlpha};
  static readonly strokeWidth: number = ${tokens.glass.strokeWidth};
  static readonly strokeLightHighlightAlpha: number = ${tokens.glass.strokeLightHighlightAlpha};
  static readonly strokeLightShadowAlpha: number = ${tokens.glass.strokeLightShadowAlpha};
  static readonly strokeDarkHighlightAlpha: number = ${tokens.glass.strokeDarkHighlightAlpha};
  static readonly strokeDarkShadowAlpha: number = ${tokens.glass.strokeDarkShadowAlpha};
  // 上游 GlassMaterials: PuredThinGlass(20) / ActionBarMask(40 浅, 60 深) / PopupViewGlass & DialogGlass(60)。
  static readonly materialBlurPuredThin: number = ${tokens.glass.materialBlurPuredThin};
  static readonly materialBlurActionBarLight: number = ${tokens.glass.materialBlurActionBarLight};
  static readonly materialBlurActionBarDark: number = ${tokens.glass.materialBlurActionBarDark};
  static readonly materialBlurPopup: number = ${tokens.glass.materialBlurPopup};
  static readonly materialBlurDialog: number = ${tokens.glass.materialBlurDialog};
${shadowClass({ low: tokens.glass.shadowLow, regular: tokens.glass.shadowRegular, float: tokens.glass.shadowFloat, sheet: tokens.glass.shadowSheet })}
}

export class MiuixSpring {
  readonly response: number;
  readonly damping: number;

  constructor(response: number, damping: number) {
    this.response = response;
    this.damping = damping;
  }
}

export class MiuixDurations {
${Object.entries(tokens.motion.duration).map(([name, value]) => `  static readonly ${name}: number = ${value};`).join('\n')}
}

export class MiuixDelays {
${Object.entries(tokens.motion.delay).map(([name, value]) => `  static readonly ${name}: number = ${value};`).join('\n')}
}

export class MiuixSprings {
${springClass}
}



export class MiuixAppTokens {
${appLines}
}
`;

const outputs = [
  [join(root, 'entry/src/main/resources/base/element/miuix_color.json'), colorFile],
  [join(root, 'entry/src/main/resources/dark/element/miuix_color.json'), darkColorFile],
  [join(root, 'entry/src/main/ets/miuix/MiuixTokens.ets'), out],
  [join(root, 'entry/src/main/ets/miuix/canvas/MiuixCanvasColors.ets'), canvasColorSource()]
];

let failed = false;
for (const [file, content] of outputs) {
  if (check) {
    if (!existsSync(file) || readFileSync(file, 'utf8') !== content) {
      console.error('Miuix token 输出已过期：' + file);
      failed = true;
    }
  } else {
    mkdirSync(dirname(file), { recursive: true });
    writeFileSync(file, content);
    console.log('wrote ' + file.slice(root.length + 1));
  }
}
if (check) {
  if (failed) process.exit(1);
  console.log('Miuix ArkTS token 与 design/miuix-tokens.json 一致。');
}
