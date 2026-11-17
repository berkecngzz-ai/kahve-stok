# Sadeleştirme listesi (ONAY BEKLİYOR)

Tarih: 17 Kasım 2026. Canlıya giden klasör: `Desktop\kahve-stok` (`main` → GitHub Pages). `kahve-stok-claude` aynı deponun eski bir dal klasörüdür, işe karışmadı.

**Çekirdek (tek cümle):** küçük kafenin görünmeyen kaybını görünür ve kayıtlı hale getirmek.
Patron 30 saniyede şunu anlar: bu hafta kaç TL kayıp var, ne kadarı kayıtlı, ne kadarı açıklanamıyor.

Etiketler:
- **ÇEKİRDEK:** 4 veri girişi (mal kabul, kayıp, satış, sayım) ve Özet ekranı.
- **TÜREV:** veri girişi istemeyen, çekirdeğin verisinden kendiliğinden çıkan bilgi (kalır).
- **SÖK:** koddan ve ekrandan kalkar. **Veritabanında veri silinmez**, kullanılmayan tablolar ve fonksiyonlar yerinde kalır (gerekirse sonra ayrı bir geri alınabilir migrasyonla düşürülür).
- **YENİ:** henüz yok, kurulacak.

---

## 0. Önce iki dürüst not

1. İstediğin "varsayılan sökülecekler" listesinden iki kalem kodda **zaten yok**: **depo → bar takibi** ve **müdür rolü hazırlıkları**. `uyeler.rol` kuralı yalnız `patron` ve `barista` kabul ediyor, depo ya da bar kavramı hiçbir tabloda yok. Bunlar sökülmeyecek, çünkü ortada söküm yok. Müdür rolü yalnızca `docs/simulasyon-raporu.md` ve `docs/codex-test-gorevi.md` içinde öneri olarak geçiyor; bu iki belge de silinmeyecek ama "yapılmayacak" diye işaretlenecek.
2. **Günlük Z raporu akışı** koddaki tek bir yer değil. Parçaları: satış raporu yükleme ekranı (Ayarlar ve Özet içinden açılıyor, barista yalnız sayımdan sonra açabiliyor), `satis_raporu_isle` zinciri, fiş numarası anahtarı. Bunlar "haftalık POS ürün satış raporu + tek tarih tek kayıt" kuralıyla **yeniden yazılacak**; ham tablo `satis_satirlari` aynen kalacak.

---

## 1. Ekran ekran liste

### 1.1 Patron: alt menü (5 sekme → 3 sekme)

| # | Ekran / öğe | Şimdi | Karar | Neden |
|---|---|---|---|---|
| P1 | **Özet** sekmesi | Durum kartı, "Yapman gerekenler", teslimat kontrolü, tutar onayı, "Fark nereden", dip cümle | **ÇEKİRDEK, yeniden kurulacak** | Tek cümle + tek çubuk + kayıt oranı + en fazla 3 iş (bkz. bölüm 3). |
| P2 | **Stok** sekmesi (elde ne var, "≈ kaç gün yeter", sayılmayanlar) | Kahraman kart "Elde olan malın değeri", malzeme listesi | **TÜREV (kalır), sadeleşir** | "≈ kaç gün yeter" kalır. Üstteki "Elde olan malın değeri" toplamı SÖK (karar değiştirmedi). |
| P3 | **Rapor** sekmesi (haftalık stok raporu, grafik, "Haftalara göre stok farkı", "TL toplamına girmeyenler") | Çok bölümlü | **SÖK; içeriği Özet'in "açıklanamayan fark" ayrıntısına taşınır** | Kayıp = kayıtlı + açıklanamayan. Malzeme dağılımı ve hesaba giren kayıtlar Özet'ten dokununca açılır. Ayrı sekme gerekmez. |
| P4 | **Girişler** sekmesi (aylık geçmiş işlemler) | Mal, fire, sayım, elle giriş listesi | **TÜREV (kalır)** | Kayıt silinemez kuralının görünür kanıtı: kim, ne zaman, ne girdi. Sadece okunur. |
| P5 | **Ayarlar** sekmesi → Malzemeler / Ürünler / Mekan / Kurulum | 4 alt sekme | **ÇEKİRDEK ama sadeleşir** | Malzeme ve reçete olmadan "satılan × reçete" hesaplanmaz. Ayrıntılar bölüm 1.5. |

Yeni alt menü: **Özet · Stok · Girişler · Ayarlar** (Rapor sekmesi kalkıyor, 4 sekme; Stok istenirse Ayarlar'ın altına alınıp 3'e inebilir, onayında karar).

### 1.2 Patron: Özet ekranı içindeki parçalar

| # | Parça | Karar | Not |
|---|---|---|---|
| Ö1 | Durum kartı ("Sayım gerekiyor" / "Satış raporu eksik, stok farkı hesaplanamıyor" / fark kartı) | **ÇEKİRDEK, yeniden** | Yeni: "Bu hafta N TL kayıp". Dönemde satış günü eksikse fark hesaplanmaz, amber uyarı: "16 Kasım satış raporu eksik · kasa yükleyecek". |
| Ö2 | "Yapman gerekenler" (en fazla 3 madde: kritik stok, teslimat, satış bekliyor, X gündür rapor yok, ekip işliyor, tutar onayı, fiyat zammı, reçetesiz ürün) | **ÇEKİRDEK, 3 maddeye iner** | Yalnız: satış raporu eksik / sayım iste / tedarikçi zammı. Diğerleri düşer ya da başka yere gider (aşağıda). |
| Ö2a | "X sipariş et · bugün bitebilir" maddesi | **SÖK (Özet'ten)** | "≈ kaç gün yeter" Stok sekmesinde kalıyor. Özet kayıp ekranı olacak. |
| Ö2b | "N teslimatta eksik var" maddesi + **Teslimat kontrolü kartı** (faturadaki / gelen, 5 çözüm düğmesi) | **TÜREV → ayrı karar gerek** | İrsaliye–fatura/teslimat eşleşmesi "kalsın" listesinde; ama bu kart patrondan karar (iade/indirim/sayım hatası) istiyor. Öneri: Özet'ten kalkar, fark Girişler'de satır olarak görünür. (Karar sende, bölüm 5-S1.) |
| Ö2c | "Satış raporu işlenmeyi bekliyor / X gündür satış raporu yüklenmedi" | **ÇEKİRDEK** | "Satış raporu eksik" maddesine birleşir. |
| Ö2d | "Ekibimiz işliyor, senin bir şey yapman gerekmiyor" | **SÖK** | Eylem istemiyor; kurulum ekibi dışarıdan okuyunca değişen bir şey yok. |
| Ö2e | "N fatura satırı tutar onayı bekliyor" (Fiyat kontrol kartı) | **SÖK (Özet'ten); onay, mal kabulün sonunda barista ekranında kalır** | Patron eylemi değil, veri tamamlama. |
| Ö2f | "X %N pahalandı · tedarikçiyle konuş" | **TÜREV (kalır, 3 işten biri)** | |
| Ö2g | "N satılan ürünün reçetesi yok" | **SÖK (Özet'ten); Ürünler listesinde rozet olarak kalır** | Kayıp hesabının doğruluğu için gerekli ama Özet'te 3 iş sınırını doldurmaması için. |
| Ö3 | "Fark nereden" (en çok 3 malzeme) | **ÇEKİRDEK** | "Açıklanamayan fark"a dokununca malzeme bazında dağılım olarak kalır. |
| Ö4 | İlk adımlar kartı (yeni mekan: malzeme, reçete, barista davet, ilk sayım) | **ÇEKİRDEK (kalır)** | Yeni mekanın ilk günü için tek rehber. |
| Ö5 | **"Faturaların ve hesapların CoffeeStock ekibinin kontrolünde"** | **SÖK** | Hiçbir kararı değiştirmedi, gerçek bir kontrol göstermiyor. |

### 1.3 Barista

| # | Ekran | Karar | Not |
|---|---|---|---|
| B1 | Ana ekran: 3 büyük düğme | **ÇEKİRDEK** | Yeni adlar: **Mal geldi · Kayıp gir · Sayım**. "Fire var" → "Kayıp gir". |
| B2 | Mal geldi (foto → AI okur → barista onaylar, çok sayfa, "Faturayı göster", mükerrer uyarısı, soru sırası) | **ÇEKİRDEK** | Veri girişi 1. Dokunulmaz (Söylemezoğlu düzeltmesi yayında). |
| B3 | "Elle mal girişi" (Ne aldın?) | **ÇEKİRDEK** (fotoğraf yoksa yedek yol) | |
| B4 | Fire ekranı: Ne gitti? → miktar → neden (Döküldü / Bozuldu / Yanlış yapıldı) → kaydet → **"Geri al"** | **ÇEKİRDEK, değişir** | Nedenler: **zayi · ikram · kırılan**. Kayıt silinemez/değiştirilemez, giren kişinin adı durur; mevcut **Geri al düğmesi SÖK**. |
| B5 | Haftalık sayım (12 malzeme tek tek, "Bilmiyorum, geç") | **ÇEKİRDEK** | Veri girişi 4. Sonuç, fark, fiyat göstermez. |
| B6 | Sayım sonrası satış raporu yükleme (barista bu yolla yükleyebiliyor) | **SÖK (barista'dan)** | Bu iş **Kasa** rolüne gidiyor. |
| B7 | "Reçetesi olmayan ürün satılıyor" uyarısı (barista ana ekranı) | **SÖK (barista'dan)** | Barista sonuç görmeyecek; reçete işi patronda. |
| B8 | "Patron sayım istedi · bugün yap" ipucu | **ÇEKİRDEK (kalır)** | |
| B9 | Barista'ya "tamam/eksik" girişi göstergesi | **YENİ** | Yalnız kendi girişlerinin durumu: mal kabul / kayıp / sayım tamam mı, eksik mi. Sonuç, fark, fiyat yok. |

### 1.4 Kasa (yeni rol)

| # | Ekran | Karar |
|---|---|---|
| K1 | Tek iş: satış raporu yükle. Hangi tarihlerin yüklü, hangilerinin eksik olduğu listesi | **YENİ** |
| K2 | Tek tarihi sil + tek onay + yeniden yükle | **YENİ** |
| K3 | Çakışma mesajı: "15 Kasım zaten yüklü (Ayşe, 16 Kas 09:12). Değiştirmek için önce sil." | **YENİ** |
| K4 | Patron: kasa hesabını davet eder / kaldırır. Kasa yoksa raporu patron yükler | **YENİ** (mevcut davet kodu akışı genişler) |

### 1.5 Ayarlar alt sekmeleri

| # | Öğe | Karar | Not |
|---|---|---|---|
| A1 | **Malzemeler** (liste, yeni/düzenle, pasif, birim, fiyat, KDV) | **ÇEKİRDEK** | |
| A1a | Malzeme fiyat geçmişi (`Fiyat geçmişi`) | **TÜREV (kalır)** | Tedarikçi zammı uyarısının kaynağı. |
| A1b | KDV gösterimi (`kdv_gosterim_ayarla`, KDV dahil/hariç gösterim anahtarı) | **SÖK (arayüzden)** | Karar değiştirmeyen ayar. Hesap KDV dahil kalır. |
| A2 | **Ürünler + reçete editörü** | **ÇEKİRDEK** | "Satılan × reçete" bu. Reçete maliyeti satırı (`tarifMaliyeti`) **SÖK**: kayıp hesabında kullanılmıyor. |
| A3 | **Mekan**: barista davet kodu, mekandaki kişiler | **ÇEKİRDEK** | Kasa daveti buraya eklenir. |
| A3a | Mekan: "Sayım ve stok farkı" ayarları — Fark eşiği (%), Haftalık fark sınırı (TL), Sayım sıklığı | **SÖK: iki eşik. KALIR: sayım sıklığı** | Kayıp artık TL ve kayıt oranı olarak okunur; "eşiğin üstünde/altında" kırmızı-yeşil mantığı kalkar. Sayım sıklığı "sayım gerekiyor" uyarısı için kalır. |
| A4 | **Kurulum** (servis hesabı: okunamayan fatura/satış kuyruğu, "Geri al" takip dışı) | **SÖK değil — dahili araç, kalır** | Patrona görünmüyor (yalnız servis hesabı). Pilot sırasında okunamayan belge için gerekli. |

### 1.6 Kalan dağınık öğeler

| # | Öğe | Karar |
|---|---|---|
| D1 | "Elde olan malın değeri" (Stok kahraman kartı) | **SÖK** |
| D2 | "Ekibimizin kontrolünde" dip cümlesi | **SÖK** |
| D3 | `Fazla çıkan 0 TL` ve diğer 0 TL alanları | **SÖK** (yalnız sıfırdan büyükse gösterilir) |
| D4 | Haftalık fark grafiği (`trendSvg`) — 3'ten az dönemde | **SÖK**; 3+ dönemde de Özet'te değil, "kayıt oranı ↑" oku olarak kalır |
| D5 | "Bu sayımda sayılmayanlar" / "Henüz sayılmayanlar" listeleri | **TÜREV (kalır, Stok içinde)** |
| D6 | Giriş ekranı: "Baristayım: davet koduyla katıl" / "Patronum: mekanımı oluştur" | **ÇEKİRDEK** (kasa da aynı kodla katılır) |
| D7 | Tüm "ekibimiz işliyor / sonra güncellenir" açıklama metinleri | **SÖK** (kurulum kuyruğu dışarıdan çalışır, patrona anlatılmaz) |
| D8 | `okuma-testi.js`, `okuma_testleri`, pg_net test yolu | **SÖK değil — geliştirici aracı, arayüzde yok; kalır** |
| D9 | Açık/koyu tema, 390px düzeni, yazı tipi | **kalır** |

---

## 2. SQL nesneleri

Veritabanında hiçbir şey silinmeyecek. Aşağıdaki "SÖK" = uygulama artık çağırmıyor (kodda kullanılmayan çağrı kalkar); fonksiyon kalır, gerekirse sonradan geri alınabilir şekilde düşürülür.

| Nesne | Karar | Not |
|---|---|---|
| `mekanlar`, `uyeler`, `malzemeler`, `urunler`, `tarif_kalemleri`, `tarif_surumleri`, `malzeme_hareketleri` | **ÇEKİRDEK** | `uyeler.rol` kısıtı genişleyecek: `patron / barista / kasa`. |
| `girisler`, `giris_kalemleri`, `giris_belgeleri`, `giris_istekleri`, `giris_kaydet`, `giris_kaydet_tek`, `elle_mal_kabul` | **ÇEKİRDEK** | |
| `belgeler`, `belge_dosyalari`, `belge_satirlari`, `belge_kaydet`, `belge_satiri_stokla`, `belge_durumu_yenile`, `belge_kayitli_mi`, `ai_okumalari`, `ai_okuma_*`, `fatura_*`, `eslestirme_defteri` | **ÇEKİRDEK** | Mal kabul hattı. |
| `satis_satirlari`, `satis_eslesmeleri`, `satis_raporu_isle` (+ v26 zinciri), `kurulum_satis_raporu_isle`, `kurulum_satis_raporu_tamam`, `satis_gunu_yenile` | **ÇEKİRDEK, yeniden yazılır** | Yeni kural: tek tarih tek kayıt; çakışırsa tüm yükleme durur; silme = pasifleştirme (kim yükledi/sildi geçmişte). Fiş numarasına dayalı mükerrer anahtarı (sql/40) bu kuralla gereksizleşir ama `satis_satirlari.anahtar` kalır. |
| `sayim_duzelt`, `sayim_iste`, `sayim_talebi`, `sayim_talebi_gordum`, `sayim_talepleri`, `sayim_tarihi`, `sayimdan_sonra` | **ÇEKİRDEK** | |
| `stok_durumu`, `stok_farki`, `acik_trendi`, `tarifsiz_satislar`, `tarif_gecerli`, `satir_olagandisi` | **ÇEKİRDEK** | `stok_farki` yeni formülle genişler: kayıtlı kayıp çıkarılır, kayıt oranı hesaplanır. `acik_trendi.satis_gun` kuralı sıkılaşır (dönemde tek gün eksikse hesap yok). |
| `fiyat_gecmisi`, `fiyat_kaydi`, `fiyat_degisimleri`, `malzeme_fiyatlari`, `malzeme_birim_maliyet` | **TÜREV (kalır)** | Tedarikçi zammı uyarısı. |
| `irsaliye_mahsuplari`, `irsaliye_mahsup_et`, `irsaliye_acik_miktar` | **TÜREV (kalır)** | İrsaliye–fatura çift sayım önleme. |
| `teslimat_farklari`, `teslimat_gorevleri`, `teslimat_farki_coz` | **Karar bekliyor** (S1) | |
| `fiyat_kontrolleri`, `fiyat_kontrol_coz`, `fiyat_yenile` | **Karar bekliyor** (S2) | Tutar onayı: Özet'ten kalkarsa barista tarafında mal kabulde bir adım olarak kalmalı. |
| `gunluk_kontrol` | **SÖK** | Yalnız eski Özet'in "Yapman gerekenler" listesini besliyor. |
| `eksik_belge_ozeti` | **Küçülür, kalır** | Kasa ekranı için "yüklenmemiş günler"i bununla birleştirilecek. |
| `barista_durumu` | **ÇEKİRDEK, değişir** | Yeni: giriş tamam/eksik göstergesi. `tarifsiz` alanı çıkar. |
| `islem_gecmisi`, `islem_yaz`, `islem_gecmisi_degismez` | **ÇEKİRDEK** | "Kayıt silinemez" için temel. |
| `giris_iptal`, `kaydi_geri_al`, `fark_gecmise_yaz`, `giris_gecmise_yaz`, `belge_iptal_gecmise_yaz` | **Kayıp için KAPATILIR** | Kayıp (fire) kaydı artık geri alınamaz/silinemez. Mal kabul ve sayım için geri alma kalır. |
| `mekan_ayarlari`, `mekan_ayar_kaydet` | **Küçülür** | Fark eşiği ve haftalık fark sınırı (TL) ayarları çıkar; sayım sıklığı kalır. |
| `kdv_gosterim_ayarla`, `malzeme_kdv_hesapla` | **Gösterim ayarı SÖK; KDV hesabı kalır** | |
| `kurulum_*`, `kurulumcu_muyum`, `kurulum_hesaplari`, `kurulum_ai_kullanim`, `ic_ayarlar` | **Kalır (dahili)** | |
| `okuma_testi_ac`, `okuma_testi_tetikle`, `okuma_testleri` | **Kalır (dahili test aracı)** | |
| `mekan_olustur`, `mekana_katil`, `davet_kodu_yenile`, `yeni_davet_kodu`, `uye_cikar`, `benim_mekanim`, `patron_muyum` | **ÇEKİRDEK, genişler** | Kasa daveti. |
| **YENİ** `kayip` türleri (zayi / ikram / kırılan) | **YENİ** | Mevcut `girisler.tur='fire'` + neden alanı kullanılabilir; neden listesi değişir. Tablo eklenirse `restaurant`/`mekan_id` + index + RLS şart. |
| **YENİ** `satis_gunleri` (mekan_id, tarih, belge_id, yükleyen, aktif, silen, silme zamanı) | **YENİ** | Tek tarih tek aktif kayıt kuralının dayanağı. |

---

## 3. Yeni Özet'in tam içeriği (sadelik kontrolü)

1. "Bu hafta **2.100 TL** kayıp"
2. Tek çubuk: kayıtlı | açıklanamayan
3. "1.500 TL kayıtlı (zayi 900 · ikram 450 · kırılan 150) · 600 TL açıklanamayan"
4. "Kayıt oranı %71 ↑" (geçen haftaya göre)
5. En fazla 3 iş: satış raporu eksik / sayım iste / tedarikçi zammı
6. Açıklanamayan farka dokununca: malzeme dağılımı + hesaba giren kayıtlar. Fark dükkana gösterilir, kişiye bağlanmaz.

Bunun dışında hiçbir şey Özet'te durmaz.

---

## 4. Test ve kabul (onaydan sonra)

Ayrı git dalı (`cekirdek`); `main`'e dokunulmaz. Birim testleri: olması gereken hesap, açıklanamayan fark, kayıt oranı, eksik günlü dönem, aynı tarihin ikinci kez yüklenememesi, çakışmada tüm yüklemenin durması, silip yeniden yükleme, silinemez kayıp kaydı, barista ve kasanın sonuç görememesi (RLS + sunucu tarafı). Codex simülasyonundaki 8 sorun yeni akışla yeniden değerlendirilecek (kısa tablo). 390px açık/koyu ekran görüntüleri: `ekran-goruntuleri/cekirdek/` (patron, barista, kasa). **Canlıya almadan önce ikinci onay.**

---

## 5. Senin kararın gereken yerler

- **S1 — Teslimat kontrolü kartı** (faturada 12, gelen 10 → "iade alındı / indirim / sayım hatası"). Öneri: Özet'ten kalksın; fark Girişler'de satır olarak durur, ayrıca patrondan karar istenmez. Alternatif: 3 işten biri olarak kalır.
- **S2 — "Tutar onayı bekliyor"** (faturada fiyatı okunamayan satır). Öneri: patrona değil barista mal kabul sırasında sorulsun; Özet'ten kalkar.
- **S3 — Stok sekmesi alt menüde kalsın mı?** "≈ kaç gün yeter" sipariş kararını veriyor ama çekirdek kayıp değil. Öneri: kalsın (4 sekme: Özet · Stok · Girişler · Ayarlar).
- **S4 — Kayıp tutarı (TL) kaynağı.** Zayi ve kırılan malzemenin güncel birim fiyatı × miktar. **İkram** bir ürün (örn. 1 latte) olarak girilirse reçete × malzeme fiyatı hesaplanır. İkramın satış fiyatı değil maliyet bedeli ile sayılması önerilir; onayına sunuyorum.
- **S5 — Dönem eksik gün kuralı.** Şimdiki kod haftada bir gün eksiği tolere ediyor (`satis_gun < gun − floor(gun/7)`). Yeni kural: dönemin herhangi bir günü eksikse hesap yok. Bu, geçmiş demo verisinde de (Starbucks) birkaç dönemi "hesaplanamıyor" yapabilir; bunu istiyorsan öyle olur.
- **S6 — POS formatı.** Pilot kafeden gelecek. Okuyucu arayüzü hazırlanıp formata bağlı kısım boş bırakılır; bugünkü Excel/CSV okuyucu (`satis-okuma.js`) "genel tablo okuyucu" olarak yerinde kalır ve format uydurulmaz.

**DUR: bu listeye onay vermeden kod sökülmeyecek, rol/tablo eklenmeyecek.**
