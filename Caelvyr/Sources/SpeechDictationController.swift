import AVFoundation
import Combine
import Speech

@MainActor
final class SpeechDictationController: ObservableObject {
    @Published private(set) var isStarting = false
    @Published private(set) var isRecording = false
    @Published private(set) var isFinishing = false
    @Published private(set) var recognizedText = ""
    @Published private(set) var initialDraft = ""
    @Published private(set) var errorMessage: String?
    @Published private(set) var usesOnDeviceRecognition = false

    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var installedAudioTap = false
    private var activeRequestID = UUID()
    private var permissionTask: Task<Void, Never>?
    private var durationLimitTask: Task<Void, Never>?

    var statusText: String? {
        if isStarting { return "Preparing voice input…" }
        if isRecording {
            return usesOnDeviceRecognition
                ? "Listening on this Mac · tap the mic to stop"
                : "Listening · Apple may process audio online"
        }
        if isFinishing { return "Finishing transcript…" }
        return nil
    }

    func toggle(initialText: String) {
        if isRecording {
            stopRecording()
            return
        }
        guard !isStarting, !isFinishing else { return }

        let requestID = UUID()
        activeRequestID = requestID
        isStarting = true
        permissionTask = Task { [weak self] in
            await self?.beginRecording(initialText: initialText, requestID: requestID)
        }
    }

    func stopRecording() {
        guard isRecording else { return }
        isRecording = false
        isFinishing = true
        durationLimitTask?.cancel()
        durationLimitTask = nil
        stopAudioCapture()
        recognitionRequest?.endAudio()
        // A stalled speech service must not leave the transcript permanently locked.
        let id = activeRequestID
        durationLimitTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 6_000_000_000)
            guard let self, !Task.isCancelled, self.activeRequestID == id, self.isFinishing else { return }
            self.recognitionTask?.cancel()
            self.completeRecognition(requestID: id)
            self.errorMessage = "Speech timed out. Check the transcript or type instead."
        }
    }

    func cancel() {
        activeRequestID = UUID()
        permissionTask?.cancel()
        permissionTask = nil
        durationLimitTask?.cancel()
        durationLimitTask = nil
        stopAudioCapture()
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        isStarting = false
        isRecording = false
        isFinishing = false
        recognizedText = ""
        initialDraft = ""
        errorMessage = nil
        usesOnDeviceRecognition = false
    }

    private func beginRecording(initialText: String, requestID: UUID) async {
        guard activeRequestID == requestID, !Task.isCancelled else { return }
        initialDraft = initialText
        recognizedText = ""
        errorMessage = nil
        usesOnDeviceRecognition = false
        defer {
            if activeRequestID == requestID {
                isStarting = false
                permissionTask = nil
            }
        }

        let speechStatus = await speechAuthorization()
        guard activeRequestID == requestID else { return }
        guard speechStatus == .authorized else {
            errorMessage = speechStatus == .denied
                ? "Allow Speech Recognition in System Settings, then tap the mic again."
                : "Speech recognition is restricted on this Mac."
            return
        }

        let microphoneAuthorized = await microphoneAuthorization()
        guard activeRequestID == requestID else { return }
        guard microphoneAuthorized else {
            errorMessage = "Allow microphone access in System Settings, then tap the mic again."
            return
        }

        guard let recognizer = SFSpeechRecognizer() else {
            errorMessage = "Apple Speech is unavailable for the current language."
            return
        }
        guard recognizer.isAvailable else {
            errorMessage = "Apple Speech is temporarily unavailable. Try again in a moment."
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        usesOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        if usesOnDeviceRecognition {
            request.requiresOnDeviceRecognition = true
        }

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else {
            errorMessage = "No microphone input is available. Connect a microphone and try again."
            return
        }

        inputNode.installTap(onBus: 0, bufferSize: 1_024, format: format) { buffer, _ in
            request.append(buffer)
        }
        installedAudioTap = true
        recognitionRequest = request
        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self, self.activeRequestID == requestID else { return }
                if let result {
                    self.recognizedText = result.bestTranscription.formattedString
                    if result.isFinal {
                        self.completeRecognition(requestID: requestID)
                        return
                    }
                }
                if let error {
                    self.failRecognition(error, requestID: requestID)
                }
            }
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
            isRecording = true
            durationLimitTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 55_000_000_000)
                guard let self, !Task.isCancelled, self.activeRequestID == requestID, self.isRecording else { return }
                self.errorMessage = "Recording stopped after 55 seconds. Check the transcript before continuing."
                self.stopRecording()
            }
        } catch {
            stopAudioCapture()
            recognitionTask?.cancel()
            recognitionTask = nil
            recognitionRequest = nil
            activeRequestID = UUID()
            isStarting = false
            permissionTask = nil
            errorMessage = error.localizedDescription
        }
    }

    private func speechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        let currentStatus = SFSpeechRecognizer.authorizationStatus()
        guard currentStatus == .notDetermined else { return currentStatus }
        return await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    private func microphoneAuthorization() async -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                AVCaptureDevice.requestAccess(for: .audio) { authorized in
                    continuation.resume(returning: authorized)
                }
            }
        case .denied, .restricted:
            return false
        @unknown default:
            return false
        }
    }

    private func completeRecognition(requestID: UUID) {
        guard activeRequestID == requestID else { return }
        stopAudioCapture()
        durationLimitTask?.cancel()
        durationLimitTask = nil
        recognitionTask = nil
        recognitionRequest = nil
        activeRequestID = UUID()
        isStarting = false
        isRecording = false
        isFinishing = false
    }

    private func failRecognition(_ error: Error, requestID: UUID) {
        guard activeRequestID == requestID else { return }
        stopAudioCapture()
        durationLimitTask?.cancel()
        durationLimitTask = nil
        recognitionTask = nil
        recognitionRequest = nil
        activeRequestID = UUID()
        isStarting = false
        isRecording = false
        isFinishing = false
        errorMessage = error.localizedDescription
    }

    private func stopAudioCapture() {
        if audioEngine.isRunning { audioEngine.stop() }
        if installedAudioTap {
            audioEngine.inputNode.removeTap(onBus: 0)
            installedAudioTap = false
        }
    }
}
