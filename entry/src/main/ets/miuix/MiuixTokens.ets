// 由 scripts/generate-miuix-tokens.mjs 从 design/miuix-tokens.json 生成，请勿手改。
// 修改设计 token 后运行：node scripts/generate-miuix-tokens.mjs

export const MIUIX_TOKENS_UPSTREAM: string = 'https://github.com/compose-miuix-ui/miuix@07186eb17090a5a4f8e49c4819cf0a4fd5039466';

export interface MiuixColorScheme {
  primary: Resource;
  onPrimary: Resource;
  primaryVariant: Resource;
  onPrimaryVariant: Resource;
  error: Resource;
  onError: Resource;
  errorContainer: Resource;
  onErrorContainer: Resource;
  disabledPrimary: Resource;
  disabledOnPrimary: Resource;
  disabledPrimaryButton: Resource;
  disabledOnPrimaryButton: Resource;
  disabledPrimarySlider: Resource;
  primaryContainer: Resource;
  onPrimaryContainer: Resource;
  secondary: Resource;
  onSecondary: Resource;
  secondaryVariant: Resource;
  onSecondaryVariant: Resource;
  disabledSecondary: Resource;
  disabledOnSecondary: Resource;
  disabledSecondaryVariant: Resource;
  disabledOnSecondaryVariant: Resource;
  secondaryContainer: Resource;
  onSecondaryContainer: Resource;
  secondaryContainerVariant: Resource;
  onSecondaryContainerVariant: Resource;
  tertiaryContainer: Resource;
  onTertiaryContainer: Resource;
  tertiaryContainerVariant: Resource;
  background: Resource;
  onBackground: Resource;
  onBackgroundVariant: Resource;
  surface: Resource;
  onSurface: Resource;
  surfaceVariant: Resource;
  onSurfaceSecondary: Resource;
  onSurfaceVariantSummary: Resource;
  onSurfaceVariantActions: Resource;
  disabledOnSurface: Resource;
  surfaceContainer: Resource;
  onSurfaceContainer: Resource;
  onSurfaceContainerVariant: Resource;
  surfaceContainerHigh: Resource;
  onSurfaceContainerHigh: Resource;
  surfaceContainerHighest: Resource;
  onSurfaceContainerHighest: Resource;
  outline: Resource;
  dividerLine: Resource;
  windowDimming: Resource;
  sliderKeyPoint: Resource;
  sliderKeyPointForeground: Resource;
  sliderBackground: Resource;
  cardFill: Resource;
  sheetFill: Resource;
  dialogFill: Resource;
  barFill: Resource;
  searchFieldFill: Resource;
  segmentedTrackFill: Resource;
  segmentedIndicatorFill: Resource;
  navigationIndicatorFill: Resource;
  scrim: Resource;
  glassStroke: Resource;
  glassHighlight: Resource;
  press: Resource;
}

// 颜色资源来自 resources/base 与 resources/dark 的 miuix_color.json，自动跟随系统深浅色。
export const MiuixColors: MiuixColorScheme = {
  primary: $r('app.color.miuix_primary'),
  onPrimary: $r('app.color.miuix_on_primary'),
  primaryVariant: $r('app.color.miuix_primary_variant'),
  onPrimaryVariant: $r('app.color.miuix_on_primary_variant'),
  error: $r('app.color.miuix_error'),
  onError: $r('app.color.miuix_on_error'),
  errorContainer: $r('app.color.miuix_error_container'),
  onErrorContainer: $r('app.color.miuix_on_error_container'),
  disabledPrimary: $r('app.color.miuix_disabled_primary'),
  disabledOnPrimary: $r('app.color.miuix_disabled_on_primary'),
  disabledPrimaryButton: $r('app.color.miuix_disabled_primary_button'),
  disabledOnPrimaryButton: $r('app.color.miuix_disabled_on_primary_button'),
  disabledPrimarySlider: $r('app.color.miuix_disabled_primary_slider'),
  primaryContainer: $r('app.color.miuix_primary_container'),
  onPrimaryContainer: $r('app.color.miuix_on_primary_container'),
  secondary: $r('app.color.miuix_secondary'),
  onSecondary: $r('app.color.miuix_on_secondary'),
  secondaryVariant: $r('app.color.miuix_secondary_variant'),
  onSecondaryVariant: $r('app.color.miuix_on_secondary_variant'),
  disabledSecondary: $r('app.color.miuix_disabled_secondary'),
  disabledOnSecondary: $r('app.color.miuix_disabled_on_secondary'),
  disabledSecondaryVariant: $r('app.color.miuix_disabled_secondary_variant'),
  disabledOnSecondaryVariant: $r('app.color.miuix_disabled_on_secondary_variant'),
  secondaryContainer: $r('app.color.miuix_secondary_container'),
  onSecondaryContainer: $r('app.color.miuix_on_secondary_container'),
  secondaryContainerVariant: $r('app.color.miuix_secondary_container_variant'),
  onSecondaryContainerVariant: $r('app.color.miuix_on_secondary_container_variant'),
  tertiaryContainer: $r('app.color.miuix_tertiary_container'),
  onTertiaryContainer: $r('app.color.miuix_on_tertiary_container'),
  tertiaryContainerVariant: $r('app.color.miuix_tertiary_container_variant'),
  background: $r('app.color.miuix_background'),
  onBackground: $r('app.color.miuix_on_background'),
  onBackgroundVariant: $r('app.color.miuix_on_background_variant'),
  surface: $r('app.color.miuix_surface'),
  onSurface: $r('app.color.miuix_on_surface'),
  surfaceVariant: $r('app.color.miuix_surface_variant'),
  onSurfaceSecondary: $r('app.color.miuix_on_surface_secondary'),
  onSurfaceVariantSummary: $r('app.color.miuix_on_surface_variant_summary'),
  onSurfaceVariantActions: $r('app.color.miuix_on_surface_variant_actions'),
  disabledOnSurface: $r('app.color.miuix_disabled_on_surface'),
  surfaceContainer: $r('app.color.miuix_surface_container'),
  onSurfaceContainer: $r('app.color.miuix_on_surface_container'),
  onSurfaceContainerVariant: $r('app.color.miuix_on_surface_container_variant'),
  surfaceContainerHigh: $r('app.color.miuix_surface_container_high'),
  onSurfaceContainerHigh: $r('app.color.miuix_on_surface_container_high'),
  surfaceContainerHighest: $r('app.color.miuix_surface_container_highest'),
  onSurfaceContainerHighest: $r('app.color.miuix_on_surface_container_highest'),
  outline: $r('app.color.miuix_outline'),
  dividerLine: $r('app.color.miuix_divider_line'),
  windowDimming: $r('app.color.miuix_window_dimming'),
  sliderKeyPoint: $r('app.color.miuix_slider_key_point'),
  sliderKeyPointForeground: $r('app.color.miuix_slider_key_point_foreground'),
  sliderBackground: $r('app.color.miuix_slider_background'),
  cardFill: $r('app.color.miuix_card_fill'),
  sheetFill: $r('app.color.miuix_sheet_fill'),
  dialogFill: $r('app.color.miuix_dialog_fill'),
  barFill: $r('app.color.miuix_bar_fill'),
  searchFieldFill: $r('app.color.miuix_search_field_fill'),
  segmentedTrackFill: $r('app.color.miuix_segmented_track_fill'),
  segmentedIndicatorFill: $r('app.color.miuix_segmented_indicator_fill'),
  navigationIndicatorFill: $r('app.color.miuix_navigation_indicator_fill'),
  scrim: $r('app.color.miuix_scrim'),
  glassStroke: $r('app.color.miuix_glass_stroke'),
  glassHighlight: $r('app.color.miuix_glass_highlight'),
  press: $r('app.color.miuix_press')
};

export class MiuixTextStyle {
  readonly size: number;
  readonly weight: number;
  readonly lineHeight: number;

  constructor(size: number, weight: number, lineHeight: number) {
    this.size = size;
    this.weight = weight;
    this.lineHeight = lineHeight;
  }
}

// 与 Miuix TextStyles 完全一致；lineHeight 为 0 表示使用系统默认行高。
export class MiuixTypography {
  static readonly main: MiuixTextStyle = new MiuixTextStyle(17, 400, 0);
  static readonly paragraph: MiuixTextStyle = new MiuixTextStyle(17, 400, 20.4);
  static readonly body1: MiuixTextStyle = new MiuixTextStyle(16, 400, 0);
  static readonly body2: MiuixTextStyle = new MiuixTextStyle(14, 400, 0);
  static readonly button: MiuixTextStyle = new MiuixTextStyle(17, 400, 0);
  static readonly footnote1: MiuixTextStyle = new MiuixTextStyle(13, 400, 0);
  static readonly footnote2: MiuixTextStyle = new MiuixTextStyle(11, 400, 0);
  static readonly headline1: MiuixTextStyle = new MiuixTextStyle(17, 400, 0);
  static readonly headline2: MiuixTextStyle = new MiuixTextStyle(16, 400, 0);
  static readonly subtitle: MiuixTextStyle = new MiuixTextStyle(14, 700, 0);
  static readonly title1: MiuixTextStyle = new MiuixTextStyle(32, 400, 0);
  static readonly title2: MiuixTextStyle = new MiuixTextStyle(24, 400, 0);
  static readonly title3: MiuixTextStyle = new MiuixTextStyle(20, 400, 0);
  static readonly title4: MiuixTextStyle = new MiuixTextStyle(18, 400, 0);
}

export class MiuixShadow {
  readonly alpha: number;
  readonly offsetX: number;
  readonly offsetY: number;
  readonly radius: number;

  constructor(alpha: number, offsetX: number, offsetY: number, radius: number) {
    this.alpha = alpha;
    this.offsetX = offsetX;
    this.offsetY = offsetY;
    this.radius = radius;
  }
}

// Miuix 形状/圆角 token（vp）。
export class MiuixShape {
  static readonly card: number = 20;
  static readonly plainCard: number = 16;
  static readonly button: number = 16;
  static readonly textField: number = 16;
  static readonly iconButton: number = 40;
  static readonly dialog: number = 32;
  static readonly dialogButton: number = 16;
  static readonly popup: number = 24;
  static readonly bottomSheet: number = 28;
  static readonly glassSurface: number = 24;
  static readonly floatingToolbar: number = 50;
  static readonly navigationRailExpanded: number = 20;
  static readonly navigationRailCollapsed: number = 22;
  static readonly navigationBar: number = 27;
  static readonly pill: number = 999;
  static readonly continuousCornerSmoothing: number = 1;
}

// Miuix 组件尺寸 token（vp）。
export class MiuixSizes {
  static readonly topAppBarButton: number = 44;
  static readonly topAppBarHorizontalPadding: number = 12;
  static readonly topAppBarTitleBlurRadius: number = 8;
  static readonly topAppBarProgressiveBlurRadius: number = 32;
  static readonly navigationBarHeight: number = 54;
  static readonly navigationBarIcon: number = 25;
  static readonly navigationBarLabel: number = 11;
  static readonly navigationBarLabelLarge: number = 16;
  static readonly navigationBarContentPaddingVertical: number = 6;
  static readonly navigationBarIndicatorPaddingVertical: number = 3;
  static readonly navigationBarContentPaddingHorizontal: number = 8;
  static readonly navigationBarIndicatorOverhang: number = 5;
  static readonly navigationBarActionSpacing: number = 12;
  static readonly navigationRailExpandedWidth: number = 250;
  static readonly navigationRailMargin: number = 12;
  static readonly navigationRailCollapsedHeight: number = 44;
  static readonly floatingToolbarCornerRadius: number = 50;
  static readonly floatingToolbarOutsideHorizontal: number = 12;
  static readonly floatingToolbarOutsideVertical: number = 8;
  static readonly glassDialogButtonMinHeight: number = 50;
  static readonly glassDialogButtonInsideMarginHorizontal: number = 24;
  static readonly dialogMaxWidth: number = 420;
  static readonly bottomSheetButtonSize: number = 44;
  static readonly bottomSheetInsideHorizontal: number = 12;
  static readonly popupMinWidth: number = 200;
  static readonly popupMaxWidth: number = 288;
  static readonly popupMaxHeight: number = 416;
  static readonly popupSafeMargin: number = 12;
  static readonly popupContentPaddingVertical: number = 8;
  static readonly popupItemMinHeight: number = 44;
  static readonly popupItemPaddingHorizontal: number = 20;
  static readonly popupItemPaddingVertical: number = 10;
  static readonly popupItemIconSize: number = 24;
  static readonly popupItemIconGap: number = 8;
  static readonly popupDividerPaddingHorizontal: number = 20;
  static readonly popupDividerPaddingVertical: number = 7.75;
  static readonly popupDividerThickness: number = 0.5;
  static readonly popupItemTickSize: number = 16;
  static readonly popupItemArrowSize: number = 32;
  static readonly searchFieldInsideHorizontal: number = 12;
  static readonly searchFieldInsideVertical: number = 11;
  static readonly baseButtonInsideHorizontal: number = 16;
  static readonly baseButtonInsideVertical: number = 13;
  static readonly textFieldFocusBorderWidth: number = 2;
  static readonly searchFieldIconSize: number = 20;
  static readonly searchFieldClearButtonSize: number = 36;
}

// Q&A 应用布局间距 token（vp）。
export class MiuixSpacing {
  static readonly pageHorizontal: number = 12;
  static readonly pageTop: number = 12;
  static readonly cardGap: number = 12;
  static readonly cardPaddingHorizontal: number = 18;
  static readonly cardPaddingTop: number = 16;
  static readonly cardPaddingBottom: number = 18;
  static readonly cardInsideCompactHorizontal: number = 16;
  static readonly optionRowMinHeight: number = 64;
  static readonly optionLabelWidth: number = 22;
  static readonly listRowPaddingHorizontal: number = 14;
  static readonly listRowPaddingVertical: number = 13;
  static readonly listRowGap: number = 8;
  static readonly panelInset: number = 10;
  static readonly sectionTitleHeight: number = 48;
  static readonly bottomBarHorizontal: number = 12;
  static readonly bottomBarVertical: number = 10;
  static readonly bottomBarGap: number = 12;
  static readonly topBarHorizontal: number = 12;
  static readonly sheetHorizontal: number = 12;
  static readonly dialogHorizontal: number = 24;
  static readonly explanationGap: number = 12;
  static readonly explanationPadding: number = 18;
}

export class MiuixGlass {
  static readonly cardFillAlphaLight: number = 0.5490196078431373;
  static readonly cardFillAlphaDark: number = 0.0784313725490196;
  static readonly panelMaterialAlpha: number = 0.72;
  static readonly strokeWidth: number = 0.8;
  static readonly strokeLightHighlightAlpha: number = 0.6;
  static readonly strokeLightShadowAlpha: number = 0.1;
  static readonly strokeDarkHighlightAlpha: number = 0.4;
  static readonly strokeDarkShadowAlpha: number = 0.1;
  // 上游 GlassMaterials: PuredThinGlass(20) / ActionBarMask(40 浅, 60 深) / PopupViewGlass & DialogGlass(60)。
  static readonly materialBlurPuredThin: number = 20;
  static readonly materialBlurActionBarLight: number = 40;
  static readonly materialBlurActionBarDark: number = 60;
  static readonly materialBlurPopup: number = 60;
  static readonly materialBlurDialog: number = 60;
  static readonly low: MiuixShadow = new MiuixShadow(0.05, 0, 0, 44);
  static readonly regular: MiuixShadow = new MiuixShadow(0.05, 0, 2, 64);
  static readonly float: MiuixShadow = new MiuixShadow(0.05, 0, 0, 24);
  static readonly sheet: MiuixShadow = new MiuixShadow(0.05, 0, 70, 96);
}

export class MiuixSpring {
  readonly response: number;
  readonly damping: number;

  constructor(response: number, damping: number) {
    this.response = response;
    this.damping = damping;
  }
}

export class MiuixDurations {
  static readonly quick: number = 100;
  static readonly fast: number = 130;
  static readonly swap: number = 170;
  static readonly standard: number = 210;
  static readonly sheet: number = 230;
  static readonly sheetAnswered: number = 310;
  static readonly sectionChevron: number = 220;
  static readonly popupMorphBlur: number = 200;
}

export class MiuixDelays {
  static readonly swapFadeIn: number = 110;
  static readonly swapScaleIn: number = 90;
}

export class MiuixSprings {
  static readonly page: MiuixSpring = new MiuixSpring(0.24, 0.95);
  static readonly question: MiuixSpring = new MiuixSpring(0.31, 0.95);
  static readonly shared: MiuixSpring = new MiuixSpring(0.29, 0.94);
  static readonly sidePanel: MiuixSpring = new MiuixSpring(0.3, 1);
  static readonly navigation: MiuixSpring = new MiuixSpring(0.24, 0.8);
  static readonly navigationLeading: MiuixSpring = new MiuixSpring(0.22, 0.7);
  static readonly navigationTrailing: MiuixSpring = new MiuixSpring(0.28, 0.75);
  static readonly directoryOpen: MiuixSpring = new MiuixSpring(0.37, 0.96);
  static readonly directoryClose: MiuixSpring = new MiuixSpring(0.34, 0.96);
  static readonly standard: MiuixSpring = new MiuixSpring(0.35, 0.95);
  static readonly popup: MiuixSpring = new MiuixSpring(0.28, 0.8);
}



export class MiuixAppTokens {
  static readonly displayName: string = 'Q&A';
  static readonly bundleId: string = 'org.cy.qna';
  static readonly iconBackground: string = '#1816EE';
  static readonly wideBreakpoint: number = 740;
  static readonly phoneNavigationHeight: number = 56;
  static readonly phoneActionHeight: number = 56;
  static readonly phoneBarMaxWidth: number = 460;
  static readonly phoneBarHorizontal: number = 12;
  static readonly phoneBarVertical: number = 10;
  static readonly phoneControlsMinWidth: number = 144;
  static readonly phoneControlsMaxWidth: number = 204;
  static readonly phoneControlsWidthOffset: number = 148;
  static readonly sidePanelWidthRatio: number = 0.26;
  static readonly sidePanelMinWidth: number = 240;
  static readonly sidePanelMaxWidth: number = 312;
  static readonly sidePanelMargin: number = 12;
  static readonly sidePanelTop: number = 8;
  static readonly sidePanelCorner: number = 28;
  static readonly sidePanelCollapsedSize: number = 44;
  static readonly sidePanelContentTop: number = 56;
  static readonly sidePanelTitleMaxOffset: number = 480;
  static readonly bodyMaxWidth: number = 820;
  static readonly directoryPhoneHeightRatio: number = 0.86;
  static readonly directoryWideHeightRatio: number = 0.97;
  static readonly directoryMaxWidth: number = 680;
  static readonly sheetPhoneHeightRatio: number = 0.82;
  static readonly sheetHeaderButtonSize: number = 44;
  static readonly richTextLineHeightMultiplier: number = 1.56;
  static readonly questionStemFontSize: number = 22;
  static readonly optionFontSize: number = 17;
  static readonly explanationTitleFontSize: number = 17;
  static readonly searchPlaceholder: string = '搜索';
  static readonly accentHex: string = '#FF3482FF';
  static readonly errorHex: string = '#FFE94634';
  static readonly iconForeground: string = '#57F4C1';
  static readonly iconInk: string = '#1F08B7';
}
