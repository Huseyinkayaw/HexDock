// Spotify "şimdi çalıyor" kutusu — ekranın en sağında, Dock ile aynı hizada ve aynı camla.
import Cocoa
import ScriptingBridge
import SwiftUI
import ApplicationServices

// MARK: - Kayıt (yalnızca yerel, varsayılan olarak çok az yazar)

let logURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/HexDock.log")
/// Ayrıntılı kayıt kapalıdır. Açmak için: defaults write local.hexdock debugLog -bool true
var debugLogging: Bool { UserDefaults.standard.bool(forKey: "debugLog") }

func dlog(_ s: String) {
    // Dosya 256 KB'ı geçerse sıfırla — diskte büyümesin.
    if let size = (try? FileManager.default.attributesOfItem(atPath: logURL.path))?[.size] as? Int, size > 256_000 {
        try? FileManager.default.removeItem(at: logURL)
    }
    let line = "\(Date()) \(s)\n"
    if let h = try? FileHandle(forWritingTo: logURL) {
        h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close()
    } else {
        // Kayıt pencere başlıkları içerebilir: dosya yalnızca kullanıcıya açık (0600).
        FileManager.default.createFile(atPath: logURL.path, contents: Data(line.utf8), attributes: [.posixPermissions: 0o600])
    }
}

// MARK: - Dock konumu

/// Dock'un görünen alanı (Cocoa koordinatlarında). Dock altta değilse ya da gizliyse nil.
@MainActor func currentDockFrame() -> CGRect? {
    guard let pid = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier,
          let primary = NSScreen.screens.first,
          let children = axValue(AXUIElementCreateApplication(pid), kAXChildrenAttribute) as? [AXUIElement],
          let list = children.first(where: { axString($0, kAXRoleAttribute) == kAXListRole as String }),
          let p = axPoint(list, kAXPositionAttribute), let s = axSize(list, kAXSizeAttribute) else { return nil }
    return CGRect(x: p.x, y: primary.frame.height - p.y - s.height, width: s.width, height: s.height)
}

// MARK: - Model ve görünüm

final class NowPlayingModel: ObservableObject {
    @Published var title = ""
    @Published var artist = ""
    @Published var playing = false
    @Published var art: NSImage?
    @Published var height: CGFloat = 60
    /// Dock'taki simge boyutu (com.apple.dock tilesize) — kapak/simge bununla birebir aynı.
    @Published var iconSize: CGFloat = 42
    /// Oynatıcının ses düzeyi, 0...1
    @Published var volume: Double = 0.5
    @Published var playerName = "Spotify"
    @Published var appIcon: NSImage?
    var artURL = ""
}

struct NowPlayingView: View {
    @ObservedObject var model: NowPlayingModel
    let send: (String) -> Void
    let openApp: () -> Void
    let setVolume: (Double) -> Void

    var body: some View {
        // Ölçüler Dock'tan türetilir: simge = Dock simge boyutu, kenar boşluğu = simgenin üst/alt boşluğu.
        // Böylece sol, üst, alt ve sağ boşluklar eşit olur.
        let artSize = min(model.iconSize, model.height - 4).rounded()
        let inset = ((model.height - artSize) / 2).rounded()
        HStack(spacing: 10) {
            artwork(size: artSize)

            VStack(alignment: .leading, spacing: 1) {
                Text(model.title.isEmpty ? model.playerName : model.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.primary)
                if !model.artist.isEmpty {
                    Text(model.artist)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture(perform: openApp)

            // Denetim Merkezi düzeni: oynat/duraklat ortada ve daha büyük, ses çizgisi altında ortalı.
            VStack(spacing: 2) {
                HStack(spacing: 2) {
                    MediaButton(symbol: "backward.fill", size: 11, box: 24, help: "Önceki") { send("previous track") }
                    MediaButton(symbol: model.playing ? "pause.fill" : "play.fill", size: 15, box: 28,
                                help: model.playing ? "Duraklat" : "Oynat") { send("playpause") }
                    MediaButton(symbol: "forward.fill", size: 11, box: 24, help: "Sonraki") { send("next track") }
                }
                // Ses çizgisi, önceki ve sonraki simgelerinin dış kenarları arasında tam hizalı.
                VolumeLine(value: model.volume, onChange: setVolume)
                    .frame(width: 24 + 2 + 28 + 2 + 24 - 2 * MediaButton.edgeSlack)
            }
        }
        // GÖRÜNEN boşluklar eşit olsun: macOS uygulama simgelerinin çevresinde ~%10 şeffaf pay var,
        // butonların da kutusu simgesinden geniş. İkisini hesaba katıp sağ dolguyu ayarlıyoruz.
        .padding(.leading, inset)
        .padding(.trailing, max(0, inset + Self.iconClearMargin(artSize) - MediaButton.edgeSlack))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// macOS uygulama simgesinin şeffaf kenar payı (simge çizimi 1024'lük alanın ~824'ünü kaplar).
    static func iconClearMargin(_ size: CGFloat) -> CGFloat { (size * 100 / 1024).rounded() }

    @ViewBuilder func artwork(size: CGFloat) -> some View {
        Group {
            if let art = model.art {
                Image(nsImage: art).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
                    .frame(width: size, height: size)
                    // Kapak görseli Dock simgesi gibi yuvarlatılır (macOS simge köşe oranı ~%22,5).
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            } else if let icon = model.appIcon {
                // Dock'taki gibi: uygulama simgesi kendi şekliyle, arka plansız.
                Image(nsImage: icon).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: size * 0.4, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.primary.opacity(0.08),
                                in: RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .onTapGesture(perform: openApp)
        .help("\(model.playerName) uygulamasını aç")
    }
}

/// Kısa, ince ses çizgisi: tıkla ya da sürükle. Üzerine gelince kalınlaşır (macOS kaydırıcıları gibi).
struct VolumeLine: View {
    let value: Double
    let onChange: (Double) -> Void
    private let hoverState = State(initialValue: false)
    private var hover: Bool { hoverState.wrappedValue }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let thick: CGFloat = hover ? 6 : 4
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.22))
                Capsule().fill(Color.primary.opacity(hover ? 0.95 : 0.8))
                    .frame(width: max(thick, w * value))
            }
            .frame(height: thick)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                onChange(min(1, max(0, g.location.x / w)))
            })
            .onHover { hoverState.wrappedValue = $0 }
            .animation(.easeOut(duration: 0.15), value: hover)
        }
        .frame(height: 10)
        .help("Ses: %\(Int((value * 100).rounded()))")
    }
}

/// macOS tarzı ikon butonu: sakin hâlde yalnızca simge; üzerine gelince yuvarlak hafif zemin, basınca küçülür.
struct MediaButton: View {
    let symbol: String
    let size: CGFloat
    let box: CGFloat
    let help: String
    let action: () -> Void
    private let hoverState = State(initialValue: false)
    /// İleri/geri simgesinin (11 pt) 24 pt kutusunun kenarına olan ölçülmüş boşluğu — hizalama bununla yapılır.
    static let edgeSlack: CGFloat = 3.5

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .frame(width: box, height: box)
                .contentShape(Circle())
        }
        .buttonStyle(MediaButtonStyle(hover: hoverState.wrappedValue))
        .onHover { hoverState.wrappedValue = $0 }
        .help(help)
    }
}

struct MediaButtonStyle: ButtonStyle {
    let hover: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color.primary.opacity(hover || configuration.isPressed ? 1 : 0.8))
            .background(Circle().fill(Color.primary.opacity(configuration.isPressed ? 0.16 : (hover ? 0.09 : 0))))
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.15), value: hover)
    }
}

// MARK: - Kontrolcü

@MainActor
final class NowPlayingController {
    static let spotifyID = "com.spotify.client"
    static let pad: CGFloat = 16
    let model = NowPlayingModel()
    let panel: NSPanel
    let glass: NSView
    /// Kapak görselleri için diske önbellek yazmayan oturum.
    let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral   // çerez, önbellek, disk yok
        c.httpCookieStorage = nil
        c.urlCache = nil
        c.timeoutIntervalForRequest = 10
        return URLSession(configuration: c)
    }()

    // Canlı ayarlanabilir değerler (yeniden derlemeden):  defaults write local.hexdock <anahtar> <değer>
    var d: UserDefaults { .standard }
    var widgetWidth: CGFloat { CGFloat(d.object(forKey: "npWidth") as? Double ?? 260) }
    var cornerRadius: CGFloat? { (d.object(forKey: "npRadius") as? Double).map { CGFloat($0) } }
    /// macOS'un bildirdiği Dock alanı (AX) görünen camdan 5 pt yukarıda başlıyor; kutu camla birebir hizalansın diye
    /// varsayılan düzeltme -5. Ekran görüntüsünden ölçüldü: AX alt boşluğu 11 pt, camın alt boşluğu 6 pt.
    /// Gerekirse elle:  defaults write local.hexdock npOffsetY -float -5
    var offsetY: CGFloat { CGFloat(d.object(forKey: "npOffsetY") as? Double ?? -5) }
    var extraHeight: CGFloat { CGFloat(d.double(forKey: "npExtraHeight")) }

    init() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 250, height: 60),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false   // Dock'un kendi gölgesi yok; cam efekti yeterli.
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)))
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        var sendRef: (String) -> Void = { _ in }
        var openRef: () -> Void = {}
        var volRef: (Double) -> Void = { _ in }
        let host = ClickThroughHostingView(rootView: NowPlayingView(model: model,
                                                                  send: { sendRef($0) }, openApp: { openRef() },
                                                                  setVolume: { volRef($0) }))

        // macOS'un kendi "Liquid Glass" malzemesi — Dock ile aynı.
        let g = NSGlassEffectView()
        g.style = .regular
        g.contentView = host
        glass = g
        // Cam, pencere kenarına yapışık olursa yuvarlak köşelerdeki kenar ışığı/gölgesi kesilip
        // siyah lekeler gibi görünüyor. Bu yüzden camı şeffaf bir kabın içine, kenarlardan boşluk bırakarak koyuyoruz.
        let container = NSView()
        g.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(g)
        let p = Self.pad
        NSLayoutConstraint.activate([
            g.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: p),
            g.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -p),
            g.topAnchor.constraint(equalTo: container.topAnchor, constant: p),
            g.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -p),
        ])
        panel.contentView = container

        sendRef = { [weak self] cmd in self?.command(cmd) }
        openRef = { [weak self] in self?.openPlayer() }
        volRef = { [weak self] v in self?.setVolume(v) }
    }

    // MARK: Oynatıcılar — Spotify ve Apple Music

    enum Player: String, CaseIterable {
        case spotify = "com.spotify.client"
        case music = "com.apple.Music"
        /// Çalma durumu değişince yayınlanan bildirim (izin gerektirmez).
        var notification: String {
            self == .spotify ? "com.spotify.client.PlaybackStateChanged" : "com.apple.Music.playerInfo"
        }
        var name: String { self == .spotify ? "Spotify" : "Music" }
        var app: NSRunningApplication? { NSRunningApplication.runningApplications(withBundleIdentifier: rawValue).first }
    }

    /// Kutunun şu an gösterdiği oynatıcı: en son çalmaya başlayan.
    var active: Player = .spotify

    /// Etkin oynatıcı kapandıysa, açık olanlardan çalanı (yoksa herhangi birini) seç.
    func pickActive() {
        if active.app != nil { return }
        let running = Player.allCases.filter { $0.app != nil }
        guard let first = running.first else { return }
        active = running.first(where: { state($0) == .playing }) ?? first
        model.artURL = ""
        refreshFromScript()
    }

    func start() {
        for player in Player.allCases {
            DistributedNotificationCenter.default().addObserver(
                forName: Notification.Name(player.notification), object: nil, queue: .main
            ) { [weak self] note in
                let info = note.userInfo ?? [:]
                let state = info["Player State"] as? String
                let title = info["Name"] as? String ?? ""
                let artist = info["Artist"] as? String ?? ""
                MainActor.assumeIsolated {
                    guard let self else { return }
                    // Bir oynatıcı çalmaya başlarsa kutu ona geçer.
                    if state == "Playing" && self.active != player {
                        self.active = player
                        self.model.artURL = ""
                    }
                    guard player == self.active else { return }
                    self.model.title = state == "Stopped" ? "" : title
                    self.model.artist = state == "Stopped" ? "" : artist
                    self.model.playing = state == "Playing"
                    self.model.playerName = player.name
                    self.model.appIcon = player.app?.icon
                    self.refreshArtwork()
                }
            }
        }
    }

    // MARK: AppleScript (Otomasyon izni ister: "HexDock, Spotify'ı / Müzik'i denetlemek istiyor")

    // Oynatıcılarla ScriptingBridge üzerinden doğrudan Apple Event ile konuşulur. Önceden AppleScript kaynağı
    // derleniyordu: macOS her derlemede betiği zararlı yazılım taramasından (XProtect) geçiriyor ve bunun kural
    // tablosu bellekte ~13 MB yer tutuyordu. İzin aynı: "HexDock, Spotify'ı / Müzik'i denetlemek istiyor".
    private var bridges: [Player: SBApplication] = [:]

    /// Oynatıcı açıksa köprüsü; kapalıysa nil (bir komut onu açmasın).
    func bridge(_ player: Player) -> SBApplication? {
        guard player.app != nil else { return nil }
        if let b = bridges[player] { return b }
        guard let b = SBApplication(bundleIdentifier: player.rawValue) else { return nil }
        bridges[player] = b
        return b
    }

    private static func fourCC(_ s: String) -> UInt32 { s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
    private static let statePlaying = fourCC("kPSP")
    private static let stateStopped = fourCC("kPSS")

    enum State { case playing, paused, stopped }
    func state(_ player: Player) -> State? {
        guard let n = bridge(player)?.value(forKey: "playerState") as? NSNumber else { return nil }
        switch n.uint32Value {
        case Self.statePlaying: return .playing
        case Self.stateStopped: return .stopped
        default: return .paused
        }
    }

    /// Çalan parça (oynatıcı durmuşsa nil).
    func currentTrack(_ player: Player) -> SBObject? {
        guard let s = state(player), s != .stopped else { return nil }
        return bridge(player)?.value(forKey: "currentTrack") as? SBObject
    }

    func volume(_ player: Player) -> Int? { (bridge(player)?.value(forKey: "soundVolume") as? NSNumber)?.intValue }
    func setVolume(_ v: Int, _ player: Player) { bridge(player)?.setValue(v, forKey: "soundVolume") }

    /// "playpause", "next track", "previous track"
    func send(_ cmd: String, to player: Player) {
        let sel: String
        switch cmd {
        case "playpause": sel = "playpause"
        case "next track": sel = "nextTrack"
        case "previous track": sel = "previousTrack"
        default: return
        }
        guard let b = bridge(player), b.responds(to: NSSelectorFromString(sel)) else { return }
        b.perform(NSSelectorFromString(sel))
    }

    func command(_ cmd: String) {
        let player = active
        let status = Self.automationStatus(player, ask: false)   // sormadan, anında döner
        if debugLogging { dlog("buton: \(cmd) → \(player.name), otomasyon=\(status)") }
        if cmd == "playpause" { model.playing.toggle() }   // anında tepki; bildirim gelince doğrulanır
        if status == noErr {
            // İzin var: komut doğrudan doğru oynatıcıya gider.
            send(cmd, to: player)
        } else {
            // İzin yok/henüz sorulmadı: klavyedeki medya tuşlarını taklit et (izin gerektirmez).
            switch cmd {
            case "playpause": Self.mediaKey(16)        // NX_KEYTYPE_PLAY
            case "next track": Self.mediaKey(17)       // NX_KEYTYPE_NEXT
            case "previous track": Self.mediaKey(18)   // NX_KEYTYPE_PREVIOUS
            default: break
            }
            // İzin henüz sorulmadıysa bir kez sor; pencere arka planda beklerse arayüz kilitlenmez.
            if status == OSStatus(errAEEventWouldRequireUserConsent), !askedAutomation {
                askedAutomation = true
                DispatchQueue.global(qos: .utility).async {
                    let r = Self.automationStatus(player, ask: true)
                    if debugLogging { dlog("otomasyon izni cevabı (\(player.name)): \(r)") }
                }
            }
        }
    }
    var askedAutomation = false

    /// Klavyedeki oynat/ileri/geri tuşu basıp bırakma olayı gönderir.
    static func mediaKey(_ key: Int32) {
        for down in [true, false] {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xa00 : 0xb00)
            let data1 = Int((key << 16) | ((down ? 0xa : 0xb) << 8))
            NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: flags, timestamp: 0,
                               windowNumber: 0, context: nil, subtype: 8, data1: data1, data2: -1)?
                .cgEvent?.post(tap: .cghidEventTap)
        }
    }

    /// Oynatıcıyı denetleme (Apple Events) izni. ask=true ise gerekirse macOS izin penceresini gösterir.
    nonisolated static func automationStatus(_ player: Player, ask: Bool) -> OSStatus {
        let target = NSAppleEventDescriptor(bundleIdentifier: player.rawValue)
        guard let desc = target.aeDesc else { return OSStatus(procNotFound) }
        return AEDeterminePermissionToAutomateTarget(desc, typeWildCard, typeWildCard, ask)
    }

    /// Ses çizgisi oynatıcının (Spotify / Müzik) KENDİ sesini ayarlar — sistem sesine dokunmaz.
    /// Sürüklerken en fazla ~12 komut/sn gönderilir; bırakıldığı andaki son değer her zaman uygulanır.
    var pendingVolume: Double?
    var volumeWork: DispatchWorkItem?
    var lastVolumeSend = Date.distantPast
    var lastVolumeRead = Date.distantPast
    var volumeEditedAt = Date.distantPast

    func setVolume(_ v: Double) {
        model.volume = v
        volumeEditedAt = Date()
        let status = Self.automationStatus(active, ask: false)
        guard status == noErr else {
            if debugLogging { dlog("ses: otomasyon izni yok (\(active.name)): \(status)") }
            if !askedAutomation {
                askedAutomation = true
                NSWorkspace.shared.open(privacyPane("Privacy_Automation"))
            }
            return
        }
        pendingVolume = v
        volumeWork?.cancel()
        let wait = max(0, 0.08 - Date().timeIntervalSince(lastVolumeSend))
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let v = self.pendingVolume else { return }
                self.pendingVolume = nil
                self.lastVolumeSend = Date()
                self.setVolume(Int((v * 100).rounded()), self.active)
            }
        }
        volumeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + wait, execute: work)
    }

    /// Oynatıcının sesini okur. Spotify'dan değiştirilirse çizgi de güncellensin diye en fazla 2 sn'de bir;
    /// kullanıcı çizgiyi sürüklerken okumaz (değer geri zıplamasın).
    func refreshVolume(force: Bool = false) {
        let now = Date()
        guard force || now.timeIntervalSince(lastVolumeRead) > 2, now.timeIntervalSince(volumeEditedAt) > 1.5,
              Self.automationStatus(active, ask: false) == noErr else { return }
        lastVolumeRead = now
        if let n = volume(active) { model.volume = Double(n) / 100 }
    }

    func refreshFromScript() {
        model.playerName = active.name
        model.appIcon = active.app?.icon
        refreshVolume(force: true)
        guard let st = state(active) else { return }
        let track = st == .stopped ? nil : currentTrack(active)
        model.title = track?.value(forKey: "name") as? String ?? ""
        model.artist = track?.value(forKey: "artist") as? String ?? ""
        model.playing = st == .playing
        if debugLogging { dlog("oynatıcı (\(active.name)): durum=\(st) parça=\(model.title.isEmpty ? "-" : "var") sanatçı=\(model.artist.isEmpty ? "-" : "var") ses=\(volume(active).map(String.init) ?? "-")") }
        refreshArtwork()
    }

    /// Görseli küçültüp bellekte sadece küçük kopyayı tutar.
    nonisolated static func thumbnail(_ data: Data?) -> NSImage? {
        guard let data, let src = NSImage(data: data) else { return nil }
        let side: CGFloat = 96
        let out = NSImage(size: NSSize(width: side, height: side))
        out.lockFocus()
        src.draw(in: NSRect(x: 0, y: 0, width: side, height: side))
        out.unlockFocus()
        return out
    }

    func refreshArtwork() {
        switch active {
        case .spotify:
            // Spotify kapağı yalnızca internet adresi olarak veriyor. Ayar kapalıysa (varsayılan) hiç indirilmez;
            // kapak yerine Spotify simgesi gösterilir — dışarıya hiçbir bağlantı yok.
            guard UserDefaults.standard.bool(forKey: "spotifyArtwork") else {
                model.artURL = ""; model.art = nil; return
            }
            guard !model.title.isEmpty,
                  let url = currentTrack(.spotify)?.value(forKey: "artworkUrl") as? String,
                  !url.isEmpty, url != model.artURL else { return }
            model.artURL = url
            // Yalnızca https ve yalnızca Spotify'ın kendi görsel sunucuları; başka hiçbir adrese istek atılmaz.
            guard let u = URL(string: url), u.scheme?.lowercased() == "https",
                  let host = u.host?.lowercased(),
                  host == "i.scdn.co" || host.hasSuffix(".scdn.co") || host.hasSuffix(".spotifycdn.com")
            else { model.art = nil; return }
            // Spotify kapakları Spotify'ın görsel sunucusundan indirilir; diske kaydedilmez.
            session.dataTask(with: u) { data, _, _ in
                let img = Self.thumbnail(data)
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { if self.model.artURL == url { self.model.art = img } }
                }
            }.resume()
        case .music:
            // Apple Music kapağı doğrudan uygulamadan alınır — internet yok.
            let key = "music:\(model.title)|\(model.artist)"
            guard key != model.artURL else { return }
            model.artURL = key
            let artworks = currentTrack(.music)?.value(forKey: "artworks") as? SBElementArray
            let first = (artworks?.count ?? 0) > 0 ? artworks?.object(at: 0) as? SBObject : nil
            var data = first?.value(forKey: "rawData") as? Data
            if data == nil, let img = first?.value(forKey: "data") as? NSImage { data = img.tiffRepresentation }
            model.art = Self.thumbnail(data)
        }
    }

    func openPlayer() { active.app?.activate() }

    // MARK: Konum — ekranın en sağı, Dock ile aynı yükseklik ve alt boşluk

    func update(dock: CGRect?) {
        let orientation = UserDefaults(suiteName: "com.apple.dock")?.string(forKey: "orientation") ?? "bottom"
        pickActive()
        guard !d.bool(forKey: "spotifyDisabled"), active.app != nil, orientation == "bottom", let dock,
              let screen = NSScreen.screens.first(where: { $0.frame.intersects(dock) }),
              dock.minY >= screen.frame.minY - 1 else {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        let sf = screen.frame
        let h = dock.height + extraHeight
        // Dock'un ekranın altına olan GÖRÜNEN boşluğu (AX alanı camdan biraz yukarıda başlıyor, offsetY bunu düzeltiyor).
        // Sağ boşluk bununla aynı olsun; istenirse elle: defaults write local.hexdock npRightMargin -float 6
        let bottomGap = (d.object(forKey: "npRightMargin") as? Double).map { CGFloat($0) }
            ?? max(0, dock.minY + offsetY - sf.minY)
        let y = dock.minY + offsetY - extraHeight / 2
        // Konum: varsayılan olarak ekranın en sağı; sağ boşluk = Dock'un alt boşluğu, alt kenar Dock ile aynı hizada.
        // Dock'un hemen yanına almak için:  defaults write local.hexdock npAnchor dock   |   npGap 8
        let gap = CGFloat(d.object(forKey: "npGap") as? Double ?? 8)
        let x = d.string(forKey: "npAnchor") == "dock"
            ? dock.maxX + gap
            : sf.maxX - widgetWidth - bottomGap
        // Ekrana sığmıyorsa gösterme.
        guard x + widgetWidth <= sf.maxX - 4, x >= dock.maxX + 4 else {
            if panel.isVisible { panel.orderOut(nil) }
            return
        }
        let frame = NSRect(x: x, y: y, width: widgetWidth, height: h).integral
        if model.height != frame.height { model.height = frame.height }
        let tile = CGFloat(UserDefaults(suiteName: "com.apple.dock")?.double(forKey: "tilesize") ?? 0)
        let icon = tile > 0 ? tile : (frame.height * 0.75).rounded()
        if model.iconSize != icon { model.iconSize = icon }
        // Dock'un köşe yarıçapı: yüksekliğe orantılı (ayar ile değiştirilebilir).
        if let g = glass as? NSGlassEffectView {
            g.cornerRadius = cornerRadius ?? (frame.height * 0.30).rounded()
            // Cam türü: "regular" (Dock gibi) ya da "clear" (daha şeffaf) — defaults write local.hexdock npGlass clear
            let style: NSGlassEffectView.Style = d.string(forKey: "npGlass") == "clear" ? .clear : .regular
            if g.style != style { g.style = style }
            // İsteğe bağlı hafif renk tonu (0 = yok): defaults write local.hexdock npTint -float 0.1
            let tint = d.double(forKey: "npTint")
            g.tintColor = tint > 0 ? NSColor.black.withAlphaComponent(tint) : nil
        }
        let outer = frame.insetBy(dx: -Self.pad, dy: -Self.pad)
        if panel.frame != outer { panel.setFrame(outer, display: true) }
        if !panel.isVisible {
            panel.orderFrontRegardless()
            refreshFromScript()
        }
        // Spotify'ın kendi penceresinden değişen sesi çizgiye yansıt — yalnızca fare kartın yakınındayken
        // (kimse bakmıyorken oynatıcıya boşuna sorgu gönderilmez).
        if outer.insetBy(dx: -60, dy: -60).contains(NSEvent.mouseLocation) { refreshVolume() }
    }
}
