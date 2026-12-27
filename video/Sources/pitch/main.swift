import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

// pitch film <out.mp4>              the whole video
// pitch gif <out.gif>               the short silent loop for the README
// pitch card <out.png>              the picture for shared links, 1280 by 640
// pitch still <seconds> <out.png>   one frame
// pitch sheet <from> <to> <step> <out.png>   many small frames in one picture

@MainActor func image(at t: Double, scale: CGFloat = 1) -> CGImage {
  let renderer = ImageRenderer(content: Film(t: t).frame(width: canvas.width, height: canvas.height).clipped())
  renderer.scale = scale
  renderer.isOpaque = true
  return renderer.cgImage!
}

func write(_ image: CGImage, to path: String) {
  let target = CGImageDestinationCreateWithURL(URL(filePath: path) as CFURL, UTType.png.identifier as CFString, 1, nil)!
  CGImageDestinationAddImage(target, image, nil)
  CGImageDestinationFinalize(target)
}

func sampleBuffer(_ sound: Sound, from first: Int, count: Int, format: CMAudioFormatDescription) -> CMSampleBuffer {
  var samples = [Float](repeating: 0, count: count * 2)
  for index in 0..<count {
    samples[index * 2] = sound.left[first + index]
    samples[index * 2 + 1] = sound.right[first + index]
  }
  let bytes = samples.count * 4
  var block: CMBlockBuffer?
  CMBlockBufferCreateWithMemoryBlock(
    allocator: nil, memoryBlock: nil, blockLength: bytes, blockAllocator: nil, customBlockSource: nil, offsetToData: 0,
    dataLength: bytes, flags: kCMBlockBufferAssureMemoryNowFlag, blockBufferOut: &block)
  CMBlockBufferReplaceDataBytes(with: samples, blockBuffer: block!, offsetIntoDestination: 0, dataLength: bytes)
  var buffer: CMSampleBuffer?
  CMAudioSampleBufferCreateReadyWithPacketDescriptions(
    allocator: nil, dataBuffer: block!, formatDescription: format, sampleCount: count,
    presentationTimeStamp: CMTime(value: CMTimeValue(first), timescale: CMTimeScale(Sound.rate)), packetDescriptions: nil,
    sampleBufferOut: &buffer)
  return buffer!
}

struct Stalled: Error {}

/// Waits until the writer wants more. Gives up after 20 seconds instead of hanging.
func ready(_ input: AVAssetWriterInput, _ writer: AVAssetWriter) async throws {
  let start = ContinuousClock.now
  while !input.isReadyForMoreMediaData {
    if let error = writer.error { throw error }
    if start.duration(to: .now) > .seconds(20) { throw Stalled() }
    try await Task.sleep(for: .milliseconds(2))
  }
}

@MainActor func film(to path: String) async throws {
  let url = URL(filePath: path)
  try? FileManager.default.removeItem(at: url)
  let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
  writer.shouldOptimizeForNetworkUse = true
  let video = AVAssetWriterInput(
    mediaType: .video,
    outputSettings: [
      AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: canvas.width, AVVideoHeightKey: canvas.height,
      AVVideoColorPropertiesKey: [
        AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2, AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
        AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
      ],
      // GitHub takes videos up to 10 MB on a free plan.
      AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: 1_000_000, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel, AVVideoMaxKeyFrameIntervalKey: 150,
      ],
    ])
  let adaptor = AVAssetWriterInputPixelBufferAdaptor(
    assetWriterInput: video,
    sourcePixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA, kCVPixelBufferWidthKey as String: canvas.width,
      kCVPixelBufferHeightKey as String: canvas.height,
    ])
  let audio = AVAssetWriterInput(
    mediaType: .audio,
    outputSettings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: Sound.rate, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 128_000])
  writer.add(video)
  writer.add(audio)
  writer.startWriting()
  writer.startSession(atSourceTime: .zero)

  let sound = soundtrack()
  var layout = AudioStreamBasicDescription(
    mSampleRate: Sound.rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked,
    mBytesPerPacket: 8, mFramesPerPacket: 1, mBytesPerFrame: 8, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
  var described: CMAudioFormatDescription?
  CMAudioFormatDescriptionCreate(
    allocator: nil, asbd: &layout, layoutSize: 0, layout: nil, magicCookieSize: 0, magicCookie: nil, extensions: nil, formatDescriptionOut: &described)
  let format = described!

  // Sound and picture are fed side by side, because the writer holds one back until the other catches up.
  let soundDone = Task.detached {
    var heard = 0
    while heard < sound.left.count {
      try await ready(audio, writer)
      let size = min(4800, sound.left.count - heard)
      audio.append(sampleBuffer(sound, from: heard, count: size, format: format))
      heard += size
    }
    audio.markAsFinished()
  }

  let fps = 30
  let count = Int(Film.length * Double(fps))
  for index in 0..<count {
    let t = Double(index) / Double(fps)
    try await ready(video, writer)
    autoreleasepool {
      var buffer: CVPixelBuffer?
      CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer)
      CVPixelBufferLockBaseAddress(buffer!, [])
      let context = CGContext(
        data: CVPixelBufferGetBaseAddress(buffer!), width: Int(canvas.width), height: Int(canvas.height), bitsPerComponent: 8,
        bytesPerRow: CVPixelBufferGetBytesPerRow(buffer!), space: CGColorSpace(name: CGColorSpace.sRGB)!,  // Unconverted, so browsers show the same colours as the GIF.
        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
      context.draw(image(at: t), in: CGRect(origin: .zero, size: canvas))
      CVPixelBufferUnlockBaseAddress(buffer!, [])
      adaptor.append(buffer!, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: CMTimeScale(fps)))
    }
    if index.isMultiple(of: 300) { print("\(index) of \(count) frames") }
  }
  video.markAsFinished()
  try await soundDone.value
  await writer.finishWriting()
  if let error = writer.error { throw error }
}

@MainActor func gif(to path: String) {
  let fps = 12.5
  let times = Film.loop.flatMap { cut in stride(from: cut.lowerBound, to: cut.upperBound, by: 1 / fps) }
  let target = CGImageDestinationCreateWithURL(URL(filePath: path) as CFURL, UTType.gif.identifier as CFString, times.count, nil)!
  CGImageDestinationSetProperties(target, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
  for t in times {
    autoreleasepool {
      CGImageDestinationAddImage(
        target, image(at: t, scale: 0.4375), [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / fps]] as CFDictionary)
    }
  }
  CGImageDestinationFinalize(target)
}

@MainActor func sheet(_ from: Double, _ to: Double, _ step: Double, _ path: String) {
  let times = Array(stride(from: from, to: to, by: step))
  let columns = 5
  let width = 480
  let height = 270
  let rows = (times.count + columns - 1) / columns
  let context = CGContext(
    data: nil, width: columns * (width + 6), height: rows * (height + 6), bitsPerComponent: 8, bytesPerRow: 0,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  for (index, t) in times.enumerated() {
    let small = image(at: t, scale: 0.5)
    context.draw(small, in: CGRect(x: index % columns * (width + 6), y: (rows - 1 - index / columns) * (height + 6), width: width, height: height))
  }
  write(context.makeImage()!, to: path)
}

let arguments = CommandLine.arguments
switch arguments.dropFirst().first {
case "film": try await film(to: arguments[2])
case "gif": gif(to: arguments[2])
case "card":
  let renderer = ImageRenderer(content: Film(t: 59).frame(width: canvas.width, height: canvas.height).frame(width: 1920, height: 960).clipped())
  renderer.scale = 2.0 / 3
  write(renderer.cgImage!, to: arguments[2])
case "still": write(image(at: Double(arguments[2])!), to: arguments[3])
case "sheet": sheet(Double(arguments[2])!, Double(arguments[3])!, Double(arguments[4])!, arguments[5])
default: print("usage: pitch film|gif|card|still|sheet ...")
}
