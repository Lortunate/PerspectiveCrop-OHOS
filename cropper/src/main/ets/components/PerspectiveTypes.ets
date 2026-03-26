export interface Point {
  x: number;
  y: number;
}

export interface QuadranglePoints {
  topLeft: Point;
  topRight: Point;
  bottomRight: Point;
  bottomLeft: Point;
}

export class PerspectiveCropController {
  getPoints: () => QuadranglePoints | null = () => null;
  setPoints: (points: QuadranglePoints) => void = () => {
  };
  reset: (points?: QuadranglePoints) => void = () => {
  };
}

export class PerspectiveCropOptions {
  maskColor: string = 'rgba(0, 0, 0, 0.6)';
  anchorColor: string = '#007DFF';
  anchorRadius: number = 6;
  lineColor: string = '';
  lineWidth: number = 2;
  anchorFillColor: string = '#FFFFFF';
  anchorStrokeWidth: number = 2;
  anchorStrokeColor: string = '';
  showGridLines: boolean = true;
  gridLineColor: string = 'rgba(255, 255, 255, 0.5)';
  gridLineWidth: number = 1;
  gridRowCount: number = 3;
  gridColCount: number = 3;
  minDistanceInImage: number = 60;
}
