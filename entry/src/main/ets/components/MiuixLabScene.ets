import {
  MiuixCanvasEnv,
  MiuixCornerRadii,
  MiuixRect,
  MiuixSceneNode,
  MiuixViewport
} from '../miuix/canvas/MiuixCanvasCore';
import { MiuixPaint, MiuixScaffold } from '../miuix/canvas/MiuixScene';
import { MiuixGlassSheet } from '../miuix/canvas/MiuixGlassSheet';
import {
  drawMiuixRoundRect,
  drawMiuixSingleLineText,
  drawMiuixText,
  miuixLineHeight,
  MiuixDrawTextStyle,
  wrapMiuixText
} from '../miuix/canvas/MiuixDraw';
import {
  MiuixAppTokens,
  MiuixGlass,
  MiuixShape,
  MiuixSpacing,
  MiuixTypography
} from '../miuix/MiuixTokens';

interface DemoDirectoryRow {
  topic: string;
  stem: string;
  current: boolean;
}

const DEMO_ROWS: DemoDirectoryRow[] = [
  {
    topic: '存储器连接',
    stem: 'CPU 访问一片已选中的存储芯片时，靠哪类引脚指定芯片内部的存储单元？',
    current: false
  },
  {
    topic: '存储器连接',
    stem: 'CPU 读写存储器时，哪组线路负责在 CPU 和存储芯片之间双向传送数据？',
    current: true
  },
  {
    topic: '存储器连接',
    stem: '多片存储芯片与 CPU 相连时，片选信号的主要作用是什么？',
    current: false
  },
  {
    topic: '存储器扩展',
    stem: '用线选法分别选通 4 片存储芯片，需要从 CPU 引出多少根地址线专门用于片选？',
    current: false
  },
  {
    topic: '存储器连接',
    stem: '在 CPU 与存储芯片的连接电路中，下列哪项传递的是用于定位存储单元的地址信息，并说明理由。',
    current: false
  },
  {
    topic: '性能指标',
    stem: '下列哪个指标专门衡量计算机执行浮点运算的速度？',
    current: false
  }
];

const DEMO_OPTIONS: string[] = ['地址总线', '控制总线', '数据总线', '片选总线'];

function styleOf(fontSize: number, fontWeight: number, lineHeight: number, color: string, maxLines: number): MiuixDrawTextStyle {
  const style: MiuixDrawTextStyle = {
    fontSize: fontSize,
    fontWeight: fontWeight,
    lineHeight: lineHeight,
    color: color,
    maxLines: maxLines
  };
  return style;
}

function circle(ctx: OffscreenCanvasRenderingContext2D, centerX: number, centerY: number, radius: number): void {
  ctx.beginPath();
  ctx.arc(centerX, centerY, radius, 0, Math.PI * 2, false);
}

function drawBookmarkIcon(ctx: OffscreenCanvasRenderingContext2D, centerX: number, centerY: number, color: string): void {
  ctx.save();
  ctx.strokeStyle = color;
  ctx.lineWidth = 2;
  ctx.lineJoin = 'round';
  ctx.beginPath();
  ctx.moveTo(centerX - 7, centerY - 10);
  ctx.lineTo(centerX + 7, centerY - 10);
  ctx.lineTo(centerX + 7, centerY + 10);
  ctx.lineTo(centerX, centerY + 5);
  ctx.lineTo(centerX - 7, centerY + 10);
  ctx.closePath();
  ctx.stroke();
  ctx.restore();
}

function drawGridIcon(ctx: OffscreenCanvasRenderingContext2D, centerX: number, centerY: number, color: string): void {
  ctx.save();
  ctx.fillStyle = color;
  const size = 7;
  const gap = 3;
  for (let row = 0; row < 2; row++) {
    for (let col = 0; col < 2; col++) {
      const x = centerX - size - gap / 2 + col * (size + gap);
      const y = centerY - size - gap / 2 + row * (size + gap);
      ctx.fillRect(x, y, size, size);
    }
  }
  ctx.restore();
}

function drawCloseIcon(ctx: OffscreenCanvasRenderingContext2D, centerX: number, centerY: number, color: string): void {
  ctx.save();
  ctx.strokeStyle = color;
  ctx.lineWidth = 2;
  ctx.lineCap = 'round';
  ctx.beginPath();
  ctx.moveTo(centerX - 8, centerY - 8);
  ctx.lineTo(centerX + 8, centerY + 8);
  ctx.moveTo(centerX + 8, centerY - 8);
  ctx.lineTo(centerX - 8, centerY + 8);
  ctx.stroke();
  ctx.restore();
}

function drawSearchIcon(ctx: OffscreenCanvasRenderingContext2D, centerX: number, centerY: number, color: string): void {
  ctx.save();
  ctx.strokeStyle = color;
  ctx.lineWidth = 2;
  ctx.lineCap = 'round';
  circle(ctx, centerX - 1, centerY - 1, 6);
  ctx.stroke();
  ctx.beginPath();
  ctx.moveTo(centerX + 4, centerY + 4);
  ctx.lineTo(centerX + 9, centerY + 9);
  ctx.stroke();
  ctx.restore();
}

function cardCorners(radius: number): MiuixCornerRadii {
  const corners: MiuixCornerRadii = {
    topLeft: radius,
    topRight: radius,
    bottomRight: radius,
    bottomLeft: radius
  };
  return corners;
}

// 背景页面：模拟 Q&A 学习页，Sheet 的玻璃底会对它做手绘模糊采样。
function drawMockStudyPage(env: MiuixCanvasEnv): void {
  const ctx = env.ctx;
  const colors = env.colors;
  const width = env.viewport.width;

  const titleStyle = styleOf(MiuixTypography.title3.size, 500, 28, colors.onSurface, 1);
  drawMiuixSingleLineText(ctx, 'sample', MiuixSpacing.topBarHorizontal, 12, titleStyle);
  drawBookmarkIcon(ctx, width - 76, 30, colors.onSurface);
  drawGridIcon(ctx, width - 36, 30, colors.onSurface);

  const cardX = MiuixSpacing.pageHorizontal;
  const cardW = width - cardX * 2;
  const innerX = cardX + MiuixSpacing.cardPaddingHorizontal;
  const innerW = cardW - MiuixSpacing.cardPaddingHorizontal * 2;
  const stemStyle = styleOf(MiuixAppTokens.questionStemFontSize, 400,
    MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier, colors.onSurface, 6);
  const stem = 'CPU 读写存储器时，哪组线路负责在 CPU 和存储芯片之间双向传送数据？';
  const lines = wrapMiuixText(ctx, stem, innerW, stemStyle);
  const topicHeight = 20;
  const cardH = MiuixSpacing.cardPaddingTop + topicHeight + 8 +
    lines.length * miuixLineHeight(stemStyle.fontSize, stemStyle.lineHeight) + MiuixSpacing.cardPaddingBottom;
  const cardY = 58;
  drawMiuixRoundRect(ctx, cardX, cardY, cardW, cardH, cardCorners(MiuixShape.card), colors.cardFill, colors.glassStroke, 1);
  const topicStyle = styleOf(MiuixTypography.body2.size, 500, topicHeight, colors.primary, 1);
  drawMiuixSingleLineText(ctx, '存储器连接', innerX, cardY + MiuixSpacing.cardPaddingTop, topicStyle);
  drawMiuixText(ctx, stem, innerX, cardY + MiuixSpacing.cardPaddingTop + topicHeight + 8, innerW, stemStyle);

  const optionsY = cardY + cardH + MiuixSpacing.cardGap;
  const optionRowHeight = 56;
  const optionsH = optionRowHeight * DEMO_OPTIONS.length;
  drawMiuixRoundRect(ctx, cardX, optionsY, cardW, optionsH, cardCorners(MiuixShape.card), colors.cardFill, colors.glassStroke, 1);
  for (let i = 0; i < DEMO_OPTIONS.length; i++) {
    const rowY = optionsY + i * optionRowHeight;
    const selected = i === 2;
    const textColor = selected ? colors.primary : colors.onSurface;
    const labelStyle = styleOf(MiuixTypography.body1.size, 500, 22.4, selected ? colors.primary : colors.onSurfaceVariantSummary, 1);
    const optionStyle = styleOf(MiuixTypography.body1.size, selected ? 500 : 400, 22.4, textColor, 1);
    drawMiuixSingleLineText(ctx, 'ABCD'.charAt(i), innerX, rowY + 16, labelStyle);
    drawMiuixSingleLineText(ctx, DEMO_OPTIONS[i], innerX + MiuixSpacing.optionLabelWidth, rowY + 16, optionStyle);
    const radioX = cardX + cardW - 28;
    const radioY = rowY + optionRowHeight / 2;
    ctx.save();
    circle(ctx, radioX, radioY, 9);
    ctx.strokeStyle = selected ? colors.primary : colors.onSurfaceVariantSummary;
    ctx.lineWidth = 2;
    ctx.stroke();
    if (selected) {
      circle(ctx, radioX, radioY, 4);
      ctx.fillStyle = colors.primary;
      ctx.fill();
    }
    ctx.restore();
    if (i < DEMO_OPTIONS.length - 1) {
      ctx.save();
      ctx.strokeStyle = colors.dividerLine;
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(innerX, rowY + optionRowHeight);
      ctx.lineTo(cardX + cardW - 18, rowY + optionRowHeight);
      ctx.stroke();
      ctx.restore();
    }
  }
}

function drawSheetHeader(env: MiuixCanvasEnv, bounds: MiuixRect): void {
  const ctx = env.ctx;
  const colors = env.colors;
  const width = env.viewport.width;
  const top = bounds.y;
  // 拖拽条
  const handleW = 40;
  const handleH = 4;
  const hx = width / 2 - handleW / 2;
  const hy = top + 7;
  const handleCorners = cardCorners(2);
  drawMiuixRoundRect(ctx, hx, hy, handleW, handleH, handleCorners, colors.onSurfaceVariantActions, null, 0);

  // 标题
  const titleStyle = styleOf(MiuixTypography.title3.size, 600, 28, colors.onSurface, 1);
  drawMiuixSingleLineText(ctx, '题目目录', 18, top + 22, titleStyle);

  // 关闭按钮
  const closeX = width - 30;
  const closeY = top + 36;
  drawMiuixRoundRect(ctx, closeX - 19, closeY - 19, 38, 38, cardCorners(19), colors.cardFill, colors.glassStroke, 1);
  drawCloseIcon(ctx, closeX, closeY, colors.onSurface);

  // 搜索框
  const searchX = 12;
  const searchY = top + 66;
  const searchW = width - 24;
  const searchH = 44;
  drawMiuixRoundRect(ctx, searchX, searchY, searchW, searchH, cardCorners(MiuixShape.textField),
    colors.searchFieldFill, null, 0);
  drawSearchIcon(ctx, searchX + 24, searchY + searchH / 2, colors.onSurfaceVariantSummary);
  const searchStyle = styleOf(MiuixTypography.body1.size, 400, 22, colors.onSurfaceVariantSummary, 1);
  drawMiuixSingleLineText(ctx, '搜索', searchX + 44, searchY + 11, searchStyle);
}

// Sheet 列表内容：在滚动状态下进入 Header 下方，被手绘渐进模糊覆盖。
function drawDirectoryRows(env: MiuixCanvasEnv, bounds: MiuixRect): void {
  const ctx = env.ctx;
  const colors = env.colors;
  const width = env.viewport.width;
  const cardX = MiuixSpacing.pageHorizontal;
  const cardW = width - cardX * 2;
  let rowY = bounds.y;
  const bottomLimit = env.viewport.height + 40;
  for (let i = 0; i < DEMO_ROWS.length; i++) {
    const row = DEMO_ROWS[i];
    const innerX = cardX + 14;
    const innerW = cardW - 28;
    const topicStyle = styleOf(MiuixTypography.body2.size, 500, 20, colors.primary, 1);
    const stemStyle = styleOf(MiuixTypography.body1.size, 400, 22.4, colors.onSurface, 2);
    const stemLines = wrapMiuixText(ctx, row.stem, innerW, stemStyle);
    const stemH = stemLines.length * miuixLineHeight(stemStyle.fontSize, stemStyle.lineHeight);
    const rowH = 14 + 20 + 6 + stemH + 14;
    if (rowY > bottomLimit) {
      break;
    }
    drawMiuixRoundRect(ctx, cardX, rowY, cardW, rowH, cardCorners(MiuixShape.card), colors.cardFill, colors.glassStroke, 1);
    drawMiuixSingleLineText(ctx, row.topic, innerX, rowY + 14, topicStyle);
    if (row.current) {
      const tagStyle = styleOf(MiuixTypography.footnote1.size, 400, 20, colors.onSurfaceVariantSummary, 1);
      ctx.save();
      ctx.font = '400 ' + MiuixTypography.footnote1.size.toString() + 'px sans-serif';
      const tagWidth = ctx.measureText('当前').width;
      ctx.restore();
      drawMiuixSingleLineText(ctx, '当前', cardX + cardW - 14 - tagWidth, rowY + 14, tagStyle);
    }
    drawMiuixText(ctx, row.stem, innerX, rowY + 14 + 20 + 6, innerW, stemStyle);
    rowY += rowH + MiuixSpacing.listRowGap;
  }
}

export function buildMiuixLabScene(viewport: MiuixViewport): MiuixSceneNode {
  const overlay = MiuixGlassSheet({
    heightRatio: MiuixAppTokens.directoryPhoneHeightRatio,
    cornerRadius: MiuixShape.bottomSheet,
    headerHeight: 136,
    headerOverhang: 24,
    scrollOffset: 48,
    baseBlur: MiuixGlass.materialBlurDialog,
    progressiveBlur: 32,
    downsample: 8,
    headerPainter: drawSheetHeader,
    contentPainter: drawDirectoryRows,
    debugLog: true
  });
  return MiuixScaffold({
    background: '#FFF7F7F7',
    content: MiuixPaint(drawMockStudyPage),
    overlay: overlay
  });
}
