import { LengthMetricsUnit } from '@kit.ArkUI';
import { MiuixCanvasEnv, MiuixCornerRadii } from './MiuixCanvasCore';
import { handBlurImageData } from './MiuixBlur';

// 上游 GlassShadows 中的两种常用投影。alpha 均为 0.05 黑；Float 半径 24dp 无偏移，
// Regular 半径 64dp、向下 2dp。这里用低分辨率圆角 alpha 蒙版 + 手绘盒式模糊复刻；
// 不调用 Canvas shadowBlur 或任何系统模糊 API。
export enum MiuixGlassShadowKind {
  Float,
  Regular
}

interface GlassShadowSpec {
  radiusVp: number;
  offsetYVp: number;
  alpha: number;
}

function shadowSpec(kind: MiuixGlassShadowKind): GlassShadowSpec {
  if (kind === MiuixGlassShadowKind.Float) {
    return { radiusVp: 24, offsetYVp: 0, alpha: 0.05 };
  }
  return { radiusVp: 64, offsetYVp: 2, alpha: 0.05 };
}

function insideRoundedRect(px: number, py: number, x: number, y: number, w: number, h: number,
  tl: number, tr: number, br: number, bl: number): boolean {
  if (px < x || px > x + w || py < y || py > y + h) {
    return false;
  }
  if (px < x + tl && py < y + tl) {
    const dx = px - (x + tl);
    const dy = py - (y + tl);
    return dx * dx + dy * dy <= tl * tl;
  }
  if (px > x + w - tr && py < y + tr) {
    const dx = px - (x + w - tr);
    const dy = py - (y + tr);
    return dx * dx + dy * dy <= tr * tr;
  }
  if (px > x + w - br && py > y + h - br) {
    const dx = px - (x + w - br);
    const dy = py - (y + h - br);
    return dx * dx + dy * dy <= br * br;
  }
  if (px < x + bl && py > y + h - bl) {
    const dx = px - (x + bl);
    const dy = py - (y + h - bl);
    return dx * dx + dy * dy <= bl * bl;
  }
  return true;
}

// 绘制在玻璃表面之下；阴影位图按几何缓存（仅首次需要构造像素）。
export function drawMiuixGlassShadow(env: MiuixCanvasEnv, x: number, y: number, width: number, height: number,
  corners: MiuixCornerRadii, kind: MiuixGlassShadowKind): void {
  if (width <= 0 || height <= 0) {
    return;
  }
  const spec = shadowSpec(kind);
  const density = env.viewport.density;
  const downsample = 8;
  const pad = spec.radiusVp * 1.5 + Math.abs(spec.offsetYVp);
  const expandedWidth = width + pad * 2;
  const expandedHeight = height + pad * 2;
  const key = 'shd|' + kind.toString() + '|' + env.viewport.width.toFixed(1) + 'x' + env.viewport.height.toFixed(1) +
    '|' + x.toFixed(1) + ',' + y.toFixed(1) + ',' + width.toFixed(1) + ',' + height.toFixed(1) +
    '|' + density.toFixed(2);
  let bitmap: ImageBitmap | null = env.backdrop.cacheGetBitmap(key);
  if (bitmap === null) {
    const scale = density / downsample;
    const imgWidth = Math.max(1, Math.ceil(expandedWidth * scale));
    const imgHeight = Math.max(1, Math.ceil(expandedHeight * scale));
    const mask = new ImageData(imgWidth, imgHeight, new Uint8ClampedArray(imgWidth * imgHeight * 4),
      LengthMetricsUnit.PX);
    const data = mask.data;
    const sx = (pad + 0) * scale;
    const sy = (pad + spec.offsetYVp) * scale;
    const sw = width * scale;
    const sh = height * scale;
    const limit = Math.min(sw, sh) / 2;
    const tl = Math.min(Math.max(0, corners.topLeft * scale), limit);
    const tr = Math.min(Math.max(0, corners.topRight * scale), limit);
    const br = Math.min(Math.max(0, corners.bottomRight * scale), limit);
    const bl = Math.min(Math.max(0, corners.bottomLeft * scale), limit);
    for (let py = 0; py < imgHeight; py++) {
      for (let px = 0; px < imgWidth; px++) {
        // 像素中心做形状覆盖测试；低分辨率采样后还有手绘模糊，边缘足够平滑。
        if (insideRoundedRect(px + 0.5, py + 0.5, sx, sy, sw, sh, tl, tr, br, bl)) {
          const i = (py * imgWidth + px) * 4;
          data[i] = 0;
          data[i + 1] = 0;
          data[i + 2] = 0;
          data[i + 3] = 255;
        }
      }
    }
    const sigma = spec.radiusVp * scale;
    const blurred = handBlurImageData(mask, sigma, 2);
    // 阴影 alpha 直接烘焙进位图 alpha（0.05），绘制时不依赖 Canvas 的 write-only globalAlpha。
    // 这也是兼容 ArkUI 离屏 Canvas save/restore 行为的稳妥做法。
    const shadowData = blurred.data;
    for (let i = 3; i < shadowData.length; i += 4) {
      shadowData[i] = Math.round(shadowData[i] * spec.alpha);
    }
    bitmap = env.backdrop.toBitmap(blurred);
    if (bitmap !== null) {
      env.backdrop.cachePutBitmap(key, bitmap);
    }
  }
  if (bitmap === null) {
    return;
  }
  const ctx = env.ctx;
  ctx.save();
  ctx.imageSmoothingEnabled = true;
  ctx.imageSmoothingQuality = 'high';
  ctx.drawImage(bitmap, x - pad, y - pad, expandedWidth, expandedHeight);
  ctx.restore();
}
