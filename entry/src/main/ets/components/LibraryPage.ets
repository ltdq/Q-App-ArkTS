import { MiuixColors, MiuixSpacing } from '../miuix/MiuixTokens';
import { MiuixSearchField } from '../miuix/MiuixTextField';
import { MiuixSegmentedTabs } from '../miuix/MiuixSegmentedTabs';
import { Bank, SearchHit, Study } from '../model/Models';
import { LIBRARY_MODE_PHONE_BANKS, LIBRARY_MODE_PHONE_FAVORITES, LibraryList } from './LibraryList';
import { RectVp } from '../util/Geometry';

// 手机题库/收藏页：搜索框 + 题库/收藏分段 + 列表。
@Component
export struct LibraryPage {
  @Prop study: Study | null = null;
  @Prop banks: Bank[] = [];
  @Prop tab: number = 0;
  @Prop query: string = '';
  @Prop hits: SearchHit[] = [];
  @Prop hitsDone: boolean = true;
  @Prop safeTop: number = 0;
  @Prop safeBottom: number = 0;
  @Prop safeLeft: number = 0;
  @Prop safeRight: number = 0;
  @Prop hideBankId: string = '';
  @Prop hideHitId: string = '';
  onQueryChange: (value: string) => void = () => {
  };
  onClearQuery: () => void = () => {
  };
  onTabChange: (index: number) => void = () => {
  };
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

  build() {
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
      .padding({ left: MiuixSpacing.pageHorizontal, right: MiuixSpacing.pageHorizontal })
      Row() {
        MiuixSegmentedTabs({
          tabs: ['题库', '收藏'],
          selected: this.tab,
          nodeId: 'librarySegment',
          onSelect: (index: number) => {
            this.onTabChange(index);
          }
        })
      }
      .width('100%')
      .padding({
        left: MiuixSpacing.pageHorizontal,
        right: MiuixSpacing.pageHorizontal,
        top: MiuixSpacing.cardGap,
        bottom: MiuixSpacing.cardGap
      })
      Column() {
        LibraryList({
          mode: this.tab === 0 ? LIBRARY_MODE_PHONE_BANKS : LIBRARY_MODE_PHONE_FAVORITES,
          study: this.study,
          banks: this.banks,
          query: this.query,
          hits: this.hits,
          hitsDone: this.hitsDone,
          extraBottom: this.safeBottom,
          hideBankId: this.hideBankId,
          hideHitId: this.hideHitId,
          onSelectBank: (bank: Bank, rect: RectVp, nameRect: RectVp) => {
            this.onSelectBank(bank, rect, nameRect);
          },
          onActiveRowRect: (bankId: string, rect: RectVp) => {
            this.onActiveRowRect(bankId, rect);
          },
          onManageBank: (bank: Bank, pressX: number, rowTop: number, rowBottom: number) => {
            this.onManageBank(bank, pressX, rowTop, rowBottom);
          },
          onOpenHit: (hit: SearchHit, rect: RectVp) => {
            this.onOpenHit(hit, rect);
          },
          onReachEnd: () => {
            this.onReachEnd();
          }
        })
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({
      top: MiuixSpacing.pageTop + this.safeTop,
      left: this.safeLeft,
      right: this.safeRight
    })
    .backgroundColor(MiuixColors.surface)
  }
}
