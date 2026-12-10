<p align="center"><img src="docs/icon.png" width="128" height="128" alt="HexDock icon"></p>

<h1 align="center">HexDock</h1>

<p align="center">A macOS menu bar app that shows <b>live window previews</b> when you hover over Dock icons.</p>

<p align="center"><a href="https://github.com/Huseyinkayaw/HexDock/raw/main/release/HexDock.dmg"><b>⬇ Download HexDock.dmg</b></a> &nbsp;·&nbsp; macOS 26+ &nbsp;·&nbsp; Apple Silicon &nbsp;·&nbsp; Free &amp; open source &nbsp;·&nbsp; <a href="#türkçe">Türkçe</a></p>

![HexDock](docs/screenshot.png)

## How to install & open
Requires macOS 26+ on an Apple Silicon Mac (M1 or later).

1. **[⬇ Download HexDock.dmg](https://github.com/Huseyinkayaw/HexDock/raw/main/release/HexDock.dmg)**
2. Open the DMG and drag **HexDock** into the **Applications** folder.
3. Open HexDock. Because the app is free and not notarized by Apple, macOS shows *"HexDock" Not Opened — Apple could not verify…*. Click **Done**.
4. Open **System Settings → Privacy & Security**, scroll down to *"HexDock" was blocked…* and click **Open Anyway**, then enter your Mac password. You only need to do this once.
5. When asked, allow **Accessibility** and **Screen Recording** in System Settings → Privacy & Security. The now-playing card may also ask for **Automation** so it can control Spotify / Music directly.

Prefer Terminal? Steps 3–4 can be replaced with:

```bash
xattr -dr com.apple.quarantine /Applications/HexDock.app
```

SHA-256 of the DMG: `7ca8a76128b75ae0b3c01247b22c57fef7f09a82416e16fee313e5ba6fc5140f`

Updates are signed with the same identity, so the permissions you granted stay in place after updating.

## Features
- Live window thumbnails above Dock icons; click to switch to a window
- Shows minimized windows and windows on other desktops / full-screen spaces (games included); close, minimize, fill or full-screen right from the preview
- **Window switcher** opened with a shortcut (custom shortcut supported) — also lets you switch away from full-screen games, like Alt+Tab on Windows
- **Now playing** card for Spotify and Music in the bottom-right corner, aligned with the Dock: previous / play-pause / next and a short volume line that sets the player's own volume
- Appearance options such as distance from the Dock and zoom button

**Window switcher:**

![HexDock window switcher](docs/switcher.png)

## Lightweight
- Memory: about 25 MB in the background.
- CPU while idle: about 0.1–0.3%. It checks the mouse 4 times a second, and 20 times a second only while the pointer moves near the Dock or a preview is open.
- The now-playing card talks to Spotify / Music directly via Apple Events, without compiling AppleScript each time.
- Writes nothing to disk while idle.

Measured on an Apple Silicon Mac with macOS’s own per-process counters (the “Memory” column in Activity Monitor).

## Privacy & security
- Makes no network connections by default. Spotify album covers are **off by default** (the Spotify icon is shown instead). If you turn on *“Download Spotify covers from the internet”* in the menu, covers are fetched over HTTPS only from Spotify's own image servers (no cookies, no disk cache). Apple Music covers are always read locally.
- The keyboard listener only reacts to the window switcher shortcut; keystrokes are never recorded or stored.
- Debug logging is off by default.

## Build from source
Requirements: macOS 26+, Apple Silicon, Xcode Command Line Tools.

```bash
./build.sh               # build and install to /Applications
./build.sh --no-install  # build only
./release.sh             # build, verify the signature, create release/HexDock.dmg
```

## More Hex apps
[HexNote](https://github.com/Huseyinkayaw/HexNote) · [HexClipboard](https://github.com/Huseyinkayaw/HexClipboard) · [HexShot](https://github.com/Huseyinkayaw/HexShot) · [HexCam](https://github.com/Huseyinkayaw/HexCam)

---

## Türkçe

<p align="center">Dock ikonlarının üzerine gelince o uygulamanın <b>canlı pencere önizlemelerini</b> gösteren macOS menü çubuğu uygulaması.</p>

<p align="center"><a href="https://github.com/Huseyinkayaw/HexDock/raw/main/release/HexDock.dmg"><b>⬇ HexDock.dmg dosyasını indirin</b></a> &nbsp;·&nbsp; macOS 26+ &nbsp;·&nbsp; Apple Silicon &nbsp;·&nbsp; Ücretsiz ve açık kaynak</p>

**Kurulum ve ilk açılış** (macOS 26+, Apple Silicon / M1 ve üstü)

1. **[⬇ HexDock.dmg dosyasını indirin](https://github.com/Huseyinkayaw/HexDock/raw/main/release/HexDock.dmg)**
2. DMG'yi açın ve **HexDock**'u **Uygulamalar** klasörüne sürükleyin.
3. HexDock'u açın. Uygulama ücretsiz olduğu ve Apple tarafından onaylanmadığı için macOS *"HexDock" Açılmadı — Apple … doğrulayamadı* uyarısı gösterir. **Bitti**'ye basın.
4. **Sistem Ayarları → Gizlilik ve Güvenlik**'i açın, aşağı inip *"HexDock" engellendi* satırındaki **Yine de Aç**'a tıklayın ve Mac şifrenizi girin. Bu yalnızca bir kez yapılır.
5. İstendiğinde Sistem Ayarları → Gizlilik ve Güvenlik'ten **Erişilebilirlik** ve **Ekran Kaydı** izni verin. Çalan müzik kartı, Spotify / Müzik'i doğrudan kontrol edebilmek için **Otomasyon** izni de isteyebilir.

Terminal kullanıyorsanız 3–4. adımların yerine: `xattr -dr com.apple.quarantine /Applications/HexDock.app`

DMG SHA-256: `7ca8a76128b75ae0b3c01247b22c57fef7f09a82416e16fee313e5ba6fc5140f`

Güncellemeler aynı imzayla yayınlanır: verdiğiniz izinler güncellemeden sonra da korunur.

**Özellikler**
- Dock ikonu üzerinde canlı pencere küçük resimleri; tıklayarak pencereye geçiş
- Küçültülmüş pencereleri ve diğer masaüstlerindeki / tam ekrandaki pencereleri (oyunlar dahil) de gösterir; önizlemeden kapatma, küçültme, doldurma, tam ekran
- Kısayolla açılan **pencere değiştirici** (özel kısayol atanabilir); Windows'taki Alt+Tab gibi tam ekran oyunlardan da çıkmayı sağlar — görüntüsü yukarıda
- Spotify ve Müzik için sağ alt köşede, Dock ile hizalı **şu an çalan** kartı: önceki / oynat-duraklat / sonraki ve oynatıcının kendi sesini ayarlayan kısa bir ses çizgisi
- Dock'a mesafe, büyütme düğmesi gibi görünüm ayarları

**Hafiflik**
- Bellek: arka planda yaklaşık 25 MB.
- Boştayken işlemci: yaklaşık %0,1–0,3. Fareyi saniyede 4 kez kontrol eder; saniyede 20 kez yalnızca imleç Dock'un yakınında hareket ederken ya da bir önizleme açıkken.
- Çalan müzik kartı Spotify / Müzik ile her seferinde AppleScript derlemeden, doğrudan Apple Event ile konuşur.
- Boştayken diske hiçbir şey yazmaz.

Apple Silicon bir Mac'te macOS'un işlem başına sayaçlarıyla ölçülmüştür (Etkinlik Monitörü'ndeki “Bellek” sütunu).

**Gizlilik ve güvenlik**
- Varsayılan olarak internete bağlanmaz. Spotify albüm kapakları **varsayılan olarak kapalıdır** (yerine Spotify simgesi gösterilir). Menüden *“Spotify kapaklarını internetten indir”* açılırsa kapaklar HTTPS ile yalnızca Spotify'ın kendi görsel sunucularından alınır (çerez ve disk önbelleği yok). Apple Music kapakları her zaman yerelden okunur.
- Klavye dinleyici yalnızca pencere değiştirici kısayoluna tepki verir; tuş vuruşları kaydedilmez.
- Ayrıntılı kayıt (log) varsayılan olarak kapalıdır.

**Kaynaktan derleme:** macOS 26+, Apple Silicon ve Xcode Command Line Tools gerekir. `./build.sh` derler ve `/Applications`'a kurar; `./build.sh --no-install` yalnızca derler; `./release.sh` imzayı doğrular ve `release/HexDock.dmg` kurulum dosyasını üretir.

**Diğer Hex uygulamaları:** [HexNote](https://github.com/Huseyinkayaw/HexNote) · [HexClipboard](https://github.com/Huseyinkayaw/HexClipboard) · [HexShot](https://github.com/Huseyinkayaw/HexShot) · [HexCam](https://github.com/Huseyinkayaw/HexCam)
