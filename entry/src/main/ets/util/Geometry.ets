export class RectVp {
  x: number;
  y: number;
  w: number;
  h: number;

  constructor(x: number = 0, y: number = 0, w: number = 0, h: number = 0) {
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
  }

  get right(): number {
    return this.x + this.w;
  }

  get bottom(): number {
    return this.y + this.h;
  }
}

export function lengthToVp(value: Length | undefined): number {
  if (typeof value === 'number') {
    return value;
  }
  if (typeof value === 'string') {
    const parsed = parseFloat(value);
    return isNaN(parsed) ? 0 : parsed;
  }
  return 0;
}

// Area 的 globalPosition 是窗口坐标；这里换算为相对 root 的本地坐标。
export function localRect(area: Area, rootX: number, rootY: number): RectVp {
  return new RectVp(
    lengthToVp(area.globalPosition.x) - rootX,
    lengthToVp(area.globalPosition.y) - rootY,
    lengthToVp(area.width),
    lengthToVp(area.height)
  );
}
