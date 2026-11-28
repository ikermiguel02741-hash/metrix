import Foundation
import AVFoundation
import MediaPlayer

struct Track: Identifiable, Codable, Equatable {
    var id = UUID()
    var file: String
    var title: String
    var artist: String
    var duration: Double
}

func mmss(_ s: Double) -> String {
    let t = Int(s.isFinite ? max(s, 0) : 0)
    return String(format: "%02d:%02d", t / 60, t % 60)
}

final class Player: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var tracks: [Track] = []
    @Published var current: Int? = nil
    @Published var selected = 0
    @Published var isPlaying = false
    @Published var time: Double = 0
    @Published var levels: [Float] = Array(repeating: 0, count: 16)
    @Published var shuffle = false
    @Published var repeatAll = true

    private var player: AVAudioPlayer?
    private var timer: Timer?
    private let dir: URL = {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Music")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()
    private var index: URL { dir.appendingPathComponent("library.json") }

    var duration: Double { player?.duration ?? 0 }
    var currentTrack: Track? {
        if let c = current, tracks.indices.contains(c) { return tracks[c] }
        return nil
    }

    override init() {
        super.init()
        if let d = try? Data(contentsOf: index), let t = try? JSONDecoder().decode([Track].self, from: d) { tracks = t }
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playback, mode: .default)
        try? s.setActive(true)
        setupRemote()
        NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] n in
            guard let self = self,
                  let v = n.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: v) else { return }
            if type == .began {
                self.isPlaying = false
            } else if let o = n.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt,
                      AVAudioSession.InterruptionOptions(rawValue: o).contains(.shouldResume) {
                self.resume()
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in self?.tick() }
    }

    private func tick() {
        guard let p = player else { return }
        time = p.currentTime
        if p.isPlaying {
            p.updateMeters()
            let l = max(0, min(1, (p.averagePower(forChannel: 0) + 45) / 45))
            let now = Date().timeIntervalSince1970
            levels = (0..<16).map { i in l * Float(0.45 + 0.55 * abs(sin(now * 4 + Double(i) * 0.9))) }
        } else {
            levels = Array(repeating: 0, count: 16)
        }
    }

    func addFiles(_ urls: [URL]) {
        for u in urls {
            let access = u.startAccessingSecurityScopedResource()
            defer { if access { u.stopAccessingSecurityScopedResource() } }
            let name = UUID().uuidString + "." + u.pathExtension
            let dest = dir.appendingPathComponent(name)
            do { try FileManager.default.copyItem(at: u, to: dest) } catch { continue }
            var title = u.deletingPathExtension().lastPathComponent
            var artist = "ARTISTA"
            let parts = title.components(separatedBy: " - ")
            if parts.count > 1 { artist = parts[0]; title = parts.dropFirst().joined(separator: " - ") }
            let dur = (try? AVAudioPlayer(contentsOf: dest))?.duration ?? 0
            tracks.append(Track(file: name, title: title, artist: artist, duration: dur))
        }
        save()
    }

    func remove(_ i: Int) {
        guard tracks.indices.contains(i) else { return }
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(tracks[i].file))
        if current == i {
            player?.stop(); player = nil; current = nil; isPlaying = false; time = 0
        } else if let c = current, c > i {
            current = c - 1
        }
        tracks.remove(at: i)
        selected = max(0, min(selected, tracks.count - 1))
        save()
    }

    private func save() {
        if let d = try? JSONEncoder().encode(tracks) { try? d.write(to: index) }
    }

    func play(_ i: Int) {
        guard tracks.indices.contains(i) else { return }
        do {
            let p = try AVAudioPlayer(contentsOf: dir.appendingPathComponent(tracks[i].file))
            p.delegate = self
            p.isMeteringEnabled = true
            p.prepareToPlay()
            try? AVAudioSession.sharedInstance().setActive(true)
            p.play()
            player = p; current = i; selected = i; isPlaying = true
            nowPlaying()
        } catch { }
    }

    func resume() {
        guard let p = player else { play(selected); return }
        try? AVAudioSession.sharedInstance().setActive(true)
        p.play(); isPlaying = true; nowPlaying()
    }
    func pause() { player?.pause(); isPlaying = false; nowPlaying() }
    func stop() { player?.stop(); player?.currentTime = 0; isPlaying = false; time = 0; nowPlaying() }
    func seek(_ t: Double) {
        player?.currentTime = max(0, min(t, duration))
        time = player?.currentTime ?? 0
        nowPlaying()
    }

    func next(auto: Bool = false) {
        guard !tracks.isEmpty else { return }
        let c = current ?? -1
        if shuffle { play(Int.random(in: 0..<tracks.count)); return }
        if c + 1 >= tracks.count && !repeatAll && auto { stop(); return }
        play((c + 1) % tracks.count)
    }
    func prev() {
        guard !tracks.isEmpty else { return }
        if time > 3 { seek(0); return }
        play(((current ?? 0) - 1 + tracks.count) % tracks.count)
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) { next(auto: true) }

    private func nowPlaying() {
        guard let t = currentTrack, let p = player else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: t.title,
            MPMediaItemPropertyArtist: t.artist,
            MPMediaItemPropertyPlaybackDuration: p.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: p.currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: p.isPlaying ? 1.0 : 0.0
        ]
    }

    private func setupRemote() {
        let c = MPRemoteCommandCenter.shared()
        c.playCommand.addTarget { [weak self] _ -> MPRemoteCommandHandlerStatus in self?.resume(); return .success }
        c.pauseCommand.addTarget { [weak self] _ -> MPRemoteCommandHandlerStatus in self?.pause(); return .success }
        c.nextTrackCommand.addTarget { [weak self] _ -> MPRemoteCommandHandlerStatus in self?.next(); return .success }
        c.previousTrackCommand.addTarget { [weak self] _ -> MPRemoteCommandHandlerStatus in self?.prev(); return .success }
        c.changePlaybackPositionCommand.addTarget { [weak self] e -> MPRemoteCommandHandlerStatus in
            if let e = e as? MPChangePlaybackPositionCommandEvent { self?.seek(e.positionTime) }
            return .success
        }
    }
}
