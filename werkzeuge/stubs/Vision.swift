import Foundation
import CoreGraphics
public class VNRequest: NSObject {}; public class VNObservation: NSObject {}
public class VNRecognizedText: NSObject { public var string: String { "" }; public var confidence: Float { 1 } }
public class VNRecognizedTextObservation: VNObservation { public func topCandidates(_ n: Int) -> [VNRecognizedText] { [] }; public var boundingBox: CGRect { .zero } }
public enum VNRequestTextRecognitionLevel: Int, Sendable { case accurate, fast }
public class VNRecognizeTextRequest: VNRequest { public override init() {}; public var recognitionLevel: VNRequestTextRecognitionLevel = .accurate; public var usesLanguageCorrection = true; public var recognitionLanguages: [String] = []; public var automaticallyDetectsLanguage = false; public var results: [VNRecognizedTextObservation]? { nil } }
public class VNImageRequestHandler: NSObject { public init(data: Data, options: [AnyHashable: Any] = [:]) {}; public init(url: URL, options: [AnyHashable: Any] = [:]) {}; public init(cgImage: CGImage, options: [AnyHashable: Any] = [:]) {}; public func perform(_ r: [VNRequest]) throws {} }
