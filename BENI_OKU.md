# Yeşil Diyar — Godot 4 (iOS + Android), Sürüm 1.2

Web tabanlı değil: oyun **Godot 4** oyun motoruyla yazıldı ve iPhone'a da Android'e de gerçek (native) uygulama olarak çıkar.

## Bilgisayarda çalıştırma (önizleme)

1. **Godot 4.7.2** (Standard sürüm) gerekir; https://godotengine.org/download
2. Godot açılınca **İçe Aktar (Import)** → bu klasördeki `project.godot` → **İçe Aktar ve Düzenle**.
3. **F5**'e bas. Oyun telefon boyutunda bir pencerede açılır.
   - Fareyle tıklamak dokunmatik gibi çalışır: sol tarafa basılı tutup sürükle = joystick.
   - Klavye: WASD / oklar yürü, Boşluk vur, E etkileşim, Q böğürtlen ye, M harita, Esc/P duraklat.

Açılışta birkaç saniye "Dünya hazırlanıyor…" yazar: bütün ağaç, kaya ve ev çizimleri o sırada bir kez dokuya basılır. Oyun sırasında hızın yüksek olmasının sebebi budur.

Bir hata çıkarsa Godot'nun altındaki **Hata Ayıklayıcı (Debugger)** sekmesinde kırmızı yazıyla görünür. O yazının ekran görüntüsünü gönder, düzelteyim.

## Android'e yükleme

1. Godot'da **Editör → Dışa Aktarım Şablonlarını Yönet → İndir ve Kur**.
2. **Editör → Editör Ayarları → Dışa Aktarım → Android**: Java SDK (JDK 17) ve Android SDK yollarını göster.
3. **Proje → Dışa Aktar → Ekle → Android** → **Projeyi Dışa Aktar** → `.apk` oluşur. Ya da telefonu USB ile bağlayıp Godot'nun sağ üstündeki Android simgesine bas.

## TestFlight'a kendiliğinden gönderme (Mac gerekmez)

Ücretli Apple Developer üyeliği gerekir. GitHub'da depo → **Settings → Secrets and variables → Actions → New repository secret** ile şu dört anahtar eklenince, ana daldaki her güncelleme derlenip TestFlight'a gönderilir:

| Ad | İçerik |
|---|---|
| `APPLE_TEAM_ID` | developer.apple.com → Account → Membership details → Team ID |
| `ASC_ISSUER_ID` | App Store Connect → Users and Access → Integrations → Team Keys, sayfanın üstündeki Issuer ID |
| `ASC_KEY_ID` | Aynı sayfada oluşturulan anahtarın Key ID'si (rol: **Admin**) |
| `ASC_KEY_P8` | İndirilen `.p8` dosyasının içindeki yazının tamamı |

Önce App Store Connect → Apps → **+** ile uygulama kaydı açılmalı (paket kimliği `com.yerdelen.orman`). Bu anahtarları hiçbir dosyaya ya da sohbete yazma; yalnızca GitHub'ın bu bölümüne koy. Anahtarlar yokken bu adım atlanır.

## iPhone'a yükleme (Mac ve Xcode gerekir)

1. Dışa aktarım şablonlarını kur.
2. **Proje → Dışa Aktar → Ekle → iOS**. Apple Team ID ve Bundle Identifier (örn. `com.seninadin.yesildiyar`) gir.
3. **Projeyi Dışa Aktar** → oluşan Xcode projesini aç, iPhone'unu seç, ▶.

## Neler var

**Hikâye ve görevler:** Muhtar Sabri'den 12 görev (odun, evinde uyuma, taş, evini büyütme, balçık, hazine, gece gölgeleri, taş golemler, keşif, Kadim Mağara, balıkçılık, hasat). Ödüller: altın, kalıcı güç, ekstra kalp, fener. Görev bitince konfetili pankart.

**Görev yönlendirme:** Hedef ekrandaysa üstünde parlayan işaret, değilse ekran kenarında mesafeli ok; mini haritada ve büyük haritada da görünür. Duraklatma menüsünden açılıp kapanır.

**Latif'in Dükkânı:** 6 silah (Savaş Baltası ağaçları 2 kat hızlı keser, Gümüş Mızrak uzun menzilli), 4 geliştirme (Dayanıklılık, Güç, Çeviklik, Mıknatıs), market (can iksiri, böğürtlen, fener, jöle satışı).

**Kendi evin:** Meydanın güneyindeki kulübe senin. Odun, taş ve altınla Ev'e, sonra iki katlı bayraklı Konak'a geliştir. Akşam 17:00'den sonra uyursan sabah olur, canın dolar; Ev bahçesi her sabah böğürtlen, Konak kira ve hız verir.

**Büyük harita:** Sağ üstteki mini haritaya dokun (ya da M). Sürükleyerek kaydır, iki parmakla ya da +/− ile yakınlaştır. Gezmediğin yerler parşömenle örtülüdür; keşfettikçe açılır.

**Grafik:** Güneşle birlikte dönen ve uzayıp kısalan gerçek gölgeler; sığ suda dip, ışık dalgaları ve güneş parıltısı; rüzgârda dalgalanan çimen ve sallanan ağaçlar; bulut gölgeleri; yağmur ve ıslak zemin; kuş sürüleri, kelebekler, ateş böcekleri, sudan zıplayan balıklar, ormanda düşen yapraklar; gece pencere ve fener haleleri. Yüksek ayarda ek olarak parlama (bloom), renk düzenleme, altın saat ışık huzmeleri.

**Ses ve müzik (Aşama 3):** Gündüz, gece ve köy için üç müzik parçası (yumuşak geçişli); kamp ateşi, yağmur, kuşlar, cırcır böcekleri ve dalga sesleri; savaş, toplama, adım, sandık, dükkân, görev ve uyku efektleri. Bütün sesler koddan üretildi, telif sorunu yok. Duraklatma menüsünde Müzik ve Efektler için ses seviyesi var.

**Kadim Mağara ve boss (Aşama 4):** Tepelerin eteğinde, köyden 55–100 adım uzakta bir mağara girişi var (haritada keşfedince "Mağara" yazar). İçeride 7 oda: girdiğin odanın parmaklıkları iner, yaratıklar yenilince açılır. Yeni düşman yarasa; diken tuzaklı geçitler; kırılınca altın ya da kalp düşüren küpler; Büyük Anahtar sandığı ve kalp kabı veren hazine. Taş kapının ardında Kadim Muhafız uyur: yumruk darbesi, kaya yağmuru, öfkelenince kristal parçalar ve yarasa çağırma. Yere çıkan kırmızı çemberler saldırının nereye ineceğini gösterir. Yenince +1 kalp, +1 güç, 60 altın ve dışarı ışınlanma kapısı. Mağaranın kendi müziği, boss müziği ve damlama sesleri var; içeride mini harita gezdiğin koridorları çizer.

**Balık, tarla ve üretim (Aşama 5):**
- *Balık tutma:* Latif'ten olta al (dükkânda yeni Çiftlik sekmesi). Su kenarında düğme "Balık tut" olur. Şamandıra batınca Çek!, sonra ibre yeşil bölgedeyken Çek!. 5 tür: Sazan, Hamsi (derin su), Alabalık (gündüz), Yayın Balığı (gece), Altın Balık (nadir, yağmurda daha sık). Yürürsen ya da vurulursan olta toplanır.
- *Tarla:* Evinin sağında 6 karo. Havuç (2 gün), Mısır (3 gün), Balkabağı (4 gün). Her gün sula; yağmur kendiliğinden sular. Olgunlaşınca üstünde yıldız çıkar, Topla.
- *Çanta ve çalışma masası:* Sağ alttaki çanta düğmesi (klavyede B) eşyaları gösterir; yemekler oradan yenir. Evine gidip "Çalışma masası"nı seçince tarifler açılır: Şifa İksiri, Izgara Balık, Sebze Çorbası (hız), Kabak Turtası (2 dk +2 hasar), Usta Olta (yeşil bölge geniş).
- Balık ve hasat Latif'e satılır.

**Simge, açılış ekranı ve öğretici (Aşama 6):** Telefonda yeni uygulama simgesi (Android'de uyarlanabilir simge) ve açılış görseli. Yeni oyunculara ilk dakikalarda sırayla ipucu balonları çıkar (yürü, yeşil düğme, vur, görev, harita, çanta); mağara, boss, gece, olta ve tohum için de birer kez ipucu gelir. Balona dokununca kapanır. Sürüm 1.0. Gizlilik metni `GIZLILIK.md`.

**Kayık:** Latif'in Çiftlik sekmesinden 120 altına alınır. Suya doğru yürüyünce karakter kendiliğinden kayığa biner, derin sulara açılabilir; karaya çıkınca iner. Kayıktayken daha hızlı gidilir ve balık tutulabilir. Derin suya, dağa ya da dünyanın kenarına dayanınca kısa bir uyarı çıkar; karakter bir engele taşıp takılırsa kendiliğinden kurtulur.

**Sürüm 1.1 (Aşama 7):**
- *İngilizce:* Duraklatma → Ayarlar'da ve açılış ekranının sağ üstünde Türkçe / English seçimi. İlk açılışta telefonun diline göre seçilir.
- *Seviye ve XP:* Düşman, sandık, balık, hasat ve üretim XP verir. 60 seviye var; her seviye hasarı biraz artırır, her 5 seviyede +1 kalp. Seviye çubuğu saatin altında.
- *100 görev:* 10 hikâye görevi + 90 ilan. 100. görev büyük final: Kadim Muhafız'ı son kez yen; ardından bitiş yazısı ve oyun istatistikleri gelir, oyun serbest oyun olarak sürer ("Yaşayan Efsane" başarımı).
- *İlan Panosu (hikâyeden sonra):* 12 görev bitince Muhtar Sabri'nin panosu açılır. 88 ilan: avlanma, odun/taş, balık, hasat, uzak yere gitme, seçkin düşman ve mağara bossu. Her ilan bir öncekinden zor ve daha çok ödüllü; her 3 ilanda köy seviyesi artar, ödüller %10 büyür.
- *Mağara katları:* Muhafız her yenildiğinde mağara bir kat derinleşir; düşmanlar ve boss güçlenir, ödüller (kalp, güç, altın) büyür.
- *Seçkin düşmanlar:* 6. seviyeden sonra altın parıltılı, 3 kat canlı, 3 kat altın veren düşmanlar çıkar. Düşmanlar oyuncunun seviyesiyle birlikte güçlenir.
- *Başarımlar:* 25 başarım (Duraklatma → Başarımlar). Her biri açılınca bildirim ve 25 altın.
- *Pil tasarrufu ve ısınma:* Menüde ve haritada oyun saniyede 30 kareye düşer. Ayarlar'daki Pil Tasarrufu açıkken her zaman 30 kare.
- *Hakkında:* Sürüm, kısa tanıtım, Gizlilik Politikası ve Lisanslar düğmeleri. Oyun motorunun lisansı yalnızca Lisanslar sayfasında yazar.
- *Android geri tuşu:* Açık pencereyi kapatır, oyunu duraklatır, açılış ekranında çıkar.

**Büyüyen köy ve denge (1.0):**
- *Köy (`koy.gd`):* Yeni gelenler arsalarına kendi evlerini yapar (8 yeni ev). Ev bitince eşi, bir gün sonra çocuğu gelir; köy 4 kişiden 28 kişiye çıkar. 10 odunla yardım edilebilir.
- *Zorluk:* Oyun 2 kalple başlar. Yaratıklar daha sağlam, hızlı ve kalabalık; seviye arttıkça daha çok güçlenir.
- *Kıyı:* Kayık ya da olta yoksa su kenarında söylenir. *Kartlar:* dükkân ve konuşmada kare hızı artık düşürülmez.

**Reklam yerleri (1.0):**
- *Oyuncu isterse:* bayılınca altını geri alma, ilan ve altın veren hikâye görevlerinde ödülü katlama, boss ganimetini katlama, mağaraya girerken iksir, Market'te günde üç hediye.
- *Eksik tamamlama:* dükkânda altın, evde odun/taş/altın, çalışma masasında malzeme, odun ve taş görevlerinde malzeme. Bir reklam en çok 15 odun, 10 taş ve 60 + seviye × 10 altın verir.
- *Ödüllü geçiş:* mağaradan çıkınca ve sabah olunca, "Geç" düğmeli 5 saniyelik tanıtımdan sonra 50 altın. İki reklam arasında en az 5 dakika. Gerçek kodlar `ads.gd` içindeki `UNITS_GECIS`'e yazılır.

**Sürüm 1.0 (mağazadaki ilk sürüm):** Aşağıdaki 1.2.2 ile aynı oyundur; yalnızca sürüm adı mağaza için 1.0 yapıldı.

**Sürüm 1.2.2 (deneme):**
- *Kayıt güvenliği:* Kayıt önce ayrı dosyaya yazılır, önceki kayıt yedek olarak durur. Telefon kayıt sırasında kapansa bile dünya silinmez.
- *Görevler:* İlan döneminde Muhtar Sabri'nin üstündeki işaret yeniden görünür. "Uzak Diyar" ilanında hedefe ulaşılamıyorsa Sabri'den başka yer istenebilir.
- *Isınma ve akıcılık:* Duran ağaç ve kayalar artık her karede çalışmaz; yol arama yalnızca yer değişince yapılır; ekranda olmayan yaratık ve eşyalar çizilmez; müzikler baştan yüklenir; kayıt daha seyrek ve hafif yapılır.

**Sürüm 1.2.1:** Dağ eteğinde oyuncunun kilitlenmesi düzeltildi (dağ karosunda yürüme hızı 0'dı). Kayalık kenarında kayarak ilerler, dar yarıklardan kendiliğinden çıkar.

**Sürüm 1.2:**
- *Godot 4.7.2:* Google Play'in istediği Android 16 (API 36) hedefi ve reklam eklentisi için motor yükseltildi. Android'de en az Android 7, iPhone'da en az iOS 15 gerekir.
- *Ödüllü reklamlar (AdMob):* Yalnızca oyuncu isterse. Bayılınca düşen altını geri alma, ilan ödülünü ikiye katlama, Latif'in Market sekmesinde günde bir hediye. İnternet yoksa düğmeler görünmez.
- *Test / gerçek reklam:* `ads.gd` içindeki `TEST_ADS := true` oldukça Google'ın test reklamları gösterilir. Mağazada yayına çıkarken `false` yapılır.
- Reklam eklentisi (`addons/admob`) depoda durmaz; GitHub derlemesi sabit bir sürümü indirip denetler.

**Grafik kademeleri (duraklatma menüsü ya da açılış ekranı):**
- Düşük: ışıklar ve sallanma kapalı, daha az ayrıntı; en akıcı
- Orta (varsayılan): ışıklar, sallanma, bulut gölgeleri, hafif kenar karartma
- Yüksek: tüm efektler, en gerçekçi görüntü

## Hız için yapılanlar

- Bütün statik çizimler açılışta tek bir dokuya basılır; her ağaç/ev tek parça çizilir, ekran kartı hepsini toplu çizer.
- Arazi ve harita arka planda (ayrı iş parçacıklarında) hesaplanır; yürürken takılma olmaz.
- Gölgelerin ve sallanmanın tamamı ekran kartında hesaplanır.

## Dosyalar

- `main.gd` oyun döngüsü · `hud.gd` arayüz · `world.gd` dünya üretimi
- `art.gd` statik çizimler · `baker.gd` doku basımı
- `chunk.gd`, `terrain.gdshader` arazi · `prop.gd`, `vprop.gd` nesneler ve köy
- `dungeon.gd` Kadim Mağara (odalar, kapılar, tuzaklar, boss) · `cave.gd` mağara girişi
- `fishing.gd` balık tutma · `farm.gd` tarla
- `prog.gd` seviye, ilan ve başarım tabloları · `i18n.gd`, `lang_en.gd` İngilizce çeviri
- `ads.gd` ödüllü reklamlar (AdMob)
- `tips.gd` öğretici ipuçları · `icon*.png`, `splash.png` simge ve açılış görseli
- `smoke.gd` yalnızca GitHub derlemesinde çalışan otomatik zindan denemesi (telefonda çalışmaz)
- `sound.gd` ses sistemi, `sfx_*.ogg` / `amb_*.ogg` / `mus_*.ogg` sesler
- `life.gd` kuşlar, balıklar, böcekler · `map.gd` harita
- `sprite/shadow/post/vignette/map.gdshader` gölgelendiriciler

**1.0.3**
- *Hazır zemin (`zemin.gd`):* Her arazi parçası bir kez dokuya boyanır (`terrain.gdshader`), ekranda doku gösterilir (`zemin.gdshader` sulu, `kuru.gdshader` susuz parça). Güneş değiştikçe parçalar sırayla tazelenir.
- *Otomatik kalite:* FPS uzun süre düşük kalırsa dünyanın çözünürlüğü ve gece ışığı azalır, düzelince geri gelir. Düşük grafik de dünyayı daha küçük çözünürlükte çizer; yazılar keskin kalır.
- *Ömrüye (`omruye.gd`):* Ara ara oyuncuyu ağaç arkasından gözler, bakınca saklanır, yaklaşınca kaçar.
- *Köylüler:* Muhtar Sabri, tüccar Latif, Tarık, Tahir, Tevfik.
