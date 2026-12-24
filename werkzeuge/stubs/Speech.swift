import Foundation
import AVFoundation
public enum SFSpeechRecognizerAuthorizationStatus: Int, Sendable { case notDetermined, denied, restricted, authorized }
public class SFTranscription: NSObject, @unchecked Sendable { public var formattedString: String { "" } }
public class SFSpeechRecognitionResult: NSObject, @unchecked Sendable { public var bestTranscription: SFTranscription { SFTranscription() }; public var isFinal: Bool { false } }
public class SFSpeechRecognitionTask: NSObject, @unchecked Sendable { public func cancel() {}; public func finish() {} }
public class SFSpeechRecognitionRequest: NSObject { public var requiresOnDeviceRecognition = false; public var shouldReportPartialResults = true; public var addsPunctuation = false; public var taskHint: SFSpeechRecognitionTaskHint = .unspecified; public var contextualStrings: [String] = [] }
public enum SFSpeechRecognitionTaskHint: Int, Sendable { case unspecified, dictation, search, confirmation }
public class SFSpeechAudioBufferRecognitionRequest: SFSpeechRecognitionRequest { public override init() {}; public func append(_ b: AVAudioPCMBuffer) {}; public func endAudio() {} }
public class SFSpeechRecognizer: NSObject, @unchecked Sendable { public init?(locale: Locale) {}; public var isAvailable: Bool { true }; public var supportsOnDeviceRecognition: Bool { true }; public class func authorizationStatus() -> SFSpeechRecognizerAuthorizationStatus { .denied }; public class func requestAuthorization(_ h: @escaping (SFSpeechRecognizerAuthorizationStatus) -> Void) {}; public func recognitionTask(with: SFSpeechRecognitionRequest, resultHandler: @escaping (SFSpeechRecognitionResult?, (any Error)?) -> Void) -> SFSpeechRecognitionTask { fatalError() } }
