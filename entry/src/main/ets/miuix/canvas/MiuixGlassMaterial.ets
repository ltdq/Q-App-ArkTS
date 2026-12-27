import { MiuixCornerRadii, MiuixDrawingContext } from './MiuixCanvasCore';
import { roundRectPath } from './MiuixDraw';

// 按上游 top.yukonga.miuix.kmp.material.GlassMaterials / GlassShapes 的公开配方，
// 在纯 ArkTS 里复刻 Miuix Glass 的材质：模糊底色 + 有序 blend 色层 + 边缘高光。
// 这里不用系统 blur / 材质 / 着色器 API，全部是 Canvas 2D 绘制与像素运算。
export enum MiuixGlassKind {
  // 导航/操作胶囊/悬浮工具栏：puredThinGlass，blur 20，三色层。
  PuredThin,
  // 对话框/浮层菜单：popupViewGlass / dialogGlass，blur 60，三色层。
  Dialog,
  // 底部 Sheet：材质同 dialogGlass，边缘光用 Middle 强度（bloom 更宽）。
  Sheet
}

// 仅内部使用的 blend mode 编号，与上游 GLASS_COLOR_BLEND_SHADER 的 switch 对齐。
const BLEND_SRC_OVER: number = 0;
const BLEND_PLUS_DARKER: number = 1;
const BLEND_PLUS_LIGHTER: number = 2;
const BLEND_SOFT_LIGHT: number = 3;
const BLEND_HARD_LIGHT: number = 4;
const BLEND_OVERLAY: number = 5;
const BLEND_LUMINOSITY: number = 6;
const BLEND_COLOR_DODGE: number = 7;
const BLEND_COLOR_BURN: number = 8;

const LUM_R: number = 0.3;
const LUM_G: number = 0.59;
const LUM_B: number = 0.11;

// 每层色层预计算 256 级 LUT（Luminosity 需要 RGB 三元组联动，保留逐像素计算）。
// 这样在整屏玻璃缓存首次构建时避免每像素多次 Math.sqrt 与分支。
function buildLayerLut(s: number, a: number, mode: number): Float32Array {
  const lut = new Float32Array(256);
  for (let i = 0; i < 256; i++) {
    lut[i] = blendChannel(i / 255, s, a, mode);
  }
  return lut;
}

class GlassLayerSpec {
  r: number;
  g: number;
  b: number;
  a: number;
  mode: number;
  lutR: Float32Array | null;
  lutG: Float32Array | null;
  lutB: Float32Array | null;

  constructor(r: number, g: number, b: number, a: number, mode: number) {
    this.r = r;
    this.g = g;
    this.b = b;
    this.a = a;
    this.mode = mode;
    if (mode === BLEND_LUMINOSITY) {
      this.lutR = null;
      this.lutG = null;
      this.lutB = null;
    } else {
      this.lutR = buildLayerLut(r, a, mode);
      this.lutG = buildLayerLut(g, a, mode);
      this.lutB = buildLayerLut(b, a, mode);
    }
  }
}

// upstream GlassMaterials.PuredThinGlassLight:
//   PlusDarker #05000000 -> SoftLight #99FFFFFF -> HardLight #66FFFFFF
const THIN_LIGHT: GlassLayerSpec[] = [
  new GlassLayerSpec(0, 0, 0, 5 / 255, BLEND_PLUS_DARKER),
  new GlassLayerSpec(1, 1, 1, 0x99 / 255, BLEND_SOFT_LIGHT),
  new GlassLayerSpec(1, 1, 1, 0x66 / 255, BLEND_HARD_LIGHT)
];

// upstream GlassMaterials.PuredThinGlassDark:
//   PlusDarker #1A000000 -> Luminosity #66565656 -> Overlay #993F3F3F
const THIN_DARK: GlassLayerSpec[] = [
  new GlassLayerSpec(0, 0, 0, 0x1A / 255, BLEND_PLUS_DARKER),
  new GlassLayerSpec(0x56 / 255, 0x56 / 255, 0x56 / 255, 0x66 / 255, BLEND_LUMINOSITY),
  new GlassLayerSpec(0x3F / 255, 0x3F / 255, 0x3F / 255, 0x99 / 255, BLEND_OVERLAY)
];

// upstream GlassMaterials.DialogGlassLight:
//   PlusDarker #05000000 -> SoftLight #99FFFFFF -> HardLight #99FFFFFF
const DIALOG_LIGHT: GlassLayerSpec[] = [
  new GlassLayerSpec(0, 0, 0, 5 / 255, BLEND_PLUS_DARKER),
  new GlassLayerSpec(1, 1, 1, 0x99 / 255, BLEND_SOFT_LIGHT),
  new GlassLayerSpec(1, 1, 1, 0x99 / 255, BLEND_HARD_LIGHT)
];

// upstream GlassMaterials.DialogGlassDark:
//   PlusDarker #1A000000 -> Luminosity #996C6C6C -> SoftLight #99060606
const DIALOG_DARK: GlassLayerSpec[] = [
  new GlassLayerSpec(0, 0, 0, 0x1A / 255, BLEND_PLUS_DARKER),
  new GlassLayerSpec(0x6C / 255, 0x6C / 255, 0x6C / 255, 0x99 / 255, BLEND_LUMINOSITY),
  new GlassLayerSpec(0x06 / 255, 0x06 / 255, 0x06 / 255, 0x99 / 255, BLEND_SOFT_LIGHT)
];

function clamp01(value: number): number {
  return value < 0 ? 0 : (value > 1 ? 1 : value);
}

function softLightChannel(d: number, s: number): number {
  const dd = d <= 0.25 ? ((16 * d - 12) * d + 4) * d : Math.sqrt(d);
  return s <= 0.5 ? d - (1 - 2 * s) * d * (1 - d) : d + (2 * s - 1) * (dd - d);
}

function blendChannel(d: number, s: number, a: number, mode: number): number {
  let b = d;
  if (mode === BLEND_PLUS_DARKER) {
    return clamp01(d - a * (1 - s));
  }
  if (mode === BLEND_PLUS_LIGHTER) {
    return clamp01(d + a * s);
  }
  if (mode === BLEND_SOFT_LIGHT) {
    b = softLightChannel(d, s);
  } else if (mode === BLEND_HARD_LIGHT) {
    b = s <= 0.5 ? 2 * s * d : 1 - 2 * (1 - s) * (1 - d);
  } else if (mode === BLEND_OVERLAY) {
    b = d <= 0.5 ? 2 * d * s : 1 - 2 * (1 - d) * (1 - s);
  } else if (mode === BLEND_COLOR_DODGE) {
    b = Math.min(1, d / Math.max(1 - s, 0.0001));
  } else if (mode === BLEND_COLOR_BURN) {
    b = 1 - Math.min(1, (1 - d) / Math.max(s, 0.0001));
  } else {
    b = s;
  }
  return clamp01(d + (b - d) * a);
}

// 可分离的非 Luminosity 色层；Luminosity 需要在像素循环里对 RGB 三元组整体处理。
function materialFor(kind: MiuixGlassKind, dark: boolean): GlassLayerSpec[] {
  if (kind === MiuixGlassKind.PuredThin) {
    return dark ? THIN_DARK : THIN_LIGHT;
  }
  return dark ? DIALOG_DARK : DIALOG_LIGHT;
}

// 在已模糊的直通 alpha ImageData 上按上游顺序叠加材质色层；原地修改，保持源 alpha。
export function applyMiuixGlassMaterial(image: ImageData, kind: MiuixGlassKind, dark: boolean): void {
  const layers = materialFor(kind, dark);
  const data = image.data;
  const length = image.width * image.height * 4;
  for (let i = 0; i < length; i += 4) {
    const alpha = data[i + 3];
    if (alpha <= 0) {
      continue;
    }
    let ri = data[i];
    let gi = data[i + 1];
    let bi = data[i + 2];
    let r = 0;
    let g = 0;
    let b = 0;
    for (let l = 0; l < layers.length; l++) {
      const layer = layers[l];
      if (layer.lutR !== null && layer.lutG !== null && layer.lutB !== null) {
        // 0..255 整数索引 LUT；逐层取整带来的误差远低于显示精度。
        ri = Math.round(layer.lutR[ri] * 255);
        gi = Math.round(layer.lutG[gi] * 255);
        bi = Math.round(layer.lutB[bi] * 255);
      } else {
        // Luminosity：setLum(clipColor)，必须保留 RGB 三元组之间的相对差。
        r = ri / 255;
        g = gi / 255;
        b = bi / 255;
        const dLum = LUM_R * r + LUM_G * g + LUM_B * b;
        const sLum = LUM_R * layer.r + LUM_G * layer.g + LUM_B * layer.b;
        const delta = sLum - dLum;
        let nr = r + delta;
        let ng = g + delta;
        let nb = b + delta;
        let n = Math.min(nr, Math.min(ng, nb));
        let x = Math.max(nr, Math.max(ng, nb));
        if (n < 0) {
          nr = sLum + (nr - sLum) * sLum / Math.max(sLum - n, 0.0001);
          ng = sLum + (ng - sLum) * sLum / Math.max(sLum - n, 0.0001);
          nb = sLum + (nb - sLum) * sLum / Math.max(sLum - n, 0.0001);
        }
        n = Math.min(nr, Math.min(ng, nb));
        x = Math.max(nr, Math.max(ng, nb));
        if (x > 1) {
          nr = sLum + (nr - sLum) * (1 - sLum) / Math.max(x - sLum, 0.0001);
          ng = sLum + (ng - sLum) * (1 - sLum) / Math.max(x - sLum, 0.0001);
          nb = sLum + (nb - sLum) * (1 - sLum) / Math.max(x - sLum, 0.0001);
        }
        ri = Math.round(clamp01(r + (nr - r) * layer.a) * 255);
        gi = Math.round(clamp01(g + (ng - g) * layer.a) * 255);
        bi = Math.round(clamp01(b + (nb - b) * layer.a) * 255);
      }
    }
    data[i] = ri;
    data[i + 1] = gi;
    data[i + 2] = bi;
  }
}

function rgbaWhite(alpha: number): string {
  return 'rgba(255,255,255,' + clamp01(alpha).toFixed(3) + ')';
}

// 简化复刻上游 GlassEdgeStrokes：顶/左上主光 + 对侧次光，用纵向渐变描边近似 bloom。
// 上游由 AGSL 逐像素计算谷线法线与两盏方向光；这里改用普通 source-over 渐变描边，
// 避免 'lighter' 合成与多重宽描边在软件 Canvas 上产生显著开销。没有调用任何系统模糊/阴影 API。
export function drawMiuixGlassRim(ctx: MiuixDrawingContext, x: number, y: number, width: number, height: number,
  corners: MiuixCornerRadii, kind: MiuixGlassKind, dark: boolean): void {
  let primary = 0.7;
  let secondary = 0.45;
  if (kind === MiuixGlassKind.Dialog) {
    primary = dark ? 0.65 : 0.78;
    secondary = dark ? 0.28 : 0.42;
  } else if (dark) {
    primary = 0.55;
    secondary = 0.3;
  }
  const base = dark ? 0.08 : 0.09;
  const makeGradient = (scale: number): CanvasGradient => {
    const g = ctx.createLinearGradient(x, y, x + width * 0.55, y + height);
    g.addColorStop(0, rgbaWhite(primary * scale));
    g.addColorStop(0.26, rgbaWhite(primary * 0.66 * scale));
    g.addColorStop(0.5, rgbaWhite((base + 0.03) * scale));
    g.addColorStop(0.74, rgbaWhite(secondary * 0.7 * scale));
    g.addColorStop(1, rgbaWhite(secondary * scale));
    return g;
  };
  ctx.save();
  // 一圈很淡的宽边模拟 bloom 外扩：透明度直接写进渐变色，不依赖 Canvas 的 globalAlpha 恢复行为。
  roundRectPath(ctx, x, y, width, height, corners);
  ctx.strokeStyle = makeGradient(0.35);
  ctx.lineWidth = 2.0;
  ctx.stroke();
  // 清晰贴边高光。
  roundRectPath(ctx, x, y, width, height, corners);
  ctx.strokeStyle = makeGradient(1);
  ctx.lineWidth = 0.8;
  ctx.stroke();
  // 极淡的底轮廓，避免极浅背景上边缘消失。
  ctx.strokeStyle = rgbaWhite(base);
  roundRectPath(ctx, x, y, width, height, corners);
  ctx.lineWidth = 0.6;
  ctx.stroke();
  ctx.restore();
}
