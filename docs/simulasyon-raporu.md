# Demo Kafe Alanya — iki haftalık kullanım sınaması

**Deneme günleri:** 3–16 Kasım 2026; ekran ve son kontrol: 17 Kasım 2026. Her işlem yalnız bilgisayardaki geçici deneme ortamında yapıldı. Canlı siteye, canlı veriye ve uygulama koduna dokunulmadı.

## Özet

1. Dört barista ve bir müdür adayıyla, 14 günde **3.568 içecek** ve günlük 16 saatlik yoğunluk dağılımı sınandı; hafta içi 207–228, hafta sonu 328–357 içecek vardı.
2. Bilinçli sekiz sorundan **3/8'i tam yakalandı**; sütle ilgili iki sorun yalnız toplam fark olarak görüldü, nedenleri ayrıştırılamadı.
3. **7 yanlış kırmızı alarm** çıktı: eksik bir günlük satış dosyası, gerçekte eksilmeyen yedi malzemeyi kayıp gibi gösterdi.
4. Owner 30 saniyede kırmızı durumu görüyor; fakat ilk ve en büyük uyarı yanlış nedenli olduğu için doğru eyleme güvenle karar veremiyor. Ayrı **müdür rolü eksik**.
5. Baristanın günlük Z raporu yükleme yolu yok; yalnız haftalık sayım sonrasında dosya seçebiliyor. Bu, iki haftalık gerçek saha kullanımını tamamlamanın önündeki en büyük akış engeli.

## Nasıl sınandı?

Mekan adı yalnız **Demo Kafe Alanya** olarak kullanıldı. Bir owner, bir müdür adayı ve dört barista hesabı açıldı. Uygulamada müdür rolü olmadığı için müdür adayı barista olarak katıldı; ikinci bir yerel mekan yalnız veri ayrımını sınamak için açıldı. Her gün 07–15 ve 15–23 vardiyasında birer farklı barista vardı. Dört kişinin her biri iki haftada yedi vardiya aldı; böylece herkesin haftada en az bir izin günü oldu. Saatlik satışlar 08–10 ve 17–20 arasında yükseldi. Espresso için 18 g, latte için 200 ml süt kullanıldı. Jambonlu ve hindi fümeli sandviç, dondurma, şurup, su ve maden suyu da menüye eklendi.

Günlük kasa dosyaları ve bağımsız fiziksel stok hesabı [yerel deneme verisinde](../test/simulasyon-2hafta/) tutuldu. Cevap anahtarı ayrı dosyadadır; uygulamaya verilmedi. Geçmiş günlerin girişleri 17 Kasım'daki yerel denemede oluşturuldu. Uygulama baristanın eski tarihli fire/sayımını engellediği için geçmiş firelerin çoğu owner yetkisiyle girildi. Güncel fire ve sayım ayrıca barista ekranında gerçekten tamamlandı. Günlük satış dosyalarını barista hesabıyla yükleme ve owner hesabıyla işleme, uygulamanın kayıt yolundan yapıldı; günlük barista ekranından başlatılamadığı için bu bölüm ekrandan uçtan uca geçemedi.

İstenen `fatura-test/data/` içindeki gerçek irsaliye, fatura ve fiş türleri örnek alındı. Fotoğraflar canlı servise gönderilmedi: yerel ortamda fotoğraf okuma servisi kapalı. Mal girişlerinin **okunmuş değerlerden stoğa yazılma** kısmı sınandı; fotoğraftan rakam çıkarma, toptancı/temizlik/manav fişini telefonda son onaya götürme doğrulanamadı. Bu ayrım aşağıdaki sonuçlara dahildir.

## Sorun tablosu

| Bilinçli sorun | Yakalandı mı? | Ne zaman, nerede? | Doğru kişiye ve doğru mesajla mı? | Kanıt |
|---|---|---|---|---|
| **a. Akşam baristasının süt eksiltmesi** — 3, 7, 11, 15 Kasım'da 1,5'er L, toplam 6 L | **Kısmen** | 16 Kasım sayımı sonrası Özet ve süt ayrıntısında toplam 19,95 L eksik | Owner farkı görüyor; hangi vardiya/kişi olduğu söylenmiyor. Müdür hesabı inceleyemiyor. | [Süt ayrıntısı](../ekran-goruntuleri/simulasyon/sut-sut-fark-detay-acik.jpg), [akşam baristası](../ekran-goruntuleri/simulasyon/vardiya-aksam-barista-acik.jpg) |
| **b. 10 Kasım'da kayıtsız 3 L dökülme** | **Kısmen** | 16 Kasım sayımı sonrası aynı süt farkının içinde | Owner'a “sütte eksik” deniyor; dökülme ile sızıntı ayrıştırılmıyor, baristaya geriye dönük fire kontrolü yöneltilmiyor. | [Süt hesabı](../ekran-goruntuleri/simulasyon/sut-sut-fark-detay-acik.jpg) |
| **c. 11 Kasım Z raporu yok** | **Hayır** | 16 Kasım raporunda 10 günün yalnız 9'unda satış olmasına rağmen Özet uyarısı çıkmadı | Owner'a eksik dosya yerine **espresso çekirdeği eksik** deniyor. Gerçekte espresso kaybı yok. | [Yanlış Özet](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg), [espresso hesabı](../ekran-goruntuleri/simulasyon/sorun-espresso-detay-acik.jpg) |
| **d. İkinci hafta sayımı 3 gün gecikti** — 13 Kasım yerine 16 Kasım | **Evet** | Sayım yapılmadan önceki yerel durumda, 17 Kasım Özet'te “Sayım gerekiyor” görüldü; “Sayım iste” baristaya ulaştı | Owner'a doğru eylem, baristaya doğru görev verildi. Uyarı haftalık gün geçer geçmez değil, eşikten sonra beliriyor. | [Owner uyarısı](../ekran-goruntuleri/simulasyon/gecikme-owner-sayim-gecikti-acik.jpg), [barista görevi](../ekran-goruntuleri/simulasyon/gecikme-barista-gorev-acik.jpg) |
| **e. “750 ML*12” ve “MEYVE 400 TL” okuma riski** | **Kısmen; fotoğraf doğrulanmadı** | 17 Kasım yerel eşleştirme denemesi; belge giriş ekranı | Şurup yazısı **şişe başına 750 ml** olarak çözüldü; örnekte 4 şişe toplam 3 L. Ancak aynı yazı “750 ML X 12” biçimine dönüşürse 9 L/şişe hesaplanıyor: 12 kat stok riski. “MEYVE 400 TL” için ağırlık uydurulmadı, fakat baristaya açık “kaç kilo?” görevi gösterildiği doğrulanamadı. | [Belge girişi](../ekran-goruntuleri/simulasyon/belge-mal-geldi-acik.jpg) |
| **f. Dondurma %8 zamlandı** | **Evet** | 10 Kasım tarihli ikinci faturadan sonra; 17 Kasım Özet'te %8 ve yaklaşık aylık 383 TL etki görüldü | Owner'a “tedarikçiyle konuş” eylemiyle gösterildi. | [Özet](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg) |
| **g. İrsaliye ve aynı malın faturası** | **Evet** | 17 Kasım'daki ayrı yerel denemede Girişler | 12 L süt irsaliyede stoğa girdi; fatura gelince ikinci stok hareketi **0 L** oldu. Çift sayım sessizce önlendi; owner iki belgeyi görebiliyor. | [İki belge](../ekran-goruntuleri/simulasyon/irsaliye-fatura-girisleri-acik.jpg) |
| **h. Buzlu Latte reçetesi 250 ml, gerçekte 150 ml** | **Hayır** | 6 Kasım ilk raporunda süt **4,1 L fazla** göründü; reçete hatası olarak tanınmadı | Owner'a “Tüm malzemeler normal sınırda” deniyor. Yanlış reçete sonraki dönemin gerçek süt açığını küçülterek nedeni daha da gizledi. | [İlk dönem raporu](../ekran-goruntuleri/simulasyon/recete-ilk-donem-raporu-acik.jpg) |

**Bağımsız hesap:** İlk dönemde yanlış reçete süt kullanımını 5,6 L fazla hesapladı; 1,5 L sızıntı bunu kısmen kapattı ve ekranda 4,1 L “fazla” göründü. İkinci dönemin 19,95 L süt farkı; 4,5 L sızıntı, 3 L kayıtsız dökülme, eksik satış gününün 27,55 L gerçek süt kullanımı ve yüklenen günlerde yanlış reçetenin 15,1 L fazla yazımının birleşimidir. Bu nedenle toplam süt farkı tek başına suçluya veya tek olaya bağlanamaz.

**Reçete yorumu:** 250 ml yerine 150 ml yazılması bu denemede farkı bozdu; bu, ayrıca otomatik bir ‘reçete hatası alarmı’ gerektiğini kanıtlamaz. Önce çok satılan ürünlerin gerçek hazırlanış miktarını kuruluşta ölçüp reçeteyi buna göre doğrulamak yeterli olabilir. Sürekli küçük sapmalar için ayrı uyarı açmak, gereksiz alarm üretebilir. Uygulama geliştirme önceliği burada eksik satış dosyası ve günlük kullanım yoludur.

## Yanlış alarmlar

11 Kasım'da kasa dosyası yoktu; o gün **222 içecek** satıldı. Uygulama 10 günlük dönemde 9 satış gününü yeterli saydı ve “rapor eksik” uyarısını göstermedi. Son sayımda gerçekte eksilmeyen **espresso çekirdeği, dondurma, vanilya şurubu, filtre kahve, hindi füme, sandviç ekmeği ve jambon** için yedi kırmızı “normalden yüksek fark” oluştu. Espresso alarmı tek başına 3,64 kg / 3.563 TL idi. Owner'ın ilk gördüğü kırmızı kart bu sahte alarmdı. [Özet](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg) ve [Rapor](../ekran-goruntuleri/simulasyon/owner-rapor-acik.jpg).

## İyi çalışanlar

- 14 günlük satış dosyasında aynı fiş numaralarının ertesi gün yeniden başlaması satışları düşürmedi; yüklenen 13 günün kayıtları işlendi. Hafta içi/sonu ve iki yoğun saat bandı doğru dağıtıldı.
- İrsaliye ardından gelen faturanın stoğu iki kez artırmaması doğrulandı. [Girişler](../ekran-goruntuleri/simulasyon/irsaliye-fatura-girisleri-acik.jpg).
- %8 fiyat artışı owner Özet'te eylemle gösterildi. Sayım isteği barista ana ekranına ulaştı. [Owner](../ekran-goruntuleri/simulasyon/gecikme-sayim-iste-sonrasi-acik.jpg), [barista](../ekran-goruntuleri/simulasyon/gecikme-barista-gorev-acik.jpg).
- Barista, owner'ın stok farkını ve fiyatını; ikinci mekanın sahibi de bu mekanın ürün, giriş ve raporlarını göremedi. Yerel yetki denemelerinin tamamı beklenen şekilde boş döndü veya reddedildi.
- 390 px açık/koyu temada metinler okunuyor, IBM Plex Sans, nötr normal durum ve müdahale renkleri ana ekranlarda korunuyor. Uyarıdan ayrıntıya dokununca hesap kaynakları açılıyor. [Açık tema](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg), [koyu tema](../ekran-goruntuleri/simulasyon/owner-ozet-koyu.jpg).

## Geliştirilmesi gerekenler

### Kritik

1. **Tek günlük eksik satış dosyasını saklama.** Açık kafe günündeki eksik Z raporu, yedi sahte kırmızı alarm ve 5.927 TL toplam “fark” üretti. Owner'a önce dosyayı istemesi söylenmeli; stok kaybı hükmü o zamana kadar verilmemeli. Kanıt: 11 Kasım satışı cevap anahtarında var, [Özet](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg) yanlış espresso alarmı veriyor.
2. **Baristaya günlük Z raporu yolu açma ve müdür yetkisini tanımlama.** Barista ana ekranında yalnız “Mal geldi / Fire var / Haftalık sayım” var; satış dosyası ancak sayım kaydedildikten sonra açılıyor. Müdür adayı barista rolünde haftalık Özet, fark inceleme ve sayım istemeye erişemedi. [Barista ana ekranı](../ekran-goruntuleri/simulasyon/barista-ana-acik.jpg), [sayım sonrası dosya](../ekran-goruntuleri/simulasyon/gecikme-barista-sayim-kaydedildi-acik.jpg), [müdür ekranı](../ekran-goruntuleri/simulasyon/mudur-ana-acik.jpg).


### Önemli

3. **Süt farkını vardiya ve kayıt denetimiyle açıklama.** Sistem 19,95 L farkı buldu ama 1,5 L'lik dört akşamı ve 3 L kayıtsız dökülmeyi ayıramadı; baristaya suçlayıcı mesaj verilmedi, bu doğru. Owner veya müdürün ilgili günlerin sayım/satış/fire kayıtlarını tek yerde görmesi karar için gerekli. [Süt ayrıntısı](../ekran-goruntuleri/simulasyon/sut-sut-fark-detay-acik.jpg).
4. **Belge miktarını ve belirsiz fişi güvenli doğrulama.** “750 ML*12” doğru yorumlandı; aynı satır “750 ML X 12” biçiminde 12 kat büyüdü. “MEYVE 400 TL” stok miktarına çevrilmedi, güvenli; fakat “kaç kilo?” sorusunun baristaya çıktığı doğrulanamadı. Fotoğraf okuma bu yerel ortamda kapalıydı. [Belge ekranı](../ekran-goruntuleri/simulasyon/belge-mal-geldi-acik.jpg).
5. **Geciken sayımı daha açık tarihle anlatma.** 13 Kasım hedefi 16 Kasım'da karşılandı; owner uyarısı gecikmenin sonunda görüldü. Ekran “11 gündür sayım yapılmadı” diyor, hedef gününü söylemiyor. Ayrıca 6–16 Kasım gibi 10 günlük döneme “Hafta” deniyor. [Gecikme](../ekran-goruntuleri/simulasyon/gecikme-owner-sayim-gecikti-acik.jpg), [Rapor](../ekran-goruntuleri/simulasyon/owner-rapor-acik.jpg).

### Küçük

6. **Kararı değiştirmeyen güven cümlesini kaldırma.** “Faturaların ve hesapların CoffeeStock ekibinin kontrolünde” her durumda görünüyor; yerel denemede böyle bir kontrol gerçekleşmediği halde kesin söz veriyor. [Özet altı](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg).
7. **Ekran ayrıntılarını sadeleştirme.** Özet'teki kırmızı nokta ürün adına bitişik duruyor; koyu temada “Sayım iste” düğmesinin yazısı daha az belirgin. 390 px görsellerde taşma görülmedi. [Özet](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg), [koyu sayım uyarısı](../ekran-goruntuleri/simulasyon/gecikme-owner-sayim-gecikti-koyu.jpg).

## Kaldırılabilecekler

- **Özet altındaki sabit “ekibimizin kontrolünde” cümlesi:** İki haftada hiçbir eylem veya kararı değiştirmedi; gerçek kontrol durumu gösterilmediği için kaldırılması bilgi kaybettirmez. [Kanıt](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg).
- **Stok ekranının en üstündeki “Elde olan malın değeri” toplamı:** Bu denemede sipariş kararı, “≈ kaç gün yeter” ve malzeme miktarından verildi; 137.396 TL toplamı hiçbir eylemi değiştirmedi. Toplam gizlense malzeme başına miktar ve gün tahmini kalır. [Kanıt](../ekran-goruntuleri/simulasyon/owner-stok-acik.jpg).
- **Yalnız iki ölçüm varken haftalık fark grafiği:** 0 ve 5.927 TL çubukları üstteki rakamı tekrar etti; sahte alarmın nedenini açıklamadı. Yeterli karşılaştırılabilir dönem oluşana dek grafiği gizlemek güvenli; dönem seçimi ve ayrıntılı hesap kalır. [Kanıt](../ekran-goruntuleri/simulasyon/owner-rapor-acik.jpg).
- **“Fazla çıkan 0 TL” alanı:** Sıfır olduğunda karar değeri yok; yalnız sıfırdan büyükse gösterilebilir. İlk dönemdeki 197 TL fazlanın ise kalması gerekir, çünkü reçete incelemesi için ipucudur. [Sıfır alanı](../ekran-goruntuleri/simulasyon/owner-rapor-acik.jpg), [197 TL ipucu](../ekran-goruntuleri/simulasyon/recete-ilk-donem-raporu-acik.jpg).

## Rol bazlı kullanım

| Rol | En sık işlem ve görülen yol | Dokunuş / süre | Takıldığı yer |
|---|---|---|---|
| **Barista (4 kişi)** | Fire: ana ekrandan Süt → miktar → neden → kayıt. Sayım: 12 malzeme → gözden geçir → kaydet. Sayım görevi açılışta görüldü. | Fire için **5 düğme dokunuşu + arama**, sayım için **16 düğme dokunuşu + 12 sayı girişi**. Yerel tarayıcı otomasyonu fireyi **0,16 sn**, sayımı **0,36 sn** içinde kaydetti; bunlar insanın arama ve fiziksel sayma süresini içermez. **Gerçek saha saniyesi ölçülemedi.** | Günlük Z raporu düğmesi yok. “Bu haftanın satış raporu” yalnız sayım sonunda. [Fire](../ekran-goruntuleri/simulasyon/fire-kaydedildi-acik.jpg), [sayım](../ekran-goruntuleri/simulasyon/gecikme-barista-sayim-kaydedildi-acik.jpg). |
| **Müdür adayı** | Haftalık kontrol, fark inceleme, sayım isteme denendi. | İşleme ulaşılamadı; dokunuş ve süre ölçülemez. | Müdür rolü **eksik**; barista hesabıyla owner raporu ve sayım isteği reddedildi. [Ekran](../ekran-goruntuleri/simulasyon/mudur-ana-acik.jpg). |
| **Owner** | Sabah Özet → gerekiyorsa uyarı ayrıntısı; sayım isteği tek dokunuş. | Özet ilk ekranda, ayrıntı **1 dokunuş**; gerçek insanın **30 saniyede doğru karar** verdiği doğrulanamadı. Bu senaryoda ilk kırmızı alarm yanlış olduğundan doğru eylem görünmüyor. | Eksik Z raporu yerine espresso kaybı gösterildi; 7 sahte alarmı ayırt etmek için kayıtları tek tek karşılaştırmak gerekiyor. [Özet](../ekran-goruntuleri/simulasyon/owner-ozet-acik.jpg). |

## Ekran görüntüleri ve sınır

Tüm görüntüler **390 px cihaz genişliği** ve 2 kat piksel yoğunluğuyla alındı; açık ve koyu tema örnekleri [ekran-goruntuleri/simulasyon/](../ekran-goruntuleri/simulasyon/) klasöründe. Sorun tablosundaki her satır ilgili ekrana bağlıdır. Fotoğraf okuma ve “MEYVE” fişine soru gösterilmesi, yerel ortamda okuma servisi olmadığı için ekran görüntüsüyle doğrulanamadı. Gerçek telefon kullanımı ve insanın işlem süresi de bu sınamaya dahil değildir. Ekranların 390 px görünümünde yatay taşma görülmedi. Mevcut yerel testler de geçti: 117/117 ekran/okuma testi ve tüm stok/yetki hesap testleri. Ekran görüntüsü dosyaları yerel deneme verisine aittir; hiçbir şey yayımlanmadı.


