# Görev: CoffeeStock'u 2 haftalık gerçekçi kullanımla sına ve rapor yaz

Sen bu uygulamanın bağımsız test ekibisin. Amaç: bir patron ve bir barista hesabıyla, gerçek bir kafe gibi 14 gün
kullanıp uygulamanın **ne kadar iyi çalıştığını**, **neleri geliştirmemiz** ve **neleri kesmemiz** gerektiğini
kanıtla göstermek. Kod yazmak değil, ölçmek ve raporlamak görevin.

## Önce oku
- `CLAUDE.md` (çalışma ve tasarım kuralları), `PROGRESS.md` (güncel durum, bilinen bulgular), `docs/` altı.
- Uygulama: HTML/JS ön yüz + Supabase (Postgres). Hesap kuralları SQL'de (`sql/`), ekran mantığı `app.js`, `patron-hesap.js`.

## Kesin kurallar (ihlal = görev başarısız)
1. **Canlı Supabase'e (`urklrolemeacguleadwa`) dokunma.** Hiçbir `supabase db query/push`, `storage cp`, canlı API çağrısı yok.
   Her şey yerel demo sunucusunda: `node scripts/demo/sunucu.mjs --port 8791 --veri scripts/demo/bos-veri.sql`
   (gerçek Postgres = PGlite, canlıdan bağımsız; giriş, rpc, tablo okuma/yazma taklit edilir).
2. **OpenAI / harici servis kullanma** (maliyet). AI fatura okuma yerine XML e-fatura ve kasa Excel'i kullan; AI gereken yerde
   uygulamanın yerel eşleştirme yolunu dene, yoksa "test edilemedi" yaz.
3. Repoda kod değiştirme, commit/push yok. Çıktıların `test/simulasyon-2hafta/` altında (git'e eklenmez) ve rapor `docs/`'a değil
   `test/simulasyon-2hafta/RAPOR.md`'ye yazılır.
4. Veriyi uygulamanın **gerçek yollarından** gir (arayüz ya da uygulamanın kullandığı rpc'ler). Tabloya doğrudan INSERT ile
   "hile" yapma; yaparsan raporda belirt, o kısım test sayılmaz.

## Kurulum
- Boş mekanla başla (`bos-veri.sql`). `/auth/v1/signup` ile iki hesap aç: **owner** (`mekan_olustur`) ve **barista**
  (`mekana_katil`, davet kodu ile). Hesap bilgilerini yalnız rapora değil `test/simulasyon-2hafta/hesaplar.json`'a yaz.
- Mekan: 1 kafe, 7-8 malzeme (süt, espresso çekirdek, filtre kahve, 3 şurup, çikolata sosu, bardak), 8-9 ürün + tarifler
  (latte 220 ml süt + 18 g espresso gibi), fiyatlar, sayım sıklığı haftalık.
- Referans için daha önce yapılan canlı simülasyon betikleri: `.local-work/demo-hafta3/` (uret3.py, sql_yap3.py). Mantığı oradan
  alabilirsin ama bu görevde **kendi bağımsız senaryonu** kur.

## 14 günlük senaryo (günlük akış)
Her gün bir barista günü ve bir patron anı simüle et:
- **Barista (günde 2-5 dk):** mal geldi (e-fatura XML ile, haftada 2-3 kez), fire (2-4 kez/hafta), haftalık sayım (gün 1, 8, 15).
- **Patron:** her akşam kasa satış raporu (Excel/CSV, günlük ~100-140 içecek, hafta sonu daha yoğun), Özet/Stok/Rapor ekranlarına bakış,
  uyarıları çözme (teslimat farkı kararı, fiyat onayı vb.), "Sayım iste" kullanımı.
- Satış raporlarında gerçekçi kirlilik: yazım hataları ("Capucino"), menüde olmayan ürün, iptal/iade satırı, **fiş numarası her gün
  1'den başlıyor** (ÖKC gibi), bir günün raporunu ertesi sabah yüklemek, bir günü hiç yüklememek.

## Gizli gerçek (sen planla, uygulamaya söyleme)
Her malzeme için günlük gerçek stok seyrini (fiziksel) kendin tut. Şunları göm ve sonunda uygulamanın bulup bulmadığına bak:
- 1 haftada kayıt dışı kayıp (örn. süt 6-8 L, espresso 200 g), diğer hafta normal küçük kayıp.
- Eksik gelen teslimat (36 yerine 32 L).
- Tedarikçi zammı (bir malzeme %10+).
- Hiç yüklenmeyen bir gün satış raporu (uygulama "rapor eksik" demeli, sahte fark vermemeli).
- Menüde olmayan ama stok tüketen bir ürün.
- Aynı faturayı iki kez yükleme, aynı satış raporunu iki kez yükleme.
- Baristanın yanlış sayımı (örn. 10 L yerine 1 L yazma) ve geri alınabilmesi.
- Başka mekanın verisine erişim denemesi (iki ayrı mekan aç; barista/patron çapraz okuma/yazma yapamamalı).

## Ölçülecekler
1. **Doğruluk:** uygulamanın bulduğu stok farkı (miktar + TL) ↔ gizli gerçek, malzeme malzeme, hafta hafta. Tablo çıkar.
   Yakalama oranı, yanlış alarm (gerçekte sorun yokken kırmızı), kaçırılan sorun.
2. **Güvenlik/izolasyon:** çapraz mekan erişimi, yetkisiz rol (baristanın patron işlevi çağırması), tekrar/mükerrer korumaları.
3. **Kullanılabilirlik (390 px, açık+koyu):** barista akışı kaç dokunuş/saniye; patronun "1 dakikada anladım" testi. Her ana ekranın ekran
   görüntüsünü `test/simulasyon-2hafta/ekran/` altına kaydet; kafa karıştıran/yanıltan/okunmayan yerleri işaretle.
4. **Dil ve dürüstlük:** CLAUDE.md "Tasarım kuralları"na uyum (eksi işareti yok, "kayıp" yerine "stok farkı", tahmin ≈, eski veri eski olduğunu
   söylüyor mu).
5. **Dayanıklılık:** kenar durumlar (boş rapor, çok büyük dosya, bozuk XML, geçmiş tarih, bugün/dün sınırı, aynı gün iki sayım).
6. **Hız:** ekran açılış ve kayıt süreleri (yerel ölçüm yeter).
7. **Özellik değeri:** her özellik için "patronun kararını değiştiriyor mu?" (kullanım sıklığı + katkı). Hiç işe yaramayan, nadiren
   kullanılan ya da karmaşıklık getiren özellikleri listele.

## Çıktılar (hepsi `test/simulasyon-2hafta/` altında)
- `RAPOR.md` — en fazla 3 sayfa, şu başlıklarla:
  1. **Özet (5 satır):** ne kadar iyi çalışıyor, en büyük 3 sorun, en büyük 3 güçlü yan.
  2. **Doğruluk tablosu** (gerçek ↔ uygulama).
  3. **Bulgular** — her biri: önem (kritik/yüksek/orta/düşük), nasıl yeniden üretilir (adımlar), beklenen/olan, kanıt (dosya/ekran).
  4. **Geliştirilmeli** (öncelik sırasıyla, her biri için tahmini emek: S/M/L).
  5. **Kesilmeli / sadeleştirilmeli** (gerekçe: kullanım yok, kafa karıştırıyor, bakım yükü).
  6. **Test edilemeyenler** ve neden (AI okuma, gerçek telefon, gerçek kasa dosyası).
- `veri/` — üretilen kasa Excel'leri, XML'ler, günlük gerçek stok tablosu (CSV), betikler (yeniden çalıştırılabilir olmalı).
- `ekran/` — ekran görüntüleri.
- `calistir.md` — sıfırdan nasıl tekrarlanır (komutlar).

## Başarı ölçütü
Raporu okuyan kişi (24 yaşında, yazılımcı değil) şu sorulara dakikalar içinde cevap bulabilmeli: *Bu uygulama bir kafe patronuna sahada
güvenle verilebilir mi? Verilemezse hangi 3 şey engel? Hangi özelliği silersek daha iyi olur?* Dürüst ol; iyi olanı abartma, kötü olanı
yumuşatma. Emin olmadığını "doğrulanmadı" diye yaz.
