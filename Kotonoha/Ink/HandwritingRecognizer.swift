import UIKit
import PencilKit
import Vision

/// On-device Japanese handwriting recognition via Vision. Handwritten Japanese is less reliable than
/// printed text, so callers always offer a self-check reveal as a fallback.
@MainActor
enum HandwritingRecognizer {
    static func image(for drawing: PKDrawing) -> UIImage? {
        guard !drawing.strokes.isEmpty else { return nil }
        let bounds = drawing.bounds.insetBy(dx: -24, dy: -24)
        var ink: UIImage?
        UITraitCollection(userInterfaceStyle: .light).performAsCurrent {
            ink = drawing.image(from: bounds, scale: 2)
        }
        guard let ink else { return nil }
        let renderer = UIGraphicsImageRenderer(size: bounds.size)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: bounds.size))
            ink.draw(in: CGRect(origin: .zero, size: bounds.size))
        }
    }

    /// Returns up to 3 candidate strings, best first.
    static func recognize(_ drawing: PKDrawing) async -> [String] {
        guard let cg = image(for: drawing)?.cgImage else { return [] }
        return await withCheckedContinuation { (cont: CheckedContinuation<[String], Never>) in
            DispatchQueue.global(qos: .userInitiated).async {
                let request = VNRecognizeTextRequest()
                request.recognitionLevel = .accurate
                request.recognitionLanguages = ["ja-JP"]
                request.usesLanguageCorrection = false
                let handler = VNImageRequestHandler(cgImage: cg, options: [:])
                do {
                    try handler.perform([request])
                    let observations = request.results ?? []
                    // Join line-by-line best candidates, plus alternatives for single-line answers.
                    let best = observations.compactMap { $0.topCandidates(1).first?.string }.joined()
                    var all: [String] = best.isEmpty ? [] : [best]
                    if observations.count == 1 {
                        for c in observations[0].topCandidates(3) where !all.contains(c.string) { all.append(c.string) }
                    }
                    cont.resume(returning: all.map { $0.replacingOccurrences(of: " ", with: "") })
                } catch {
                    cont.resume(returning: [])
                }
            }
        }
    }
}
