import image from '@ohos.multimedia.image';
import { PerspectiveCropController, PerspectiveCropOptions, Point, QuadranglePoints } from './PerspectiveTypes';
import {
  AnchorType,
  clonePoints,
  getHitAnchor,
  getMovingPoints,
  getPointsArray,
  interpolate,
  isValidShape,
  mapPoints
} from './PerspectiveGeometry';

export { Point, QuadranglePoints, PerspectiveCropController, PerspectiveCropOptions } from './PerspectiveTypes';

@Component
export struct PerspectiveCropView {
  @Link @Watch('onImageChange') imagePixelMap: image.PixelMap | undefined;
  controller?: PerspectiveCropController;
  initialPoints?: QuadranglePoints;
  @Prop options: PerspectiveCropOptions = new PerspectiveCropOptions();
  @Prop onPointsChange: ((points: QuadranglePoints) => void) | undefined = undefined;
  private uiPoints: QuadranglePoints = {
    topLeft: { x: 0, y: 0 },
    topRight: { x: 0, y: 0 },
    bottomRight: { x: 0, y: 0 },
    bottomLeft: { x: 0, y: 0 }
  };
  private canvasSettings: RenderingContextSettings = new RenderingContextSettings(true);
  private canvasContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.canvasSettings);
  private imgWidth: number = 0;
  private imgHeight: number = 0;
  private compWidth: number = 0;
  private compHeight: number = 0;
  private imageScale: number = 1;
  private offsetX: number = 0;
  private offsetY: number = 0;
  private layoutInitialized: boolean = false;
  private isCanvasReady: boolean = false;
  private activeAnchor: AnchorType | null = null;
  private dragStartTouch: Point | null = null;
  private dragStartPoints: QuadranglePoints | null = null;
  private lastTouch: Point | null = null;

  onImageChange() {
    this.layoutInitialized = false;
    this.initialPoints = undefined;
    this.updateImageInfo();
  }

  updateImageInfo() {
    if (this.imagePixelMap) {
      this.imagePixelMap.getImageInfo().then((info) => {
        this.imgWidth = info.size.width;
        this.imgHeight = info.size.height;
        this.initLayout();
      }).catch((err: Error) => {
        console.error('Failed to get image info', err);
      });
    }
  }

  private getEffectiveLineColor(): string {
    return this.options.lineColor.length > 0 ? this.options.lineColor : this.options.anchorColor;
  }

  private getEffectiveAnchorStrokeColor(): string {
    return this.options.anchorStrokeColor.length > 0 ? this.options.anchorStrokeColor : this.options.anchorColor;
  }

  private getMinDistanceInUI(): number {
    if (this.options.minDistanceInImage < 0) {
      return 0;
    }
    return this.options.minDistanceInImage * this.imageScale;
  }

  private emitPointsChange() {
    if (!this.layoutInitialized || !this.onPointsChange) {
      return;
    }
    this.onPointsChange(mapPoints(this.uiPoints, (p: Point) => this.mapToOriginal(p)));
  }

  aboutToAppear() {
    this.updateImageInfo();
    if (this.controller) {
      this.controller.getPoints = () => {
        if (!this.layoutInitialized) {
          return null;
        }
        return mapPoints(this.uiPoints, (p: Point) => this.mapToOriginal(p));
      };
      this.controller.setPoints = (points: QuadranglePoints) => {
        if (!this.layoutInitialized) {
          this.initialPoints = points;
          return;
        }
        this.uiPoints = mapPoints(points, (p: Point) => this.mapToUI(p));
        this.drawCanvas();
        this.emitPointsChange();
      };
      this.controller.reset = (points?: QuadranglePoints) => {
        this.initialPoints = points;
        this.layoutInitialized = false;
        this.initLayout();
      };
    }
  }

  private initLayout() {
    if (this.imgWidth === 0 || this.imgHeight === 0 || this.compWidth === 0 || this.compHeight === 0) {
      return;
    }

    let scaleX = this.compWidth / this.imgWidth;
    let scaleY = this.compHeight / this.imgHeight;
    let newImageScale = Math.min(scaleX, scaleY);

    let renderWidth = this.imgWidth * newImageScale;
    let renderHeight = this.imgHeight * newImageScale;

    let newOffsetX = (this.compWidth - renderWidth) / 2;
    let newOffsetY = (this.compHeight - renderHeight) / 2;

    if (!this.layoutInitialized) {
      this.imageScale = newImageScale;
      this.offsetX = newOffsetX;
      this.offsetY = newOffsetY;

      if (this.initialPoints) {
        this.uiPoints = mapPoints(this.initialPoints, (p: Point) => this.mapToUI(p));
      } else {
        this.uiPoints = {
          topLeft: this.mapToUI({ x: 0, y: 0 }),
          topRight: this.mapToUI({ x: this.imgWidth, y: 0 }),
          bottomRight: this.mapToUI({ x: this.imgWidth, y: this.imgHeight }),
          bottomLeft: this.mapToUI({ x: 0, y: this.imgHeight })
        };
      }
      this.layoutInitialized = true;
    } else {
      let currentOriginalPoints = mapPoints(this.uiPoints, (p: Point) => this.mapToOriginal(p));

      this.imageScale = newImageScale;
      this.offsetX = newOffsetX;
      this.offsetY = newOffsetY;

      this.uiPoints = mapPoints(currentOriginalPoints, (p: Point) => this.mapToUI(p));
    }
    this.drawCanvas();
    this.emitPointsChange();
  }

  private mapToUI(p: Point): Point {
    return {
      x: p.x * this.imageScale + this.offsetX,
      y: p.y * this.imageScale + this.offsetY
    };
  }

  private mapToOriginal(p: Point): Point {
    return {
      x: (p.x - this.offsetX) / this.imageScale,
      y: (p.y - this.offsetY) / this.imageScale
    };
  }

  private drawPath(points: QuadranglePoints) {
    this.canvasContext.beginPath();
    this.canvasContext.moveTo(points.topLeft.x, points.topLeft.y);
    this.canvasContext.lineTo(points.topRight.x, points.topRight.y);
    this.canvasContext.lineTo(points.bottomRight.x, points.bottomRight.y);
    this.canvasContext.lineTo(points.bottomLeft.x, points.bottomLeft.y);
    this.canvasContext.closePath();
  }

  private drawCanvas() {
    if (!this.canvasContext || !this.layoutInitialized || !this.isCanvasReady) {
      return;
    }

    this.canvasContext.clearRect(0, 0, this.compWidth, this.compHeight);

    this.canvasContext.fillStyle = this.options.maskColor;
    this.canvasContext.fillRect(0, 0, this.compWidth, this.compHeight);

    this.canvasContext.globalCompositeOperation = 'destination-out';
    this.drawPath(this.uiPoints);
    this.canvasContext.fill();

    this.canvasContext.globalCompositeOperation = 'source-over';

    if (this.options.showGridLines) {
      let rowCount = Math.max(this.options.gridRowCount, 1);
      let colCount = Math.max(this.options.gridColCount, 1);
      this.canvasContext.strokeStyle = this.options.gridLineColor;
      this.canvasContext.lineWidth = this.options.gridLineWidth;
      this.canvasContext.beginPath();

      for (let i = 1; i < rowCount; i++) {
        let ratio = i / rowCount;
        let leftPoint = interpolate(this.uiPoints.topLeft, this.uiPoints.bottomLeft, ratio);
        let rightPoint = interpolate(this.uiPoints.topRight, this.uiPoints.bottomRight, ratio);
        this.canvasContext.moveTo(leftPoint.x, leftPoint.y);
        this.canvasContext.lineTo(rightPoint.x, rightPoint.y);
      }

      for (let j = 1; j < colCount; j++) {
        let ratio = j / colCount;
        let topPoint = interpolate(this.uiPoints.topLeft, this.uiPoints.topRight, ratio);
        let bottomPoint = interpolate(this.uiPoints.bottomLeft, this.uiPoints.bottomRight, ratio);
        this.canvasContext.moveTo(topPoint.x, topPoint.y);
        this.canvasContext.lineTo(bottomPoint.x, bottomPoint.y);
      }
      this.canvasContext.stroke();
    }

    this.canvasContext.strokeStyle = this.getEffectiveLineColor();
    this.canvasContext.lineWidth = this.options.lineWidth;
    this.drawPath(this.uiPoints);
    this.canvasContext.stroke();

    const pts = getPointsArray(this.uiPoints);
    for (let i = 0; i < 4; i++) {
      this.drawAnchor(pts[i]);
      this.drawEdgeAnchor(pts[i], pts[(i + 1) % 4]);
    }
  }

  private drawEdgeAnchor(p1: Point, p2: Point) {
    let cx = (p1.x + p2.x) / 2;
    let cy = (p1.y + p2.y) / 2;
    let angle = Math.atan2(p2.y - p1.y, p2.x - p1.x);

    this.canvasContext.save();
    this.canvasContext.translate(cx, cy);
    this.canvasContext.rotate(angle);

    let width = 24;
    let height = 6;
    let radius = 3;

    this.canvasContext.beginPath();
    this.canvasContext.moveTo(-width / 2 + radius, -height / 2);
    this.canvasContext.arcTo(width / 2, -height / 2, width / 2, height / 2, radius);
    this.canvasContext.arcTo(width / 2, height / 2, -width / 2, height / 2, radius);
    this.canvasContext.arcTo(-width / 2, height / 2, -width / 2, -height / 2, radius);
    this.canvasContext.arcTo(-width / 2, -height / 2, width / 2, -height / 2, radius);
    this.canvasContext.closePath();

    this.canvasContext.fillStyle = this.options.anchorFillColor;
    this.canvasContext.fill();
    this.canvasContext.strokeStyle = this.getEffectiveAnchorStrokeColor();
    this.canvasContext.lineWidth = this.options.anchorStrokeWidth;
    this.canvasContext.stroke();

    this.canvasContext.restore();
  }

  private drawAnchor(p: Point) {
    this.canvasContext.beginPath();
    this.canvasContext.arc(p.x, p.y, this.options.anchorRadius, 0, 2 * Math.PI);
    this.canvasContext.fillStyle = this.options.anchorFillColor;
    this.canvasContext.fill();
    this.canvasContext.strokeStyle = this.getEffectiveAnchorStrokeColor();
    this.canvasContext.lineWidth = this.options.anchorStrokeWidth;
    this.canvasContext.stroke();
  }

  private handleTouch(event: TouchEvent) {
    if (event.touches.length === 0) {
      return;
    }
    let touch = event.touches[0];
    let x = touch.x;
    let y = touch.y;

    switch (event.type) {
      case TouchType.Down:
        this.activeAnchor = getHitAnchor(this.uiPoints, x, y, this.options.anchorRadius);
        if (this.activeAnchor) {
          this.dragStartTouch = { x, y };
          this.lastTouch = { x, y };
          this.dragStartPoints = clonePoints(this.uiPoints);
        }
        break;
      case TouchType.Move:
        if (this.activeAnchor && this.dragStartTouch && this.dragStartPoints) {
          if (this.lastTouch && this.lastTouch.x === x && this.lastTouch.y === y) {
            break;
          }
          this.lastTouch = { x, y };

          let dx = x - this.dragStartTouch.x;
          let dy = y - this.dragStartTouch.y;

          let minX = this.offsetX;
          let minY = this.offsetY;
          let maxX = this.offsetX + this.imgWidth * this.imageScale;
          let maxY = this.offsetY + this.imgHeight * this.imageScale;

          let tempPoints = clonePoints(this.dragStartPoints);
          let movingPoints = getMovingPoints(tempPoints, this.activeAnchor);

          let allowedDx = dx;
          let allowedDy = dy;

          for (let p of movingPoints) {
            if (p.x + allowedDx < minX) {
              allowedDx = minX - p.x;
            }
            if (p.x + allowedDx > maxX) {
              allowedDx = maxX - p.x;
            }
            if (p.y + allowedDy < minY) {
              allowedDy = minY - p.y;
            }
            if (p.y + allowedDy > maxY) {
              allowedDy = maxY - p.y;
            }
          }

          for (let p of movingPoints) {
            p.x += allowedDx;
            p.y += allowedDy;
          }

          if (isValidShape(tempPoints, this.getMinDistanceInUI())) {
            this.uiPoints = tempPoints;
            this.drawCanvas();
            this.emitPointsChange();
          }
        }
        break;
      case TouchType.Up:
      case TouchType.Cancel:
        this.activeAnchor = null;
        this.dragStartTouch = null;
        this.dragStartPoints = null;
        break;
    }
  }

  build() {
    Stack() {
      if (this.imagePixelMap) {
        Image(this.imagePixelMap)
          .objectFit(ImageFit.Contain)
          .width('100%')
          .height('100%')
          .onAreaChange((_oldValue: Area, newValue: Area) => {
            let newWidth = newValue.width as number;
            let newHeight = newValue.height as number;
            if (this.compWidth !== newWidth || this.compHeight !== newHeight) {
              this.compWidth = newWidth;
              this.compHeight = newHeight;
              this.initLayout();
            }
          })
      }

      Canvas(this.canvasContext)
        .width('100%')
        .height('100%')
        .onReady(() => {
          this.isCanvasReady = true;
          this.drawCanvas();
        })
        .onTouch((event: TouchEvent) => {
          this.handleTouch(event);
        })
    }
    .width('100%')
    .height('100%')
  }
}
