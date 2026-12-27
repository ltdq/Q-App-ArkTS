// 由 scripts/generate-miuix-tokens.mjs 从 design/miuix-tokens.json 生成，请勿手改。
// 供纯 ArkTS 自绘 Miuix 渲染层使用的颜色表；颜色已转换为 Canvas 可用的 rgba() 字符串。

export interface MiuixCanvasColorScheme {
  primary: string;
  onPrimary: string;
  primaryVariant: string;
  onPrimaryVariant: string;
  error: string;
  onError: string;
  errorContainer: string;
  onErrorContainer: string;
  disabledPrimary: string;
  disabledOnPrimary: string;
  disabledPrimaryButton: string;
  disabledOnPrimaryButton: string;
  disabledPrimarySlider: string;
  primaryContainer: string;
  onPrimaryContainer: string;
  secondary: string;
  onSecondary: string;
  secondaryVariant: string;
  onSecondaryVariant: string;
  disabledSecondary: string;
  disabledOnSecondary: string;
  disabledSecondaryVariant: string;
  disabledOnSecondaryVariant: string;
  secondaryContainer: string;
  onSecondaryContainer: string;
  secondaryContainerVariant: string;
  onSecondaryContainerVariant: string;
  tertiaryContainer: string;
  onTertiaryContainer: string;
  tertiaryContainerVariant: string;
  background: string;
  onBackground: string;
  onBackgroundVariant: string;
  surface: string;
  onSurface: string;
  surfaceVariant: string;
  onSurfaceSecondary: string;
  onSurfaceVariantSummary: string;
  onSurfaceVariantActions: string;
  disabledOnSurface: string;
  surfaceContainer: string;
  onSurfaceContainer: string;
  onSurfaceContainerVariant: string;
  surfaceContainerHigh: string;
  onSurfaceContainerHigh: string;
  surfaceContainerHighest: string;
  onSurfaceContainerHighest: string;
  outline: string;
  dividerLine: string;
  windowDimming: string;
  sliderKeyPoint: string;
  sliderKeyPointForeground: string;
  sliderBackground: string;
  cardFill: string;
  sheetFill: string;
  dialogFill: string;
  barFill: string;
  searchFieldFill: string;
  segmentedTrackFill: string;
  segmentedIndicatorFill: string;
  navigationIndicatorFill: string;
  scrim: string;
  glassStroke: string;
  glassHighlight: string;
  press: string;
}

export const MiuixCanvasColorsLight: MiuixCanvasColorScheme = {
  primary: 'rgba(52, 130, 255, 1.000000)',
  onPrimary: 'rgba(255, 255, 255, 1.000000)',
  primaryVariant: 'rgba(52, 130, 255, 1.000000)',
  onPrimaryVariant: 'rgba(174, 205, 255, 1.000000)',
  error: 'rgba(233, 70, 52, 1.000000)',
  onError: 'rgba(255, 255, 255, 1.000000)',
  errorContainer: 'rgba(253, 246, 244, 1.000000)',
  onErrorContainer: 'rgba(65, 0, 2, 1.000000)',
  disabledPrimary: 'rgba(194, 217, 255, 1.000000)',
  disabledOnPrimary: 'rgba(243, 248, 255, 1.000000)',
  disabledPrimaryButton: 'rgba(194, 217, 255, 1.000000)',
  disabledOnPrimaryButton: 'rgba(255, 255, 255, 1.000000)',
  disabledPrimarySlider: 'rgba(184, 207, 245, 1.000000)',
  primaryContainer: 'rgba(93, 155, 255, 1.000000)',
  onPrimaryContainer: 'rgba(255, 255, 255, 1.000000)',
  secondary: 'rgba(230, 230, 230, 1.000000)',
  onSecondary: 'rgba(255, 255, 255, 1.000000)',
  secondaryVariant: 'rgba(240, 240, 240, 1.000000)',
  onSecondaryVariant: 'rgba(48, 48, 48, 1.000000)',
  disabledSecondary: 'rgba(240, 240, 240, 1.000000)',
  disabledOnSecondary: 'rgba(252, 252, 252, 1.000000)',
  disabledSecondaryVariant: 'rgba(242, 242, 242, 1.000000)',
  disabledOnSecondaryVariant: 'rgba(178, 178, 178, 1.000000)',
  secondaryContainer: 'rgba(240, 240, 240, 1.000000)',
  onSecondaryContainer: 'rgba(169, 169, 169, 1.000000)',
  secondaryContainerVariant: 'rgba(240, 240, 240, 1.000000)',
  onSecondaryContainerVariant: 'rgba(168, 168, 168, 1.000000)',
  tertiaryContainer: 'rgba(234, 242, 255, 1.000000)',
  onTertiaryContainer: 'rgba(52, 130, 255, 1.000000)',
  tertiaryContainerVariant: 'rgba(234, 242, 255, 1.000000)',
  background: 'rgba(255, 255, 255, 1.000000)',
  onBackground: 'rgba(0, 0, 0, 1.000000)',
  onBackgroundVariant: 'rgba(140, 147, 176, 1.000000)',
  surface: 'rgba(247, 247, 247, 1.000000)',
  onSurface: 'rgba(0, 0, 0, 1.000000)',
  surfaceVariant: 'rgba(255, 255, 255, 1.000000)',
  onSurfaceSecondary: 'rgba(0, 0, 0, 0.800000)',
  onSurfaceVariantSummary: 'rgba(0, 0, 0, 0.600000)',
  onSurfaceVariantActions: 'rgba(0, 0, 0, 0.400000)',
  disabledOnSurface: 'rgba(178, 178, 178, 1.000000)',
  surfaceContainer: 'rgba(255, 255, 255, 1.000000)',
  onSurfaceContainer: 'rgba(0, 0, 0, 1.000000)',
  onSurfaceContainerVariant: 'rgba(149, 149, 149, 1.000000)',
  surfaceContainerHigh: 'rgba(240, 240, 240, 1.000000)',
  onSurfaceContainerHigh: 'rgba(162, 162, 162, 1.000000)',
  surfaceContainerHighest: 'rgba(232, 232, 232, 1.000000)',
  onSurfaceContainerHighest: 'rgba(0, 0, 0, 1.000000)',
  outline: 'rgba(217, 217, 217, 1.000000)',
  dividerLine: 'rgba(224, 224, 224, 1.000000)',
  windowDimming: 'rgba(0, 0, 0, 0.298039)',
  sliderKeyPoint: 'rgba(163, 179, 205, 0.301961)',
  sliderKeyPointForeground: 'rgba(110, 181, 255, 1.000000)',
  sliderBackground: 'rgba(0, 0, 0, 0.058824)',
  cardFill: 'rgba(255, 255, 255, 0.549020)',
  sheetFill: 'rgba(240, 240, 240, 0.800000)',
  dialogFill: 'rgba(240, 240, 240, 0.901961)',
  barFill: 'rgba(251, 251, 251, 0.850980)',
  searchFieldFill: 'rgba(226, 226, 226, 1.000000)',
  segmentedTrackFill: 'rgba(255, 255, 255, 1.000000)',
  segmentedIndicatorFill: 'rgba(237, 237, 237, 1.000000)',
  navigationIndicatorFill: 'rgba(236, 236, 236, 1.000000)',
  scrim: 'rgba(0, 0, 0, 0.200000)',
  glassStroke: 'rgba(0, 0, 0, 0.078431)',
  glassHighlight: 'rgba(255, 255, 255, 0.600000)',
  press: 'rgba(0, 0, 0, 0.050980)',
};

export const MiuixCanvasColorsDark: MiuixCanvasColorScheme = {
  primary: 'rgba(39, 122, 247, 1.000000)',
  onPrimary: 'rgba(255, 255, 255, 1.000000)',
  primaryVariant: 'rgba(0, 115, 221, 1.000000)',
  onPrimaryVariant: 'rgba(153, 199, 241, 1.000000)',
  error: 'rgba(241, 37, 34, 1.000000)',
  onError: 'rgba(255, 255, 255, 1.000000)',
  errorContainer: 'rgba(46, 6, 3, 1.000000)',
  onErrorContainer: 'rgba(255, 218, 214, 1.000000)',
  disabledPrimary: 'rgba(37, 62, 100, 1.000000)',
  disabledOnPrimary: 'rgba(103, 121, 147, 1.000000)',
  disabledPrimaryButton: 'rgba(37, 62, 100, 1.000000)',
  disabledOnPrimaryButton: 'rgba(103, 120, 147, 1.000000)',
  disabledPrimarySlider: 'rgba(68, 88, 124, 1.000000)',
  primaryContainer: 'rgba(51, 143, 228, 1.000000)',
  onPrimaryContainer: 'rgba(255, 255, 255, 1.000000)',
  secondary: 'rgba(80, 80, 80, 1.000000)',
  onSecondary: 'rgba(255, 255, 255, 1.000000)',
  secondaryVariant: 'rgba(67, 67, 67, 1.000000)',
  onSecondaryVariant: 'rgba(217, 217, 217, 1.000000)',
  disabledSecondary: 'rgba(63, 63, 63, 1.000000)',
  disabledOnSecondary: 'rgba(121, 121, 121, 1.000000)',
  disabledSecondaryVariant: 'rgba(64, 64, 64, 1.000000)',
  disabledOnSecondaryVariant: 'rgba(112, 113, 112, 1.000000)',
  secondaryContainer: 'rgba(67, 67, 67, 1.000000)',
  onSecondaryContainer: 'rgba(124, 124, 124, 1.000000)',
  secondaryContainerVariant: 'rgba(79, 79, 79, 1.000000)',
  onSecondaryContainerVariant: 'rgba(149, 149, 149, 1.000000)',
  tertiaryContainer: 'rgba(43, 59, 84, 1.000000)',
  onTertiaryContainer: 'rgba(71, 136, 255, 1.000000)',
  tertiaryContainerVariant: 'rgba(80, 80, 80, 1.000000)',
  background: 'rgba(36, 36, 36, 1.000000)',
  onBackground: 'rgba(255, 255, 255, 0.901961)',
  onBackgroundVariant: 'rgba(120, 126, 150, 1.000000)',
  surface: 'rgba(0, 0, 0, 1.000000)',
  onSurface: 'rgba(242, 242, 242, 1.000000)',
  surfaceVariant: 'rgba(36, 36, 36, 1.000000)',
  onSurfaceSecondary: 'rgba(255, 255, 255, 0.800000)',
  onSurfaceVariantSummary: 'rgba(255, 255, 255, 0.501961)',
  onSurfaceVariantActions: 'rgba(255, 255, 255, 0.400000)',
  disabledOnSurface: 'rgba(102, 102, 102, 1.000000)',
  surfaceContainer: 'rgba(36, 36, 36, 1.000000)',
  onSurfaceContainer: 'rgba(255, 255, 255, 0.901961)',
  onSurfaceContainerVariant: 'rgba(115, 115, 115, 1.000000)',
  surfaceContainerHigh: 'rgba(41, 41, 41, 1.000000)',
  onSurfaceContainerHigh: 'rgba(102, 102, 102, 1.000000)',
  surfaceContainerHighest: 'rgba(45, 45, 45, 1.000000)',
  onSurfaceContainerHighest: 'rgba(233, 233, 233, 1.000000)',
  outline: 'rgba(64, 64, 64, 1.000000)',
  dividerLine: 'rgba(57, 57, 57, 1.000000)',
  windowDimming: 'rgba(0, 0, 0, 0.600000)',
  sliderKeyPoint: 'rgba(122, 138, 166, 0.301961)',
  sliderKeyPointForeground: 'rgba(93, 170, 255, 1.000000)',
  sliderBackground: 'rgba(255, 255, 255, 0.149020)',
  cardFill: 'rgba(255, 255, 255, 0.070588)',
  sheetFill: 'rgba(36, 36, 36, 0.800000)',
  dialogFill: 'rgba(36, 36, 36, 0.901961)',
  barFill: 'rgba(28, 28, 30, 0.850980)',
  searchFieldFill: 'rgba(42, 42, 42, 1.000000)',
  segmentedTrackFill: 'rgba(28, 28, 30, 1.000000)',
  segmentedIndicatorFill: 'rgba(44, 44, 46, 1.000000)',
  navigationIndicatorFill: 'rgba(255, 255, 255, 0.121569)',
  scrim: 'rgba(0, 0, 0, 0.200000)',
  glassStroke: 'rgba(255, 255, 255, 0.121569)',
  glassHighlight: 'rgba(255, 255, 255, 0.400000)',
  press: 'rgba(255, 255, 255, 0.121569)',
};
