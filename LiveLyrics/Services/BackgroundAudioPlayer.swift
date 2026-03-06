import AVFoundation

final class BackgroundAudioPlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = BackgroundAudioPlayer()

    private var player: AVAudioPlayer?
    private var isRunning = false

    private override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
    }

    func start() {
        guard !isRunning else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
            try session.setActive(true)
        } catch {
            print("[BackgroundAudio] Session error: \(error)")
            return
        }

        guard let url = silentFileURL() else {
            print("[BackgroundAudio] Failed to create silent audio file")
            return
        }

        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.delegate = self
            p.numberOfLoops = -1
            p.volume = 0.01
            p.prepareToPlay()
            p.play()
            player = p
            isRunning = true
            print("[BackgroundAudio] Started — app will stay alive in background")
        } catch {
            print("[BackgroundAudio] Player error: \(error)")
        }
    }

    func stop() {
        guard isRunning else { return }
        player?.stop()
        player = nil
        isRunning = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        print("[BackgroundAudio] Stopped")
    }

    // MARK: - Interruption handling

    @objc private func handleInterruption(_ note: Notification) {
        guard isRunning,
              let info = note.userInfo,
              let typeVal = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeVal) else { return }

        if type == .ended {
            try? AVAudioSession.sharedInstance().setActive(true)
            player?.play()
            print("[BackgroundAudio] Resumed after interruption")
        }
    }

    // MARK: - Silent WAV generator

    private func silentFileURL() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("livelyrics_silence_v2.wav")
        if FileManager.default.fileExists(atPath: url.path) { return url }

        let sampleRate: UInt32 = 8000
        let numSamples: UInt32 = 8000
        let bitsPerSample: UInt16 = 16
        let channels: UInt16 = 1
        let blockAlign = channels &* (bitsPerSample / 8)
        let byteRate = sampleRate &* UInt32(blockAlign)
        let dataSize = numSamples &* UInt32(blockAlign)

        var d = Data()
        d.reserveCapacity(44 + Int(dataSize))

        d.append(contentsOf: [0x52, 0x49, 0x46, 0x46]) // "RIFF"
        appendLE32(&d, 36 &+ dataSize)
        d.append(contentsOf: [0x57, 0x41, 0x56, 0x45]) // "WAVE"

        d.append(contentsOf: [0x66, 0x6D, 0x74, 0x20]) // "fmt "
        appendLE32(&d, 16)
        appendLE16(&d, 1)            // PCM
        appendLE16(&d, channels)
        appendLE32(&d, sampleRate)
        appendLE32(&d, byteRate)
        appendLE16(&d, blockAlign)
        appendLE16(&d, bitsPerSample)

        d.append(contentsOf: [0x64, 0x61, 0x74, 0x61]) // "data"
        appendLE32(&d, dataSize)
        d.append(Data(count: Int(dataSize)))

        do {
            try d.write(to: url)
            return url
        } catch {
            print("[BackgroundAudio] WAV write error: \(error)")
            return nil
        }
    }

    private func appendLE32(_ data: inout Data, _ value: UInt32) {
        var v = value.littleEndian
        withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
    }

    private func appendLE16(_ data: inout Data, _ value: UInt16) {
        var v = value.littleEndian
        withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
    }
}
