import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { releaseStudyModel } from '../state/QnaStore';

const DOMAIN: number = 0x0000;
const TAG: string = 'QnaAbility';
const TRANSPARENT_COLOR: string = '#00000000';
const LIGHT_CONTENT_COLOR: string = '#FF000000';
const DARK_CONTENT_COLOR: string = '#FFFFFFFF';

export default class EntryAbility extends UIAbility {
  private mainWindow: window.Window | null = null;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability onDestroy');
    releaseStudyModel();
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'loadContent succeeded');
      this.enableEdgeToEdge(windowStage);
    });
  }

  onConfigurationUpdate(newConfig: Configuration): void {
    const mainWindow = this.mainWindow;
    if (mainWindow !== null) {
      this.applySystemBars(mainWindow, newConfig.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    }
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'WindowStage destroyed');
    this.mainWindow = null;
  }

  onForeground(): void {
  }

  onBackground(): void {
  }

  // 沉浸式：窗口布局扩展到状态栏与底部手势指示条下方；系统栏透明，页面背景铺满全屏。
  // ArkUI 仍会为页面内容保留安全区避让（状态栏/手势条不遮挡内容），深色模式同步切换状态栏图标颜色。
  private enableEdgeToEdge(windowStage: window.WindowStage): void {
    try {
      const mainWindow = windowStage.getMainWindowSync();
      this.mainWindow = mainWindow;
      mainWindow.setWindowLayoutFullScreen(true).catch((error: Error) => {
        hilog.error(DOMAIN, TAG, 'setWindowLayoutFullScreen failed: %{public}s', JSON.stringify(error));
      });
      this.applySystemBars(mainWindow, this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'enableEdgeToEdge failed: %{public}s', JSON.stringify(error));
    }
  }

  private applySystemBars(mainWindow: window.Window, dark: boolean): void {
    const contentColor = dark ? DARK_CONTENT_COLOR : LIGHT_CONTENT_COLOR;
    const props: window.SystemBarProperties = {
      statusBarColor: TRANSPARENT_COLOR,
      navigationBarColor: TRANSPARENT_COLOR,
      statusBarContentColor: contentColor,
      navigationBarContentColor: contentColor
    };
    mainWindow.setWindowSystemBarProperties(props).catch((error: Error) => {
      hilog.error(DOMAIN, TAG, 'setWindowSystemBarProperties failed: %{public}s', JSON.stringify(error));
    });
  }
}
