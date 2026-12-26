import { MiuixColors } from '../miuix/MiuixTokens';
import { MiuixDivider } from '../miuix/MiuixBasic';
import { MiuixMenuItem } from '../miuix/MiuixOverlay';
import { MiuixIconName } from '../miuix/MiuixIcons';
import { Bank } from '../model/Models';

// 收藏菜单浮层：已有题单（可展开，勾选当前题的归属）/ 新建题单。
@Component
export struct BookmarkMenuContent {
  @Prop lists: Bank[] = [];
  @Prop currentListIds: string[] = [];
  @Prop listsOpen: boolean = false;
  onToggleLists: () => void = () => {
  };
  onToggleList: (listId: string) => void = () => {
  };
  onNewList: () => void = () => {
  };

  private isInList(listId: string): boolean {
    return this.currentListIds.indexOf(listId) >= 0;
  }

  build() {
    Column() {
      MiuixMenuItem({
        label: '已有题单',
        showIcon: false,
        showChevron: true,
        chevronExpanded: this.listsOpen,
        isEnabled: this.lists.length > 0,
        nodeId: 'bookmarkExisting',
        onTap: () => {
          if (this.lists.length > 0) {
            this.onToggleLists();
          }
        }
      })
      if (this.listsOpen && this.lists.length > 0) {
        ForEach(this.lists, (bank: Bank) => {
          MiuixMenuItem({
            label: bank.name,
            showIcon: false,
            showCheck: true,
            selected: this.isInList(bank.id),
            fontWeight: this.isInList(bank.id) ? FontWeight.Medium : FontWeight.Normal,
            nodeId: 'bookmarkList_' + bank.id,
            onTap: () => {
              this.onToggleList(bank.id);
            }
          })
        }, (bank: Bank) => bank.id + ':' + this.isInList(bank.id).toString() + ':' + bank.name)
      }
      Row() {
        MiuixDivider({ insetStart: 12, insetEnd: 12 })
      }
      .width('100%')
      .padding({ top: 4, bottom: 4 })
      MiuixMenuItem({
        label: '新建题单',
        showIcon: false,
        nodeId: 'bookmarkNewList',
        onTap: () => {
          this.onNewList();
        }
      })
    }
    .width('100%')
  }
}

// 题库/题单管理菜单：重命名 / 导出（空项禁用）/ 移除（危险色）。
@Component
export struct BankMenuContent {
  @Prop bankName: string = '';
  @Prop isList: boolean = false;
  @Prop bankSize: number = 0;
  onRename: () => void = () => {
  };
  onExport: () => void = () => {
  };
  onRemove: () => void = () => {
  };

  private kind(): string {
    return this.isList ? '题单' : '题库';
  }

  private exportLabel(): string {
    return '导出' + this.kind();
  }

  private removeLabel(): string {
    return '移除' + this.kind();
  }

  build() {
    Column() {
      MiuixMenuItem({
        label: '重命名',
        showIcon: true,
        icon: MiuixIconName.Rename,
        fontWeight: FontWeight.Medium,
        nodeId: 'bankMenuRename',
        onTap: () => {
          this.onRename();
        }
      })
      MiuixMenuItem({
        label: this.exportLabel(),
        showIcon: true,
        icon: MiuixIconName.Download,
        isEnabled: this.bankSize > 0,
        fontWeight: FontWeight.Medium,
        nodeId: 'bankMenuExport',
        onTap: () => {
          if (this.bankSize > 0) {
            this.onExport();
          }
        }
      })
      MiuixMenuItem({
        label: this.removeLabel(),
        showIcon: true,
        icon: MiuixIconName.Trash,
        color: MiuixColors.error,
        fontWeight: FontWeight.Medium,
        nodeId: 'bankMenuRemove',
        onTap: () => {
          this.onRemove();
        }
      })
    }
    .width('100%')
  }
}
