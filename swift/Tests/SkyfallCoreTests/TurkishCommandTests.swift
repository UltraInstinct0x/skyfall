import Foundation
import Testing
@testable import SkyfallCore

/// Commands said in Turkish, where the verb comes last, and read as the
/// English ones.
@Suite struct TurkishCommandTests {
    private let index = AppIndex(scanDirs: [], running: [
        "Safari", "Notes", "Calendar", "System Settings", "Music", "Mail", "Sesame",
    ].map { AppRef(bundleId: "com.fake.\($0)", name: $0, url: nil) })

    private func plan(_ task: String, front: String? = nil) -> InstantPlan? {
        let app = front.flatMap { AppIndex.shared.resolve($0).singleApp }.map { FrontAppInfo(name: $0.name, bundleId: $0.bundleId) }
        return instantPlan(ActArgs(
            task: task, treeFile: nil, image: nil, threshold: 0.9, noVision: true, shortlist: nil,
            model: URL(fileURLWithPath: "/usr/bin/true"), litertLib: nil, dispatchDir: nil
        ), elements: [], keymap: nil, frontApp: app)
    }

    private func steps(_ task: String, front: String? = nil) -> [String] {
        (plan(task, front: front)?.steps ?? []).map { step in
            switch step {
            case .open(let app): "open \(app.name)"
            case .press(let combo): combo.keys
            default: "other"
            }
        }
    }

    @Test("A command in Turkish is the English one", arguments: [
        ("aşağı kaydır", Command.scroll(.down, amount: 1)), ("Aşağı kaydır.", .scroll(.down, amount: 1)), ("Ekranı kaydır", .scroll(.down, amount: 1)),
        ("sayfayı aşağı kaydır", .scroll(.down, amount: 1)), ("Yukarı kaydır", .scroll(.up, amount: 1)), ("biraz aşağı kaydır", .scroll(.down, amount: 1)),
        ("en alta in", .scroll(.down, amount: 5)), ("en üste çık", .scroll(.up, amount: 5)), ("bir daha", .repeatLast), ("biraz daha", .repeatLast),
        ("yeni sekme aç", .newTab), ("Yeni sekme", .newTab), ("sekmeyi kapat", .closeTab), ("bu sekmeyi kapat", .closeTab),
        ("sonraki sekme", .nextTab), ("önceki sekmeye geç", .prevTab), ("yeni pencere aç", .newWindow), ("pencereyi kapat", .closeWindow),
        ("geri", .back), ("geri git", .back), ("önceki sayfaya dön", .back), ("sonraki sayfaya git", .forward), ("sayfayı yenile", .reload),
        ("geri al", .undo), ("yinele", .redo), ("bunu kopyala", .copy), ("yapıştır", .paste), ("kes", .cut), ("tümünü seç", .selectAll),
        ("kaydet", .save), ("yazdır", .print), ("yakınlaştır", .zoomIn), ("küçült", .zoomOut), ("gerçek boyut", .actualSize),
        ("uygulamayı kapat", .quitApp(name: "")), ("Lütfen aşağı kaydır", .scroll(.down, amount: 1)), ("aşağı kaydır lütfen", .scroll(.down, amount: 1)),
        ("dur", .sessionControl(verb: "stop")), ("bekle", .sessionControl(verb: "stop")), ("Vazgeç.", .sessionControl(verb: "stop")),
    ])
    func commands(said: String, command: Command) {
        #expect(parseRequest(said) == .single(command))
        #expect(parseRequest(said.decomposedStringWithCanonicalMapping) == .single(command))
    }

    @Test("A capital İ at the start of a request is an i", arguments: [
        ("İleri git", Command.forward), ("İLERİ GİT", .forward), ("İptal", .sessionControl(verb: "stop")), ("İptal et.", .sessionControl(verb: "stop")),
    ])
    func dottedI(said: String, command: Command) {
        #expect(parseRequest(said) == .single(command))
        #expect("İzin Ver".lowercasedPlain == "izin ver" && "İzin Ver".lowercasedPlain.count == "İzin Ver".count)
        #expect("Install".lowercasedPlain == "install")
    }

    @Test("A key by its Turkish name", arguments: [
        ("Enter'a bas", "return"), ("enter tuşuna bas", "return"), ("boşluk tuşuna bas", "space"), ("boşluğa bas", "space"),
        ("tab tuşuna bas", "tab"), ("aşağı ok tuşuna bas", "down"), ("sol oka bas", "left"),
    ])
    func keys(said: String, key: String) throws {
        #expect(parseRequest(said) == .single(.press(try #require(KeyCombo(machine: key)))))
    }

    @Test("An app's name before the verb, with the ending it takes there", arguments: [
        ("Safari'yi aç", AppRequest(verb: .turnOn, name: "safari'yi")), ("Safari’yi aç.", AppRequest(verb: .turnOn, name: "safari’yi")),
        ("Safari'yi açar mısın?", AppRequest(verb: .turnOn, name: "safari'yi")), ("Notları açsana", AppRequest(verb: .turnOn, name: "notları")),
        ("Safari'yi lütfen aç", AppRequest(verb: .turnOn, name: "safari'yi")), ("Safari'yi kapat", AppRequest(verb: .turnOff, name: "safari'yi")),
        ("Safari'yi kapatır mısın", AppRequest(verb: .turnOff, name: "safari'yi")),
        ("Safari uygulamasını aç", AppRequest(verb: .open, name: "safari")), ("Safari'ye geç", AppRequest(verb: .open, name: "safari")),
        ("Safari'den çık", AppRequest(verb: .quit, name: "safari")), ("Safari uygulamasını kapat", AppRequest(verb: .quit, name: "safari")),
        ("İstatistik uygulamasını aç", AppRequest(verb: .open, name: "istatistik")),
    ])
    func appRequests(said: String, request: AppRequest) {
        #expect(Language.appRequest(in: said) == request)
    }

    @Test("The name without its ending is the app", arguments: [
        ("safari'yi", "Safari"), ("safari’yi", "Safari"), ("notları", "Notes"), ("takvimi", "Calendar"), ("ayarları", "System Settings"),
        ("sistem ayarlarını", "System Settings"), ("müziği", "Music"), ("postayı", "Mail"), ("tarayıcıyı", "Safari"),
        ("safari uygulaması", "Safari"),
    ])
    func names(said: String, app: String) {
        #expect(index.resolveSaid(said).singleApp?.name == app)
    }

    @Test("Apps open and quit", arguments: [
        ("Safari'yi aç", ["open Safari"]), ("Safari’yi aç.", ["open Safari"]), ("safari uygulamasını aç", ["open Safari"]),
        ("Safari'ye geç", ["open Safari"]), ("Safari'yi açar mısın?", ["open Safari"]),
        ("Safari'yi kapat", ["open Safari", "cmd+q"]), ("Safari'den çık", ["open Safari", "cmd+q"]),
    ])
    func apps(said: String, expected: [String]) {
        #expect(steps(said) == expected)
    }

    @Test("What names no app opens and quits none", arguments: [
        "Bluetooth'u aç", "Bluetooth'u kapat", "sesi kapat", "sesi aç", "dosyayı aç", "ilk bağlantıyı aç", "bu pencereyi aç", "saat kaç",
        "kapıyı kapat", "bildirimleri kapat", "Safari'yi açma", "tam ekrandan çık", "videoyu başlat", "ışıkları aç",
    ])
    func noApp(said: String) {
        #expect(steps(said, front: "safari").isEmpty, "\(steps(said, front: "safari"))")
    }

    @Test("The verb comes last, and what stands before it is the name or the text", arguments: [
        ("Home butonuna tıkla", "click Home"), ("Home butonuna bas", "click Home"), ("Gönder'e tıkla", "click Gönder"), ("Gönder'e sağ tıkla", "right click Gönder"), ("Kaydet butonuna sağ tıkla", "right click Kaydet"),
        ("Ayarlar’a tıkla.", "click Ayarlar"), ("Eklentiler sekmesine tıkla lütfen", "click Eklentiler"),
        ("merhaba yaz", "type merhaba"), ("Merhaba Dünya yaz.", "type Merhaba Dünya"), ("İyi günler yazar mısın?", "type İyi günler"),
        ("kedi ara", "search for kedi"), ("kedi videoları arar mısın", "search for kedi videoları"), ("tuz ve biber ara", "search for tuz ve biber"),
        ("YouTube'da kedi ara", "search for kedi on youtube"), ("Google’da ekmek tarifi ara", "search for ekmek tarifi on google"),
        ("bu sayfada fatura bul", "find fatura on this page"), ("fatura bul", "find fatura"), ("escape tuşuna bas", "press escape"),
        ("x.com'a git", "go to x.com"), ("YouTube'a git", "go to YouTube"), ("Gönder butonu nerede", "where is Gönder"),
        ("arama alanı nerede?", "where is arama alanı"), ("Eklentiler butonunu göster", "point at Eklentiler"),
    ])
    func verbLast(said: String, english: String) {
        #expect(Language.inEnglish(said) == english)
    }

    @Test("Text to type keeps its letters and its case, and a search its words")
    func typing() {
        #expect(parseRequest("Merhaba, Ayşe! yaz") == .single(.type(text: "Merhaba, Ayşe!")))
        #expect(typingPayload("İyi günler yaz") == "İyi günler")
        #expect(parseRequest("fatura bul") == .single(.find(text: "fatura")))
        #expect(parseRequest("Gönder butonu nerede") == .single(.point(target: "gönder")))
        #expect(isSearchRequest("tuz ve biber ara") && typingPayload("tuz ve biber ara") == "tuz ve biber")
        func url(_ said: String) -> String? {
            guard case .single(.openURL(let url, _))? = parseRequest(said) else { return nil }
            return url
        }
        #expect(url("x.com'a git")?.contains("x.com") == true)
        #expect(url("YouTube'da kedi ara")?.contains("youtube.com/results?search_query=kedi") == true)
        #expect(url("Google'da ekmek tarifi ara")?.contains("google.com/search?q=ekmek") == true)
    }

    @Test("What only looks like a command stays as it was said", arguments: [
        "ileri", "devam", "devam et", "bağlantıyı kopyala", "PDF olarak kaydet", "pencereyi büyüt",
        "gönderimi geri al", "aç", "durma", "iptal etme", "aşağı kaydırma", "sekmeyi kapatma",
        // A field, something to write, a name, a second request, the opposite.
        "arama kutusuna kedi yaz", "bir mesaj yaz", "adımı yaz", "Ayşe'ye yaz", "Ayşe'yi ara", "Safari'yi aç ve kedi ara",
        "Safari'yi aç, kedi ara", "kedi arama", "merhaba yazma", "ana sayfaya tıkla", "buraya tıkla", "yaz",
    ])
    func unchanged(said: String) {
        #expect(Language.inEnglish(said) == said)
        #expect(parseRequest(said) == nil)
    }

    @Test("Requests in the other languages are not read as Turkish ones")
    func others() throws {
        func requests(_ file: String, _ list: String, _ key: String) throws -> [String] {
            let data = try Data(contentsOf: repoRoot().appendingPathComponent(file))
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            return (json?[list] as? [[String: Any]] ?? []).compactMap { $0[key] as? String }
        }
        let others = [Language.spanish, .polish].flatMap { $0.commands.whole.keys + $0.commands.starts.map { $0.said + "Safari" } }
        let said = try requests("bench/natural/manifest.json", "entries", "command")
            + requests("bench/everyday/cases.json", "cases", "text") + requests("bench/voice/manifest.json", "entries", "command") + others
        #expect(said.count >= 300)
        let turkish = Language.turkish
        for text in said {
            #expect(turkish.commands.english(for: text) == nil, "\(text)")
            #expect(turkish.appRequest(in: text) == nil, "\(text)")
            let lowered = text.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".,!? "))
            #expect(!turkish.commands.openings.contains { lowered.hasPrefix($0 + " ") || lowered.hasPrefix($0 + ",") }, "\(text)")
            #expect(!turkish.commands.endings.contains { lowered.hasSuffix(" " + $0) }, "\(text)")
        }
    }

    @Test("The lists are written the way a request is compared, and say each thing once")
    func lists() {
        let commands = Language.turkish.commands
        #expect(commands.repeated.isEmpty, "\(commands.repeated)")
        for phrase in Array(commands.whole.keys) + commands.ends.map(\.said) + commands.openings + commands.endings {
            #expect(phrase == phrase.lowercasedPlain.precomposedStringWithCanonicalMapping && !phrase.contains("  "), "\(phrase)")
            #expect(!phrase.hasSuffix(" "), "\(phrase)")
        }
        for english in Set(commands.whole.values) { #expect(parseRequest(english) != nil, "\(english)") }
        // Spanish and Polish are asked first: none of these is theirs.
        for phrase in commands.whole.keys {
            for other in [Language.spanish, .polish] { #expect(other.commands.english(for: phrase) == nil, "\(phrase)") }
        }
    }
}
