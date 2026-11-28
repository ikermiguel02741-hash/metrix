import Foundation
import AVFoundation
import MediaPlayer
import UIKit

struct Track: Identifiable, Codable, Equatable {
    var id = UUID()
    var file: String
    var title: String
    var artist: String
    var duration: Double
    var cover: String? = nil
}

func mmss(_ s: Double) -> String {
    let t = Int(s.isFinite ? max(s, 0) : 0)
    return String(format: "%d:%02d", t / 60, t % 60)
}

final class Player: ObservableObject {
    @Published var tracks: [Track] = []
    @Published var current: Int? = nil
    @Published var selected = 0
    @Published var isPlaying = false
    @Published var time: Double = 0
    @Published var levels: [Float] = Array(repeating: 0, count: 16)
    @Published var shuffle = false
    @Published var repeatAll = true
    @Published var gains: [Float] = Array(repeating: 0, count: 10)
    @Published var eqOn = true { didSet { applyEQ() } }
    @Published var presetName = "FLAT"

    private let engine = AVAudioEngine()
    private let node = AVAudioPlayerNode()
    private let eq = AVAudioUnitEQ(numberOfBands: 10)
    private var file: AVAudioFile?
    private var startOffset: Double = 0
    private var gen = 0
    private var level: Float = 0
    private var timer: Timer?
    private let cache = NSCache<NSString, UIImage>()
    private let presets: [(String, [Float])] = [
        ("FLAT", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        ("ROCK", [5, 3, -3, -5, -2, 2, 5, 6, 6, 6]),
        ("BASS", [8, 6, 4, 1, 0, 0, 0, 0, 0, 0]),
        ("TREBLE", [0, 0, 0, 0, 0, 1, 3, 5, 7, 8]),
        ("VOCAL", [-3, -2, 0, 3, 5, 5, 3, 1, -1, -2])
    ]
    private var presetIndex = 0

    private let dir: URL = {
        let d = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Music")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }()
    private var index: URL { dir.appendingPathComponent("library.json") }

    var duration: Double {
        guard let f = file else { return 0 }
        return Double(f.length) / f.processingFormat.sampleRate
    }
    var currentTrack: Track? {
        if let c = current, tracks.indices.contains(c) { return tracks[c] }
        return nil
    }
    var selTrack: Track? { tracks.indices.contains(selected) ? tracks[selected] : nil }

    init() {
        if let d = try? Data(contentsOf: index), let t = try? JSONDecoder().decode([Track].self, from: d) { tracks = t }
        if let g = UserDefaults.standard.array(forKey: "gains") as? [Float], g.count == 10 { gains = g }
        let freqs: [Float] = [60, 170, 310, 600, 1000, 3000, 6000, 12000, 14000, 16000]
        for (i, b) in eq.bands.enumerated() {
            b.filterType = i == 0 ? .lowShelf : (i == 9 ? .highShelf : .parametric)
            b.frequency = freqs[i]
            b.bandwidth = 1.0
            b.bypass = false
        }
        applyEQ()
        engine.attach(node)
        engine.attach(eq)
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
        guard isPlaying else {
            if levels.contains(where: { $0 > 0 }) { levels = Array(repeating: 0, count: 16) }
            return
        }
        if let t = node.lastRenderTime, let pt = node.playerTime(forNodeTime: t) {
            time = min(startOffset + Double(pt.sampleTime) / pt.sampleRate, max(duration, 0))
        }
        let l = level
        let now = Date().timeIntervalSince1970
        levels = (0..<16).map { i in l * Float(0.5 + 0.5 * abs(sin(now * 4 + Double(i) * 0.9))) }
    }

    // MARK: Ecualizador
    func applyEQ() {
        for i in 0..<10 { eq.bands[i].gain = eqOn ? gains[i] : 0 }
        UserDefaults.standard.set(gains, forKey: "gains")
    }
    func setGain(_ i: Int, _ v: Float) { gains[i] = max(-12, min(12, v)); applyEQ() }
    func nextPreset() {
        presetIndex = (presetIndex + 1) % presets.count
        presetName = presets[presetIndex].0
        gains = presets[presetIndex].1
        applyEQ()
    }

    // MARK: Biblioteca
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
            var coverName: String? = nil
            let asset = AVURLAsset(url: dest)
            for m in asset.commonMetadata where m.commonKey == .commonKeyArtwork {
                if let d = m.dataValue, let ui = UIImage(data: d) { coverName = saveCover(ui); break }
            }
            var dur = 0.0
            if let f = try? AVAudioFile(forReading: dest) { dur = Double(f.length) / f.processingFormat.sampleRate }
            tracks.append(Track(file: name, title: title, artist: artist, duration: dur, cover: coverName))
        }
        save()
    }

    func remove(_ i: Int) {
        guard tracks.indices.contains(i) else { return }
        let t = tracks[i]
        if current == i { stop() }
        try? FileManager.default.removeItem(at: dir.appendingPathComponent(t.file))
        if let c = t.cover { try? FileManager.default.removeItem(at: dir.appendingPathComponent(c)) }
        let cid = currentTrack?.id
        tracks.remove(at: i)
        current = tracks.firstIndex { $0.id == cid }
        selected = max(0, min(selected, tracks.count - 1))
        save()
    }

    func clearAll() {
        stop()
        for t in tracks {
            try? FileManager.default.removeItem(at: dir.appendingPathComponent(t.file))
            if let c = t.cover { try? FileManager.default.removeItem(at: dir.appendingPathComponent(c)) }
        }
        tracks = []
        selected = 0
        save()
    }

    func sortByTitle() {
        let cid = currentTrack?.id, sid = selTrack?.id
        tracks.sort { $0.title.lowercased() < $1.title.lowercased() }
        current = tracks.firstIndex { $0.id == cid }
        selected = tracks.firstIndex { $0.id == sid } ?? 0
        save()
    }

    private func save() {
        if let d = try? JSONEncoder().encode(tracks) { try? d.write(to: index) }
    }

    // MARK: Portadas
    private func saveCover(_ img: UIImage) -> String? {
        let sc = min(1, 700 / max(img.size.width, img.size.height))
        let size = CGSize(width: img.size.width * sc, height: img.size.height * sc)
        let r = UIGraphicsImageRenderer(size: size).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        guard let d = r.jpegData(compressionQuality: 0.85) else { return nil }
        let n = UUID().uuidString + ".jpg"
        do { try d.write(to: dir.appendingPathComponent(n)); return n } catch { return nil }
    }
    func setCover(_ img: UIImage?, forID id: UUID) {
        guard let i = tracks.firstIndex(where: { $0.id == id }) else { return }
        if let old = tracks[i].cover {
            try? FileManager.default.removeItem(at: dir.appendingPathComponent(old))
            cache.removeObject(forKey: old as NSString)
        }
        if let img = img, let name = saveCover(img) { tracks[i].cover = name } else { tracks[i].cover = nil }
        save()
    }
    func cover(_ t: Track?) -> UIImage? {
        guard let n = t?.cover else { return nil }
        if let c = cache.object(forKey: n as NSString) { return c }
        guard let u = UIImage(contentsOfFile: dir.appendingPathComponent(n).path) else { return nil }
        cache.setObject(u, forKey: n as NSString)
        return u
    }

    // MARK: Reproducción
    func play(_ i: Int) {
        guard tracks.indices.contains(i) else { return }
        do {
            let f = try AVAudioFile(forReading: dir.appendingPathComponent(tracks[i].file))
            gen += 1
            node.stop()
            engine.stop()
            engine.connect(node, to: eq, format: f.processingFormat)
            engine.connect(eq, to: engine.mainMixerNode, format: f.processingFormat)
            eq.removeTap(onBus: 0)
            eq.installTap(onBus: 0, bufferSize: 1024, format: nil) { [weak self] buf, _ in
                guard let ch = buf.floatChannelData?[0] else { return }
                let n = Int(buf.frameLength)
                var s: Float = 0
                for k in 0..<n { s += ch[k] * ch[k] }
                let rms = (s / Float(max(n, 1))).squareRoot()
                DispatchQueue.main.async { self?.level = min(1, rms * 4) }
            }
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            file = f
            current = i
            selected = i
            time = 0
            schedule(from: 0)
            node.play()
            isPlaying = true
            nowPlaying()
        } catch { }
    }

    private func schedule(from t: Double) {
        guard let f = file else { return }
        let start = AVAudioFramePosition(t * f.processingFormat.sampleRate)
        let frames = AVAudioFrameCount(max(0, f.length - start))
        guard frames > 0 else { return }
        let g = gen
        startOffset = t
        node.scheduleSegment(f, startingFrame: start, frameCount: frames, at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self, self.gen == g else { return }
                self.next(auto: true)
            }
        }
    }

    func resume() {
        if file == nil { play(selected); return }
        try? AVAudioSession.sharedInstance().setActive(true)
        if !engine.isRunning { try? engine.start() }
        node.play()
        isPlaying = true
        nowPlaying()
    }
    func pause() { node.pause(); isPlaying = false; nowPlaying() }
    func stop() {
        gen += 1
        node.stop()
        engine.stop()
        file = nil
        current = nil
        isPlaying = false
        time = 0
        level = 0
    }
    func seek(_ t: Double) {
        guard file != nil else { return }
        let was = isPlaying
        gen += 1
        node.stop()
        let tt = max(0, min(t, duration - 0.2))
        schedule(from: tt)
        if was { node.play() }
        time = tt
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

    private func nowPlaying() {
        guard let t = currentTrack else { return }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: t.title,
            MPMediaItemPropertyArtist: t.artist,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: time,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let img = cover(t) {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: img.size) { _ in img }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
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
