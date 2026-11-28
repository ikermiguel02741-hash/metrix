import SwiftUI
import UniformTypeIdentifiers

extension LinearGradient {
    static let silver = LinearGradient(colors: [Color(white: 0.95), Color(white: 0.66), Color(white: 0.40)], startPoint: .top, endPoint: .bottom)
    static let metal = LinearGradient(colors: [Color(white: 0.96), Color(white: 0.55)], startPoint: .top, endPoint: .bottom)
}

extension View {
    func lcd() -> some View {
        self.foregroundColor(Color(white: 0.94))
            .background(Color(white: 0.02))
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(white: 0.3), lineWidth: 2))
    }
}

struct Cut: Shape {
    var c: CGFloat = 12
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + c, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - c))
        p.addLine(to: CGPoint(x: r.maxX - c, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
        p.closeSubpath()
        return p
    }
}

struct Spectrum: View {
    var levels: [Float]
    var body: some View {
        GeometryReader { g in
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<levels.count, id: \.self) { i in
                    Rectangle().fill(Color(white: 0.9)).frame(height: max(1, g.size.height * CGFloat(levels[i])))
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .bottom)
        }
    }
}

struct Disc: View {
    var spinning: Bool
    var body: some View {
        TimelineView(.animation(paused: !spinning)) { ctx in
            ZStack {
                Circle().fill(AngularGradient(colors: [.white, Color(white: 0.45), Color(white: 0.9), Color(white: 0.4), .white], center: .center))
                Circle().stroke(Color.white.opacity(0.5), lineWidth: 3)
                Circle().fill(Color.black).frame(width: 16, height: 16)
            }
            .rotationEffect(.degrees(ctx.date.timeIntervalSinceReferenceDate * 90))
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var p: Player
    @State private var page = 0
    @State private var picker = false

    var nowTitle: String {
        if let t = p.currentTrack { return "\((p.current ?? 0) + 1). \(t.artist) - \(t.title)" }
        return "AGREGA MÚSICA PARA EMPEZAR"
    }
    var selTrack: Track? { p.tracks.indices.contains(p.selected) ? p.tracks[p.selected] : nil }

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(white: 0.22), .black], center: .topTrailing, startRadius: 10, endRadius: 650).ignoresSafeArea()
            if page == 0 { playerPage } else { collectionPage }
        }
        .fileImporter(isPresented: $picker, allowedContentTypes: [.audio], allowsMultipleSelection: true) { r in
            if case .success(let urls) = r { p.addFiles(urls); page = 1 }
        }
    }

    func btn(_ icon: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Image(systemName: icon).font(.system(size: 18)).foregroundColor(.black)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(LinearGradient.metal)
                .clipShape(RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(white: 0.25)))
        }
    }

    func chip(_ t: String, _ on: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Text(t).font(.system(size: 11, weight: .bold)).foregroundColor(.black)
                .padding(.vertical, 9).frame(maxWidth: .infinity)
                .background(on ? LinearGradient(colors: [.white, Color(white: 0.72)], startPoint: .top, endPoint: .bottom) : LinearGradient.metal)
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
    }

    var playerPage: some View {
        VStack(spacing: 12) {
            VStack(spacing: 10) {
                HStack {
                    Text("METRIX").font(.system(size: 14, weight: .black)).tracking(4)
                    Spacer()
                    Text("XBOX EDITION").font(.system(size: 9, weight: .bold)).tracking(2)
                }.foregroundColor(Color.black.opacity(0.85))
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(p.isPlaying ? "▶ PLAY" : (p.current == nil ? "■ STOP" : "❚❚ PAUSE")).font(.system(size: 10, design: .monospaced))
                        Text(mmss(p.time)).font(.system(size: 40, design: .monospaced))
                        Spectrum(levels: p.levels).frame(height: 22)
                    }
                    .padding(8).frame(width: 150, alignment: .leading).lcd()
                    Text(nowTitle).font(.system(size: 14, design: .monospaced)).lineLimit(2).minimumScaleFactor(0.7)
                        .padding(8).frame(maxWidth: .infinity, minHeight: 60, alignment: .leading).lcd()
                }
                Slider(value: Binding(get: { p.duration > 0 ? p.time / p.duration : 0 },
                                      set: { p.seek($0 * p.duration) })).tint(.black)
                HStack(spacing: 6) {
                    btn("backward.fill") { p.prev() }
                    btn("play.fill") { p.resume() }
                    btn("pause.fill") { p.pause() }
                    btn("stop.fill") { p.stop() }
                    btn("forward.fill") { p.next() }
                }
                HStack(spacing: 8) {
                    chip("SHUFFLE", p.shuffle) { p.shuffle.toggle() }
                    chip("REPEAT", p.repeatAll) { p.repeatAll.toggle() }
                    chip("PL", false) { page = 1 }
                }
            }
            .padding(10)
            .background(LinearGradient.silver)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(white: 0.8), lineWidth: 3))
            Spacer()
        }.padding(14)
    }

    func field(_ k: String, _ v: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(k).font(.system(size: 9)).foregroundColor(Color(white: 0.6))
            Text(v).font(.system(size: 13)).lineLimit(1)
        }
    }

    func roundBtn(_ l: String, _ label: String, left: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            HStack(spacing: 8) {
                if left { Text(label).font(.system(size: 11, weight: .bold)).tracking(2) }
                Text(l).font(.system(size: 22, weight: .black)).foregroundColor(.white)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(RadialGradient(colors: [Color(white: 0.5), Color(white: 0.1)], center: .topLeading, startRadius: 2, endRadius: 50)))
                    .overlay(Circle().stroke(Color(white: 0.85), lineWidth: 2))
                if !left { Text(label).font(.system(size: 11, weight: .bold)).tracking(2) }
            }.foregroundColor(Color(white: 0.7))
        }
    }

    var collectionPage: some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("MUSIC COLLECTION").font(.system(size: 21, weight: .black)).foregroundColor(Color(white: 0.92))
                Spacer()
                Text("\(p.tracks.count) ITEMS").font(.system(size: 10)).foregroundColor(.gray)
            }
            ScrollView {
                LazyVStack(spacing: 5) {
                    if p.tracks.isEmpty {
                        Text("NO HAY CANCIONES\nToca + ADD y elige tus archivos")
                            .multilineTextAlignment(.center).font(.system(size: 12))
                            .foregroundColor(Color(white: 0.8)).padding(26)
                    }
                    ForEach(Array(p.tracks.enumerated()), id: \.element.id) { i, t in
                        HStack {
                            Text((p.current == i ? "▸ " : "") + t.title).lineLimit(1)
                            Spacer()
                            Text(mmss(t.duration))
                        }
                        .font(.system(size: 13, weight: .bold))
                        .padding(.horizontal, 14).padding(.vertical, 11)
                        .foregroundColor(p.selected == i ? Color.black : Color(white: 0.88))
                        .background(Cut().fill(p.selected == i
                            ? AnyShapeStyle(LinearGradient(colors: [.white, Color(white: 0.7)], startPoint: .leading, endPoint: .trailing))
                            : AnyShapeStyle(Color(white: 0.2))))
                        .contentShape(Rectangle())
                        .onTapGesture { if p.selected == i { p.play(i); page = 0 } else { p.selected = i } }
                    }
                }.padding(8)
            }
            .frame(maxHeight: 340)
            .background(Cut(c: 16).fill(Color(white: 0.08)))
            .overlay(Cut(c: 16).stroke(Color(white: 0.75), lineWidth: 2))

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(selTrack?.artist.uppercased() ?? "—").font(.system(size: 16, weight: .bold)).lineLimit(1)
                    field("ALBUM NAME:", selTrack?.title ?? "—")
                    field("TRACKS:", "\(p.tracks.count)")
                    field("TOTAL TIME:", mmss(p.tracks.reduce(0) { $0 + $1.duration }))
                }
                .foregroundColor(.white).padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Cut(c: 14).fill(Color(white: 0.14)))
                .overlay(Cut(c: 14).stroke(Color(white: 0.75), lineWidth: 2))
                Disc(spinning: p.isPlaying).frame(width: 110, height: 110)
            }

            HStack(spacing: 10) {
                chip("+ ADD", false) { picker = true }
                chip("REMOVE", false) { p.remove(p.selected) }
            }
            HStack {
                roundBtn("b", "BACK", left: true) { page = 0 }
                Spacer()
                roundBtn("a", "SELECT", left: false) { if !p.tracks.isEmpty { p.play(p.selected); page = 0 } }
            }.padding(.horizontal, 6)
            Spacer()
        }.padding(14)
    }
}
