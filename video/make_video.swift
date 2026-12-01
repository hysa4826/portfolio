// 황예슬 포트폴리오 HUD 히어로 배경 영상 v5 — 오버뷰 슬라이드 4장, 움직임 없이 컷으로만 바뀜
// 사용: slides <out.mp4> <W> <H> <초> <이미지...>   (이미지는 자르지 않고 화면 너비에 맞춰 통째로 놓는다)
import AVFoundation; import CoreGraphics; import ImageIO
let a = CommandLine.arguments
let out = a[1], W = Int(a[2])!, H = Int(a[3])!, dur = Double(a[4])!
let imgs = a.dropFirst(5).map { p -> CGImage in let s = CGImageSourceCreateWithURL(URL(fileURLWithPath: p) as CFURL, nil)!; return CGImageSourceCreateImageAtIndex(s, 0, nil)! }
let fps = 30, total = dur * Double(imgs.count)
func makeCtx(_ d: UnsafeMutableRawPointer?, _ bpr: Int) -> CGContext {
  CGContext(data: d, width: W, height: H, bitsPerComponent: 8, bytesPerRow: bpr, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)! }
func draw(_ ctx: CGContext, _ im: CGImage) {
  ctx.setFillColor(CGColor(gray: 0, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: W, height: H))
  let s = min(Double(W) / Double(im.width), Double(H) / Double(im.height))   // contain: 통째로 보이게
  let w = Double(im.width) * s, h = Double(im.height) * s
  ctx.interpolationQuality = .high
  ctx.draw(im, in: CGRect(x: (Double(W) - w) / 2, y: (Double(H) - h) / 2, width: w, height: h))
}
try? FileManager.default.removeItem(atPath: out)
let writer = try! AVAssetWriter(outputURL: URL(fileURLWithPath: out), fileType: .mp4)
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: W, AVVideoHeightKey: H,
  AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 1_500_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoMaxKeyFrameIntervalKey: 30]])
let ad = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: W, kCVPixelBufferHeightKey as String: H])
writer.add(input); writer.startWriting(); writer.startSession(atSourceTime: .zero)
for f in 0..<Int((total * Double(fps)).rounded()) {
  autoreleasepool {
    while !input.isReadyForMoreMediaData { usleep(2000) }
    var pb: CVPixelBuffer?; CVPixelBufferPoolCreatePixelBuffer(nil, ad.pixelBufferPool!, &pb)
    CVPixelBufferLockBaseAddress(pb!, [])
    draw(makeCtx(CVPixelBufferGetBaseAddress(pb!), CVPixelBufferGetBytesPerRow(pb!)), imgs[min(Int(Double(f) / Double(fps) / dur), imgs.count - 1)])
    CVPixelBufferUnlockBaseAddress(pb!, [])
    ad.append(pb!, withPresentationTime: CMTime(value: CMTimeValue(f), timescale: CMTimeScale(fps)))
  }
}
input.markAsFinished(); let sem = DispatchSemaphore(value: 0); writer.finishWriting { sem.signal() }; sem.wait()
print(writer.status == .completed ? "done \(out) \(total)s" : "error \(String(describing: writer.error))")
