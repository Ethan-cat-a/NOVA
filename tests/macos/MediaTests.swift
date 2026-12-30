import AVFoundation
import Foundation

enum MediaTests {
    // Four uniform color swatches, one per second. No audio or user files.
    static func sample(in directory: URL, type: AVFileType, brief: Bool = false) async throws -> ChatMedia {
        let url = directory.appendingPathComponent(brief ? "brief.mp4" : type == .mp4 ? "fixture.mp4" : "fixture.mov")
        let writer = try AVAssetWriter(outputURL: url, fileType: type)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: 128, AVVideoHeightKey: 96
        ])
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 128, kCVPixelBufferHeightKey as String: 96
        ])
        writer.add(input)
        precondition(writer.startWriting())
        writer.startSession(atSourceTime: .zero)
        let colors: [UInt32] = [0xffff0000, 0xff00ff00, 0xff0000ff, 0xffffff00]
        for index in 0..<16 {
            for _ in 0..<500 where !input.isReadyForMoreMediaData { try await Task.sleep(nanoseconds: 2_000_000) }
            var buffer: CVPixelBuffer?
            precondition(CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &buffer) == kCVReturnSuccess)
            let pixel = buffer!
            CVPixelBufferLockBaseAddress(pixel, [])
            let count = CVPixelBufferGetBytesPerRow(pixel) * 96 / 4
            CVPixelBufferGetBaseAddress(pixel)!.assumingMemoryBound(to: UInt32.self).initialize(repeating: colors[brief ? (index == 3 ? 1 : 0) : index / 4], count: count)
            CVPixelBufferUnlockBaseAddress(pixel, [])
            precondition(adaptor.append(pixel, withPresentationTime: CMTime(value: Int64(index), timescale: 4)))
        }
        writer.endSession(atSourceTime: CMTime(value: 4, timescale: 1))
        input.markAsFinished()
        await writer.finishWriting()
        precondition(writer.status == .completed)
        let media = try await ChatMedia.load(url)
        if brief {
            precondition(media.frames.count == 4)
            let shot = media.frames.first { $0.seconds == 0.75 }!
            let result = try shot.inspect(.averageColor)
            let rgb = Int(result.split(separator: "#")[1].prefix(6), radix: 16)!
            precondition((rgb >> 8) & 255 > 190 && rgb >> 16 < 80 && rgb & 255 < 80)
            return media
        }
        precondition(media.frames.count == 4 && Set(media.urls).count == 4)
        precondition(media.frames.compactMap(\.seconds) == [0.5, 1.5, 2.5, 3.5])
        precondition(media.urls.allSatisfy { $0.hasPrefix("data:image/jpeg;base64,/9j/") && $0.count < 1_100_000 })
        precondition(media.urls.joined().count < 3_000_000)
        return media
    }
}
