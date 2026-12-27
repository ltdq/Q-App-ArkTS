import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
import {
  MiuixCanvasColorScheme,
  MiuixCanvasColorsDark,
  MiuixCanvasColorsLight
} from '../miuix/canvas/MiuixCanvasColors';
import { MiuixScaffold } from '../miuix/canvas/MiuixScene';
import { MiuixColumn, MiuixRow, MiuixSpacer, MiuixText } from '../miuix/canvas/MiuixNodes';
import {
  MiuixButtonRole,
  MiuixCard,
  MiuixIcon,
  MiuixIconButton,
  MiuixSearchField,
  MiuixTextField
} from '../miuix/canvas/MiuixComponents';
import { MiuixGlassSegmentedTabs } from '../miuix/canvas/MiuixGlassWidgets';
import { MiuixNavItemSpec, MiuixPhoneBar } from '../miuix/canvas/MiuixBars';
import { MiuixDialog, MiuixDialogButtons } from '../miuix/canvas/MiuixDialog';
import { MiuixMenu, MiuixMenuItemSpec } from '../miuix/canvas/MiuixMenu';
import { MiuixGlyph } from '../miuix/canvas/MiuixGlyphs';
import { MiuixScroll } from '../miuix/canvas/MiuixScroll';
import { Bank, SearchHit } from '../model/Models';
import { MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { richPlainText } from '../util/RichTextParser';

// 题库页滚动区起点：搜索区 64vp + 顶部标签区 58vp。
const LIBRARY_SCROLL_TOP: number = 122;
// 搜索结果行固定高度以支持窗口化（大结果集只构建可视区附近行）。
const SEARCH_ROW_HEIGHT: number = 116;
const SEARCH_ROW_GAP: number = MiuixSpacing.listRowGap;
const SEARCH_ROW_STEP: number = SEARCH_ROW_HEIGHT + SEARCH_ROW_GAP;
const SEARCH_TOP_PADDING: number = 8;
const SEARCH_BOTTOM_PADDING: number = 96;
const SEARCH_OVERSCAN: number = 2;

export interface MiuixLibraryLabState {
  tab: number;
  query: string;
  searchFocused: boolean;
  selectedId: string;
  scrollOffset: number;
  dialogMode: number;
  dialogName: string;
  dialogFocused: boolean;
  menuId: string;
  menuX: number;
  menuY: number;
  barRevision: number;
  // 真实 StudyModel 数据与加载状态。
  banks: Bank[];
  loaded: boolean;
  loadError: string;
  dataRevision: number;
  // 重命名/移除对话框展示信息。
  dialogBankName: string;
  dialogBankIsList: boolean;
  // 真实 model.search 命中
  hits: SearchHit[];
  hitsDone: boolean;
  hitsLoading: boolean;
  currentItemId: string;
}

export interface MiuixLibraryLabCallbacks {
  onTabChange: (index: number) => void;
  onQueryChange: (text: string) => void;
  onSearchFocus: () => void;
  onSearchBlur: () => void;
  onSelect: (id: string) => void;
  onScroll: (offset: number) => void;
  onScrollEnd: () => void;
  onActionImport: () => void;
  onActionNewList: () => void;
  onDialogCancel: () => void;
  onDialogConfirm: () => void;
  onDialogNameChange: (text: string) => void;
  onDialogFocus: () => void;
  onDialogBlur: () => void;
  onLongPress: (id: string, px: number, py: number) => void;
  onMenuRename: (id: string) => void;
  onMenuRemove: (id: string) => void;
  onMenuDismiss: () => void;
  onSelectPage: (index: number) => void;
  onOpenHit: (hit: SearchHit) => void;
  onLoadMoreHits: () => void;
}

function matchesQuery(name: string, query: string): boolean {
  const needle = query.trim().toLowerCase();
  if (needle.length === 0) {
    return true;
  }
  return name.toLowerCase().includes(needle);
}

function buildBankCard(colors: MiuixCanvasColorScheme, bank: Bank, active: boolean,
  isList: boolean, callbacks: MiuixLibraryLabCallbacks): MiuixSceneNode {
  const children: MiuixSceneNode[] = [];
  if (isList) {
    children.push(MiuixIcon({
      glyph: MiuixGlyph.Bookmark,
      size: 22,
      color: active ? colors.primary : colors.onSurface
    }));
  }
  children.push(MiuixText({
    text: bank.name,
    fontSize: MiuixTypography.body1.size,
    fontWeight: active ? 500 : 400,
    color: active ? colors.primary : colors.onSurface,
    lineHeight: 22.4,
    maxLines: 1,
    flexGrow: 1
  }));
  children.push(MiuixText({
    text: bank.size.toString() + ' 题',
    fontSize: MiuixTypography.footnote1.size,
    fontWeight: 400,
    color: active ? colors.primary : colors.onSurfaceVariantSummary,
    lineHeight: 20,
    maxLines: 1
  }));
  if (active) {
    children.push(MiuixIcon({ glyph: MiuixGlyph.Check, size: 20, color: colors.primary }));
  }
  return MiuixCard({
    colors: colors,
    paddingTop: 13,
    paddingBottom: 13,
    paddingLeft: MiuixSpacing.listRowPaddingHorizontal,
    paddingRight: MiuixSpacing.listRowPaddingHorizontal,
    gap: 0,
    onTap: (): void => {
      callbacks.onSelect(bank.id);
    },
    onLongPress: (px: number, py: number): void => {
      callbacks.onLongPress(bank.id, px, py);
    },
    children: [
      MiuixRow({
        height: 28,
        alignItems: 1,
        gap: 8,
        children: children
      })
    ]
  });
}

function sourceNameOf(banks: Bank[], bankId: string): string {
  for (let i = 0; i < banks.length; i++) {
    if (banks[i].id === bankId) {
      return banks[i].name;
    }
  }
  return '';
}

function buildSearchHitCard(colors: MiuixCanvasColorScheme, hit: SearchHit, source: string,
  current: boolean, onTap: () => void): MiuixSceneNode {
  const children: MiuixSceneNode[] = [
    MiuixText({
      text: source.length > 0 ? hit.heading + ' · ' + source : hit.heading,
      fontSize: MiuixTypography.footnote1.size,
      fontWeight: 400,
      color: current ? colors.primary : colors.onSurfaceVariantSummary,
      lineHeight: 20,
      maxLines: 1
    }),
    MiuixText({
      text: richPlainText(hit.stem),
      fontSize: MiuixTypography.body1.size,
      fontWeight: 400,
      color: colors.onSurface,
      lineHeight: 22.4,
      maxLines: 2
    })
  ];
  if (hit.detail.length > 0) {
    children.push(MiuixText({
      text: richPlainText(hit.detail),
      fontSize: MiuixTypography.body2.size,
      fontWeight: 400,
      color: colors.onSurfaceVariantSummary,
      lineHeight: 20,
      maxLines: 1
    }));
  }
  return MiuixCard({
    colors: colors,
    height: SEARCH_ROW_HEIGHT,
    paddingTop: 10,
    paddingBottom: 10,
    paddingLeft: 14,
    paddingRight: 14,
    gap: 4,
    clip: true,
    onTap: onTap,
    children: children
  });
}

function buildSearchList(viewport: MiuixViewport, colors: MiuixCanvasColorScheme,
  state: MiuixLibraryLabState, callbacks: MiuixLibraryLabCallbacks): MiuixSceneNode {
  if (state.hits.length === 0) {
    const message = state.hitsLoading ? '正在搜索…' : '没有找到相关题目';
    return MiuixColumn({
      paddingLeft: MiuixSpacing.pageHorizontal,
      paddingRight: MiuixSpacing.pageHorizontal,
      paddingTop: SEARCH_TOP_PADDING,
      paddingBottom: SEARCH_BOTTOM_PADDING,
      gap: 0,
      children: [
        MiuixCard({
          colors: colors,
          paddingTop: 20,
          paddingBottom: 20,
          paddingLeft: 16,
          paddingRight: 16,
          gap: 0,
          children: [
            MiuixText({
              text: message,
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
  const visibleHeight = Math.max(0, viewport.height - LIBRARY_SCROLL_TOP);
  const shifted = Math.max(0, state.scrollOffset - SEARCH_TOP_PADDING);
  const firstVisible = Math.floor(shifted / SEARCH_ROW_STEP);
  const lastVisible = Math.ceil((shifted + visibleHeight) / SEARCH_ROW_STEP);
  const first = Math.max(0, firstVisible - SEARCH_OVERSCAN);
  const last = Math.min(state.hits.length, lastVisible + SEARCH_OVERSCAN + 1);
  const children: MiuixSceneNode[] = [];
  if (first > 0) {
    children.push(MiuixSpacer({ height: first * SEARCH_ROW_STEP }));
  }
  for (let k = first; k < last; k++) {
    const hit = state.hits[k];
    const source = sourceNameOf(state.banks, hit.bankId);
    const current = hit.id === state.currentItemId;
    const tap = (): void => {
      callbacks.onOpenHit(hit);
    };
    children.push(MiuixColumn({
      height: SEARCH_ROW_STEP,
      gap: 0,
      children: [
        buildSearchHitCard(colors, hit, source, current, tap),
        MiuixSpacer({ height: SEARCH_ROW_GAP })
      ]
    }));
  }
  if (last < state.hits.length) {
    children.push(MiuixSpacer({ height: (state.hits.length - last) * SEARCH_ROW_STEP }));
  }
  if (!state.hitsDone || state.hitsLoading) {
    const label = state.hitsLoading ? '正在加载…' : '加载更多';
    children.push(MiuixColumn({
      paddingTop: 8,
      gap: 0,
      children: [
        MiuixCard({
          colors: colors,
          height: 48,
          paddingTop: 12,
          paddingBottom: 12,
          paddingLeft: 16,
          paddingRight: 16,
          onTap: state.hitsLoading ? null : callbacks.onLoadMoreHits,
          children: [
            MiuixText({
              text: label,
              fontSize: MiuixTypography.body1.size,
              fontWeight: 500,
              color: state.hitsLoading ? colors.onSurfaceVariantSummary : colors.primary,
              lineHeight: 22.4,
              maxLines: 1,
              textAlign: 1,
              flexGrow: 1
            })
          ]
        })
      ]
    }));
  }
  return MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    paddingTop: SEARCH_TOP_PADDING,
    paddingBottom: SEARCH_BOTTOM_PADDING,
    gap: 0,
    children: children
  });
}

function buildBankRows(colors: MiuixCanvasColorScheme, state: MiuixLibraryLabState,
  callbacks: MiuixLibraryLabCallbacks): MiuixSceneNode[] {
  const rows: MiuixSceneNode[] = [];
  for (let i = 0; i < state.banks.length; i++) {
    const bank = state.banks[i];
    if (bank.isList || !matchesQuery(bank.name, state.query)) {
      continue;
    }
    const active = state.selectedId === bank.id;
    rows.push(buildBankCard(colors, bank, active, false, callbacks));
  }
  if (rows.length === 0) {
    let empty = '还没有题库';
    if (!state.loaded) {
      empty = '正在加载题库…';
    } else if (state.loadError.length > 0) {
      empty = '题库加载失败：' + state.loadError;
    } else if (state.query.trim().length > 0) {
      empty = '没找到相关题库';
    } else {
      empty = '还没有题库，点击右下角 + 导入 JSON';
    }
    rows.push(MiuixCard({
      colors: colors,
      paddingTop: 20,
      paddingBottom: 20,
      paddingLeft: 16,
      paddingRight: 16,
      gap: 0,
      children: [
        MiuixText({
          text: empty,
          fontSize: MiuixTypography.body1.size,
          fontWeight: 400,
          color: colors.onSurfaceVariantSummary,
          lineHeight: 22.4,
          maxLines: 3
        })
      ]
    }));
  }
  return rows;
}

function buildListRows(colors: MiuixCanvasColorScheme, state: MiuixLibraryLabState,
  callbacks: MiuixLibraryLabCallbacks): MiuixSceneNode[] {
  const rows: MiuixSceneNode[] = [];
  let visibleCount = 0;
  for (let i = 0; i < state.banks.length; i++) {
    const list = state.banks[i];
    if (!list.isList || !matchesQuery(list.name, state.query)) {
      continue;
    }
    visibleCount++;
    const active = state.selectedId === list.id;
    rows.push(buildBankCard(colors, list, active, true, callbacks));
  }
  const header: MiuixSceneNode = MiuixRow({
    paddingLeft: 4,
    paddingTop: 2,
    paddingBottom: 2,
    children: [
      MiuixText({
        text: visibleCount.toString() + ' 个题单',
        fontSize: MiuixTypography.footnote1.size,
        fontWeight: 400,
        color: colors.onSurfaceVariantSummary,
        lineHeight: 20,
        maxLines: 1
      })
    ]
  });
  const result: MiuixSceneNode[] = [header];
  for (let i = 0; i < rows.length; i++) {
    result.push(rows[i]);
  }
  if (rows.length === 0) {
    result.push(MiuixCard({
      colors: colors,
      paddingTop: 20,
      paddingBottom: 20,
      paddingLeft: 16,
      paddingRight: 16,
      gap: 0,
      children: [
        MiuixText({
          text: !state.loaded ? '正在加载题单…' : state.loadError.length > 0 ? '题单加载失败' :
            state.query.trim().length > 0 ? '没找到相关收藏' : '还没有题单，点击右下角 + 新建题单',
          fontSize: MiuixTypography.body1.size,
          fontWeight: 400,
          color: colors.onSurfaceVariantSummary,
          lineHeight: 22.4,
          maxLines: 3
        })
      ]
    }));
  }
  return result;
}

export function buildMiuixLibraryLabScene(viewport: MiuixViewport, state: MiuixLibraryLabState,
  callbacks: MiuixLibraryLabCallbacks): MiuixSceneNode {
  const colors = viewport.dark ? MiuixCanvasColorsDark : MiuixCanvasColorsLight;
  let listContent: MiuixSceneNode;
  if (state.query.trim().length > 0) {
    // 搜索时显示真实 model.search 命中，不再用题库/题单名称过滤。
    listContent = buildSearchList(viewport, colors, state, callbacks);
  } else {
    const rows = state.tab === 0 ? buildBankRows(colors, state, callbacks) : buildListRows(colors, state, callbacks);
    listContent = MiuixColumn({
      paddingLeft: MiuixSpacing.pageHorizontal,
      paddingRight: MiuixSpacing.pageHorizontal,
      paddingTop: 8,
      // 给底部玻璃手机栏留出滚动空间。
      paddingBottom: 96,
      gap: MiuixSpacing.listRowGap,
      children: rows
    });
  }
  const scroll = MiuixScroll({
    content: listContent,
    scrollOffset: state.scrollOffset,
    onScroll: callbacks.onScroll,
    onScrollEnd: callbacks.onScrollEnd
  });
  const searchArea = MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    paddingTop: 12,
    paddingBottom: 8,
    gap: 0,
    children: [
      MiuixSearchField({
        colors: colors,
        id: 'miuix-library-search',
        value: state.query,
        placeholder: '搜索题库或题单',
        focused: state.searchFocused,
        onChange: callbacks.onQueryChange,
        onFocus: callbacks.onSearchFocus,
        onBlur: callbacks.onSearchBlur
      })
    ]
  });
  const tabArea = MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    paddingTop: 4,
    paddingBottom: 8,
    gap: 0,
    children: [
      MiuixGlassSegmentedTabs({
        colors: colors,
        tabs: ['题库', '收藏'],
        selected: state.tab,
        height: 46,
        // 顶部标签背后是静态页面底色；标签切换只改选中前景，不重建玻璃底。
        cacheKey: 'miuix-library-segmented-tabs',
        onSelect: callbacks.onTabChange
      })
    ]
  });
  const barKey = 'library-lab-bar|' + state.barRevision.toString();
  const navItems: MiuixNavItemSpec[] = [
    { label: '学习', glyph: MiuixGlyph.Read },
    { label: '题库', glyph: MiuixGlyph.Book }
  ];
  const actionContent = MiuixRow({
    height: 56,
    alignItems: 1,
    gap: 0,
    children: [
      MiuixIconButton({
        glyph: MiuixGlyph.Plus,
        buttonSize: 56,
        iconSize: 28,
        color: colors.primary,
        onTap: state.tab === 0 ? callbacks.onActionImport : callbacks.onActionNewList
      })
    ]
  });
  const bottomBar = MiuixPhoneBar({
    colors: colors,
    items: navItems,
    selectedPage: 1,
    onSelectPage: callbacks.onSelectPage,
    actionContent: actionContent,
    actionWidth: 56,
    cacheKey: barKey,
    debugLog: true
  });
  const page = MiuixColumn({
    gap: 0,
    children: [searchArea, tabArea, scroll]
  });
  const pageKey = 'library-lab|' + state.dataRevision.toString() + '|' + state.tab.toString() + '|' +
    state.query + '|' + state.selectedId + '|' + state.scrollOffset.toFixed(1) + '|f:' +
    (state.searchFocused ? '1' : '0');
  let overlay: MiuixSceneNode | undefined = undefined;
  if (state.menuId.length > 0) {
    const items: MiuixMenuItemSpec[] = [
      {
        label: '重命名',
        glyph: MiuixGlyph.Rename,
        onTap: (): void => {
          callbacks.onMenuRename(state.menuId);
        }
      },
      {
        label: '移除',
        glyph: MiuixGlyph.Trash,
        destructive: true,
        onTap: (): void => {
          callbacks.onMenuRemove(state.menuId);
        }
      }
    ];
    overlay = MiuixMenu({
      colors: colors,
      items: items,
      anchorX: state.menuX,
      anchorY: state.menuY,
      onDismiss: callbacks.onMenuDismiss,
      cacheKey: pageKey,
      debugLog: true
    });
  } else if (state.dialogMode > 0) {
    const isImport = state.dialogMode === 1;
    const isNewList = state.dialogMode === 2;
    const isRename = state.dialogMode === 3;
    const isRemove = state.dialogMode === 4;
    const isList = state.dialogBankIsList;
    let title = '导入题库';
    let summary = '';
    let placeholder = '题库名称，留空自动命名';
    let confirmLabel = '导入';
    let confirmEnabled = true;
    if (isNewList) {
      title = '新建题单';
      placeholder = '题单名称';
      confirmLabel = '创建';
      confirmEnabled = state.dialogName.trim().length > 0;
    } else if (isRename) {
      title = isList ? '重命名题单' : '重命名题库';
      placeholder = isList ? '题单名称' : '题库名称';
      confirmLabel = '保存';
      confirmEnabled = state.dialogName.trim().length > 0;
    } else if (isRemove) {
      title = '移除「' + state.dialogBankName + '」？';
      summary = '将移除此' + (isList ? '题单' : '题库') +
        '和它的学习记录。其他题库或题单中的相同题目会保留。';
      confirmLabel = '移除';
      confirmEnabled = true;
    }
    let body: MiuixSceneNode;
    if (isRemove) {
      body = MiuixColumn({
        gap: 0,
        children: [
          MiuixDialogButtons({
            colors: colors,
            confirmLabel: confirmLabel,
            role: MiuixButtonRole.Destructive,
            confirmEnabled: true,
            cancelLabel: '取消',
            onCancel: callbacks.onDialogCancel,
            onConfirm: callbacks.onDialogConfirm
          })
        ]
      });
    } else {
      body = MiuixColumn({
        gap: 16,
        children: [
          MiuixTextField({
            colors: colors,
            id: 'miuix-library-dialog-name',
            value: state.dialogName,
            placeholder: placeholder,
            focused: state.dialogFocused,
            onChange: callbacks.onDialogNameChange,
            onFocus: callbacks.onDialogFocus,
            onBlur: callbacks.onDialogBlur
          }),
          MiuixDialogButtons({
            colors: colors,
            confirmLabel: confirmLabel,
            role: MiuixButtonRole.Primary,
            confirmEnabled: confirmEnabled,
            cancelLabel: '取消',
            onCancel: callbacks.onDialogCancel,
            onConfirm: callbacks.onDialogConfirm
          })
        ]
      });
    }
    overlay = MiuixDialog({
      colors: colors,
      title: title,
      summary: summary,
      children: [body],
      onDismiss: callbacks.onDialogCancel,
      cacheKey: pageKey,
      debugLog: true
    });
  }
  return MiuixScaffold({
    background: colors.surface,
    content: page,
    bottomBar: bottomBar,
    overlay: overlay
  });
}
