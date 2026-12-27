import {
  MiuixCanvasEnv,
  MiuixCornerRadii,
  MiuixDrawingContext,
  MiuixSceneNode,
  MiuixViewport
} from '../miuix/canvas/MiuixCanvasCore';
import {
  MiuixCanvasColorScheme,
  MiuixCanvasColorsDark,
  MiuixCanvasColorsLight
} from '../miuix/canvas/MiuixCanvasColors';
import { MiuixScaffold } from '../miuix/canvas/MiuixScene';
import { MiuixGlassSheet } from '../miuix/canvas/MiuixGlassSheet';
import {
  MiuixColumn,
  MiuixDraw,
  MiuixDrawNode,
  MiuixDrawPainter,
  MiuixInputArea,
  MiuixRow,
  MiuixSpacer,
  MiuixStack,
  MiuixText
} from '../miuix/canvas/MiuixNodes';
import { drawMiuixRoundRect } from '../miuix/canvas/MiuixDraw';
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
  { topic: '存储器连接', stem: 'CPU 访问一片已选中的存储芯片时，靠哪类引脚指定芯片内部的存储单元？', current: false },
  { topic: '存储器连接', stem: 'CPU 读写存储器时，哪组线路负责在 CPU 和存储芯片之间双向传送数据？', current: true },
  { topic: '存储器连接', stem: '多片存储芯片与 CPU 相连时，片选信号的主要作用是什么？', current: false },
  { topic: '存储器扩展', stem: '用线选法分别选通 4 片存储芯片，需要从 CPU 引出多少根地址线专门用于片选？', current: false },
  { topic: '存储器连接', stem: '在 CPU 与存储芯片的连接电路中，下列哪项传递的是用于定位存储单元的地址信息，并说明理由。', current: false },
  { topic: '性能指标', stem: '下列哪个指标专门衡量计算机执行浮点运算的速度？', current: false },
  { topic: '存储器连接', stem: '某存储芯片的地址引脚有 10 根，它最多能寻址多少个存储单元？', current: false },
  { topic: '性能指标', stem: '计算机的主频、CPI 与指令条数共同决定什么指标？', current: false },
  { topic: '存储器扩展', stem: '字扩展与位扩展分别改变存储系统的哪两个参数？', current: false },
  { topic: '总线与接口', stem: '在 CPU 与存储器的连接中，读/写控制信号通常属于哪组总线？', current: false }
];

const DEMO_OPTIONS: string[] = ['地址总线', '控制总线', '数据总线', '片选总线'];

function cardRadius(radius: number): MiuixCornerRadii {
  const corners: MiuixCornerRadii = { topLeft: radius, topRight: radius, bottomRight: radius, bottomLeft: radius };
  return corners;
}

function circle(ctx: MiuixDrawingContext, cx: number, cy: number, radius: number): void {
  ctx.beginPath();
  ctx.arc(cx, cy, radius, 0, Math.PI * 2, false);
}

function drawBookmarkButton(env: MiuixCanvasEnv, node: MiuixDrawNode): void {
  const ctx = env.ctx;
  const cx = node.x + node.width / 2;
  const cy = node.y + node.height / 2;
  ctx.save();
  ctx.strokeStyle = env.colors.onSurface;
  ctx.lineWidth = 2;
  ctx.lineJoin = 'round';
  ctx.beginPath();
  ctx.moveTo(cx - 7, cy - 10);
  ctx.lineTo(cx + 7, cy - 10);
  ctx.lineTo(cx + 7, cy + 10);
  ctx.lineTo(cx, cy + 5);
  ctx.lineTo(cx - 7, cy + 10);
  ctx.closePath();
  ctx.stroke();
  ctx.restore();
}

function drawGridButton(env: MiuixCanvasEnv, node: MiuixDrawNode): void {
  const ctx = env.ctx;
  const cx = node.x + node.width / 2;
  const cy = node.y + node.height / 2;
  ctx.save();
  ctx.fillStyle = env.colors.onSurface;
  const size = 7;
  const gap = 3;
  for (let row = 0; row < 2; row++) {
    for (let col = 0; col < 2; col++) {
      const x = cx - size - gap / 2 + col * (size + gap);
      const y = cy - size - gap / 2 + row * (size + gap);
      ctx.fillRect(x, y, size, size);
    }
  }
  ctx.restore();
}

function drawCloseButton(env: MiuixCanvasEnv, node: MiuixDrawNode): void {
  const ctx = env.ctx;
  const cx = node.x + node.width / 2;
  const cy = node.y + node.height / 2;
  const radius = Math.min(node.width, node.height) / 2;
  ctx.save();
  circle(ctx, cx, cy, radius);
  ctx.fillStyle = env.colors.cardFill;
  ctx.fill();
  ctx.strokeStyle = env.colors.glassStroke;
  ctx.lineWidth = 1;
  ctx.stroke();
  ctx.strokeStyle = env.colors.onSurface;
  ctx.lineWidth = 2;
  ctx.lineCap = 'round';
  const offset = 7;
  ctx.beginPath();
  ctx.moveTo(cx - offset, cy - offset);
  ctx.lineTo(cx + offset, cy + offset);
  ctx.moveTo(cx + offset, cy - offset);
  ctx.lineTo(cx - offset, cy + offset);
  ctx.stroke();
  ctx.restore();
}

function drawSearchIcon(env: MiuixCanvasEnv, node: MiuixDrawNode): void {
  const ctx = env.ctx;
  const cx = node.x + node.width / 2;
  const cy = node.y + node.height / 2;
  ctx.save();
  ctx.strokeStyle = env.colors.onSurfaceVariantSummary;
  ctx.lineWidth = 2;
  ctx.lineCap = 'round';
  circle(ctx, cx - 1, cy - 1, 6);
  ctx.stroke();
  ctx.beginPath();
  ctx.moveTo(cx + 4, cy + 4);
  ctx.lineTo(cx + 9, cy + 9);
  ctx.stroke();
  ctx.restore();
}

function drawDragHandle(env: MiuixCanvasEnv, node: MiuixDrawNode): void {
  drawMiuixRoundRect(env.ctx, node.x, node.y, node.width, node.height, cardRadius(2),
    env.colors.onSurfaceVariantActions, null, 0);
}

function radioPainter(selected: boolean): MiuixDrawPainter {
  return (env: MiuixCanvasEnv, node: MiuixDrawNode): void => {
    const ctx = env.ctx;
    const cx = node.x + node.width / 2;
    const cy = node.y + node.height / 2;
    ctx.save();
    circle(ctx, cx, cy, 9);
    ctx.strokeStyle = selected ? env.colors.primary : env.colors.onSurfaceVariantSummary;
    ctx.lineWidth = 2;
    ctx.stroke();
    if (selected) {
      circle(ctx, cx, cy, 4);
      ctx.fillStyle = env.colors.primary;
      ctx.fill();
    }
    ctx.restore();
  };
}

function buildTopBar(colors: MiuixCanvasColorScheme, onOpen: () => void): MiuixSceneNode {
  return MiuixRow({
    height: 56,
    alignItems: 1,
    paddingLeft: MiuixSpacing.topBarHorizontal,
    paddingRight: MiuixSpacing.topBarHorizontal,
    gap: 0,
    children: [
      MiuixText({
        text: 'sample',
        fontSize: MiuixTypography.title3.size,
        fontWeight: 500,
        color: colors.onSurface,
        lineHeight: 28,
        flexGrow: 1
      }),
      MiuixDraw({ width: 44, height: 44, painter: drawBookmarkButton }),
      MiuixDraw({ width: 44, height: 44, painter: drawGridButton, onTap: onOpen })
    ]
  });
}

function buildQuestionCard(colors: MiuixCanvasColorScheme): MiuixSceneNode {
  return MiuixColumn({
    paddingTop: MiuixSpacing.cardPaddingTop,
    paddingBottom: MiuixSpacing.cardPaddingBottom,
    paddingLeft: MiuixSpacing.cardPaddingHorizontal,
    paddingRight: MiuixSpacing.cardPaddingHorizontal,
    gap: 8,
    backgroundColor: colors.cardFill,
    cornerRadius: MiuixShape.card,
    borderColor: colors.glassStroke,
    borderWidth: 1,
    clip: true,
    children: [
      MiuixText({
        text: '存储器连接',
        fontSize: MiuixTypography.body2.size,
        fontWeight: 500,
        color: colors.primary,
        lineHeight: 20,
        maxLines: 1
      }),
      MiuixText({
        text: 'CPU 读写存储器时，哪组线路负责在 CPU 和存储芯片之间双向传送数据？',
        fontSize: MiuixAppTokens.questionStemFontSize,
        fontWeight: 400,
        color: colors.onSurface,
        lineHeight: MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier,
        maxLines: 6
      })
    ]
  });
}

function buildOptionsCard(colors: MiuixCanvasColorScheme): MiuixSceneNode {
  const rows: MiuixSceneNode[] = [];
  for (let i = 0; i < DEMO_OPTIONS.length; i++) {
    const selected = i === 2;
    rows.push(MiuixRow({
      height: 60,
      alignItems: 1,
      paddingLeft: 18,
      paddingRight: 18,
      gap: 12,
      children: [
        MiuixText({
          text: 'ABCD'.charAt(i),
          fontSize: MiuixTypography.body1.size,
          fontWeight: 500,
          color: selected ? colors.primary : colors.onSurfaceVariantSummary,
          lineHeight: 22.4,
          maxLines: 1
        }),
        MiuixText({
          text: DEMO_OPTIONS[i],
          fontSize: MiuixTypography.body1.size,
          fontWeight: selected ? 500 : 400,
          color: selected ? colors.primary : colors.onSurface,
          lineHeight: 22.4,
          maxLines: 1,
          flexGrow: 1
        }),
        MiuixDraw({ width: 28, height: 28, painter: radioPainter(selected) })
      ]
    }));
  }
  return MiuixColumn({
    gap: 0,
    backgroundColor: colors.cardFill,
    cornerRadius: MiuixShape.card,
    borderColor: colors.glassStroke,
    borderWidth: 1,
    clip: true,
    children: rows
  });
}

function buildStudyPage(colors: MiuixCanvasColorScheme, onOpen: () => void): MiuixSceneNode {
  return MiuixColumn({
    gap: 0,
    children: [
      buildTopBar(colors, onOpen),
      MiuixColumn({
        paddingLeft: MiuixSpacing.pageHorizontal,
        paddingRight: MiuixSpacing.pageHorizontal,
        paddingTop: 8,
        gap: MiuixSpacing.cardGap,
        children: [buildQuestionCard(colors), buildOptionsCard(colors)]
      })
    ]
  });
}

function buildSheetHeader(colors: MiuixCanvasColorScheme, query: string, searchFocused: boolean,
  onClose: () => void, onQueryChange: (text: string) => void, onSearchFocus: () => void,
  onSearchBlur: () => void): MiuixSceneNode {
  return MiuixColumn({
    height: 136,
    paddingTop: 4,
    paddingLeft: 12,
    paddingRight: 12,
    gap: 6,
    children: [
      MiuixRow({
        height: 16,
        alignItems: 1,
        gap: 0,
        children: [
          MiuixSpacer({ flexGrow: 1 }),
          MiuixDraw({ width: 40, height: 4, painter: drawDragHandle }),
          MiuixSpacer({ flexGrow: 1 })
        ]
      }),
      MiuixRow({
        height: 44,
        alignItems: 1,
        gap: 0,
        children: [
          MiuixText({
            text: '题目目录',
            fontSize: MiuixTypography.title3.size,
            fontWeight: 600,
            color: colors.onSurface,
            lineHeight: 28,
            maxLines: 1,
            flexGrow: 1
          }),
          MiuixDraw({ width: 38, height: 38, painter: drawCloseButton, onTap: onClose })
        ]
      }),
      MiuixStack({
        height: 44,
        backgroundColor: colors.searchFieldFill,
        cornerRadius: MiuixShape.textField,
        borderColor: searchFocused ? colors.primary : undefined,
        borderWidth: searchFocused ? 1.5 : 0,
        clip: true,
        children: [
          MiuixRow({
            height: 44,
            alignItems: 1,
            paddingLeft: 12,
            paddingRight: 12,
            gap: 8,
            children: [
              MiuixDraw({ width: 24, height: 24, painter: drawSearchIcon }),
              MiuixText({
                text: query.length > 0 ? query : '搜索',
                fontSize: MiuixTypography.body1.size,
                fontWeight: 400,
                color: query.length > 0 ? colors.onSurface : colors.onSurfaceVariantSummary,
                lineHeight: 22,
                maxLines: 1,
                flexGrow: 1
              })
            ]
          }),
          MiuixInputArea({
            id: 'miuix-lab-search',
            text: query,
            placeholder: '搜索',
            height: 44,
            onChange: onQueryChange,
            onFocus: onSearchFocus,
            onBlur: onSearchBlur
          })
        ]
      })
    ]
  });
}

function buildDirectoryRows(colors: MiuixCanvasColorScheme, query: string): MiuixSceneNode {
  const cards: MiuixSceneNode[] = [];
  const needle = query.trim().toLowerCase();
  for (let i = 0; i < DEMO_ROWS.length; i++) {
    const row = DEMO_ROWS[i];
    if (needle.length > 0 && !row.topic.toLowerCase().includes(needle) && !row.stem.toLowerCase().includes(needle)) {
      continue;
    }
    const titleChildren: MiuixSceneNode[] = [
      MiuixText({
        text: row.topic,
        fontSize: MiuixTypography.body2.size,
        fontWeight: 500,
        color: colors.primary,
        lineHeight: 20,
        maxLines: 1,
        flexGrow: 1
      })
    ];
    if (row.current) {
      titleChildren.push(MiuixText({
        text: '当前',
        fontSize: MiuixTypography.footnote1.size,
        fontWeight: 400,
        color: colors.onSurfaceVariantSummary,
        lineHeight: 20,
        maxLines: 1
      }));
    }
    cards.push(MiuixColumn({
      paddingTop: 14,
      paddingBottom: 14,
      paddingLeft: 14,
      paddingRight: 14,
      gap: 6,
      backgroundColor: colors.cardFill,
      cornerRadius: MiuixShape.card,
      borderColor: colors.glassStroke,
      borderWidth: 1,
      clip: true,
      children: [
        MiuixRow({ alignItems: 1, gap: 8, children: titleChildren }),
        MiuixText({
          text: row.stem,
          fontSize: MiuixTypography.body1.size,
          fontWeight: 400,
          color: colors.onSurface,
          lineHeight: 22.4,
          maxLines: 2
        })
      ]
    }));
  }
  if (cards.length === 0) {
    cards.push(MiuixColumn({
      paddingTop: 56,
      paddingBottom: 28,
      paddingLeft: 16,
      paddingRight: 16,
      backgroundColor: colors.cardFill,
      cornerRadius: MiuixShape.card,
      borderColor: colors.glassStroke,
      borderWidth: 1,
      clip: true,
      children: [
        MiuixText({
          text: '没有找到匹配的题目',
          fontSize: MiuixTypography.body1.size,
          fontWeight: 400,
          color: colors.onSurfaceVariantSummary,
          lineHeight: 22.4
        })
      ]
    }));
  }
  return MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    gap: MiuixSpacing.listRowGap,
    children: cards
  });
}

export interface MiuixLabSceneState {
  sheetOpen: boolean;
  query: string;
  searchFocused: boolean;
  scrollOffset: number;
  headerRevision: string;
}

export interface MiuixLabSceneCallbacks {
  onOpen: () => void;
  onClose: () => void;
  onQueryChange: (text: string) => void;
  onSearchFocus: () => void;
  onSearchBlur: () => void;
  onScroll: (offset: number) => void;
  onScrollEnd: () => void;
}

export function buildMiuixLabScene(viewport: MiuixViewport, state: MiuixLabSceneState,
  callbacks: MiuixLabSceneCallbacks): MiuixSceneNode {
  const colors = viewport.dark ? MiuixCanvasColorsDark : MiuixCanvasColorsLight;
  const page = buildStudyPage(colors, callbacks.onOpen);
  const overlay: MiuixSceneNode | undefined = state.sheetOpen ? MiuixGlassSheet({
    heightRatio: MiuixAppTokens.directoryPhoneHeightRatio,
    cornerRadius: MiuixShape.bottomSheet,
    headerHeight: 136,
    headerOverhang: 24,
    scrollOffset: state.scrollOffset,
    baseBlur: MiuixGlass.materialBlurDialog,
    progressiveBlur: 32,
    downsample: 8,
    header: buildSheetHeader(colors, state.query, state.searchFocused, callbacks.onClose,
      callbacks.onQueryChange, callbacks.onSearchFocus, callbacks.onSearchBlur),
    content: buildDirectoryRows(colors, state.query),
    cacheKey: 'miuix-lab-study-v1',
    // 输入/拖动期间固定 Header 的近似模糊缓存，失焦或拖动结束后再按最终内容重算。
    contentRevision: state.headerRevision,
    onScrimTap: callbacks.onClose,
    onScroll: callbacks.onScroll,
    onScrollEnd: callbacks.onScrollEnd,
    debugLog: true
  }) : undefined;
  return MiuixScaffold({
    background: colors.surface,
    content: page,
    overlay: overlay
  });
}
