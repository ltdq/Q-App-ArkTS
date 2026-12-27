import { MiuixDrawingContext } from './MiuixCanvasCore';

// 自绘图标集合，对应旧 ArkUI miuix 层 MiuixIconName 的常用项。
// 以 24×24 单位网格手工绘制，不依赖系统 Image/SVG 渲染或滤镜。
export enum MiuixGlyph {
  Search,
  Close,
  Grid,
  Bookmark,
  BookmarkFilled,
  Check,
  Plus,
  ChevronLeft,
  ChevronRight,
  ChevronDown,
  ChevronUp,
  Trash,
  Download,
  Rename,
  Sidebar,
  SidebarCollapse,
  Book,
  Read
}

function mx(cx: number, unit: number, value: number): number {
  return cx + (value - 12) * unit;
}

function my(cy: number, unit: number, value: number): number {
  return cy + (value - 12) * unit;
}

export function drawMiuixGlyph(ctx: MiuixDrawingContext, glyph: MiuixGlyph, cx: number, cy: number,
  size: number, color: string): void {
  const unit = Math.max(1, size) / 24;
  const stroke = Math.max(1.4, size * 0.085);
  ctx.save();
  ctx.strokeStyle = color;
  ctx.fillStyle = color;
  ctx.lineWidth = stroke;
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ctx.beginPath();
  switch (glyph) {
    case MiuixGlyph.Search:
      ctx.arc(mx(cx, unit, 10.5), my(cy, unit, 10.5), 5.8 * unit, 0, Math.PI * 2, false);
      ctx.moveTo(mx(cx, unit, 14.8), my(cy, unit, 14.8));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 19));
      ctx.stroke();
      break;
    case MiuixGlyph.Close:
      ctx.moveTo(mx(cx, unit, 6), my(cy, unit, 6));
      ctx.lineTo(mx(cx, unit, 18), my(cy, unit, 18));
      ctx.moveTo(mx(cx, unit, 18), my(cy, unit, 6));
      ctx.lineTo(mx(cx, unit, 6), my(cy, unit, 18));
      ctx.stroke();
      break;
    case MiuixGlyph.Grid:
      ctx.fillRect(mx(cx, unit, 4), my(cy, unit, 4), 6.5 * unit, 6.5 * unit);
      ctx.fillRect(mx(cx, unit, 13.5), my(cy, unit, 4), 6.5 * unit, 6.5 * unit);
      ctx.fillRect(mx(cx, unit, 4), my(cy, unit, 13.5), 6.5 * unit, 6.5 * unit);
      ctx.fillRect(mx(cx, unit, 13.5), my(cy, unit, 13.5), 6.5 * unit, 6.5 * unit);
      break;
    case MiuixGlyph.Bookmark:
    case MiuixGlyph.BookmarkFilled:
      ctx.moveTo(mx(cx, unit, 7), my(cy, unit, 4));
      ctx.lineTo(mx(cx, unit, 17), my(cy, unit, 4));
      ctx.lineTo(mx(cx, unit, 17), my(cy, unit, 20));
      ctx.lineTo(mx(cx, unit, 12), my(cy, unit, 16));
      ctx.lineTo(mx(cx, unit, 7), my(cy, unit, 20));
      ctx.closePath();
      if (glyph === MiuixGlyph.BookmarkFilled) {
        ctx.fill();
      } else {
        ctx.stroke();
      }
      break;
    case MiuixGlyph.Check:
      ctx.moveTo(mx(cx, unit, 5), my(cy, unit, 12.5));
      ctx.lineTo(mx(cx, unit, 10), my(cy, unit, 17.5));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 8));
      ctx.stroke();
      break;
    case MiuixGlyph.Plus:
      ctx.moveTo(mx(cx, unit, 12), my(cy, unit, 5));
      ctx.lineTo(mx(cx, unit, 12), my(cy, unit, 19));
      ctx.moveTo(mx(cx, unit, 5), my(cy, unit, 12));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 12));
      ctx.stroke();
      break;
    case MiuixGlyph.ChevronLeft:
      ctx.moveTo(mx(cx, unit, 15), my(cy, unit, 5));
      ctx.lineTo(mx(cx, unit, 8), my(cy, unit, 12));
      ctx.lineTo(mx(cx, unit, 15), my(cy, unit, 19));
      ctx.stroke();
      break;
    case MiuixGlyph.ChevronRight:
      ctx.moveTo(mx(cx, unit, 9), my(cy, unit, 5));
      ctx.lineTo(mx(cx, unit, 16), my(cy, unit, 12));
      ctx.lineTo(mx(cx, unit, 9), my(cy, unit, 19));
      ctx.stroke();
      break;
    case MiuixGlyph.ChevronDown:
      ctx.moveTo(mx(cx, unit, 5), my(cy, unit, 9));
      ctx.lineTo(mx(cx, unit, 12), my(cy, unit, 16));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 9));
      ctx.stroke();
      break;
    case MiuixGlyph.ChevronUp:
      ctx.moveTo(mx(cx, unit, 5), my(cy, unit, 15));
      ctx.lineTo(mx(cx, unit, 12), my(cy, unit, 8));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 15));
      ctx.stroke();
      break;
    case MiuixGlyph.Trash:
      ctx.moveTo(mx(cx, unit, 5), my(cy, unit, 7));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 7));
      ctx.moveTo(mx(cx, unit, 7), my(cy, unit, 7));
      ctx.lineTo(mx(cx, unit, 8), my(cy, unit, 20));
      ctx.lineTo(mx(cx, unit, 16), my(cy, unit, 20));
      ctx.lineTo(mx(cx, unit, 17), my(cy, unit, 7));
      ctx.moveTo(mx(cx, unit, 9.5), my(cy, unit, 4));
      ctx.lineTo(mx(cx, unit, 14.5), my(cy, unit, 4));
      ctx.moveTo(mx(cx, unit, 10), my(cy, unit, 10.5));
      ctx.lineTo(mx(cx, unit, 10), my(cy, unit, 17));
      ctx.moveTo(mx(cx, unit, 14), my(cy, unit, 10.5));
      ctx.lineTo(mx(cx, unit, 14), my(cy, unit, 17));
      ctx.stroke();
      break;
    case MiuixGlyph.Download:
      ctx.moveTo(mx(cx, unit, 12), my(cy, unit, 4));
      ctx.lineTo(mx(cx, unit, 12), my(cy, unit, 15));
      ctx.moveTo(mx(cx, unit, 8), my(cy, unit, 11));
      ctx.lineTo(mx(cx, unit, 12), my(cy, unit, 15));
      ctx.lineTo(mx(cx, unit, 16), my(cy, unit, 11));
      ctx.moveTo(mx(cx, unit, 5), my(cy, unit, 19));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 19));
      ctx.stroke();
      break;
    case MiuixGlyph.Rename:
      ctx.moveTo(mx(cx, unit, 5), my(cy, unit, 19));
      ctx.lineTo(mx(cx, unit, 8), my(cy, unit, 18));
      ctx.lineTo(mx(cx, unit, 19), my(cy, unit, 7));
      ctx.lineTo(mx(cx, unit, 16), my(cy, unit, 4));
      ctx.lineTo(mx(cx, unit, 5), my(cy, unit, 15));
      ctx.closePath();
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(mx(cx, unit, 13), my(cy, unit, 7));
      ctx.lineTo(mx(cx, unit, 17), my(cy, unit, 11));
      ctx.stroke();
      break;
    case MiuixGlyph.Sidebar:
    case MiuixGlyph.SidebarCollapse:
      ctx.strokeRect(mx(cx, unit, 3.5), my(cy, unit, 5), 17 * unit, 14 * unit);
      ctx.beginPath();
      ctx.moveTo(mx(cx, unit, 9), my(cy, unit, 5));
      ctx.lineTo(mx(cx, unit, 9), my(cy, unit, 19));
      ctx.stroke();
      ctx.beginPath();
      if (glyph === MiuixGlyph.Sidebar) {
        ctx.fillRect(mx(cx, unit, 3.8), my(cy, unit, 5.3), 5 * unit, 13.4 * unit);
      } else {
        ctx.moveTo(mx(cx, unit, 17), my(cy, unit, 9.5));
        ctx.lineTo(mx(cx, unit, 13.5), my(cy, unit, 12));
        ctx.lineTo(mx(cx, unit, 17), my(cy, unit, 14.5));
        ctx.stroke();
      }
      break;
    case MiuixGlyph.Book:
    case MiuixGlyph.Read:
      ctx.moveTo(mx(cx, unit, 4), my(cy, unit, 5));
      ctx.lineTo(mx(cx, unit, 11), my(cy, unit, 6.5));
      ctx.lineTo(mx(cx, unit, 11), my(cy, unit, 19));
      ctx.lineTo(mx(cx, unit, 4), my(cy, unit, 17.5));
      ctx.closePath();
      ctx.stroke();
      ctx.beginPath();
      ctx.moveTo(mx(cx, unit, 20), my(cy, unit, 5));
      ctx.lineTo(mx(cx, unit, 13), my(cy, unit, 6.5));
      ctx.lineTo(mx(cx, unit, 13), my(cy, unit, 19));
      ctx.lineTo(mx(cx, unit, 20), my(cy, unit, 17.5));
      ctx.closePath();
      ctx.stroke();
      break;
    default:
      break;
  }
  ctx.restore();
}
