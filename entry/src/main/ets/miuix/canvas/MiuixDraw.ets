// 自绘 Miuix 公共绘制工具：路径、圆角、文本换行；全部基于 Canvas2D 基础命令。
import { MiuixCornerRadii, MiuixDrawingContext } from './MiuixCanvasCore';

export interface MiuixDrawTextStyle {
  fontSize: number;
  fontWeight: number;
  lineHeight: number;
  color: string;
  maxLines: number;
}

export function miuixFont(fontSize: number, fontWeight: number): string {
  const weight = fontWeight >= 100 ? fontWeight : 400;
  return weight.toString() + ' ' + fontSize.toString() + 'px sans-serif';
}

export function miuixLineHeight(fontSize: number, lineHeight: number): number {
  return lineHeight > 0 ? lineHeight : fontSize * 1.4;
}

export function roundRectPath(ctx: MiuixDrawingContext, x: number, y: number, width: number, height: number,
  corners: MiuixCornerRadii): void {
  // 圆角半径不得超过短边的一半，否则 arcTo 会生成超大的错误路径（例如 pill=999 配合 clip 时）。
  const limit = Math.max(0, Math.min(width, height) / 2);
  const tl = Math.min(Math.max(0, corners.topLeft), limit);
  const tr = Math.min(Math.max(0, corners.topRight), limit);
  const br = Math.min(Math.max(0, corners.bottomRight), limit);
  const bl = Math.min(Math.max(0, corners.bottomLeft), limit);
  ctx.beginPath();
  ctx.moveTo(x + tl, y);
  ctx.lineTo(x + width - tr, y);
  if (tr > 0) {
    ctx.arcTo(x + width, y, x + width, y + tr, tr);
  }
  ctx.lineTo(x + width, y + height - br);
  if (br > 0) {
    ctx.arcTo(x + width, y + height, x + width - br, y + height, br);
  }
  ctx.lineTo(x + bl, y + height);
  if (bl > 0) {
    ctx.arcTo(x, y + height, x, y + height - bl, bl);
  }
  ctx.lineTo(x, y + tl);
  if (tl > 0) {
    ctx.arcTo(x, y, x + tl, y, tl);
  }
  ctx.closePath();
}

// 逐字测量换行：中文与 ASCII 都按字符推进，支持显式换行与 maxLines 省略。
export function wrapMiuixText(ctx: MiuixDrawingContext, text: string, maxWidth: number, style: MiuixDrawTextStyle): string[] {
  const source = text.replace(/\r\n/g, '\n');
  const paragraphs = source.split('\n');
  const lines: string[] = [];
  ctx.font = miuixFont(style.fontSize, style.fontWeight);
  const limit = Math.max(1, maxWidth);
  for (let p = 0; p < paragraphs.length; p++) {
    const paragraph = paragraphs[p];
    if (paragraph.length === 0) {
      lines.push('');
      continue;
    }
    let current = '';
    for (let i = 0; i < paragraph.length; i++) {
      const ch = paragraph.charAt(i);
      const candidate = current + ch;
      if (current.length > 0 && ctx.measureText(candidate).width > limit) {
        lines.push(current);
        current = ch;
      } else {
        current = candidate;
      }
    }
    if (current.length > 0) {
      lines.push(current);
    }
  }
  if (style.maxLines > 0 && lines.length > style.maxLines) {
    const kept = lines.slice(0, style.maxLines);
    const last = kept[style.maxLines - 1];
    let cut = last;
    while (cut.length > 0 && ctx.measureText(cut + '…').width > limit) {
      cut = cut.slice(0, cut.length - 1);
    }
    kept[style.maxLines - 1] = cut + '…';
    return kept;
  }
  return lines;
}

// 绘制多行文本并返回占用高度（vp）。
export function drawMiuixText(ctx: MiuixDrawingContext, text: string, x: number, y: number, maxWidth: number,
  style: MiuixDrawTextStyle): number {
  const lines = wrapMiuixText(ctx, text, maxWidth, style);
  const lineHeight = miuixLineHeight(style.fontSize, style.lineHeight);
  ctx.save();
  ctx.font = miuixFont(style.fontSize, style.fontWeight);
  ctx.fillStyle = style.color;
  ctx.textBaseline = 'top';
  ctx.textAlign = 'left';
  for (let i = 0; i < lines.length; i++) {
    ctx.fillText(lines[i], x, y + i * lineHeight);
  }
  ctx.restore();
  return lines.length * lineHeight;
}

export function drawMiuixSingleLineText(ctx: MiuixDrawingContext, text: string, x: number, y: number,
  style: MiuixDrawTextStyle): number {
  const lineHeight = miuixLineHeight(style.fontSize, style.lineHeight);
  ctx.save();
  ctx.font = miuixFont(style.fontSize, style.fontWeight);
  ctx.fillStyle = style.color;
  ctx.textBaseline = 'top';
  ctx.textAlign = 'left';
  ctx.fillText(text, x, y);
  ctx.restore();
  return lineHeight;
}

export function drawMiuixRoundRect(ctx: MiuixDrawingContext, x: number, y: number, width: number, height: number,
  corners: MiuixCornerRadii, fill: string | null, stroke: string | null, strokeWidth: number): void {
  ctx.save();
  roundRectPath(ctx, x, y, width, height, corners);
  if (fill !== null) {
    ctx.fillStyle = fill;
    ctx.fill();
  }
  if (stroke !== null && strokeWidth > 0) {
    ctx.strokeStyle = stroke;
    ctx.lineWidth = strokeWidth;
    ctx.stroke();
  }
  ctx.restore();
}
