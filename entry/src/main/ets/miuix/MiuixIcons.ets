import { MiuixColors, MiuixDurations } from './MiuixTokens';

export enum MiuixIconName {
  Search,
  ChevronLeft,
  ChevronRight,
  ChevronDown,
  ChevronUp,
  Plus,
  Close,
  Check,
  Bookmark,
  BookmarkFilled,
  Grid,
  Book,
  Read,
  Sidebar,
  SidebarCollapse,
  Rename,
  Download,
  Trash
}

export function miuixIconResource(name: MiuixIconName): Resource {
  switch (name) {
    case MiuixIconName.Search:
      return $r('app.media.ic_search');
    case MiuixIconName.ChevronLeft:
      return $r('app.media.ic_chevron_left');
    case MiuixIconName.ChevronRight:
      return $r('app.media.ic_chevron_right');
    case MiuixIconName.ChevronDown:
      return $r('app.media.ic_chevron_down');
    case MiuixIconName.ChevronUp:
      return $r('app.media.ic_chevron_up');
    case MiuixIconName.Plus:
      return $r('app.media.ic_plus');
    case MiuixIconName.Close:
      return $r('app.media.ic_close');
    case MiuixIconName.Check:
      return $r('app.media.ic_check');
    case MiuixIconName.Bookmark:
      return $r('app.media.ic_bookmark');
    case MiuixIconName.BookmarkFilled:
      return $r('app.media.ic_bookmark_filled');
    case MiuixIconName.Grid:
      return $r('app.media.ic_grid');
    case MiuixIconName.Book:
      return $r('app.media.ic_book');
    case MiuixIconName.Read:
      return $r('app.media.ic_read');
    case MiuixIconName.Sidebar:
      return $r('app.media.ic_sidebar');
    case MiuixIconName.SidebarCollapse:
      return $r('app.media.ic_sidebar_collapse');
    case MiuixIconName.Rename:
      return $r('app.media.ic_rename');
    case MiuixIconName.Download:
      return $r('app.media.ic_download');
    case MiuixIconName.Trash:
      return $r('app.media.ic_trash');
    default:
      return $r('app.media.ic_search');
  }
}

// 图标资源均为单色填充 SVG，fillColor 由 MiuixColors 提供，自动跟随深浅色。
@Component
export struct MiuixIcon {
  @Prop name: MiuixIconName = MiuixIconName.Search;
  @Prop iconSize: number = 24;
  @Prop color: ResourceColor = MiuixColors.onSurface;
  @Prop rotation: number = 0;

  build() {
    Image(miuixIconResource(this.name))
      .width(this.iconSize)
      .height(this.iconSize)
      .objectFit(ImageFit.Contain)
      .fillColor(this.color)
      .rotate({ angle: this.rotation })
      .animation({ duration: MiuixDurations.sectionChevron, curve: Curve.EaseInOut })
      .draggable(false)
  }
}
