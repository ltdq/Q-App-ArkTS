import { LengthMetricsUnit } from '@kit.ArkUI';

// 手绘模糊：不调用 ArkUI 的系统模糊/材质/着色器 API。
// 仅使用 ImageData 像素缓冲与 ArkTS 算术，做可分离盒式模糊（多次迭代近似高斯）。

function clampInt(value: number, min: number, max: number): number {
  return value < min ? min : (value > max ? max : value);
}

function smoothStep(t: number): number {
  return t * t * (3 - 2 * t);
}

function createImageData(width: number, height: number): ImageData {
  return new ImageData(width, height, new Uint8ClampedArray(width * height * 4), LengthMetricsUnit.PX);
}

// 多次盒式模糊等价于高斯；按 sigma 反推盒半径。
function boxRadiusForSigma(sigma: number, passes: number): number {
  if (sigma <= 0.01) {
    return 0;
  }
  const variance = sigma * sigma;
  const radius = Math.sqrt((12 * variance) / passes + 1) * 0.5 - 0.5;
  return clampInt(Math.round(radius), 0, 96);
}

function toPremultiplied(source: ImageData): Float32Array {
  const length = source.width * source.height * 4;
  const data = source.data;
  const out = new Float32Array(length);
  for (let i = 0; i < length; i += 4) {
    const alpha = data[i + 3];
    const factor = alpha / 255;
    out[i] = data[i] * factor;
    out[i + 1] = data[i + 1] * factor;
    out[i + 2] = data[i + 2] * factor;
    out[i + 3] = alpha;
  }
  return out;
}

function boxBlurHorizontal(src: Float32Array, dst: Float32Array, width: number, height: number, radius: number): void {
  if (radius <= 0) {
    dst.set(src);
    return;
  }
  const windowSize = radius * 2 + 1;
  for (let y = 0; y < height; y++) {
    const row = y * width * 4;
    let r = 0;
    let g = 0;
    let b = 0;
    let a = 0;
    for (let k = -radius; k <= radius; k++) {
      const x = clampInt(k, 0, width - 1);
      const i = row + x * 4;
      r += src[i];
      g += src[i + 1];
      b += src[i + 2];
      a += src[i + 3];
    }
    for (let x = 0; x < width; x++) {
      const i = row + x * 4;
      dst[i] = r / windowSize;
      dst[i + 1] = g / windowSize;
      dst[i + 2] = b / windowSize;
      dst[i + 3] = a / windowSize;
      const removeX = clampInt(x - radius, 0, width - 1);
      const addX = clampInt(x + radius + 1, 0, width - 1);
      const removeI = row + removeX * 4;
      const addI = row + addX * 4;
      r += src[addI] - src[removeI];
      g += src[addI + 1] - src[removeI + 1];
      b += src[addI + 2] - src[removeI + 2];
      a += src[addI + 3] - src[removeI + 3];
    }
  }
}

function boxBlurVertical(src: Float32Array, dst: Float32Array, width: number, height: number, radius: number): void {
  if (radius <= 0) {
    dst.set(src);
    return;
  }
  const windowSize = radius * 2 + 1;
  for (let x = 0; x < width; x++) {
    const col = x * 4;
    let r = 0;
    let g = 0;
    let b = 0;
    let a = 0;
    for (let k = -radius; k <= radius; k++) {
      const y = clampInt(k, 0, height - 1);
      const i = y * width * 4 + col;
      r += src[i];
      g += src[i + 1];
      b += src[i + 2];
      a += src[i + 3];
    }
    for (let y = 0; y < height; y++) {
      const i = y * width * 4 + col;
      dst[i] = r / windowSize;
      dst[i + 1] = g / windowSize;
      dst[i + 2] = b / windowSize;
      dst[i + 3] = a / windowSize;
      const removeY = clampInt(y - radius, 0, height - 1);
      const addY = clampInt(y + radius + 1, 0, height - 1);
      const removeI = removeY * width * 4 + col;
      const addI = addY * width * 4 + col;
      r += src[addI] - src[removeI];
      g += src[addI + 1] - src[removeI + 1];
      b += src[addI + 2] - src[removeI + 2];
      a += src[addI + 3] - src[removeI + 3];
    }
  }
}

function fromPremultiplied(src: Float32Array, width: number, height: number): ImageData {
  const result = createImageData(width, height);
  const out = result.data;
  const length = width * height * 4;
  for (let i = 0; i < length; i += 4) {
    const alpha = src[i + 3];
    if (alpha <= 0.0001) {
      out[i] = 0;
      out[i + 1] = 0;
      out[i + 2] = 0;
      out[i + 3] = 0;
      continue;
    }
    const factor = 255 / alpha;
    out[i] = clampInt(Math.round(src[i] * factor), 0, 255);
    out[i + 1] = clampInt(Math.round(src[i + 1] * factor), 0, 255);
    out[i + 2] = clampInt(Math.round(src[i + 2] * factor), 0, 255);
    out[i + 3] = clampInt(Math.round(alpha), 0, 255);
  }
  return result;
}

// 手绘近似高斯模糊（3 次盒式模糊）。返回新的 ImageData；源数据不被修改。
export function handBlurImageData(source: ImageData, sigma: number, passes: number = 3): ImageData {
  if (source.width <= 0 || source.height <= 0) {
    return source;
  }
  const radius = boxRadiusForSigma(sigma, passes);
  if (radius <= 0) {
    const copy = createImageData(source.width, source.height);
    copy.data.set(source.data);
    return copy;
  }
  const width = source.width;
  const height = source.height;
  let a = toPremultiplied(source);
  let b = new Float32Array(a.length);
  for (let p = 0; p < passes; p++) {
    boxBlurHorizontal(a, b, width, height, radius);
    boxBlurVertical(b, a, width, height, radius);
  }
  return fromPremultiplied(a, width, height);
}

// 手绘渐进模糊：按 y 位置在多个模糊半径之间平滑插值（顶部最强，向内容方向渐弱）。
// 返回缩小后的 ImageData，由渲染层放大回目标区域。源数据不被修改。
export function handProgressiveBlurImageData(source: ImageData, strongSigma: number, weakSigma: number,
  passes: number = 3, levels: number = 3): ImageData {
  const width = source.width;
  const height = source.height;
  const safeLevels = Math.max(2, levels);
  const layers: ImageData[] = [];
  for (let level = 0; level < safeLevels; level++) {
    const t = level / (safeLevels - 1);
    const sigma = strongSigma + (weakSigma - strongSigma) * t;
    layers.push(handBlurImageData(source, sigma, passes));
  }
  const out = createImageData(width, height);
  const outData = out.data;
  for (let y = 0; y < height; y++) {
    const progress = height <= 1 ? 0 : y / (height - 1);
    const scaled = progress * (safeLevels - 1);
    const low = clampInt(Math.floor(scaled), 0, safeLevels - 2);
    const fraction = smoothStep(scaled - low);
    const lowData = layers[low].data;
    const highData = layers[low + 1].data;
    const row = y * width * 4;
    for (let i = row; i < row + width * 4; i += 4) {
      outData[i] = lowData[i] + (highData[i] - lowData[i]) * fraction;
      outData[i + 1] = lowData[i + 1] + (highData[i + 1] - lowData[i + 1]) * fraction;
      outData[i + 2] = lowData[i + 2] + (highData[i + 2] - lowData[i + 2]) * fraction;
      outData[i + 3] = lowData[i + 3] + (highData[i + 3] - lowData[i + 3]) * fraction;
    }
  }
  return out;
}

// 手绘模糊的降采样：先缩小再模糊，显著降低像素量。
// 采用最近邻采样（每个输出像素取源块中心），避免在 ArkTS 里逐块累加数百万像素造成的延迟；
// 后续还有多次盒式模糊，视觉上仍保持平滑。
export function handDownsampleImageData(source: ImageData, factor: number): ImageData {
  const scale = Math.max(1, Math.round(factor));
  if (scale <= 1) {
    const copy = createImageData(source.width, source.height);
    copy.data.set(source.data);
    return copy;
  }
  const width = Math.max(1, Math.ceil(source.width / scale));
  const height = Math.max(1, Math.ceil(source.height / scale));
  const out = createImageData(width, height);
  const outData = out.data;
  const inData = source.data;
  for (let y = 0; y < height; y++) {
    const sy = Math.min(source.height - 1, y * scale + Math.floor(scale / 2));
    for (let x = 0; x < width; x++) {
      const sx = Math.min(source.width - 1, x * scale + Math.floor(scale / 2));
      const i = (sy * source.width + sx) * 4;
      const o = (y * width + x) * 4;
      outData[o] = inData[i];
      outData[o + 1] = inData[i + 1];
      outData[o + 2] = inData[i + 2];
      outData[o + 3] = inData[i + 3];
    }
  }
  return out;
}

// 渐进模糊带的底部淡出：从 startFraction 处开始把 alpha 平滑降到 0，
// 让低分辨率模糊层让位于下方已经绘制的清晰内容，隐藏降采样带来的块状感。
// 这是纯像素计算，不调用任何系统图像滤镜。
export function handFadeAlphaByVertical(image: ImageData, startFraction: number): ImageData {
  const width = image.width;
  const height = image.height;
  const out = createImageData(width, height);
  out.data.set(image.data);
  const start = Math.max(0, Math.min(0.99, startFraction));
  const span = 1 - start;
  for (let y = 0; y < height; y++) {
    const progress = height <= 1 ? 0 : y / (height - 1);
    const t = progress <= start ? 0 : Math.min(1, (progress - start) / span);
    const factor = 1 - smoothStep(t);
    if (factor >= 0.999) {
      continue;
    }
    const row = y * width * 4;
    for (let i = row; i < row + width * 4; i += 4) {
      out.data[i + 3] = Math.round(out.data[i + 3] * factor);
    }
  }
  return out;
}
