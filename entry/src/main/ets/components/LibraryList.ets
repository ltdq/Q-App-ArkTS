import { MiuixAppTokens, MiuixColors, MiuixSpacing, MiuixTypography } from '../miuix/MiuixTokens';
import { Bank, containsIgnoreCase, SearchHit, Study } from '../model/Models';
import { RectVp } from '../util/Geometry';
import { BankRow, LibraryHint, QuestionResultRow, SidebarSectionHeader } from './LibraryRows';

export const LIBRARY_MODE_PHONE_BANKS: number = 0;
export const LIBRARY_MODE_PHONE_FAVORITES: number = 1;
export const LIBRARY_MODE_SIDEBAR: number = 2;

// 题库/收藏列表主体：手机题库页（题库/收藏两个 tab）与平板侧栏共用。
@Component
export struct LibraryList {
  @Prop mode: number = LIBRARY_MODE_PHONE_BANKS;
  @Prop study: Study | null = null;
  @Prop banks: Bank[] = [];
  @Prop query: string = '';
  @Prop hits: SearchHit[] = [];
  @Prop hitsDone: boolean = true;
  @Prop banksOpen: boolean = true;
  @Prop favsOpen: boolean = true;
  @Prop extraBottom: number = 0;
  @Prop hideBankId: string = '';
  @Prop hideHitId: string = '';
  onSelectBank: (bank: Bank, rect: RectVp, nameRect: RectVp) => void = () => {
  };
  onActiveRowRect: (bankId: string, rect: RectVp) => void = () => {
  };
  onManageBank: (bank: Bank, pressX: number, rowTop: number, rowBottom: number) => void = () => {
  };
  onOpenHit: (hit: SearchHit, rect: RectVp) => void = () => {
  };
  onReachEnd: () => void = () => {
  };
  onToggleBanks: () => void = () => {
  };
  onToggleFavs: () => void = () => {
  };
  onImport: () => void = () => {
  };
  onCreate: () => void = () => {
  };

  private trimmedQuery(): string {
    return this.query.trim();
  }

  private filteredImported(): Bank[] {
    const q = this.trimmedQuery();
    const result: Bank[] = [];
    for (let i = 0; i < this.banks.length; i++) {
      const bank = this.banks[i];
      if (!bank.isList && (q.length === 0 || containsIgnoreCase(bank.name, q))) {
        result.push(bank);
      }
    }
    return result;
  }

  private filteredLists(): Bank[] {
    const q = this.trimmedQuery();
    const result: Bank[] = [];
    for (let i = 0; i < this.banks.length; i++) {
      const bank = this.banks[i];
      if (bank.isList && (q.length === 0 || containsIgnoreCase(bank.name, q))) {
        result.push(bank);
      }
    }
    return result;
  }

  private isPanel(): boolean {
    return this.mode === LIBRARY_MODE_SIDEBAR;
  }

  private bankBlockVisible(): boolean {
    if (this.mode === LIBRARY_MODE_PHONE_BANKS) {
      return true;
    }
    if (this.mode === LIBRARY_MODE_SIDEBAR) {
      return this.banksOpen && this.study !== null;
    }
    return false;
  }

  private favBlockVisible(): boolean {
    if (this.mode === LIBRARY_MODE_PHONE_FAVORITES) {
      return true;
    }
    if (this.mode === LIBRARY_MODE_SIDEBAR) {
      return this.favsOpen;
    }
    return false;
  }

  private bankHint(): string {
    if (this.trimmedQuery().length > 0 && this.hitsDone && this.filteredImported().length === 0 &&
      this.hits.length === 0) {
      return '没找到相关题库或题目';
    }
    return '';
  }

  private favHint(): string {
    if (this.trimmedQuery().length > 0 && this.filteredLists().length === 0) {
      return '没找到相关收藏';
    }
    return '';
  }

  private activeBankId(): string {
    return this.study === null ? '' : this.study.bank.id;
  }

  private currentItemId(): string {
    const study = this.study;
    if (study === null || study.items.length === 0) {
      return '';
    }
    return study.items[study.position].id;
  }

  private sourceName(bankId: string): string {
    for (let i = 0; i < this.banks.length; i++) {
      if (this.banks[i].id === bankId) {
        return this.banks[i].name;
      }
    }
    return '';
  }

  private bankKey(prefix: string, bank: Bank): string {
    return prefix + '-' + bank.id + '|' + bank.name + '|' + bank.size.toString() + '|' +
      (bank.id === this.activeBankId() ? '1' : '0') + '|' + (bank.isList ? 'L' : 'B') + '|' +
      (bank.id === this.hideBankId ? 'h' : 'v');
  }

  private horizontalPadding(): number {
    return this.isPanel() ? MiuixSpacing.panelInset : MiuixSpacing.pageHorizontal;
  }

  private bottomPadding(): number {
    if (this.isPanel()) {
      return MiuixSpacing.listRowGap;
    }
    return MiuixAppTokens.phoneActionHeight + MiuixSpacing.bottomBarVertical * 2 + MiuixSpacing.cardGap * 2 +
      this.extraBottom;
  }

  @Builder
  bankRowItem(bank: Bank) {
    BankRow({
      bank: bank,
      active: bank.id === this.activeBankId(),
      hideName: bank.id === this.hideBankId,
      onRowRect: (rect: RectVp) => {
      },
      onNameRect: (rect: RectVp) => {
        if (bank.id === this.activeBankId()) {
          this.onActiveRowRect(bank.id, rect);
        }
      },
      onSelect: (rect: RectVp, nameRect: RectVp) => {
        this.onSelectBank(bank, rect, nameRect);
      },
      onManage: (pressX: number, rowTop: number, rowBottom: number) => {
        this.onManageBank(bank, pressX, rowTop, rowBottom);
      }
    })
  }

  @Builder
  hitRowItem(hit: SearchHit) {
    QuestionResultRow({
      hit: hit,
      source: this.sourceName(hit.bankId),
      current: hit.id === this.currentItemId(),
      hideStem: hit.id === this.hideHitId,
      onTap: (rect: RectVp) => {
        this.onOpenHit(hit, rect);
      }
    })
  }

  build() {
    List({ space: MiuixSpacing.listRowGap }) {
      if (this.mode === LIBRARY_MODE_SIDEBAR) {
        ListItem() {
          SidebarSectionHeader({
            title: '题库',
            expanded: this.banksOpen,
            addLabel: '导入 JSON',
            onToggle: () => {
              this.onToggleBanks();
            },
            onAdd: () => {
              this.onImport();
            }
          })
        }
      }
      if (this.bankBlockVisible()) {
        ForEach(this.filteredImported(), (bank: Bank) => {
          ListItem() {
            this.bankRowItem(bank)
          }
        }, (bank: Bank) => this.bankKey('bank', bank))
        if (this.bankHint().length > 0) {
          ListItem() {
            LibraryHint({ message: this.bankHint() })
          }
        }
        ForEach(this.hits, (hit: SearchHit) => {
          ListItem() {
            this.hitRowItem(hit)
          }
        }, (hit: SearchHit) => 'hit-' + hit.id + '|' + hit.bankId + '|' + (hit.id === this.currentItemId() ? '1' : '0') +
          '|' + this.sourceName(hit.bankId) + '|' + hit.detail + '|' + (hit.id === this.hideHitId ? 'h' : 'v'))
      }
      if (this.mode === LIBRARY_MODE_PHONE_FAVORITES) {
        ListItem() {
          Text(this.filteredLists().length.toString() + ' 个题单')
            .width('100%')
            .fontSize(MiuixTypography.body2.size)
            .fontColor(MiuixColors.onSurfaceVariantSummary)
            .padding({ left: 24, bottom: 4 })
        }
      }
      if (this.mode === LIBRARY_MODE_SIDEBAR) {
        ListItem() {
          SidebarSectionHeader({
            title: '收藏',
            expanded: this.favsOpen,
            addLabel: '创建题单',
            onToggle: () => {
              this.onToggleFavs();
            },
            onAdd: () => {
              this.onCreate();
            }
          })
        }
      }
      if (this.favBlockVisible()) {
        if (this.favHint().length > 0) {
          ListItem() {
            LibraryHint({ message: this.favHint() })
          }
        }
        ForEach(this.filteredLists(), (bank: Bank) => {
          ListItem() {
            this.bankRowItem(bank)
          }
        }, (bank: Bank) => this.bankKey('list', bank))
      }
    }
    .width('100%')
    .height('100%')
    .padding({
      left: this.horizontalPadding(),
      right: this.horizontalPadding(),
      top: 4,
      bottom: this.bottomPadding()
    })
    .onReachEnd(() => {
      if (this.mode !== LIBRARY_MODE_PHONE_FAVORITES) {
        this.onReachEnd();
      }
    })
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .id(this.mode === LIBRARY_MODE_SIDEBAR ? 'panelList' : (this.mode === LIBRARY_MODE_PHONE_BANKS ? 'bankResults' : 'listResults'))
  }
}
