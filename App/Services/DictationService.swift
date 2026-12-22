import AVFoundation
import Foundation
import Observation
import RestzeitCore
import Speech

/// Einsprechen von Einträgen. Die Erkennung läuft ausschließlich auf dem iPhone
/// (`requiresOnDeviceRecognition`): Es werden keine Aufnahmen gespeichert und nichts verlässt das Gerät.
/// Unterstützt das Gerät das für die gewählte Sprache nicht, verweist die App auf Siri und die Tastatur.
@MainActor
@Observable
final class DictationService {
    enum Phase: Equatable {
        case idle
        case listening
        case unavailable(String)
    }

    private(set) var phase: Phase = .idle
    private(set) var transcript = ""

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var task: SFSpeechRecognitionTask?
    @ObservationIgnored private var silenceTimer: Task<Void, Never>?

    var isListening: Bool { phase == .listening }

    static var fallbackHint: String {
        L("Sag stattdessen „Hey Siri, neuer Eintrag in \(AppInfo.name)“ oder tippe auf das Mikrofon der Tastatur.",
          "Say “Hey Siri, new entry in \(AppInfo.name)” instead, or tap the microphone on the keyboard.")
    }

    func toggle() async {
        if isListening { stop() } else { await start() }
    }

    func start() async {
        guard !isListening else { return }
        transcript = ""
        guard await Self.requestAccess() else {
            phase = .unavailable(
                L("\(AppInfo.name) darf das Mikrofon oder die Spracherkennung nicht verwenden. Du kannst das in den iOS-Einstellungen unter „\(AppInfo.name)“ erlauben.",
                  "\(AppInfo.name) is not allowed to use the microphone or speech recognition. You can allow it in iOS Settings under “\(AppInfo.name)”.")
            )
            return
        }
        let locale = Locale(identifier: L10n.language == .de ? "de-DE" : "en-US")
        guard let recognizer = SFSpeechRecognizer(locale: locale), recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
            phase = .unavailable(
                L("Die Spracherkennung direkt auf dem iPhone ist für diese Sprache nicht verfügbar. ",
                  "On-device speech recognition is not available for this language. ") + Self.fallbackHint
            )
            return
        }
        do {
            try listen(with: recognizer)
            phase = .listening
        } catch {
            cleanUp()
            phase = .unavailable(L("Das Mikrofon ist gerade nicht verfügbar.", "The microphone is not available right now."))
        }
    }

    func stop() {
        guard isListening else { return }
        cleanUp()
        phase = .idle
    }

    private func listen(with recognizer: SFSpeechRecognizer) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        self.request = request

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw CocoaError(.featureUnsupported) }
        Self.connect(input, format: format, to: request)
        engine.prepare()
        try engine.start()

        task = Self.recognize(request, with: recognizer) { [weak self] text, isFinal, failed in
            Task { @MainActor in
                self?.received(text: text, isFinal: isFinal, failed: failed)
            }
        }
        waitForSilence(seconds: 6)
    }

    private func received(text: String?, isFinal: Bool, failed: Bool) {
        guard isListening else { return }
        if let text, !text.isEmpty {
            transcript = text
            waitForSilence(seconds: 1.8)
        }
        if isFinal || failed { stop() }
    }

    /// Hört von selbst auf, wenn nichts mehr gesagt wird.
    private func waitForSilence(seconds: Double) {
        silenceTimer?.cancel()
        silenceTimer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            self?.stop()
        }
    }

    private func cleanUp() {
        silenceTimer?.cancel()
        silenceTimer = nil
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // Ton und Erkennung melden sich auf eigenen Threads. Diese Funktionen gehören deshalb
    // bewusst nicht zum Hauptthread.

    nonisolated private static func connect(
        _ input: AVAudioInputNode, format: AVAudioFormat, to request: SFSpeechAudioBufferRecognitionRequest
    ) {
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
    }

    nonisolated private static func recognize(
        _ request: SFSpeechAudioBufferRecognitionRequest,
        with recognizer: SFSpeechRecognizer,
        update: @escaping @Sendable (String?, Bool, Bool) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            update(result?.bestTranscription.formattedString, result?.isFinal ?? false, error != nil)
        }
    }

    nonisolated private static func requestAccess() async -> Bool {
        let speech: SFSpeechRecognizerAuthorizationStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard speech == .authorized else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }
}
