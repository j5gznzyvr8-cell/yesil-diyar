# Yeşil Diyar — Godot 4 (iOS + Android), Aşama 2

Web tabanlı değil: oyun **Godot 4** oyun motoruyla yazıldı ve iPhone'a da Android'e de gerçek (native) uygulama olarak çıkar.

## Bilgisayarda çalıştırma (önizleme)

1. **Godot 4.3** (Standard sürüm) gerekir; https://godotengine.org/download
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

## iPhone'a yükleme (Mac ve Xcode gerekir)

1. Dışa aktarım şablonlarını kur.
2. **Proje → Dışa Aktar → Ekle → iOS**. Apple Team ID ve Bundle Identifier (örn. `com.seninadin.yesildiyar`) gir.
3. **Projeyi Dışa Aktar** → oluşan Xcode projesini aç, iPhone'unu seç, ▶.

## Neler var

**Hikâye ve görevler:** Muhtar Arda'dan 7 görev (odun, taş, balçık, hazine, gece gölgeleri, taş golemler, keşif). Ödüller: altın, kalıcı güç, ekstra kalp, fener. Görev bitince konfetili pankart.

**Görev yönlendirme:** Hedef ekrandaysa üstünde parlayan işaret, değilse ekran kenarında mesafeli ok; mini haritada ve büyük haritada da görünür. Duraklatma menüsünden açılıp kapanır.

**Tolga'nın Dükkânı:** 6 silah (Savaş Baltası ağaçları 2 kat hızlı keser, Gümüş Mızrak uzun menzilli), 4 geliştirme (Dayanıklılık, Güç, Çeviklik, Mıknatıs), market (can iksiri, böğürtlen, fener, jöle satışı).

**Kendi evin:** Meydanın güneyindeki kulübe senin. Odun, taş ve altınla Ev'e, sonra iki katlı bayraklı Konak'a geliştir. Akşam 17:00'den sonra uyursan sabah olur, canın dolar; Ev bahçesi her sabah böğürtlen, Konak kira ve hız verir.

**Büyük harita:** Sağ üstteki mini haritaya dokun (ya da M). Sürükleyerek kaydır, iki parmakla ya da +/− ile yakınlaştır. Gezmediğin yerler parşömenle örtülüdür; keşfettikçe açılır.

**Grafik:** Güneşle birlikte dönen ve uzayıp kısalan gerçek gölgeler; sığ suda dip, ışık dalgaları ve güneş parıltısı; rüzgârda dalgalanan çimen ve sallanan ağaçlar; bulut gölgeleri; yağmur ve ıslak zemin; kuş sürüleri, kelebekler, ateş böcekleri, sudan zıplayan balıklar, ormanda düşen yapraklar; gece pencere ve fener haleleri. Yüksek ayarda ek olarak parlama (bloom), renk düzenleme, altın saat ışık huzmeleri.

**Grafik kademeleri (duraklatma menüsü ya da açılış ekranı):**
- Düşük: ışıklar ve sallanma kapalı, daha az ayrıntı; en akıcı
- Orta (varsayılan): ışıklar, sallanma, bulut gölgeleri, hafif kenar karartma
- Yüksek: tüm efektler, en gerçekçi görüntü

## Hız için yapılanlar

- Bütün statik çizimler açılışta tek bir dokuya basılır; her ağaç/ev tek parça çizilir, ekran kartı hepsini toplu çizer.
- Arazi ve harita arka planda (ayrı iş parçacıklarında) hesaplanır; yürürken takılma olmaz.
- Gölgelerin ve sallanmanın tamamı ekran kartında hesaplanır.

## Dosyalar

- `scripts/main.gd` oyun döngüsü · `scripts/hud.gd` arayüz · `scripts/world.gd` dünya üretimi
- `scripts/art.gd` statik çizimler · `scripts/baker.gd` doku basımı
- `scripts/chunk.gd`, `terrain.gdshader` arazi · `prop.gd`, `vprop.gd` nesneler ve köy
- `scripts/life.gd` kuşlar, balıklar, böcekler · `scripts/map.gd` harita
- `sprite/shadow/post/vignette/map.gdshader` gölgelendiriciler
