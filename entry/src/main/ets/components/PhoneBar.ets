import { MiuixAppTokens, MiuixColors, MiuixSizes, MiuixSpacing } from '../miuix/MiuixTokens';
import { MiuixActionCapsule, MiuixIconButton } from '../miuix/MiuixBasic';
import { MiuixIconName } from '../miuix/MiuixIcons';
import { MiuixNavItem, MiuixNavigationBar } from '../miuix/MiuixNavigationBar';
import { clampNumber } from '../miuix/MiuixTheme';
import { Study } from '../model/Models';
import { LessonActions } from './LessonActions';

// 手机底栏：左侧导航胶囊（学习/题库）+ 右侧操作胶囊（学习工具栏 ↔ 圆形 +，随页面形变）。
@Component
export struct PhoneBar {
  @Prop page: number = 0;
  @Prop inFavorites: boolean = false;
  @Prop study: Study | null = null;
  @Prop barInnerWidth: number = 0;
  onSelectPage: (index: number) => void = () => {
  };
  onAdd: () => void = () => {
  };
  onPrev: () => void = () => {
  };
  onToggleExplain: () => void = () => {
  };
  onNext: () => void = () => {
  };
  private navItems: MiuixNavItem[] = [
    new MiuixNavItem('学习', MiuixIconName.Read),
    new MiuixNavItem('题库', MiuixIconName.Book)
  ];

  private controlsWidth(): number {
    return clampNumber(this.barInnerWidth - MiuixAppTokens.phoneControlsWidthOffset,
      MiuixAppTokens.phoneControlsMinWidth, MiuixAppTokens.phoneControlsMaxWidth);
  }

  private actionWidth(): number {
    return this.page === 0 ? this.controlsWidth() : MiuixAppTokens.phoneActionHeight;
  }

  private addLabel(): string {
    return this.inFavorites ? '创建题单' : '导入 JSON';
  }

  build() {
    Row({ space: MiuixSpacing.cardGap }) {
      Row() {
        MiuixNavigationBar({
          items: this.navItems,
          selected: this.page,
          nodeId: 'phoneNavigation',
          onSelect: (index: number) => {
            this.onSelectPage(index);
          }
        })
      }
      .layoutWeight(1)
      MiuixActionCapsule({
        capsuleWidth: this.actionWidth(),
        capsuleHeight: MiuixAppTokens.phoneActionHeight,
        nodeId: 'phoneActions'
      }) {
        if (this.page === 0) {
          LessonActions({
            study: this.study,
            compact: true,
            active: true,
            onPrev: () => {
              this.onPrev();
            },
            onToggleExplain: () => {
              this.onToggleExplain();
            },
            onNext: () => {
              this.onNext();
            }
          })
        } else {
          MiuixIconButton({
            icon: MiuixIconName.Plus,
            label: this.addLabel(),
            buttonSize: MiuixAppTokens.phoneActionHeight,
            iconSize: MiuixSizes.navigationBarIcon + 3,
            glass: false,
            color: MiuixColors.primary,
            nodeId: 'phoneAdd',
            onTap: () => {
              this.onAdd();
            }
          })
        }
      }
    }
    .width(this.barInnerWidth)
    .height(MiuixAppTokens.phoneNavigationHeight)
    .alignItems(VerticalAlign.Center)
  }
}
