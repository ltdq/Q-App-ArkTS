import { MiuixCanvasEnv, MiuixCornerRadii, MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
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
  MiuixRow,
  MiuixSpacer,
  MiuixText
} from '../miuix/canvas/MiuixNodes';
import {
  MiuixCard,
  MiuixDivider,
  MiuixIcon,
  MiuixIconButton,
  MiuixRadioButton,
  MiuixSearchField,
  MiuixTopAppBar
} from '../miuix/canvas/MiuixComponents';
import { MiuixGlyph } from '../miuix/canvas/MiuixGlyphs';
import { MiuixGlassIconButton } from '../miuix/canvas/MiuixGlassWidgets';
import { drawMiuixRoundRect } from '../miuix/canvas/MiuixDraw';
import { MiuixScroll } from '../miuix/canvas/MiuixScroll';
import { MiuixNavItemSpec, MiuixPhoneBar } from '../miuix/canvas/MiuixBars';
import {
  MiuixAppTokens,
  MiuixGlass,
  MiuixShape,
  MiuixSpacing,
  MiuixTypography
} from '../miuix/MiuixTokens';
import { Item, Question, Study, questionHeading, questionMatches } from '../model/Models';
import { richPlainText } from '../util/RichTextParser';

const DIRECTORY_HEADER_HEIGHT: number = 136;
const DIRECTORY_HEIGHT_RATIO: number = MiuixAppTokens.directoryPhoneHeightRatio;
// 目录行固定高度以支持窗口化构建：大题库（实测 173 题）只布局可视区附近的行。
const DIRECTORY_ROW_HEIGHT: number = 104;
const DIRECTORY_ROW_GAP: number = MiuixSpacing.listRowGap;
const DIRECTORY_ROW_STEP: number = DIRECTORY_ROW_HEIGHT + DIRECTORY_ROW_GAP;
const DIRECTORY_OVERSCAN: number = 2;
const STUDY_BOTTOM_CLEARANCE: number = MiuixAppTokens.phoneActionHeight + MiuixAppTokens.phoneBarVertical +
  MiuixSpacing.cardGap * 2;

function cardRadius(radius: number): MiuixCornerRadii {
  const corners: MiuixCornerRadii = { topLeft: radius, topRight: radius, bottomRight: radius, bottomLeft: radius };
  return corners;
}

function drawDragHandle(env: MiuixCanvasEnv, node: MiuixDrawNode): void {
  drawMiuixRoundRect(env.ctx, node.x, node.y, node.width, node.height, cardRadius(2),
    env.colors.onSurfaceVariantActions, null, 0);
}

function letterOf(index: number): string {
  if (index >= 0 && index < 26) {
    return String.fromCharCode(65 + index);
  }
  return (index + 1).toString();
}

function correctIndexOf(question: Question): number {
  for (let i = 0; i < question.options.length; i++) {
    if (question.options[i].correct) {
      return i;
    }
  }
  return -1;
}

function explanationTitleOf(question: Question, answer: number | null): string {
  if (answer === null) {
    return '';
  }
  const correct = correctIndexOf(question);
  if (correct < 0) {
    return '';
  }
  const correctLetter = letterOf(correct);
  if (answer === -1) {
    return '答案 ' + correctLetter;
  }
  if (answer === correct) {
    return '答对了，答案是 ' + correctLetter;
  }
  return '你选了 ' + letterOf(answer) + '，答案是 ' + correctLetter;
}

function studyTitle(state: MiuixLabSceneState): string {
  if (state.study !== null && state.study.items.length > 0) {
    return state.study.bank.name;
  }
  if (!state.loaded) {
    return '正在加载';
  }
  return '学习';
}

function buildTopBar(colors: MiuixCanvasColorScheme, title: string, canOpen: boolean,
  onOpen: () => void): MiuixSceneNode {
  return MiuixTopAppBar({
    colors: colors,
    title: title,
    actions: [
      MiuixGlassIconButton({
        colors: colors,
        glyph: MiuixGlyph.Grid,
        size: 44,
        iconSize: 24,
        // 题目/目录变化不影响顶栏按钮背后的页面底色，因此用稳定键复用玻璃按钮缓存。
        cacheKey: 'miuix-study-topbar-grid',
        onTap: canOpen ? onOpen : null
      })
    ]
  });
}

function buildQuestionCard(colors: MiuixCanvasColorScheme, question: Question): MiuixSceneNode {
  return MiuixCard({
    colors: colors,
    paddingTop: MiuixSpacing.cardPaddingTop,
    paddingBottom: MiuixSpacing.cardPaddingBottom,
    paddingLeft: MiuixSpacing.cardPaddingHorizontal,
    paddingRight: MiuixSpacing.cardPaddingHorizontal,
    gap: 8,
    children: [
      MiuixText({
        text: questionHeading(question),
        fontSize: MiuixTypography.body2.size,
        fontWeight: 500,
        color: colors.primary,
        lineHeight: 20,
        maxLines: 1
      }),
      MiuixText({
        text: richPlainText(question.stem),
        fontSize: MiuixAppTokens.questionStemFontSize,
        fontWeight: 400,
        color: colors.onSurface,
        lineHeight: MiuixAppTokens.questionStemFontSize * MiuixAppTokens.richTextLineHeightMultiplier
      })
    ]
  });
}

function buildOptionsCard(colors: MiuixCanvasColorScheme, study: Study,
  callbacks: MiuixLabSceneCallbacks): MiuixSceneNode {
  const question = study.items[study.position].question;
  const answer = study.answer;
  const correct = correctIndexOf(question);
  const answered = answer !== null;
  const children: MiuixSceneNode[] = [];
  if (question.options.length === 0) {
    children.push(MiuixColumn({
      paddingLeft: 18,
      paddingRight: 18,
      paddingTop: 16,
      paddingBottom: 16,
      children: [
        MiuixText({
          text: '暂无选项',
          fontSize: MiuixTypography.body1.size,
          fontWeight: 400,
          color: colors.onSurfaceVariantSummary,
          lineHeight: 22.4
        })
      ]
    }));
  }
  for (let i = 0; i < question.options.length; i++) {
    const option = question.options[i];
    const isCorrect = i === correct;
    const chosen = answer !== null && answer === i;
    const wrong = answered && chosen && !isCorrect;
    const showCorrect = answered && isCorrect;
    const tone = wrong ? colors.error : showCorrect ? colors.primary : colors.onSurface;
    const indicator: MiuixSceneNode = wrong
      ? MiuixIcon({ glyph: MiuixGlyph.Close, size: 22, color: colors.error })
      : MiuixRadioButton({ selected: showCorrect, size: 28 });
    children.push(MiuixRow({
      alignItems: 1,
      gap: 12,
      paddingTop: 14,
      paddingBottom: 14,
      paddingLeft: 18,
      paddingRight: 18,
      backgroundColor: wrong ? colors.errorContainer : undefined,
      onTap: answered ? null : (): void => {
        callbacks.onOptionTap(i);
      },
      children: [
        MiuixText({
          text: letterOf(i),
          fontSize: MiuixTypography.body1.size,
          fontWeight: 500,
          color: tone,
          lineHeight: 22.4,
          maxLines: 1
        }),
        MiuixText({
          text: richPlainText(option.text),
          fontSize: MiuixTypography.body1.size,
          fontWeight: chosen || showCorrect ? 500 : 400,
          color: tone,
          lineHeight: 22.4,
          flexGrow: 1
        }),
        indicator
      ]
    }));
    if (i < question.options.length - 1) {
      children.push(MiuixDivider({ color: colors.dividerLine }));
    }
  }
  return MiuixColumn({
    gap: 0,
    backgroundColor: colors.cardFill,
    cornerRadius: MiuixShape.card,
    borderColor: colors.glassStroke,
    borderWidth: 1,
    clip: true,
    children: children
  });
}

function buildExplanationCard(colors: MiuixCanvasColorScheme, study: Study): MiuixSceneNode | null {
  if (study.answer === null) {
    return null;
  }
  const question = study.items[study.position].question;
  const title = explanationTitleOf(question, study.answer);
  const analysis = richPlainText(question.analysis);
  const children: MiuixSceneNode[] = [];
  if (title.length > 0) {
    children.push(MiuixText({
      text: title,
      fontSize: MiuixTypography.body1.size,
      fontWeight: 500,
      color: colors.onSurface,
      lineHeight: 22.4,
      maxLines: 2
    }));
  }
  children.push(MiuixText({
    text: analysis.length > 0 ? analysis : '暂无解析',
    fontSize: MiuixTypography.body1.size,
    fontWeight: 400,
    color: colors.onSurface,
    lineHeight: 26
  }));
  return MiuixCard({
    colors: colors,
    paddingTop: MiuixSpacing.cardPaddingTop,
    paddingBottom: MiuixSpacing.cardPaddingBottom,
    paddingLeft: MiuixSpacing.cardPaddingHorizontal,
    paddingRight: MiuixSpacing.cardPaddingHorizontal,
    gap: 8,
    children: children
  });
}

function buildLoadingCard(colors: MiuixCanvasColorScheme, state: MiuixLabSceneState): MiuixSceneNode {
  let text = '还没有题库，请先到题库页导入 JSON';
  if (!state.loaded) {
    text = '正在加载题库…';
  } else if (state.loadError.length > 0) {
    text = '加载失败：' + state.loadError;
  }
  return MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    paddingTop: 16,
    children: [
      MiuixCard({
        colors: colors,
        paddingTop: 24,
        paddingBottom: 24,
        paddingLeft: 16,
        paddingRight: 16,
        children: [
          MiuixText({
            text: text,
            fontSize: MiuixTypography.body1.size,
            fontWeight: 400,
            color: colors.onSurfaceVariantSummary,
            lineHeight: 22.4,
            maxLines: 4
          })
        ]
      })
    ]
  });
}

function buildStudyPage(colors: MiuixCanvasColorScheme, state: MiuixLabSceneState,
  callbacks: MiuixLabSceneCallbacks): MiuixSceneNode {
  const topBar = buildTopBar(colors, studyTitle(state), state.study !== null && state.study.items.length > 0,
    callbacks.onOpenSheet);
  if (state.study === null || state.study.items.length === 0) {
    return MiuixColumn({
      gap: 0,
      children: [topBar, buildLoadingCard(colors, state)]
    });
  }
  const study = state.study;
  const question = study.items[study.position].question;
  const contentChildren: MiuixSceneNode[] = [
    buildQuestionCard(colors, question),
    buildOptionsCard(colors, study, callbacks)
  ];
  const explanation = buildExplanationCard(colors, study);
  if (explanation !== null) {
    contentChildren.push(explanation);
  }
  const content = MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    paddingTop: 8,
    paddingBottom: STUDY_BOTTOM_CLEARANCE,
    gap: MiuixSpacing.cardGap,
    children: contentChildren
  });
  const scroll = MiuixScroll({
    content: content,
    scrollOffset: state.studyScrollOffset,
    onScroll: callbacks.onStudyScroll,
    onScrollEnd: callbacks.onStudyScrollEnd
  });
  return MiuixColumn({
    gap: 0,
    children: [topBar, scroll]
  });
}

function buildSheetHeader(colors: MiuixCanvasColorScheme, query: string, searchFocused: boolean,
  onClose: () => void, onQueryChange: (text: string) => void, onSearchFocus: () => void,
  onSearchBlur: () => void): MiuixSceneNode {
  return MiuixColumn({
    height: DIRECTORY_HEADER_HEIGHT,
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
          MiuixIconButton({
            glyph: MiuixGlyph.Close,
            buttonSize: 38,
            iconSize: 18,
            backgroundColor: colors.cardFill,
            borderColor: colors.glassStroke,
            borderWidth: 1,
            onTap: onClose
          })
        ]
      }),
      MiuixSearchField({
        colors: colors,
        id: 'miuix-lab-search',
        value: query,
        placeholder: '搜索题目',
        focused: searchFocused,
        onChange: onQueryChange,
        onFocus: onSearchFocus,
        onBlur: onSearchBlur
      })
    ]
  });
}

function buildDirectoryEmpty(colors: MiuixCanvasColorScheme, text: string): MiuixSceneNode {
  return MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    children: [
      MiuixCard({
        colors: colors,
        paddingTop: 56,
        paddingBottom: 28,
        paddingLeft: 16,
        paddingRight: 16,
        children: [
          MiuixText({
            text: text,
            fontSize: MiuixTypography.body1.size,
            fontWeight: 400,
            color: colors.onSurfaceVariantSummary,
            lineHeight: 22.4
          })
        ]
      })
    ]
  });
}

function buildDirectoryCard(colors: MiuixCanvasColorScheme, item: Item, current: boolean,
  onFocus: () => void): MiuixSceneNode {
  const titleChildren: MiuixSceneNode[] = [
    MiuixText({
      text: questionHeading(item.question),
      fontSize: MiuixTypography.body2.size,
      fontWeight: 500,
      color: colors.primary,
      lineHeight: 20,
      maxLines: 1,
      flexGrow: 1
    })
  ];
  if (current) {
    titleChildren.push(MiuixText({
      text: '当前',
      fontSize: MiuixTypography.footnote1.size,
      fontWeight: 400,
      color: colors.onSurfaceVariantSummary,
      lineHeight: 20,
      maxLines: 1
    }));
  }
  return MiuixCard({
    colors: colors,
    height: DIRECTORY_ROW_HEIGHT,
    paddingTop: 14,
    paddingBottom: 14,
    paddingLeft: 14,
    paddingRight: 14,
    gap: 6,
    clip: true,
    onTap: onFocus,
    children: [
      MiuixRow({ alignItems: 1, gap: 8, children: titleChildren }),
      MiuixText({
        text: richPlainText(item.question.stem),
        fontSize: MiuixTypography.body1.size,
        fontWeight: 400,
        color: colors.onSurface,
        lineHeight: 22.4,
        maxLines: 2
      })
    ]
  });
}

// 目录窗口化：固定行高 + 顶部/底部占位，保证总滚动高度不变而只构建可视区附近的行。
function buildDirectoryContent(viewport: MiuixViewport, colors: MiuixCanvasColorScheme,
  state: MiuixLabSceneState, callbacks: MiuixLabSceneCallbacks): MiuixSceneNode {
  const study = state.study;
  if (study === null || study.items.length === 0) {
    return buildDirectoryEmpty(colors, '当前没有题目');
  }
  const query = state.query.trim();
  const indexes: number[] = [];
  for (let i = 0; i < study.items.length; i++) {
    if (query.length === 0 || questionMatches(study.items[i].question, query)) {
      indexes.push(i);
    }
  }
  if (indexes.length === 0) {
    return buildDirectoryEmpty(colors, '没有找到匹配的题目');
  }
  const sheetHeight = viewport.height * DIRECTORY_HEIGHT_RATIO;
  const visibleHeight = Math.max(0, sheetHeight - DIRECTORY_HEADER_HEIGHT);
  const firstVisible = Math.floor(state.sheetScrollOffset / DIRECTORY_ROW_STEP);
  const lastVisible = Math.ceil((state.sheetScrollOffset + visibleHeight) / DIRECTORY_ROW_STEP);
  const first = Math.max(0, firstVisible - DIRECTORY_OVERSCAN);
  const last = Math.min(indexes.length, lastVisible + DIRECTORY_OVERSCAN + 1);
  const children: MiuixSceneNode[] = [];
  if (first > 0) {
    children.push(MiuixSpacer({ height: first * DIRECTORY_ROW_STEP }));
  }
  for (let k = first; k < last; k++) {
    const itemIndex = indexes[k];
    const item = study.items[itemIndex];
    const current = itemIndex === study.position;
    const focusCallback = (): void => {
      callbacks.onFocusItem(itemIndex);
    };
    children.push(MiuixColumn({
      height: DIRECTORY_ROW_STEP,
      gap: 0,
      children: [
        buildDirectoryCard(colors, item, current, focusCallback),
        MiuixSpacer({ height: DIRECTORY_ROW_GAP })
      ]
    }));
  }
  if (last < indexes.length) {
    children.push(MiuixSpacer({ height: (indexes.length - last) * DIRECTORY_ROW_STEP }));
  }
  return MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    gap: 0,
    children: children
  });
}

function buildLessonActionContent(colors: MiuixCanvasColorScheme, state: MiuixLabSceneState,
  callbacks: MiuixLabSceneCallbacks): MiuixSceneNode {
  const study = state.study;
  const hasStudy = study !== null && study.items.length > 0;
  const canPrev = hasStudy && study.position > 0;
  const canNext = hasStudy && study.items.length > 1;
  const answered = hasStudy && study.answer !== null;
  const tonePrev = canPrev ? colors.onSurface : colors.disabledOnSurface;
  const toneNext = canNext ? colors.onSurface : colors.disabledOnSurface;
  const toneToggle = hasStudy ? colors.onSurface : colors.disabledOnSurface;
  return MiuixRow({
    height: MiuixAppTokens.phoneActionHeight,
    alignItems: 1,
    paddingLeft: 2,
    paddingRight: 2,
    gap: 0,
    children: [
      MiuixIconButton({
        glyph: MiuixGlyph.ChevronLeft,
        buttonSize: 44,
        iconSize: 23,
        color: tonePrev,
        onTap: canPrev ? (): void => {
          callbacks.onPrev();
        } : null
      }),
      MiuixRow({
        flexGrow: 1,
        height: 44,
        alignItems: 1,
        gap: 0,
        onTap: hasStudy ? (): void => {
          callbacks.onToggleExplain();
        } : null,
        children: [
          MiuixText({
            text: answered ? '收起讲解' : '查看讲解',
            fontSize: MiuixTypography.body1.size,
            fontWeight: 500,
            color: toneToggle,
            lineHeight: 22.4,
            maxLines: 1,
            textAlign: 1,
            flexGrow: 1
          })
        ]
      }),
      MiuixIconButton({
        glyph: MiuixGlyph.ChevronRight,
        buttonSize: 44,
        iconSize: 23,
        color: toneNext,
        onTap: canNext ? (): void => {
          callbacks.onNext();
        } : null
      })
    ]
  });
}

function buildPhoneBar(viewport: MiuixViewport, colors: MiuixCanvasColorScheme, state: MiuixLabSceneState,
  callbacks: MiuixLabSceneCallbacks): MiuixSceneNode {
  const items: MiuixNavItemSpec[] = [
    { label: '学习', glyph: MiuixGlyph.Read },
    { label: '题库', glyph: MiuixGlyph.Book }
  ];
  const barWidth = Math.min(Math.max(0, viewport.width - MiuixAppTokens.phoneBarHorizontal * 2),
    MiuixAppTokens.phoneBarMaxWidth);
  const actionWidth = Math.min(Math.max(MiuixAppTokens.phoneControlsMinWidth,
    barWidth - MiuixAppTokens.phoneControlsWidthOffset), MiuixAppTokens.phoneControlsMaxWidth);
  return MiuixPhoneBar({
    colors: colors,
    items: items,
    selectedPage: 0,
    onSelectPage: callbacks.onSelectPage,
    actionContent: buildLessonActionContent(colors, state, callbacks),
    actionWidth: actionWidth,
    cacheKey: 'miuix-study-bar|' + state.barRevision.toString(),
    debugLog: true
  });
}

export interface MiuixLabSceneState {
  study: Study | null;
  loaded: boolean;
  loadError: string;
  sheetOpen: boolean;
  query: string;
  searchFocused: boolean;
  sheetScrollOffset: number;
  headerRevision: string;
  headerFrozen: boolean;
  headerFreezeOffset: number;
  studyScrollOffset: number;
  barRevision: number;
}

export interface MiuixLabSceneCallbacks {
  onOpenSheet: () => void;
  onCloseSheet: () => void;
  onQueryChange: (text: string) => void;
  onSearchFocus: () => void;
  onSearchBlur: () => void;
  onSheetScroll: (offset: number) => void;
  onSheetScrollEnd: () => void;
  onStudyScroll: (offset: number) => void;
  onStudyScrollEnd: () => void;
  onOptionTap: (index: number) => void;
  onToggleExplain: () => void;
  onPrev: () => void;
  onNext: () => void;
  onFocusItem: (index: number) => void;
  onSelectPage: (index: number) => void;
}

export function buildMiuixLabScene(viewport: MiuixViewport, state: MiuixLabSceneState,
  callbacks: MiuixLabSceneCallbacks): MiuixSceneNode {
  const colors = viewport.dark ? MiuixCanvasColorsDark : MiuixCanvasColorsLight;
  const page = buildStudyPage(colors, state, callbacks);
  const current = state.study !== null && state.study.items.length > 0
    ? state.study.items[state.study.position] : null;
  const overlay: MiuixSceneNode | undefined = state.sheetOpen ? MiuixGlassSheet({
    heightRatio: DIRECTORY_HEIGHT_RATIO,
    cornerRadius: MiuixShape.bottomSheet,
    headerHeight: DIRECTORY_HEADER_HEIGHT,
    headerOverhang: 24,
    scrollOffset: state.sheetScrollOffset,
    baseBlur: MiuixGlass.materialBlurDialog,
    progressiveBlur: 32,
    downsample: 8,
    header: buildSheetHeader(colors, state.query, state.searchFocused, callbacks.onCloseSheet,
      callbacks.onQueryChange, callbacks.onSearchFocus, callbacks.onSearchBlur),
    content: buildDirectoryContent(viewport, colors, state, callbacks),
    // 底层学习页的题目/作答/滚动都参与底图键，避免重开时复用旧的学习页模糊底。
    cacheKey: 'miuix-study-real|' + (state.study === null ? 'none' : state.study.bank.id) + '|' +
      (current !== null ? current.id : 'empty') + '|' +
      (state.study === null || state.study.answer === null ? 'n' : state.study.answer.toString()) + '|' +
      state.studyScrollOffset.toFixed(1),
    // 输入/拖动期间固定 Header 的近似模糊缓存，失焦或拖动结束后再按最终内容重算。
    contentRevision: state.headerRevision,
    headerFrozen: state.headerFrozen,
    headerFreezeOffset: state.headerFreezeOffset,
    onScrimTap: callbacks.onCloseSheet,
    onScroll: callbacks.onSheetScroll,
    onScrollEnd: callbacks.onSheetScrollEnd,
    debugLog: true
  }) : undefined;
  return MiuixScaffold({
    background: colors.surface,
    content: page,
    bottomBar: buildPhoneBar(viewport, colors, state, callbacks),
    overlay: overlay
  });
}
