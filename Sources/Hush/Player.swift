import AVFoundation
import Foundation
import MediaPlayer

/// Owns playback of the bundled tracks: play/pause, next/previous,
/// shuffle order, volume, and the Now Playing info that makes the
/// keyboard media keys work.
final class Player: NSObject, ObservableObject, AVAudioPlayerDelegate {

    @Published private(set) var tracks: [Track] = []
    @Published private(set) var currentTrack: Track?
    @Published private(set) var isPlaying = false
    @Published private(set) var shuffle = false
    @Published var volume: Float = 0.8 {
        didSet { audioPlayer?.volume = volume; saveVolume() }
    }
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0

    private var audioPlayer: AVAudioPlayer?
    private var order: [Int] = []      // indices into tracks, in play order
    private var position = 0           // index into order
    private var timer: Timer?

    private let volumeKey = "hush.volume"
    private let trackKey = "hush.lastTrack"

    override init() {
        super.init()
        volume = Float(UserDefaults.standard.object(forKey: volumeKey) as? Double ?? 0.8)
        loadManifest()
        order = Array(tracks.indices)
        if let last = UserDefaults.standard.string(forKey: trackKey),
           let idx = tracks.firstIndex(where: { $0.file == last }) {
            position = order.firstIndex(of: idx) ?? 0
        }
        loadCurrent(paused: true)
        setupRemoteCommands()
    }

    // MARK: - Manifest

    private func loadManifest() {
        guard let url = Bundle.main.url(forResource: "tracks", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([Track].self, from: data) else {
            tracks = []
            return
        }
        tracks = decoded
    }

    private func trackURL(_ track: Track) -> URL? {
        // Manifest paths look like "Tracks/01-foo.m4a" relative to Resources.
        Bundle.main.url(forResource: track.file, withExtension: nil)
            ?? Bundle.main.resourceURL?.appendingPathComponent(track.file)
    }

    // MARK: - Playback

    func togglePlayPause() {
        isPlaying ? pause() : play()
    }

    func play() {
        guard audioPlayer != nil else { return }
        audioPlayer?.play()
        isPlaying = true
        startTimer()
        updateNowPlaying()
    }

    func pause() {
        audioPlayer?.pause()
        isPlaying = false
        stopTimer()
        updateNowPlaying()
    }

    func play(track: Track) {
        guard let idx = tracks.firstIndex(of: track) else { return }
        position = order.firstIndex(of: idx) ?? 0
        loadCurrent(paused: false)
    }

    func playNext() {
        guard !order.isEmpty else { return }
        position = (position + 1) % order.count
        loadCurrent(paused: false)
    }

    func playPrevious() {
        guard !order.isEmpty else { return }
        // If more than 3 seconds in, restart the current track first.
        if currentTime > 3 {
            audioPlayer?.currentTime = 0
            currentTime = 0
            return
        }
        position = (position - 1 + order.count) % order.count
        loadCurrent(paused: false)
    }

    func toggleShuffle() {
        shuffle.toggle()
        let current = order.isEmpty ? nil : order[position]
        if shuffle {
            order = tracks.indices.shuffled()
        } else {
            order = Array(tracks.indices)
        }
        if let current {
            position = order.firstIndex(of: current) ?? 0
        }
    }

    private func loadCurrent(paused: Bool) {
        stopTimer()
        guard !tracks.isEmpty, !order.isEmpty,
              let url = trackURL(tracks[order[position]]) else {
            currentTrack = nil
            audioPlayer = nil
            isPlaying = false
            return
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.volume = volume
            player.prepareToPlay()
            audioPlayer = player
            currentTrack = tracks[order[position]]
            duration = player.duration
            currentTime = 0
            UserDefaults.standard.set(currentTrack?.file, forKey: trackKey)
            if paused {
                isPlaying = false
            } else {
                player.play()
                isPlaying = true
                startTimer()
            }
            updateNowPlaying()
        } catch {
            // Skip a track that fails to load and try the next one.
            currentTrack = nil
            audioPlayer = nil
            isPlaying = false
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        playNext()
    }

    // MARK: - Progress timer

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self, let player = self.audioPlayer else { return }
            self.currentTime = player.currentTime
            self.duration = player.duration
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func saveVolume() {
        UserDefaults.standard.set(Double(volume), forKey: volumeKey)
    }

    // MARK: - Now Playing + media keys

    private func setupRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()
        center.playCommand.addTarget { [weak self] _ in
            self?.play()
            return .success
        }
        center.pauseCommand.addTarget { [weak self] _ in
            self?.pause()
            return .success
        }
        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.togglePlayPause()
            return .success
        }
        center.nextTrackCommand.addTarget { [weak self] _ in
            self?.playNext()
            return .success
        }
        center.previousTrackCommand.addTarget { [weak self] _ in
            self?.playPrevious()
            return .success
        }
    }

    private func updateNowPlaying() {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: currentTrack?.title ?? "Hush",
            MPMediaItemPropertyArtist: "Hush — AI-generated instrumental",
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
            info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = currentTime
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }
}
