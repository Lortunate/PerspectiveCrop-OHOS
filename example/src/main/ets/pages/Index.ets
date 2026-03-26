import { PerspectiveCropController, PerspectiveCropView } from '@lortunate/cropper';
import image from '@ohos.multimedia.image';
import fs from '@ohos.file.fs';
import photoAccessHelper from '@ohos.file.photoAccessHelper';

@Entry
@Component
struct Index {
  @State pixelMap: image.PixelMap | undefined = undefined;
  @State croppedPointsText: string = '';
  controller: PerspectiveCropController = new PerspectiveCropController();

  async selectImage() {
    try {
      let photoSelectOptions = new photoAccessHelper.PhotoSelectOptions()
      photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;

      let photoPicker = new photoAccessHelper.PhotoViewPicker();
      let result = await photoPicker.select(photoSelectOptions);

      if (result && result.photoUris && result.photoUris.length > 0) {
        let uri = result.photoUris[0];
        let file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
        let imageSource = image.createImageSource(file.fd);
        let newPixelMap = await imageSource.createPixelMap();
        this.pixelMap = newPixelMap;
        this.controller.reset();
        this.croppedPointsText = '';
        fs.closeSync(file);
      }
    } catch (err) {
      console.error('选择图片失败', err);
    }
  }

  build() {
    Column() {
      Text('透视裁剪')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 16, bottom: 16 })

      Stack() {
        if (this.pixelMap) {
          PerspectiveCropView({
            imagePixelMap: $pixelMap,
            controller: this.controller,
          })
        } else {
          Text('请选择图片')
            .fontSize(16)
            .fontColor('#999999')
        }
      }
      .width('90%')
      .layoutWeight(1)
      .backgroundColor('#F5F5F5')
      .borderRadius(16)
      .clip(true)

      Column() {
        if (this.croppedPointsText) {
          Text(this.croppedPointsText)
            .fontSize(14)
            .fontColor('#333333')
            .lineHeight(20)
            .padding(12)
            .width('90%')
            .backgroundColor('#F0F0F0')
            .borderRadius(8)
            .margin({ top: 16, bottom: 16 })
            .textAlign(TextAlign.Center)
        }

        Row() {
          Button('选择图片')
            .onClick(() => {
              this.selectImage();
            })
            .layoutWeight(1)
            .margin({ right: this.pixelMap ? 10 : 0 })

          if (this.pixelMap) {
            Button('获取坐标')
              .onClick(() => {
                let points = this.controller.getPoints();
                if (points) {
                  this.croppedPointsText = `tl: (${Math.round(points.topLeft.x)}, ${Math.round(points.topLeft.y)})\n` +
                    `tr: (${Math.round(points.topRight.x)}, ${Math.round(points.topRight.y)})\n` +
                    `br: (${Math.round(points.bottomRight.x)}, ${Math.round(points.bottomRight.y)})\n` +
                    `bl: (${Math.round(points.bottomLeft.x)}, ${Math.round(points.bottomLeft.y)})`;
                }
              })
              .layoutWeight(1)
              .margin({ right: 10 })

            Button('重置')
              .onClick(() => {
                this.controller.reset();
                this.croppedPointsText = '';
              })
              .layoutWeight(1)
              .backgroundColor($r('sys.color.warning'))
          }
        }
        .width('90%')
        .margin({ top: this.croppedPointsText ? 0 : 16, bottom: 24 })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
}
