import { MiuixSceneNode, MiuixViewport } from '../miuix/canvas/MiuixCanvasCore';
import {
  MiuixCanvasColorScheme,
  MiuixCanvasColorsDark,
  MiuixCanvasColorsLight
} from '../miuix/canvas/MiuixCanvasColors';
import { MiuixScaffold } from '../miuix/canvas/MiuixScene';
import { MiuixColumn, MiuixRow, MiuixText } from '../miuix/canvas/MiuixNodes';
import {
  MiuixButtonRole,
  MiuixCard,
  MiuixIcon,
  MiuixIconButton,
  MiuixSearchField,
  MiuixTextField
} from '../miuix/canvas/MiuixComponents';
import { MiuixNavItemSpec, MiuixPhoneBar } from '../miuix/canvas/MiuixBars';
import { MiuixDialog, MiuixDialogButtons } from '../miuix/canvas/MiuixDialog';
import { MiuixMenu, MiuixMenuItemSpec } from '../miuix/canvas/MiuixMenu';
import { MiuixGlyph } from '../miuix/canvas/MiuixGlyphs';
import { MiuixScroll } from '../miuix/canvas/MiuixScroll';
import { Bank } from '../model/Models';
import { MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';

const DEMO_BANKS: Bank[] = [
  new Bank('bank-1', '计算机组成原理', 128, false),
  new Bank('bank-2', '操作系统', 86, false),
  new Bank('bank-3', '数据结构', 142, false),
  new Bank('bank-4', '计算机网络', 64, false),
  new Bank('bank-5', '数据库系统', 53, false),
  new Bank('bank-6', '软件工程', 47, false),
  new Bank('bank-7', '离散数学', 91, false),
  new Bank('bank-8', '编译原理', 38, false),
  new Bank('bank-9', '计算机体系结构', 75, false),
  new Bank('bank-10', '数字逻辑', 69, false),
  new Bank('bank-11', '计算机图形学', 34, false),
  new Bank('bank-12', '人工智能导论', 58, false),
  new Bank('bank-13', '信息安全', 45, false),
  new Bank('bank-14', '算法设计与分析', 72, false),
  new Bank('bank-15', '程序设计基础', 110, false)
];

const DEMO_LISTS: Bank[] = [
  new Bank('list-1', '期末冲刺题单', 42, true),
  new Bank('list-2', '错题回顾', 17, true),
  new Bank('list-3', '每日一练', 30, true),
  new Bank('list-4', '高频考点', 24, true),
  new Bank('list-5', '考前必刷', 56, true)
];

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
  onMenuSelect: (id: string) => void;
  onMenuDismiss: () => void;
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

function buildBankRows(colors: MiuixCanvasColorScheme, state: MiuixLibraryLabState,
  callbacks: MiuixLibraryLabCallbacks): MiuixSceneNode[] {
  const rows: MiuixSceneNode[] = [];
  for (let i = 0; i < DEMO_BANKS.length; i++) {
    const bank = DEMO_BANKS[i];
    if (!matchesQuery(bank.name, state.query)) {
      continue;
    }
    const active = state.tab === 0 && state.selectedId === bank.id;
    rows.push(buildBankCard(colors, bank, active, false, callbacks));
  }
  if (rows.length === 0) {
    rows.push(MiuixCard({
      colors: colors,
      paddingTop: 20,
      paddingBottom: 20,
      paddingLeft: 16,
      paddingRight: 16,
      gap: 0,
      children: [
        MiuixText({
          text: '没找到相关题库',
          fontSize: MiuixTypography.body1.size,
          fontWeight: 400,
          color: colors.onSurfaceVariantSummary,
          lineHeight: 22.4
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
  for (let i = 0; i < DEMO_LISTS.length; i++) {
    const list = DEMO_LISTS[i];
    if (!matchesQuery(list.name, state.query)) {
      continue;
    }
    visibleCount++;
    const active = state.tab === 1 && state.selectedId === list.id;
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
          text: state.query.trim().length > 0 ? '没找到相关收藏' : '还没有题单',
          fontSize: MiuixTypography.body1.size,
          fontWeight: 400,
          color: colors.onSurfaceVariantSummary,
          lineHeight: 22.4
        })
      ]
    }));
  }
  return result;
}

export function buildMiuixLibraryLabScene(viewport: MiuixViewport, state: MiuixLibraryLabState,
  callbacks: MiuixLibraryLabCallbacks): MiuixSceneNode {
  const colors = viewport.dark ? MiuixCanvasColorsDark : MiuixCanvasColorsLight;
  const rows = state.tab === 0 ? buildBankRows(colors, state, callbacks) : buildListRows(colors, state, callbacks);
  const listContent = MiuixColumn({
    paddingLeft: MiuixSpacing.pageHorizontal,
    paddingRight: MiuixSpacing.pageHorizontal,
    paddingTop: 8,
    // 给底部玻璃手机栏留出滚动空间。
    paddingBottom: 96,
    gap: MiuixSpacing.listRowGap,
    children: rows
  });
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
  const barKey = 'library-lab-bar|' + state.barRevision.toString();
  const navItems: MiuixNavItemSpec[] = [
    { label: '题库', glyph: MiuixGlyph.Book },
    { label: '收藏', glyph: MiuixGlyph.Bookmark }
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
    selectedPage: state.tab,
    onSelectPage: callbacks.onTabChange,
    actionContent: actionContent,
    actionWidth: 56,
    cacheKey: barKey,
    debugLog: true
  });
  const page = MiuixColumn({
    gap: 0,
    children: [searchArea, scroll]
  });
  const pageKey = 'library-lab|' + state.tab.toString() + '|' + state.query + '|' +
    state.selectedId + '|' + state.scrollOffset.toFixed(1);
  let overlay: MiuixSceneNode | undefined = undefined;
  if (state.menuId.length > 0) {
    const items: MiuixMenuItemSpec[] = [
      {
        label: '设为当前',
        glyph: MiuixGlyph.Check,
        onTap: (): void => {
          callbacks.onMenuSelect(state.menuId);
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
    const body = MiuixColumn({
      gap: 16,
      children: [
        MiuixTextField({
          colors: colors,
          id: 'miuix-library-dialog-name',
          value: state.dialogName,
          placeholder: isImport ? '题库名称，留空自动命名' : '题单名称',
          focused: state.dialogFocused,
          onChange: callbacks.onDialogNameChange,
          onFocus: callbacks.onDialogFocus,
          onBlur: callbacks.onDialogBlur
        }),
        MiuixDialogButtons({
          colors: colors,
          confirmLabel: isImport ? '导入' : '创建',
          role: MiuixButtonRole.Primary,
          confirmEnabled: isImport || state.dialogName.trim().length > 0,
          cancelLabel: '取消',
          onCancel: callbacks.onDialogCancel,
          onConfirm: callbacks.onDialogConfirm
        })
      ]
    });
    overlay = MiuixDialog({
      colors: colors,
      title: isImport ? '导入题库' : '新建题单',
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
