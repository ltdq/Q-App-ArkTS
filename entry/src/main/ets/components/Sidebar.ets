import { MiuixAppTokens, MiuixShape, MiuixSpacing } from '../miuix/MiuixTokens';
import { MiuixSearchField } from '../miuix/MiuixTextField';
import { MiuixSidePanel } from '../miuix/MiuixSidePanel';
import { clampNumber, lerpNumber } from '../miuix/MiuixTheme';
import { Bank, SearchHit, Study } from '../model/Models';
import { LIBRARY_MODE_SIDEBAR, LibraryList } from './LibraryList';
import { RectVp } from '../util/Geometry';

// 平板左侧题库面板：搜索框固定顶部，下面题库/收藏两个可折叠分组（+ 导入 / 创建题单）。
@Component
export struct Sidebar {
  @Prop study: Study | null = null;
  @Prop banks: Bank[] = [];
  @Prop query: string = '';
  @Prop hits: SearchHit[] = [];
  @Prop hitsDone: boolean = true;
  @Prop expanded: boolean = true;
  @Prop progress: number = 1;
  @Prop panelWidth: number = MiuixAppTokens.sidePanelCollapsedSize;
  @Prop contentWidth: number = 0;
  @Prop panelHeight: number = 0;
  @Prop banksOpen: boolean = true;
  @Prop favsOpen: boolean = true;
  onTogglePanel: () => void = () => {
  };
  onQueryChange: (value: string) => void = () => {
  };
  onClearQuery: () => void = () => {
  };
  onToggleBanks: () => void = () => {
  };
  onToggleFavs: () => void = () => {
  };
  onImport: () => void = () => {
  };
  onCreate: () => void = () => {
  };
  onSelectBank: (bank: Bank, rect: RectVp, nameRect: RectVp) => void = () => {
  };
  onManageBank: (bank: Bank, pressX: number, rowTop: number, rowBottom: number) => void = () => {
  };
  onOpenHit: (hit: SearchHit, rect: RectVp) => void = () => {
  };
  onReachEnd: () => void = () => {
  };

  private cornerRadius(): number {
    return lerpNumber(MiuixShape.navigationRailCollapsed, MiuixAppTokens.sidePanelCorner, clampNumber(this.progress, 0, 1));
  }

  private contentOpacity(): number {
    return clampNumber((this.progress - 0.48) / 0.52, 0, 1);
  }

  build() {
    MiuixSidePanel({
      panelWidth: this.panelWidth,
      contentWidth: this.contentWidth,
      panelHeight: this.panelHeight,
      panelRadius: this.cornerRadius(),
      progress: this.progress,
      expanded: this.expanded,
      toggleLabel: this.expanded ? '收起侧栏' : '打开题库',
      contentOpacity: this.contentOpacity(),
      nodeId: 'tabletPanel',
      onToggle: () => {
        this.onTogglePanel();
      }
    }) {
      Column() {
        Row() {
          MiuixSearchField({
            value: this.query,
            nodeId: 'librarySearch',
            onChange: (value: string) => {
              this.onQueryChange(value);
            },
            onClear: () => {
              this.onClearQuery();
            }
          })
        }
        .width('100%')
        .padding({ left: MiuixSpacing.panelInset, right: MiuixSpacing.panelInset })
        Column() {
          LibraryList({
            mode: LIBRARY_MODE_SIDEBAR,
            study: this.study,
            banks: this.banks,
            query: this.query,
            hits: this.hits,
            hitsDone: this.hitsDone,
            banksOpen: this.banksOpen,
            favsOpen: this.favsOpen,
            onSelectBank: (bank: Bank, rect: RectVp, nameRect: RectVp) => {
              this.onSelectBank(bank, rect, nameRect);
            },
            onManageBank: (bank: Bank, pressX: number, rowTop: number, rowBottom: number) => {
              this.onManageBank(bank, pressX, rowTop, rowBottom);
            },
            onOpenHit: (hit: SearchHit, rect: RectVp) => {
              this.onOpenHit(hit, rect);
            },
            onReachEnd: () => {
              this.onReachEnd();
            },
            onToggleBanks: () => {
              this.onToggleBanks();
            },
            onToggleFavs: () => {
              this.onToggleFavs();
            },
            onImport: () => {
              this.onImport();
            },
            onCreate: () => {
              this.onCreate();
            }
          })
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .padding({ top: MiuixAppTokens.sidePanelContentTop })
    }
  }
}
