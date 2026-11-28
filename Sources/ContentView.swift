import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

let ice = Color(white: 0.93)

extension LinearGradient {
    static let chrome = LinearGradient(colors: [Color(white: 0.97), Color(white: 0.72), Color(white: 0.45), Color(white: 0.8)], startPoint: .top, endPoint: .bottom)
    static let key = LinearGradient(colors: [Color(white: 0.98), Color(white: 0.58)], startPoint: .top, endPoint: .bottom)
}

extension View {
    func lcd(_ r: CGFloat = 8) -> some View {
        self.foregroundColor(ice).background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: r))
            .overlay(RoundedRectangle(cornerRadius: r).stroke(Color(white: 0.35), lineWidth: 2))
    }
    func win() -> some View {
        self.padding(10).background(LinearGradient.chrome)
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color(white: 0.85), lineWidth: 3))
            .shadow(color: Color.white.opacity(0.12), radius: 14)
    }
}

struct Spectrum: View {
    var levels: [Float]
    var body: some View {
        GeometryReader { g in
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(0..<levels.count, id: \.self) { i in
                    Rectangle().fill(ice).frame(height: max(1, g.size.height * CGFloat(levels[i])))
                }
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .bottom)
        }
    }
}

struct VSlider: View {
    var value: Float
    var onChange: (Float) -> Void
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .top) {
                Capsule().fill(Color(white: 0.12)).frame(width: 10)
                    .overlay(Capsule().stroke(Color(white: 0.45), lineWidth: 1.5))
                Rectangle().fill(ice.opacity(0.4)).frame(width: 22, height: 1.5).offset(y: g.size.height / 2)
                RoundedRectangle(cornerRadius: 4).fill(LinearGradient.key)
                    .frame(width: 26, height: 14)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color(white: 0.2)))
                    .offset(y: CGFloat((12 - value) / 24) * (g.size.height - 14))
            }
            .frame(width: g.size.width, height: g.size.height, alignment: .top)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { d in
                let y = min(max(d.location.y - 7, 0), g.size.height - 14)
                let v = 12 - Float(y / (g.size.height - 14)) * 24
                onChange((v * 2).rounded() / 2)
            })
        }
    }
}

struct Tsuru: View {
    var body: some View {
        Canvas { ctx, size in
            let s = size.width / 300
            func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
            ctx.fill(Path(ellipseIn: CGRect(x: 18 * s, y: 112 * s, width: 264 * s, height: 14 * s)), with: .color(Color.black.opacity(0.6)))
            var car = Path()
            car.move(to: P(10, 98))
            car.addLine(to: P(10, 72))
            car.addQuadCurve(to: P(28, 64), control: P(10, 64))
            car.addLine(to: P(86, 60))
            car.addLine(to: P(116, 30))
            car.addLine(to: P(200, 30))
            car.addLine(to: P(238, 60))
            car.addLine(to: P(276, 66))
            car.addQuadCurve(to: P(290, 80), control: P(290, 68))
            car.addLine(to: P(290, 98))
            car.closeSubpath()
            ctx.fill(car, with: .linearGradient(Gradient(colors: [Color.white, Color(white: 0.62), Color(white: 0.3)]), startPoint: P(0, 30), endPoint: P(0, 100)))
            ctx.stroke(car, with: .color(Color(white: 0.12)), lineWidth: 2)
            var w1 = Path()
            w1.move(to: P(96, 60)); w1.addLine(to: P(120, 36)); w1.addLine(to: P(154, 36)); w1.addLine(to: P(154, 60)); w1.closeSubpath()
            var w2 = Path()
            w2.move(to: P(162, 60)); w2.addLine(to: P(162, 36)); w2.addLine(to: P(198, 36)); w2.addLine(to: P(228, 60)); w2.closeSubpath()
            ctx.fill(w1, with: .color(Color(white: 0.08)))
            ctx.fill(w2, with: .color(Color(white: 0.08)))
            ctx.fill(Path(CGRect(x: 14 * s, y: 74 * s, width: 24 * s, height: 8 * s)), with: .color(Color.white))
            ctx.fill(Path(CGRect(x: 266 * s, y: 74 * s, width: 20 * s, height: 8 * s)), with: .color(Color(white: 0.2)))
            ctx.fill(Path(CGRect(x: 8 * s, y: 92 * s, width: 284 * s, height: 8 * s)), with: .color(Color(white: 0.75)))
            let xs: [CGFloat] = [62, 236]
            for x in xs {
                ctx.fill(Path(ellipseIn: CGRect(x: (x - 25) * s, y: 76 * s, width: 50 * s, height: 50 * s)), with: .color(Color.black))
                ctx.fill(Path(ellipseIn: CGRect(x: (x - 16) * s, y: 85 * s, width: 32 * s, height: 32 * s)), with: .linearGradient(Gradient(colors: [Color.white, Color(white: 0.4)]), startPoint: P(x - 16, 85), endPoint: P(x + 16, 117)))
                ctx.fill(Path(ellipseIn: CGRect(x: (x - 5) * s, y: 96 * s, width: 10 * s, height: 10 * s)), with: .color(Color(white: 0.2)))
            }
        }
        .aspectRatio(300 / 130, contentMode: .fit)
    }
}

struct ContentView: View {
    @EnvironmentObject var p: Player
    @State private var picker = false
    @State private var showEQ = true
    @State private var pick: PhotosPickerItem? = nil
    private let labels = ["60", "170", "310", "600", "1K", "3K", "6K", "12K", "14K", "16K"]

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(white: 0.26), Color.black], center: .top, startRadius: 10, endRadius: 650).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 12) {
                    mainWindow
                    artWindow
                    if showEQ { eqWindow }
                    listWindow
                }.padding(12)
            }
        }
        .fileImporter(isPresented: $picker, allowedContentTypes: [.audio], allowsMultipleSelection: true) { r in
            if case .success(let urls) = r { p.addFiles(urls) }
        }
        .onChange(of: pick) { item in
            guard let item = item, let t = p.currentTrack ?? p.selTrack else { return }
            Task {
                if let d = try? await item.loadTransferable(type: Data.self), let ui = UIImage(data: d) {
                    p.setCover(ui, forID: t.id)
                }
                pick = nil
            }
        }
    }

    func bar(_ t: String) -> some View {
        Text(t).font(.system(size: 13, weight: .black)).tracking(5)
            .foregroundColor(Color(white: 0.12)).frame(maxWidth: .infinity)
    }
    func chipLabel(_ t: String, _ on: Bool = false) -> some View {
        Text(t).font(.system(size: 11, weight: .bold)).foregroundColor(.black)
            .padding(.vertical, 9).frame(maxWidth: .infinity)
            .background(on ? LinearGradient(colors: [Color.white, Color(white: 0.75)], startPoint: .top, endPoint: .bottom) : LinearGradient.key)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(white: 0.3)))
    }
    func chip(_ t: String, _ on: Bool, _ a: @escaping () -> Void) -> some View {
        Button(action: a) { chipLabel(t, on) }
    }
    func btn(_ icon: String, _ a: @escaping () -> Void) -> some View {
        Button(action: a) {
            Image(systemName: icon).font(.system(size: 18)).foregroundColor(.black)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(LinearGradient.key)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(white: 0.25)))
        }
    }

    var logo: some View {
        Group {
            if let path = Bundle.main.path(forResource: "logo", ofType: "jpg"), let ui = UIImage(contentsOfFile: path) {
                Image(uiImage: ui).resizable().scaledToFill()
            } else {
                Color.gray
            }
        }
        .frame(width: 54, height: 54).clipShape(Circle())
        .overlay(Circle().stroke(Color(white: 0.2), lineWidth: 2))
    }

    var mainWindow: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                logo
                Text("METRIX").font(.system(size: 20, weight: .black)).tracking(6).foregroundColor(Color(white: 0.1))
                Spacer()
            }
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(p.isPlaying ? "▶ PLAY" : (p.current == nil ? "■ STOP" : "❚❚ PAUSE")).font(.system(size: 10, design: .monospaced))
                    Text(mmss(p.time)).font(.system(size: 38, design: .monospaced))
                    Spectrum(levels: p.levels).frame(height: 22)
                }
                .padding(8).frame(width: 150, alignment: .leading).lcd()
                Text(p.currentTrack.map { "\((p.current ?? 0) + 1). \($0.artist) - \($0.title)" } ?? "AGREGA MÚSICA PARA EMPEZAR")
                    .font(.system(size: 14, design: .monospaced)).lineLimit(3).minimumScaleFactor(0.7)
                    .padding(8).frame(maxWidth: .infinity, minHeight: 82, alignment: .leading).lcd()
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
                chip("EQ", showEQ) { showEQ.toggle() }
            }
        }.win()
    }

    var artWindow: some View {
        let t = p.currentTrack ?? p.selTrack
        return VStack(spacing: 8) {
            ZStack {
                if let img = p.cover(t) {
                    Image(uiImage: img).resizable().scaledToFill()
                } else {
                    VStack(spacing: 6) {
                        Tsuru().padding(.horizontal, 14)
                        Text("T S U R U").font(.system(size: 12, weight: .black)).tracking(6).foregroundColor(ice)
                    }
                }
            }
            .frame(maxWidth: .infinity).frame(height: 220).clipped()
            .background(LinearGradient(colors: [Color(white: 0.3), Color.black], startPoint: .top, endPoint: .bottom))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(white: 0.4), lineWidth: 2))
            HStack(spacing: 8) {
                PhotosPicker(selection: $pick, matching: .images) { chipLabel("+ PORTADA") }
                chip("QUITAR", false) { if let t = t { p.setCover(nil, forID: t.id) } }
            }
        }.win()
    }

    var eqWindow: some View {
        VStack(spacing: 8) {
            bar("EQUALIZER")
            HStack(spacing: 8) {
                chip("ON", p.eqOn) { p.eqOn.toggle() }
                Text(p.presetName).font(.system(size: 13, design: .monospaced))
                    .frame(maxWidth: .infinity, minHeight: 34).lcd(6)
                chip("PRESET", false) { p.nextPreset() }
            }
            HStack(spacing: 2) {
                ForEach(0..<10, id: \.self) { i in
                    VStack(spacing: 4) {
                        VSlider(value: p.gains[i]) { p.setGain(i, $0) }.frame(width: 28, height: 120)
                        Text(labels[i]).font(.system(size: 8, design: .monospaced)).foregroundColor(ice)
                    }.frame(maxWidth: .infinity)
                }
            }.padding(8).lcd(10)
        }.win()
    }

    var listWindow: some View {
        VStack(spacing: 8) {
            bar("PLAYLIST")
            ScrollView {
                LazyVStack(spacing: 0) {
                    if p.tracks.isEmpty {
                        Text("Sin canciones. Toca ADD.").font(.system(size: 13, design: .monospaced)).padding(24)
                    }
                    ForEach(Array(p.tracks.enumerated()), id: \.element.id) { i, t in
                        HStack(spacing: 6) {
                            Text("\(i + 1).").frame(width: 30, alignment: .trailing)
                            Text("\(t.artist) - \(t.title)").lineLimit(1)
                            Spacer()
                            Text(mmss(t.duration))
                        }
                        .font(.system(size: 13, design: .monospaced))
                        .padding(.horizontal, 8).padding(.vertical, 8)
                        .foregroundColor(p.current == i ? Color.black : ice)
                        .background(p.current == i ? ice : (p.selected == i ? Color(white: 0.25) : Color.clear))
                        .contentShape(Rectangle())
                        .onTapGesture { p.selected = i; p.play(i) }
                    }
                }
            }
            .frame(height: 340).lcd(10)
            Text("\(p.tracks.count) files, total time \(mmss(p.tracks.reduce(0) { $0 + $1.duration }))")
                .font(.system(size: 11, design: .monospaced)).foregroundColor(Color(white: 0.15))
            HStack(spacing: 8) {
                chip("ADD", false) { picker = true }
                chip("REMOVE", false) { p.remove(p.selected) }
                chip("SORT", false) { p.sortByTitle() }
                chip("CLEAR", false) { p.clearAll() }
            }
        }.win()
    }
}
