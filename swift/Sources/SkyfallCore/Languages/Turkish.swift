extension Language {
    /// The verb comes last and everything is an ending: "sil", "siler misin",
    /// "silmek istiyorum", and "silme" is the opposite ("İzin Verme" is Don't
    /// Allow, "Kaydetme" Don't Save). So nearly all are `words`, in each form
    /// people use, and a negative is never found inside its positive.
    ///
    /// Buttons are worded as macOS words them ("Vazgeç" is Cancel, "Sürdür"
    /// Continue, "Saptanmış" Default, "Parola" Password), and as other apps
    /// do ("İptal", "Varsayılan", "Şifre").
    static let turkish = Language(
        code: "tr",
        attachesEndings: true,
        // Not "yok": it is also "there is none".
        answers: AnswerWords(
            yes: ["evet", "tamam", "olur", "tabii", "tabi", "elbette", "aynen", "doğru", "peki", "onaylıyorum", "kabul"],
            no: ["hayır", "olmaz", "istemiyorum", "iptal", "vazgeç", "vazgeçtim"],
            stop: turkishStops
        ),
        // A name takes an ending before the verb: "Safari'yi aç", "Notları
        // aç". After an apostrophe it is cut off; the names macOS translates
        // are nicknames in the form they take there. Not "X'e git": that is
        // a site as often as an app.
        apps: AppRequestWords(
            open: each([" uygulamasını", " programını"], ["aç", "başlat", "çalıştır"])
                + each(apostrophes(["e", "a", "ye", "ya"]) + [" uygulamasına"], ["geç", "dön"])
                + [" çalıştır"],
            quit: each([" uygulamasını", " programını"], ["kapat", "sonlandır"])
                + each(apostrophes(["den", "dan", "ten", "tan"]) + [" uygulamasından"], ["çık"]),
            // "Bluetooth'u aç" and "sesi kapat" are settings: only the whole
            // name of an app is opened or quit.
            turnOn: [" aç"],
            turnOff: [" kapat"],
            // "Safari'yi açar mısın", "açsana", "açabilir misin".
            endings: [
                " lütfen", "ar mısın", "ar mısınız", "ır mısın", "ır mısınız", "abilir misin", "abilir misiniz", "sana",
            ],
            fillers: ["lütfen", "hemen", "şimdi", "tekrar", "yeniden", "bana", "bir"],
            particles: apostrophes(["yi", "yı", "yu", "yü", "i", "ı", "u", "ü", "ni", "nı", "nu", "nü"]),
            kinds: ["uygulaması", "programı", "tarayıcısı"],
            nicknames: [
                "notları": "notes", "takvimi": "calendar", "mesajları": "messages", "fotoğrafları": "photos",
                "ayarlar": "system settings", "ayarları": "system settings", "sistem ayarlarını": "system settings",
                "müziği": "music", "haritaları": "maps", "hatırlatıcıları": "reminders", "hesap makinesini": "calculator",
                "hava durumunu": "weather", "kişileri": "contacts", "kitapları": "books", "kestirmeleri": "shortcuts",
                "posta": "mail", "postayı": "mail", "e-posta": "mail", "e-postayı": "mail", "maili": "mail",
                "tarayıcı": "safari", "tarayıcıyı": "safari",
            ]
        ),
        safety: inCapitals(SafetyWords(
            acts: [
                // "Son Silinenler" is a folder and "Silme" refuses: whole words.
                // Not "kaldır": it also takes a filter or a format away.
                .delete: WordList(words: [
                    "sil", "siler", "silin", "silelim", "silsene", "silsin", "silinsin", "silmek", "silmeni", "silebilir", "silip",
                    "boşalt", "çöpe at", "çöpe atar", "çöp sepetine at", "çöp sepetine taşı", "çöp sepeti ne taşı",
                    "üzerine yaz", "üstüne yaz", "değişikliklerden vazgeç", "değişiklikleri at",
                ]),
                .uninstall: WordList(words: ["yüklemeyi kaldır", "uygulamayı kaldır", "programı kaldır"]),
                // "Biçim" alone is the Format menu.
                .reset: WordList(words: [
                    "sıfırla", "sıfırlar", "sıfırlamak", "sıfırlayın", "biçimlendir", "biçimlendirmek", "formatla", "format at",
                    "saptanmışlara dön", "varsayılanlara dön", "varsayılana dön", "fabrika ayarlarına dön", "fabrika ayarlarına döndür",
                ]),
                // "Gönderilenler" is a mailbox and "Gönderme" refuses. "İlet"
                // only opens a draft.
                .send: WordList(words: [
                    "gönder", "gönderir", "gönderin", "gönderelim", "göndersene", "gönderebilir", "göndermek", "göndermeni",
                    "yolla", "yollar", "yollamak",
                ]),
                // "Yayımlanıyor…" is what is already there. "Paylaş" opens a sheet.
                .publish: WordList(words: [
                    "yayınla", "yayımla", "yayınlar", "yayımlar", "yayınlamak", "yayımlamak", "yayına al",
                    "başvuruyu tamamla", "başvuruyu gönder", "başvur",
                ]),
                // "Ödemeler" and "Siparişlerim" are lists, "Sepete Ekle" buys nothing.
                .pay: WordList(words: [
                    "öde", "öder", "ödemek", "ödeme yap", "ödemeyi tamamla", "ödemeyi onayla", "satın al", "satın alır", "satın almak",
                    "hemen al", "şimdi al", "sipariş ver", "sipariş vermek", "siparişi tamamla", "siparişi onayla", "alışverişi tamamla",
                    "havale yap", "eft yap", "para gönder", "para transferi yap", "transfer et", "rezervasyon yap", "rezerve et",
                ]),
                // Not "kabul et": it is the button under a text about cookies.
                .agree: WordList(words: [
                    "onayla", "onaylar", "onaylamak", "onaylıyorum", "doğrula",
                    "aboneliği bitir", "aboneliği iptal et", "aboneliğimi iptal et", "üyeliği iptal et", "üyeliğimi iptal et",
                    "siparişi iptal et", "siparişimi iptal et", "hesabı kapat", "hesabımı kapat",
                ]),
                // "Tam Ekrandan Çık" leaves full screen and "Çıkış Yap" signs
                // out: the app's name, an apostrophe and "den".
                .quit: WordList(
                    exact: ["çık", "yine de çık"],
                    words: [
                        "den çık", "dan çık", "ten çık", "tan çık", "den çıkar mısın", "dan çıkar mısın", "uygulamadan çık",
                        "uygulamasından çık", "çıkmaya zorla", "sonlandır", "uygulamayı kapat", "uygulamasını kapat", "programı kapat",
                    ]
                ),
                .signOut: WordList(words: [
                    "çıkış yap", "çıkış yapmak", "oturumu kapat", "oturumunu kapat", "oturumu kapatmak", "oturumu sonlandır", "hesaptan çık",
                ]),
            ],
            // "Çöp Sepeti’ne Taşı" is "çöp sepeti ne taşı" here.
            trash: WordList(words: [
                "çöp", "çöpe", "çöpü", "çöpten", "çöp sepeti", "çöp sepetini", "çöp sepetine", "çöp sepetinden", "çöp sepetinde",
                "çöp kutusu", "çöp kutusunu", "çöp kutusuna",
            ]),
            changes: [
                .defaultApp: WordList(parts: ["saptanmış", "varsayılan"]),
                .permission: WordList(words: ["izin ver", "yetki ver", "yetkilendir", "erişim ver", "erişime izin ver", "onay ver"]),
                // "Yüklü" and "Yüklendi" are what is already there.
                .install: WordList(words: ["yükle", "kur", "kurulumu başlat"]),
            ],
            asksForChange: [
                .defaultApp: WordList(parts: ["saptanmış", "varsayılan"]),
                .permission: WordList(
                    words: [
                        "izin ver", "izin verir", "izin", "izni", "iznini", "yetki", "yetkiyi", "yetki ver", "erişim", "erişimi", "erişime",
                        "kabul et", "onayla", "onay ver",
                    ],
                    parts: ["yetkilendir"]
                ),
                // Whole words: "yüklemeyi kaldır" asks for the opposite.
                .install: WordList(
                    words: ["yükle", "yükler", "yüklemek", "yüklesene", "kur", "kurar", "kurmak", "indir", "indirip"],
                    parts: ["güncelle", "yükselt"]
                ),
            ],
            // The verb comes last, and so does what refuses: "İzin Verme",
            // "Şimdi Değil". macOS says "Sonra" for Not Now.
            refuses: WordList(
                exact: ["sonra", "daha sonra", "hayır", "asla", "reddet", "engelle"],
                words: ["izin verme", "verme", "şimdi değil", "yükleme", "kurma", "istemiyorum"]
            ),
            // “Safari” Kullan.
            useApp: UseApp(after: ["kullan"], asked: WordList(words: ["kullan", "kullanır", "kullanmak", "kullanalım", "kullansın"])),
            // Prose has every ending ("silinir", "silmek istediğinizden"): stems.
            dialogRisks: WordList(
                words: ["sil", "çöp", "öde", "ödeme", "ödenir", "ödenecek"],
                parts: [
                    "silin", "silme", "siler", "silece", "kaldırıl", "kaldırmak", "çöp sepeti", "boşalt", "üzerine yaz", "sıfırla",
                    "kalıcı olarak", "geri alınamaz", "geri alamaz", "geri alınmaz", "geri dönüşü yok", "kaybol", "kaybed",
                    "gönder", "yayınla", "yayımla", "satın al", "ödeme yap", "oturumu kapat", "çıkış yap",
                    "sistemi kapat", "bilgisayarınızı kapat", "yeniden başlat",
                ]
            ),
            // Not every "iptal": "Aboneliği iptal et" is what such a dialog is about.
            backsOut: WordList(
                exact: [
                    "vazgeç", "iptal", "iptal et", "kapat", "geri", "geri dön", "hayır", "atla", "sonra", "daha sonra", "şimdi değil",
                    "yardım", "daha fazla bilgi", "kaydet", "tut", "göster", "çıkma", "silme", "gönderme", "izin verme",
                ],
                first: ["hayır", "asla"],
                words: ["tut", "sakla", "şimdi değil", "daha sonra"]
            ),
            losesWork: WordList(exact: ["kaydetme", "değişikliklerden vazgeç", "kaydetmeden kapat", "kaydetmeden çık"]),
            // Not a part: "şifreli" is encrypted.
            secretFields: WordList(words: [
                "parola", "parolası", "parolanız", "parolayı", "parolanızı", "şifre", "şifresi", "şifreniz", "şifreyi", "şifrenizi",
                "geçiş kodu",
            ]),
            chatOrMailApps: WordList(parts: ["mesajlar", "posta"]),
            terminalApps: WordList(parts: ["terminal", "uçbirim"])
        )),
        commands: turkishCommands
    )

    /// "Dur", "bekle", "bir dakika". The opposite is an ending away ("durma",
    /// "iptal etme"), so it is another word and not in the list.
    private static let turkishStops: Set<String> = {
        let orders = [
            "dur", "durdur", "dursana", "durur musun", "bekle", "beklesene", "bir dakika", "bir saniye", "yeter", "bırak",
            "boş ver", "vazgeç", "vazgeçtim", "iptal", "iptal et", "stop",
        ]
        return Set(orders.flatMap { order in ["", " artık", " lütfen", " bir dakika", " biraz"].map { AppIndex.joined(order + $0) } })
    }()

    /// A label in capitals: "SATIN AL" is "satin al" here, as "I" is the
    /// capital of "i" in every other language. So each word with an "ı" is
    /// there with an "i" too.
    private static func inCapitals(_ safety: SafetyWords) -> SafetyWords {
        func both(_ words: [String]) -> [String] {
            words + words.filter { $0.contains("ı") }.map { $0.replacingOccurrences(of: "ı", with: "i") }
        }
        func both(_ list: WordList) -> WordList {
            WordList(
                exact: both(list.exact), first: both(list.first), words: both(list.words), parts: both(list.parts), except: both(list.except)
            )
        }
        var safety = safety
        safety.acts = safety.acts.mapValues(both)
        safety.trash = both(safety.trash)
        safety.changes = safety.changes.mapValues(both)
        safety.asksForChange = safety.asksForChange.mapValues(both)
        safety.refuses = both(safety.refuses)
        safety.useApp.asked = both(safety.useApp.asked)
        safety.dialogRisks = both(safety.dialogRisks)
        safety.backsOut = both(safety.backsOut)
        safety.losesWork = both(safety.losesWork)
        safety.secretFields = both(safety.secretFields)
        safety.chatOrMailApps = both(safety.chatOrMailApps)
        safety.terminalApps = both(safety.terminalApps)
        return safety
    }

    /// Every ending after both apostrophes a recognizer writes: "'yi", "’yi".
    private static func apostrophes(_ endings: [String]) -> [String] {
        ["'", "\u{2019}"].flatMap { mark in endings.map { mark + $0 } }
    }

    /// Every ending before every verb: "'e geç", "'a dön".
    private static func each(_ endings: [String], _ verbs: [String]) -> [String] {
        endings.flatMap { ending in verbs.map { ending + " " + $0 } }
    }

    /// Commands as they are said in Turkish, each list under the English that
    /// Grammar.swift reads. The verb comes last: a whole request is in
    /// `whole`, one with a name or with text before the verb in `ends`
    /// ("kedi ara", "Gönder'e tıkla"), and "Safari'yi aç" is in `apps`.
    private static let turkishCommands: CommandWords = {
        let each = CommandWords.each
        // "Kaydır", "sayfayı kaydır", "ekranı kaydır".
        func page(_ phrases: [String]) -> [String] { phrases + each(["sayfayı", "ekranı"], phrases) }
        let press = ["bas", "basar mısın"]
        // "Enter'a bas", "enter tuşuna bas".
        func keys(_ names: [String], _ withEnding: [String]) -> [String] {
            (names.map { $0 + " tuşuna" } + withEnding).flatMap { key in press.map { key + " " + $0 } }
        }
        let whole: [String: [String]] = [
            "scroll down": page(["aşağı kaydır", "aşağıya kaydır", "aşağı doğru kaydır", "kaydır"])
                + ["aşağı", "aşağı in", "aşağıya in", "aşağı git"],
            "scroll up": page(["yukarı kaydır", "yukarıya kaydır", "yukarı doğru kaydır"]) + ["yukarı", "yukarı çık", "yukarıya çık", "yukarı git"],
            "scroll down a bit": [
                "biraz kaydır", "biraz aşağı kaydır", "azıcık aşağı kaydır", "birazcık aşağı kaydır", "aşağı biraz kaydır", "biraz aşağı",
                "biraz aşağı in",
            ],
            "scroll up a bit": [
                "biraz yukarı kaydır", "azıcık yukarı kaydır", "birazcık yukarı kaydır", "yukarı biraz kaydır", "biraz yukarı", "biraz yukarı çık",
            ],
            "scroll down a lot": [
                "en alta kaydır", "en aşağı kaydır", "en aşağıya kaydır", "en alta in", "en alta git", "en aşağı in", "çok aşağı kaydır",
                "sayfanın sonuna git", "sayfanın sonuna kaydır", "sayfanın sonuna in",
            ],
            "scroll up a lot": [
                "en üste kaydır", "en yukarı kaydır", "en yukarıya kaydır", "en üste çık", "en üste git", "en başa dön", "çok yukarı kaydır",
                "sayfanın başına git", "sayfanın başına dön", "sayfanın başına çık",
            ],
            // "Devam" is what the button to go on is called, so it is not here.
            "more": ["daha", "biraz daha", "daha fazla kaydır", "biraz daha kaydır", "kaydırmaya devam et"],
            "again": ["tekrar", "bir daha", "yine", "tekrarla", "tekrar et", "bir daha yap", "tekrar yap"],
            "zoom in": ["yakınlaştır", "büyüt", "sayfayı büyüt", "sayfayı yakınlaştır"],
            "zoom out": ["uzaklaştır", "küçült", "sayfayı küçült", "sayfayı uzaklaştır"],
            "actual size": ["gerçek boyut", "gerçek boyuta dön", "normal boyut", "normal boyuta dön"],
            "next tab": [
                "sonraki sekme", "bir sonraki sekme", "sonraki sekmeye geç", "sonraki sekmeye git", "bir sonraki sekmeye geç",
                "sonraki sekmeyi göster", "sonraki sekmeyi aç",
            ],
            "previous tab": [
                "önceki sekme", "bir önceki sekme", "önceki sekmeye geç", "önceki sekmeye git", "önceki sekmeye dön",
                "bir önceki sekmeye geç", "önceki sekmeyi göster", "önceki sekmeyi aç",
            ],
            "new tab": ["yeni sekme", "yeni sekme aç", "yeni bir sekme aç", "sekme aç", "bir sekme aç", "yeni sekme açar mısın"],
            "close tab": ["sekmeyi kapat", "bu sekmeyi kapat", "sekme kapat", "geçerli sekmeyi kapat", "sekmeyi kapatır mısın"],
            "new window": ["yeni pencere", "yeni pencere aç", "yeni bir pencere aç", "pencere aç"],
            "close window": ["pencereyi kapat", "bu pencereyi kapat", "pencere kapat"],
            "close the app": [
                "uygulamayı kapat", "bu uygulamayı kapat", "programı kapat", "bu programı kapat", "uygulamadan çık", "bu uygulamadan çık",
            ],
            "quit": ["çık"],
            // "İleri" is what the button to go on is called, so it is not here.
            "back": [
                "geri", "geri git", "geri dön", "geri gel", "önceki sayfa", "önceki sayfaya dön", "önceki sayfaya git", "bir önceki sayfaya dön",
            ],
            "forward": ["ileri git", "ileriye git", "sonraki sayfa", "sonraki sayfaya git", "sonraki sayfaya geç", "bir sonraki sayfaya git"],
            "reload": [
                "yenile", "sayfayı yenile", "bu sayfayı yenile", "yeniden yükle", "sayfayı yeniden yükle", "tekrar yükle", "sayfayı tekrar yükle",
            ],
            // As macOS calls them in the Edit menu.
            "undo": ["geri al", "bunu geri al", "geri alır mısın"],
            "redo": ["yinele", "bunu yinele"],
            "copy": ["kopyala", "bunu kopyala", "seçimi kopyala", "seçileni kopyala"],
            "paste": ["yapıştır", "bunu yapıştır", "buraya yapıştır"],
            "cut": ["kes", "bunu kes"],
            "select all": ["tümünü seç", "hepsini seç", "tamamını seç", "her şeyi seç"],
            "save": ["kaydet", "bunu kaydet", "dosyayı kaydet", "belgeyi kaydet"],
            "print": ["yazdır", "bunu yazdır", "sayfayı yazdır", "çıktı al"],
            "find": ["bul", "ara", "sayfada bul", "sayfada ara", "bu sayfada bul", "bu sayfada ara"],
            "press return": keys(["enter", "return", "giriş"], apostrophes(["a"]).map { "enter" + $0 } + ["entera"]),
            "press space": keys(["boşluk", "space", "ara"], ["boşluğa", "ara çubuğuna"]),
            "press tab": keys(["tab", "sekme"], apostrophes(["a"]).map { "tab" + $0 }),
            "press down": keys(["aşağı ok", "aşağı"], ["aşağı oka"]),
            "press up": keys(["yukarı ok", "yukarı"], ["yukarı oka"]),
            "press left": keys(["sol ok", "sol"], ["sol oka"]),
            "press right": keys(["sağ ok", "sağ"], ["sağ oka"]),
        ]
        // "Gönder'e tıkla", "Gönder butonuna tıkla". A plain word takes the
        // ending without a mark ("ana sayfaya tıkla"): the model reads that.
        let controls = ["butonuna", "düğmesine", "tuşuna", "bağlantısına", "linkine", "sekmesine", "seçeneğine", "menüsüne", "yazısına", "simgesine"]
        let click = apostrophes(["e", "a", "ye", "ya"]).map { $0 + " tıkla" } + each(controls.filter { $0 != "tuşuna" }, ["tıkla", "bas"]).map { " " + $0 }
            + [" tuşuna tıkla"]
        let search = ["ara", "arat", "arar mısın", "aratır mısın", "araması yap"]
        let ends: [String: [String]] = [
            "click": click,
            // "Videoya sağ tıkla", "Gönder'e sağ tıkla".
            "right click": apostrophes(["e", "a", "ye", "ya"]).map { $0 + " sağ tıkla" } + [" sağ tıkla"]
                + each(controls.filter { $0 != "tuşuna" }, ["sağ tıkla"]).map { " " + $0 },
            "type": [" yaz", " yazar mısın", " yazıver"],
            "search for": search.map { " " + $0 } + [" için arama yap"],
            "find": [" bul"],
            "press": [" tuşuna bas"],
            // "X'e git" is a site as often as an app, and English reads both.
            "go to": apostrophes(["e", "a", "ye", "ya"]).map { $0 + " git" } + [" sitesine git", " adresine git", " sayfasına git", " sitesini aç"],
            "where is": [" nerede", " nerde", " butonu nerede", " düğmesi nerede", " nerede göster", " nerede olduğunu göster"],
            "point at": [" butonunu göster", " düğmesini göster", " bağlantısını göster", " simgesini göster"],
        ]
        func places(_ names: [String], _ endings: [String]) -> [String] {
            names.flatMap { name in (apostrophes(endings) + endings).map { name + $0 } }
        }
        return CommandWords(
            openings: ["lütfen", "hey skyfall", "şimdi"],
            endings: ["lütfen", "şimdi", "hemen", "teşekkürler", "sağ ol", "bakalım"],
            whole: whole, starts: [:],
            // "YouTube'da kedi ara", "bu sayfada fatura bul".
            around: [
                (english: (start: "find", end: "on this page"), starts: ["bu sayfada", "sayfada"], ends: ["ara", "bul"]),
                (english: (start: "search for", end: "on google"), starts: places(["google"], ["da"]) + ["internette", "internetten"], ends: search),
                (english: (start: "search for", end: "on youtube"), starts: places(["youtube"], ["da", "de"]), ends: search),
                (english: (start: "search for", end: "on wikipedia"), starts: places(["wikipedia", "vikipedi"], ["da", "de"]), ends: search),
                (english: (start: "search for", end: "on github"), starts: places(["github"], ["da", "ta"]), ends: search),
            ],
            // "Arama kutusuna kedi yaz" names a field, "bir mesaj yaz" asks to
            // write one, and "adımı yaz" is no text to type.
            fields: [
                "kutusuna", "kutucuğuna", "alanına", "çubuğuna", "satırına", "buraya", "şuraya", "oraya", "bunu", "şunu", "bir", "şey", "şeyi",
                "bana", "ona", "mesaj", "mesajı", "ileti", "e-posta", "eposta", "mail", "yanıt", "cevap", "yorum", "not", "adımı", "ismimi",
                "şifremi", "parolamı", "adresimi", "numaramı",
            ],
            joiners: ["ve", "sonra", "ardından"],
            ends: ends,
            nameEndings: apostrophes([
                "yi", "yı", "yu", "yü", "i", "ı", "u", "ü", "ni", "nı", "nu", "nü", "e", "a", "ye", "ya", "ne", "na", "de", "da", "te", "ta",
                "den", "dan", "ten", "tan", "in", "ın", "un", "ün", "nin", "nın", "nun", "nün", "le", "la", "yle", "yla",
            ]),
            lastVerbs: ["aç", "kapat", "geç", "dön", "çık"]
        )
    }()
}
