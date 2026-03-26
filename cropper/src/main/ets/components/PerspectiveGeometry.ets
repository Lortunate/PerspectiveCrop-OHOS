import { Point, QuadranglePoints } from './PerspectiveTypes';

export type AnchorType =
  | 'topLeft'
    | 'topRight'
    | 'bottomRight'
    | 'bottomLeft'
    | 'topEdge'
    | 'rightEdge'
    | 'bottomEdge'
    | 'leftEdge';

export function mapPoints(points: QuadranglePoints, mapper: (p: Point) => Point): QuadranglePoints {
  return {
    topLeft: mapper(points.topLeft),
    topRight: mapper(points.topRight),
    bottomRight: mapper(points.bottomRight),
    bottomLeft: mapper(points.bottomLeft)
  };
}

export function clonePoints(points: QuadranglePoints): QuadranglePoints {
  return mapPoints(points, p => ({ x: p.x, y: p.y }));
}

export function getPointsArray(points: QuadranglePoints): Point[] {
  return [points.topLeft, points.topRight, points.bottomRight, points.bottomLeft];
}

export function getMidPoint(p1: Point, p2: Point): Point {
  return { x: (p1.x + p2.x) / 2, y: (p1.y + p2.y) / 2 };
}

export function interpolate(p1: Point, p2: Point, ratio: number): Point {
  return {
    x: p1.x + (p2.x - p1.x) * ratio,
    y: p1.y + (p2.y - p1.y) * ratio
  };
}

function crossProduct(p1: Point, p2: Point, p3: Point): number {
  return (p2.x - p1.x) * (p3.y - p2.y) - (p2.y - p1.y) * (p3.x - p2.x);
}

export function distance(x: number, y: number, p: Point): number {
  return Math.sqrt(Math.pow(x - p.x, 2) + Math.pow(y - p.y, 2));
}

export function isValidShape(points: QuadranglePoints, minDistance: number): boolean {
  let pts = getPointsArray(points);
  let cp: number[] = [];
  for (let i = 0; i < 4; i++) {
    cp.push(crossProduct(pts[i], pts[(i + 1) % 4], pts[(i + 2) % 4]));
  }

  let isConvex = (cp[0] > 0 && cp[1] > 0 && cp[2] > 0 && cp[3] > 0) ||
    (cp[0] < 0 && cp[1] < 0 && cp[2] < 0 && cp[3] < 0);
  if (!isConvex) {
    return false;
  }

  for (let i = 0; i < 4; i++) {
    if (distance(pts[i].x, pts[i].y, pts[(i + 1) % 4]) < minDistance) {
      return false;
    }
  }
  return true;
}

export function getMovingPoints(points: QuadranglePoints, anchor: AnchorType): Point[] {
  switch (anchor) {
    case 'topLeft':
      return [points.topLeft];
    case 'topRight':
      return [points.topRight];
    case 'bottomRight':
      return [points.bottomRight];
    case 'bottomLeft':
      return [points.bottomLeft];
    case 'topEdge':
      return [points.topLeft, points.topRight];
    case 'rightEdge':
      return [points.topRight, points.bottomRight];
    case 'bottomEdge':
      return [points.bottomRight, points.bottomLeft];
    case 'leftEdge':
      return [points.bottomLeft, points.topLeft];
  }
}

export function getHitAnchor(
  points: QuadranglePoints,
  x: number,
  y: number,
  anchorRadius: number
): AnchorType | null {
  let slop = Math.max(anchorRadius * 3, 30);
  let pts = getPointsArray(points);
  let cornerNames: AnchorType[] = ['topLeft', 'topRight', 'bottomRight', 'bottomLeft'];
  for (let i = 0; i < 4; i++) {
    if (distance(x, y, pts[i]) <= slop) {
      return cornerNames[i];
    }
  }

  let edgeNames: AnchorType[] = ['topEdge', 'rightEdge', 'bottomEdge', 'leftEdge'];
  for (let i = 0; i < 4; i++) {
    let mid = getMidPoint(pts[i], pts[(i + 1) % 4]);
    if (distance(x, y, mid) <= slop) {
      return edgeNames[i];
    }
  }

  return null;
}
