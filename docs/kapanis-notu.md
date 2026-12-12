# CoffeeStock: kapanış notu (13 Aralık 2026)

**Durum:** proje donduruldu. Hiçbir şey kayboldu değil; kodun hepsi GitHub'da ve bilgisayarda duruyor.

## Ne yaptık
- Küçük kafeler için stok takibi: barista mal girişi, kayıp ve sayım girer; patron haftalık "kayıp" rakamını görür.
- Fatura/irsaliye fotoğrafından AI okuma (yaklaşık %91 doğruluk, 11 gerçek belgeyle ölçüldü), kasa raporu okuma, çok kiracılı yetki, testler.
- `main` dalı = canlıya giden sürüm (eski akış). `cekirdek` dalı = sadeleştirilmiş yeni akış (kasa rolü, tek tarih tek satış kaydı, silinemez kayıp, kayıp özeti). **`cekirdek` dalı canlıya alınmadı**; canlı veritabanında sql/42 uygulanmadı.

## Neden bıraktık
- Gerçek bir kafe pilotu hiç olmadı; her şey simüle veriyle sınandı. Ürünün para eden bir sorun çözüp çözmediğini bilmiyoruz.
- Fayda, doğru reçete ve doğru kasa raporu gerektiriyor. Kasa raporunun gerçek formatı bilinmiyordu.
- Barista emeği (sayım, kayıp girişi) patrona fayda sağlıyor; bu dengesizlik çözülmedi.
- Fatura okumadaki hatalar sessiz kalabiliyor (örnek: koli içi okunamayınca 120 şişe yerine 5).

## Öğrendiklerimiz
1. Kod yazmadan önce 2–3 gerçek kullanıcıyla konuş; en pahalı hata yanlış problemi çözmek.
2. Zor olan kod değil, veri doğruluğu (reçete, POS formatı) ve sahadaki kullanıcı davranışı.
3. Altyapı alışkanlıkları: Supabase ücretsiz planda 7 günde duruyor (20 gün fark edilmedi); yedek, geri alma betiği, sürüm etiketi, canlıya almadan önce inceleme.
4. Gerçek fatura/fiş fotoğrafları ve doğru-cevap dosyası depoya girmez (`fatura-test/data/` yalnız bilgisayarda).

## Tekrar başlarsan
1. Önce bir kafe bul; iki hafta yalnız sayım + kayıp + satış raporu.
2. Başarı ölçütü: patron sayıya bakıp en az bir karar aldı mı?
3. Sonra `cekirdek` dalını `main`'e al: önce `sql/42_cekirdek.sql` canlı veritabanına uygulanır (geri alma: `scripts/geri-al-42.sql`), sonra ön yüz yayınlanır.
4. Supabase projesi şu an (Aralık 2026) çalışır durumda; kullanılmazsa tekrar durur. Geri açmak panelden "Restore project" ile olur (90 gün içinde).

Ayrıntılar: `PROGRESS.md`, `docs/sadelestirme.md`, `docs/simulasyon-raporu.md`, `docs/pilot-kurulum.md`.
