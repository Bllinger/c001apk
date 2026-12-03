import CoreGraphics

enum MacWindowPlacement {
  private static let openingSize = CGSize(width: 440, height: 956)

  static func minimumSize(in visibleFrame: CGRect) -> CGSize {
    CGSize(width: min(400, visibleFrame.width), height: min(540, visibleFrame.height))
  }

  static func frame(in visibleFrame: CGRect, restoring savedFrame: CGRect? = nil) -> CGRect {
    let requested = savedFrame?.size ?? openingSize
    let minimum = minimumSize(in: visibleFrame)
    let width = min(max(requested.width, minimum.width), visibleFrame.width)
    let height = min(max(requested.height, minimum.height), visibleFrame.height)
    let x = savedFrame?.minX ?? (visibleFrame.midX - width / 2)
    let y = savedFrame?.minY ?? (visibleFrame.midY - height / 2)
    return CGRect(
      x: min(max(x, visibleFrame.minX), visibleFrame.maxX - width),
      y: min(max(y, visibleFrame.minY), visibleFrame.maxY - height),
      width: width, height: height)
  }
}
