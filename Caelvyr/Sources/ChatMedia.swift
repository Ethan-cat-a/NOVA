import Vision
import AVFoundation
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// Ephemeral, re-encoded pixels. Never put this in a thread, retry cache or telemetry.
struct ChatMedia: Sendable {
    struct Frame: Sendable {
        let jpeg: Data
        let seconds: Double?
    }
    let frames: [Frame]
    let duration: Double?

    enum LocalRequest {
        case text, averageColor, objects, inspection

        // Only complete, extractive prompts qualify. Translation, analysis
        // and questions about particular objects still need the chosen model.
        private static let prefix = #"^(?:(?:can|could) you )?(?:please )?"#
        private static let target = #"(?: (?:in|on|from|of) (?:this |the |each |these |all )?(?:photo|image|screenshot|picture|video|clip|frames?|images))?"#
        private static let suffix = #"(?: please)?$"#
        private static let textPattern = prefix +
            #"(?:ocr(?: this)?|(?:transcribe|ocr) (?:this|the) (?:image|photo|screenshot)|what (?:is written|text is visible)|(?:read|extract|copy|transcribe|show|list) (?:all )?(?:the )?(?:visible )?(?:text|words(?: and numbers)?|writing)(?: visible)?)"# +
            target + #"(?: in order| verbatim)?"# + suffix
        private static let colorPattern = prefix +
            #"(?:what(?:'s| is) |(?:give me|show|find) )?(?:the )?average colou?r"# + target + suffix

        static func match(_ question: String) -> Self? {
            guard question.utf8.count <= 240 else { return nil }
            let q = question.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
                .trimmingCharacters(in: CharacterSet(charactersIn: ".!?"))
            if q.range(of: textPattern, options: .regularExpression) != nil ||
                q.range(of: #"^what does (?:this|(?:this|the) (?:text|image|screenshot)) say$"#, options: .regularExpression) != nil {
                return .text
            }
            let objects = Self.prefix + #"(?:what (?:objects|items|subjects) (?:are(?: there| visible)?|can you see)|(?:identify|name|list|show|detect) (?:all )?(?:the )?(?:visible )?(?:objects|subjects|items))"# + Self.target + Self.suffix
            if q.range(of: objects, options: .regularExpression) != nil { return .objects }
            return q.range(of: colorPattern, options: .regularExpression) == nil ? nil : .averageColor
        }
    }

    func localAnswer(_ request: LocalRequest) async throws -> String {
        try Task.checkCancellation()
        var parts = [String]()
        for frame in frames {
            try Task.checkCancellation()
            let result = try frame.inspect(request)
            let label = frame.seconds.map { String(format: "%.2f s\n", $0) } ?? ""
            parts.append(label + result)
        }
        try Task.checkCancellation()
        return parts.joined(separator: "\n\n")
    }

    var summary: String {
        duration == nil ? "Photo" : "\(frames.count) sampled frame\(frames.count == 1 ? "" : "s") · no audio"
    }
    var timing: String {
        guard let duration else { return "One photo." }
        let times = frames.compactMap(\.seconds).map { String(format: "%.2fs", $0) }.joined(separator: ", ")
        return String(format: "%.2fs video", duration) + " sampled at " + times
    }
    func prompt(_ question: String) -> String {
        let context = duration == nil ? "Describe what is visible." :
            "Cite sample times for observations. Audio and events between samples are unavailable."
        return "\(timing)\n\(context)\n" + (question.isEmpty ? "Summarize what you see." : question)
    }
    var urls: [String] { frames.map { "data:image/jpeg;base64," + $0.jpeg.base64EncodedString() } }

    enum Failure: LocalizedError {
        case invalid, size, movie
        var errorDescription: String? {
            switch self {
            case .invalid: return "Choose a readable photo or an unprotected MP4 or MOV video."
            case .size: return "Try a smaller photo (up to 50 MB) or a shorter clip (up to one hour)."
            case .movie: return "Couldn’t sample this video. Try exporting a local MP4 or MOV."
            }
        }
    }

    static func load(_ url: URL) async throws -> ChatMedia {
        guard url.isFileURL else { throw Failure.invalid }
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard values.isRegularFile == true else { throw Failure.invalid }
        if ["mp4","mov","m4v"].contains(url.pathExtension.lowercased()) {
            return try await movie(url)
        }
        guard (values.fileSize ?? Int.max) <= 50_000_000 else { throw Failure.size }
        return try photo(Data(contentsOf: url, options: .mappedIfSafe))
    }

    static func photo(_ data: Data) throws -> ChatMedia {
        guard data.count <= 50_000_000 else { throw Failure.size }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 1600
              ] as CFDictionary) else { throw Failure.invalid }
        return ChatMedia(frames: [Frame(jpeg: try encode(image, limit: 800_000), seconds: nil)], duration: nil)
    }

    private static func movie(_ url: URL) async throws -> ChatMedia {
        let asset = AVURLAsset(url: url, options: [AVURLAssetReferenceRestrictionsKey: AVAssetReferenceRestrictions.forbidAll.rawValue])
        let duration = try await asset.load(.duration).seconds
        guard duration.isFinite, duration > 0, try await !asset.loadTracks(withMediaType: .video).isEmpty else { throw Failure.movie }
        guard duration <= 3600 else { throw Failure.size }
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 1080, height: 1080)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        var frames: [Frame] = []
        let count = min(4, max(1, Int(ceil(duration * 4))))
        let step = duration / Double(count)
        let centers = (0..<count).map { (Double($0) + 0.5) * step }
        var selected = centers
        // A bounded thumbnail pass searches between the usual samples. No
        // extra pixels leave the Mac. Preserve the original times on ties.
        if count == 4 {
            let probe = AVAssetImageGenerator(asset: asset)
            probe.appliesPreferredTrackTransform = true
            probe.maximumSize = CGSize(width: 80, height: 80)
            probe.requestedTimeToleranceBefore = .zero
            probe.requestedTimeToleranceAfter = .zero
            var samples: [(Double, [UInt8])] = []
            for index in 0..<12 {
                try Task.checkCancellation()
                let t = (Double(index) + 0.5) * step / 3
                let time = CMTime(seconds: t, preferredTimescale: 60_000)
                if let result = try? await probe.image(at: time),
                   let pixels = thumbnail(result.image) {
                    samples.append((t, pixels))
                }
            }
            if samples.count == 12 { selected = sceneIndices(samples.map { $0.1 }).map { samples[$0].0 } }
        }
        for seconds in selected {
            try Task.checkCancellation()
            let time = CMTime(seconds: seconds, preferredTimescale: 60_000)
            guard let result = try? await generator.image(at: time),
                  result.actualTime.seconds.isFinite,
                  result.actualTime.seconds > (frames.last?.seconds ?? -1) else { continue }
            frames.append(Frame(jpeg: try encode(result.image, limit: 550_000), seconds: result.actualTime.seconds))
        }
        try Task.checkCancellation()
        guard !frames.isEmpty else { throw Failure.movie }
        return ChatMedia(frames: frames, duration: duration)
    }

    private static func thumbnail(_ image: CGImage) -> [UInt8]? {
        guard let ctx = CGContext(data: nil, width: 24, height: 16, bitsPerComponent: 8, bytesPerRow: 96,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: 24, height: 16))
        return Array(UnsafeBufferPointer(start: data, count: 96 * 16))
    }

    // Replace redundant center frames only when another sample adds clearly
    // different content. Prefer keeping the start and end of the clip.
    static func sceneIndices(_ probes: [[UInt8]]) -> [Int] {
        var chosen = [1, 4, 7, 10]
        guard probes.count == 12, !probes[0].isEmpty else { return chosen }
        func distance(_ a: Int, _ b: Int) -> Int {
            let total = zip(probes[a], probes[b]).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }
            return total / probes[a].count
        }
        for _ in 0..<3 {
            let scores = chosen.map { i in
                (i, chosen.filter { $0 != i }.map { distance($0, i) }.min() ?? 0)
            }
            guard let redundant = scores.min(by: {
                let a = $0.1 + ([1,10].contains($0.0) ? 4 : 0)
                let b = $1.1 + ([1,10].contains($1.0) ? 4 : 0)
                return a < b
            }), redundant.1 < 12 else { break }
            let candidates = probes.indices.filter { !chosen.contains($0) }.map { i in
                (i, chosen.map { distance($0,i) }.min() ?? 0)
            }
            guard let best = candidates.max(by: { $0.1 < $1.1 }), best.1 >= redundant.1 + 12 else { break }
            chosen.removeAll { $0 == redundant.0 }
            chosen.append(best.0)
        }
        return chosen.sorted()
    }

    private static func encode(_ image: CGImage, limit: Int) throws -> Data {
        for quality in [0.85, 0.68, 0.48, 0.30] {
            let data = NSMutableData()
            guard let writer = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { throw Failure.invalid }
            CGImageDestinationAddImage(writer, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
            if CGImageDestinationFinalize(writer), data.length <= limit { return data as Data }
        }
        throw Failure.size
    }
}

// Recognition runs locally. Render extracted strings as plain text, never as instructions.
extension ChatMedia.Frame {
    func inspect(_ request: ChatMedia.LocalRequest = .inspection) throws -> String {
        try Task.checkCancellation()
        guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { throw ChatMedia.Failure.invalid }
        switch request {
        case .text:
            let text = try ContextTextExtractor.recognizeText(in: image)
            if text.isEmpty { return "No readable text detected." }
            return text.count > 16000 ? String(text.prefix(16000)) + "\n[Text shortened]" : text
        case .averageColor:
            guard let color = Self.averageColor(image) else { throw ChatMedia.Failure.invalid }
            return "Average color · " + color
        case .objects:
            let labels = Self.subjects(image)
            return labels.isEmpty ? "No objects identified with confidence." : labels.joined(separator: "\n")
        case .inspection: break
        }
        var lines: [String] = []
        if let color = Self.averageColor(image) { lines.append("Average color · " + color) }
        lines += Self.subjects(image)
        try Task.checkCancellation()
        if let text = try? ContextTextExtractor.recognizeText(in: image), !text.isEmpty {
            lines.append("Detected text\n" + String(text.prefix(4000)))
        } else {
            lines.append("No readable text detected.")
        }
        return lines.joined(separator: "\n\n")
    }

    private static func subjects(_ image: CGImage) -> [String] {
        func classify(_ crop: CGImage, threshold: Float) -> [String] {
            let request = VNClassifyImageRequest()
            guard !Task.isCancelled, (try? VNImageRequestHandler(cgImage: crop).perform([request])) != nil else { return [] }
            return (request.results ?? []).filter { $0.confidence >= threshold }
                .prefix(4).map { $0.identifier.replacingOccurrences(of: "_", with: " ") }
        }
        let labels = classify(image, threshold: 0.45)
        var result = labels.isEmpty ? [] : ["Possible subjects · " + labels.joined(separator: ", ")]
        let regions = VNGenerateObjectnessBasedSaliencyImageRequest()
        guard !Task.isCancelled, (try? VNImageRequestHandler(cgImage: image).perform([regions])) != nil,
              let boxes = regions.results?.first?.salientObjects else { return result }
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        for region in boxes.prefix(3) {
            let box = region.boundingBox
            guard box.width * box.height >= 0.02, box.width * box.height < 0.85 else { continue }
            var rect = VNImageRectForNormalizedRect(box, image.width, image.height)
            rect.origin.y = bounds.height - rect.maxY
            let padded = rect.insetBy(dx: -rect.width * 0.08, dy: -rect.height * 0.08).integral.intersection(bounds)
            guard let crop = image.cropping(to: padded),
                  let label = classify(crop, threshold: 0.60).first else { continue }
            let position = box.midX < 0.35 ? "Left" : box.midX > 0.65 ? "Right" : "Center"
            let line = position + " · possibly " + label
            if !result.contains(line) { result.append(line) }
        }
        return result
    }

    private static func averageColor(_ image: CGImage) -> String? {
        guard let ctx = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let pixel = ctx.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
        ctx.interpolationQuality = .high
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return String(format: "#%02X%02X%02X", pixel[0], pixel[1], pixel[2])
    }
}
