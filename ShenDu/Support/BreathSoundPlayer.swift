import AVFoundation

/// The background sound for the breathing exercise. Each is a one-minute field recording
/// in `ShenDu/Sounds/`; see the README for where they come from.
enum BreathSound: String, CaseIterable, Identifiable {
    case ocean, forest, pond

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ocean: "Ocean waves"
        case .forest: "Forest at dawn"
        case .pond: "Pond at dusk"
        }
    }

    var symbol: String {
        switch self {
        case .ocean: "water.waves"
        case .forest: "bird"
        case .pond: "moon.stars"
        }
    }

    /// Evens out the recordings, which are not equally loud: the dawn chorus is quieter
    /// than the other two and cannot be raised without distorting its loudest birdsong.
    fileprivate var gain: Float {
        switch self {
        case .ocean, .pond: 0.55
        case .forest: 1
        }
    }

    fileprivate var url: URL? {
        Bundle.main.url(forResource: rawValue, withExtension: "m4a")
    }
}

/// Plays the breathing sound. Owned by the breathing screen: `play` when it appears,
/// `breathe` with each phase, `stop` when it goes away.
///
/// Starting and stopping audio hardware can take a noticeable moment, so that work happens
/// on a queue of its own and never holds up the screen.
final class BreathSoundPlayer: @unchecked Sendable {
    /// The sound sits a little lower at the end of the out-breath and rises as you breathe in.
    private static let quietest: Float = 0.6

    private let queue = DispatchQueue(label: "BreathSoundPlayer")

    // Everything below is only touched on `queue`.
    private var player: AVAudioPlayer?
    private var sound: BreathSound?
    private var breath: Float = 0
    /// Goes up with every play/stop, so a delayed shutdown can tell it has been overtaken.
    private var generation = 0

    private func volume(for sound: BreathSound) -> Float {
        sound.gain * (Self.quietest + (1 - Self.quietest) * breath)
    }

    /// Starts or switches the sound, fading in.
    func play(_ newSound: BreathSound) {
        queue.async { [self] in
            guard newSound != sound || player == nil else { return }
            generation += 1
            fadeOutCurrent()
            sound = newSound
            do {
                // .playback so the sound is heard even with the silent switch on: it is the
                // point of the screen. It mixes with (rather than stops) other audio.
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .default, options: .mixWithOthers)
                try session.setActive(true)

                guard let url = newSound.url else { return }
                let new = try AVAudioPlayer(contentsOf: url)
                new.numberOfLoops = -1
                new.volume = 0
                new.play()
                new.setVolume(volume(for: newSound), fadeDuration: 1.5)
                player = new
            } catch {
                // No sound is not worth interrupting a breathing exercise for.
                player = nil
            }
        }
    }

    /// Follow the breath: 1 at the top of the in-breath, 0 at the end of the out-breath.
    func breathe(to level: Float, over seconds: Double) {
        queue.async { [self] in
            breath = min(max(level, 0), 1)
            if let player, let sound {
                player.setVolume(volume(for: sound), fadeDuration: seconds)
            }
        }
    }

    /// Fades out, then releases the audio hardware so other apps' audio returns to full volume.
    func stop() {
        queue.async { [self] in
            guard player != nil else { return }
            generation += 1
            let mine = generation
            fadeOutCurrent()
            sound = nil
            breath = 0
            queue.asyncAfter(deadline: .now() + 1) { [self] in
                guard generation == mine else { return }
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            }
        }
    }

    /// Fades the current player out and lets go of it once it is silent.
    private func fadeOutCurrent() {
        guard let old = player else { return }
        player = nil
        old.setVolume(0, fadeDuration: 0.8)
        queue.asyncAfter(deadline: .now() + 0.9) { old.stop() }
    }
}
