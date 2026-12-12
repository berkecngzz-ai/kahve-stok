-- 42_cekirdek.sql: kasa rolü, tek tarih tek kayıt, silinemez kayıp, kayıp özeti (kayıtlı + açıklanamayan + kayıt oranı).
\set ON_ERROR_STOP 1
insert into auth.users values
 ('c4c4c4c4-0000-0000-0000-000000000001','patronCK@x.com'),
 ('c4c4c4c4-0000-0000-0000-000000000002','baristaCK@x.com'),
 ('c4c4c4c4-0000-0000-0000-000000000003','kasaCK@x.com'),
 ('c4c4c4c4-0000-0000-0000-000000000004','patronCK2@x.com');
create or replace function pg_temp.ol(u text, e text) returns void language sql as $$
  select set_config('request.jwt.claim.sub', u, false), set_config('request.jwt.claim.email', e, false) $$;
create or replace function pg_temp.hata_bekle(q text, beklenen text) returns void language plpgsql as $$
begin
  begin execute q; exception when others then
    if sqlerrm not like '%' || beklenen || '%' then raise exception 'Beklenmeyen hata: % (sorgu: %)', sqlerrm, q; end if;
    return;
  end;
  raise exception 'Hata bekleniyordu ama olmadı: %', q;
end $$;
create or replace function pg_temp.dogrula(b boolean, mesaj text) returns void language plpgsql as $$
begin if not coalesce(b, false) then raise exception '%', mesaj; end if; end $$;
create or replace function pg_temp.cksatir(tarih date, urun uuid, adet int) returns jsonb language sql as $$
  select jsonb_build_array(jsonb_build_object('tarih', tarih, 'ad', 'Latte', 'ad_anahtar', 'latte', 'urun_id', urun, 'adet', adet, 'tur', 'satis')) $$;
create or replace function pg_temp.cktuk(mekan uuid, t date, malzeme uuid) returns numeric language sql as $$
  select coalesce(sum(h.miktar), 0) from public.malzeme_hareketleri h join public.girisler g on g.id = h.giris_id
  where g.mekan_id = $1 and g.tur = 'satis' and g.tarih = $2 and g.iptal_zamani is null and h.malzeme_id = $3 $$;

set role authenticated;
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000001','patronCK@x.com');
select public.mekan_olustur('Kafe CK','Pat');
select id as ma from mekanlar where ad = 'Kafe CK' \gset
select davet_kodu as bkod from mekanlar where id = :'ma' \gset
insert into malzemeler (ad, birim, fiyat) values ('Süt','ml',40);
insert into malzemeler (ad, birim, fiyat) values ('Kahve','g',800);
select id as sut from malzemeler where ad = 'Süt' and mekan_id = :'ma' \gset
select id as kahve from malzemeler where ad = 'Kahve' and mekan_id = :'ma' \gset
select public.urun_kaydet(null, 'Latte', jsonb_build_array(jsonb_build_object('malzeme_id', :'sut', 'miktar', 200))) as latte \gset
select public.giris_kaydet('sayim', public.bugun() - 8, null, jsonb_build_array(
  jsonb_build_object('malzeme_id', :'sut', 'miktar', 10000), jsonb_build_object('malzeme_id', :'kahve', 'miktar', 5000)));
select public.kasa_davet_kodu() as kkod \gset
select pg_temp.dogrula(:'kkod' <> :'bkod' and :'kkod' like 'K%', 'kasa kodu barista kodundan ayrı olmalı');

-- Barista katılır (barista kodu), kasa katılır (kasa kodu)
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000002','baristaCK@x.com');
select public.mekana_katil(:'bkod', 'Bar');
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000003','kasaCK@x.com');
select public.mekana_katil(:'kkod', 'Kasa K');
select pg_temp.dogrula((select rol from uyeler where user_id = auth.uid()) = 'kasa' and (select count(*) from uyeler) = 1, 'kasa yalnız kendi üyelik satırını görmeli');
reset role;
select pg_temp.dogrula((select rol from uyeler where user_id = 'c4c4c4c4-0000-0000-0000-000000000002') = 'barista', 'barista rolü bozuldu');
set role authenticated;

-- 1) KASA sunucuda da kısıtlı: stok, giriş, ürün, fiyat, fark, özet, mal kabul yok
select pg_temp.dogrula((select count(*) from malzemeler) = 0 and (select count(*) from urunler) = 0
  and (select count(*) from girisler) = 0 and (select count(*) from malzeme_hareketleri) = 0 and (select count(*) from tarif_kalemleri) = 0
  and (select count(*) from satis_satirlari) = 0, 'kasa stok/giriş/ürün verisi okuyabiliyor');
select pg_temp.hata_bekle('select public.stok_durumu()', 'patron');
select pg_temp.hata_bekle('select public.kayip_ozeti()', 'patron');
select pg_temp.hata_bekle('select public.stok_farki()', 'patron');
select pg_temp.hata_bekle($$select public.giris_kaydet('fire', public.bugun(), 'Zayi', '[]'::jsonb)$$, '');
select pg_temp.hata_bekle('select public.kasa_davet_kodu()', 'patron');
select pg_temp.dogrula((select count(*) from mekanlar) = 1, 'kasa yalnız kendi mekanını görmeli');
select pg_temp.hata_bekle('select count(*) from kasa_davetleri', 'permission denied');
select pg_temp.hata_bekle('select count(*) from satis_gunleri', 'permission denied');
select pg_temp.dogrula(public.benim_girislerim() is null, 'kasa barista durumunu görmemeli');

-- 2) Kasa yükler: 7 günlük dönem (bugün-7 … bugün-1), her gün 5 Latte = 1000 ml süt. Çakışma: hiçbir gün yüklenmez.
select public.satis_urun_listesi() as ul \gset
select pg_temp.dogrula(jsonb_array_length(:'ul'::jsonb) = 1, 'kasa menü listesi alamadı');
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 7, :'latte'::uuid, 5)) as r \gset
select pg_temp.dogrula((:'r'::jsonb ->> 'eklenen')::int = 1, 'kasa yükleyemedi: ' || :'r');
select pg_temp.hata_bekle(format($q$select public.satis_yukle(pg_temp.cksatir(public.bugun() - 7, %L::uuid, 5) || pg_temp.cksatir(public.bugun() - 6, %L::uuid, 5))$q$, :'latte', :'latte'),
  'zaten yüklü');
select pg_temp.hata_bekle(format($q$select public.satis_yukle(pg_temp.cksatir(public.bugun() - 7, %L::uuid, 5) || pg_temp.cksatir(public.bugun() - 6, %L::uuid, 5))$q$, :'latte', :'latte'),
  'Değiştirmek için önce sil');
select pg_temp.dogrula((select jsonb_path_query_first(public.satis_gunleri_durumu(10), '$[*] ? (@.tarih == $t)', jsonb_build_object('t', to_char(public.bugun() - 6, 'YYYY-MM-DD'))) ->> 'durum') = 'eksik',
  'çakışmada ikinci gün de yazılmış (hepsi durmalıydı)');
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 6, :'latte'::uuid, 5));
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 5, :'latte'::uuid, 5));
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 4, :'latte'::uuid, 5));
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 3, :'latte'::uuid, 5));
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 2, :'latte'::uuid, 5));
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 1, :'latte'::uuid, 5));
-- Çok günlü tek rapor: her gün ayrı kayıt (ayrı test günleri: dönem dışı)
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 20, :'latte'::uuid, 1) || pg_temp.cksatir(public.bugun() - 19, :'latte'::uuid, 1));
select pg_temp.dogrula((select count(*) from jsonb_array_elements(public.satis_gunleri_durumu(25)) x where x ->> 'durum' = 'yuklu' and (x ->> 'tarih')::date in (public.bugun() - 20, public.bugun() - 19)) = 2, 'çok günlü rapor her gün ayrı kayıt olmalı');
-- Doğrudan eski yolla işlemek: kapalı
select pg_temp.hata_bekle(format($q$select public.satis_raporu_isle(gen_random_uuid(), pg_temp.cksatir(public.bugun() - 9, %L::uuid, 1))$q$, :'latte'), 'bulunamadı');

-- 3) Patron: kayıp girer (zayi 500 ml süt, ikram 200 ml süt, kırılan 100 g kahve), sayım: süt 500 ml eksik (açıklanamayan)
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000001','patronCK@x.com');
select public.giris_kaydet('fire', public.bugun() - 3, 'Zayi', jsonb_build_array(jsonb_build_object('malzeme_id', :'sut', 'miktar', 500))) as f1 \gset
select public.giris_kaydet('fire', public.bugun() - 2, 'İkram', jsonb_build_array(jsonb_build_object('malzeme_id', :'sut', 'miktar', 200)));
select public.giris_kaydet('fire', public.bugun() - 2, 'Kırılan', jsonb_build_array(jsonb_build_object('malzeme_id', :'kahve', 'miktar', 100)));
select public.giris_kaydet('sayim', public.bugun() - 1, null, jsonb_build_array(
  jsonb_build_object('malzeme_id', :'sut', 'miktar', 10000 - 7000 - 700 - 500), jsonb_build_object('malzeme_id', :'kahve', 'miktar', 4900)));
select public.kayip_ozeti() as o \gset
select pg_temp.dogrula(:'o'::jsonb ->> 'durum' = 'tamam', 'durum tamam olmalı: ' || :'o');
select pg_temp.dogrula(abs((:'o'::jsonb ->> 'zayi')::numeric - 20) < 0.02, 'zayi TL: ' || :'o');
select pg_temp.dogrula(abs((:'o'::jsonb ->> 'ikram')::numeric - 8) < 0.02, 'ikram TL: ' || :'o');
select pg_temp.dogrula(abs((:'o'::jsonb ->> 'kirilan')::numeric - 80) < 0.02, 'kırılan TL: ' || :'o');
select pg_temp.dogrula(abs((:'o'::jsonb ->> 'aciklanamayan')::numeric - 20) < 0.02, 'açıklanamayan TL: ' || :'o');
select pg_temp.dogrula(abs((:'o'::jsonb ->> 'toplam')::numeric - ((:'o'::jsonb ->> 'kayitli')::numeric + (:'o'::jsonb ->> 'aciklanamayan')::numeric)) < 0.02, 'toplam = kayıtlı + açıklanamayan');
select pg_temp.dogrula((:'o'::jsonb ->> 'kayit_orani')::numeric = round((:'o'::jsonb ->> 'kayitli')::numeric / (:'o'::jsonb ->> 'toplam')::numeric * 100), 'kayıt oranı: ' || :'o');
select pg_temp.dogrula(jsonb_array_length(:'o'::jsonb -> 'malzemeler') = 1 and (:'o'::jsonb -> 'malzemeler' -> 0 ->> 'ad') = 'Süt', 'malzeme dağılımı: ' || :'o');
select pg_temp.dogrula(jsonb_array_length(public.kayip_kayitlari(public.bugun() - 8, public.bugun() - 1)) = 3, 'hesaba giren kayıtlar 3 olmalı');

-- 4) Silinemez kayıp
select pg_temp.hata_bekle(format($q$select public.giris_iptal(%L::uuid)$q$, :'f1'), 'silinemez');
select pg_temp.hata_bekle(format($q$update girisler set aciklama = 'x' where id = %L::uuid$q$, :'f1'), 'permission');
reset role;
select pg_temp.hata_bekle(format($q$update girisler set iptal_zamani = now() where id = %L::uuid$q$, :'f1'), 'silinemez');
set role authenticated;

-- Satış günü doğrudan iptal edilemez (satis_gunleri ile tutarlı kalsın)
select pg_temp.hata_bekle(format($q$select public.giris_iptal(%L::uuid)$q$, (select id from girisler where mekan_id = :'ma' and tur = 'satis' and tarih = public.bugun() - 2 and iptal_zamani is null limit 1)),
  'Satış raporu ekranından');

-- 5) Baristanın sonuç görmemesi
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000002','baristaCK@x.com');
select pg_temp.hata_bekle('select public.kayip_ozeti()', 'patron');
select pg_temp.hata_bekle(format($q$select public.satis_yukle(pg_temp.cksatir(public.bugun() - 30, %L::uuid, 1))$q$, :'latte'), 'patron ya da kasa');
select pg_temp.hata_bekle('select public.kasa_davet_kodu()', 'patron');
select pg_temp.dogrula((select count(*) from girisler) = 0 and (select count(*) from satis_satirlari) = 0, 'barista giriş/satış okuyor');
select pg_temp.dogrula(public.benim_girislerim() ->> 'son_kayip' is not null and public.benim_girislerim() ->> 'son_sayim' is not null, 'barista durum göstergesi boş');
select pg_temp.dogrula(not (public.benim_girislerim()::text ~ 'TL|fark|fiyat'), 'barista durumunda sonuç/fiyat sızdı');

-- 6) Kasa siler → dönem eksik → fark hesaplanmaz; yeniden yükler → hesap geri gelir
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000003','kasaCK@x.com');
select public.satis_gunu_sil(public.bugun() - 4);
select pg_temp.hata_bekle('select public.satis_gunu_sil(public.bugun() - 4)', 'yüklü satış kaydı yok');
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000001','patronCK@x.com');
select pg_temp.dogrula(pg_temp.cktuk(:'ma', public.bugun() - 4, :'sut') = 0, 'silinen günün stok düşümü kalkmalı');
select public.kayip_ozeti() as o2 \gset
select pg_temp.dogrula(:'o2'::jsonb ->> 'durum' = 'satis_eksik' and :'o2'::jsonb -> 'aciklanamayan' = 'null'::jsonb
  and :'o2'::jsonb -> 'eksik_gunler' = to_jsonb(array[to_char(public.bugun() - 4, 'YYYY-MM-DD')]), 'eksik gün: fark hesaplanmamalı: ' || :'o2');
select pg_temp.dogrula((:'o2'::jsonb ->> 'kayitli')::numeric > 0, 'eksik günde de kayıtlı kayıp görünmeli');
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000003','kasaCK@x.com');
select public.satis_yukle(pg_temp.cksatir(public.bugun() - 4, :'latte'::uuid, 5));
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000001','patronCK@x.com');
select pg_temp.dogrula(pg_temp.cktuk(:'ma', public.bugun() - 4, :'sut') = 1000, 'yeniden yüklenen günün tüketimi 1000 ml olmalı');
select public.kayip_ozeti() as o3 \gset
select pg_temp.dogrula(:'o3'::jsonb ->> 'durum' = 'tamam' and (:'o3'::jsonb ->> 'kayit_orani') = (:'o'::jsonb ->> 'kayit_orani'), 'yeniden yükleme sonrası aynı sonuç: ' || :'o3');
reset role;
select pg_temp.dogrula((select count(*) from satis_gunleri where mekan_id = :'ma' and tarih = public.bugun() - 4) = 2
  and (select count(*) from satis_gunleri where mekan_id = :'ma' and tarih = public.bugun() - 4 and not aktif and silen_ad = 'Kasa K') = 1, 'silme geçmişi (kim sildi) tutulmalı');
select pg_temp.dogrula((select count(*) from satis_satirlari_silinen where mekan_id = :'ma' and tarih = public.bugun() - 4) = 1, 'silinen satırlar arşive taşınmalı');
set role authenticated;

-- 7) Kapalı gün eksik sayılmaz
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000003','kasaCK@x.com');
select public.satis_gunu_sil(public.bugun() - 5);
select public.satis_gunu_kapali(public.bugun() - 5);
select pg_temp.hata_bekle('select public.satis_gunu_kapali(public.bugun() - 5)', 'zaten kayıt var');
select pg_temp.hata_bekle('select public.satis_gunu_kapali(public.bugun())', 'geçersiz');
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000001','patronCK@x.com');
select pg_temp.dogrula(public.kayip_ozeti() ->> 'durum' = 'tamam', 'kapalı gün eksik sayıldı');

-- 8) Başka mekan: gün listesi ve silme izole
select pg_temp.ol('c4c4c4c4-0000-0000-0000-000000000004','patronCK2@x.com');
select public.mekan_olustur('Kafe CK2','Pat2');
select pg_temp.dogrula((select count(*) from jsonb_array_elements(public.satis_gunleri_durumu(10)) x where x ->> 'durum' <> 'eksik') = 0, 'başka mekanın günleri göründü');
select pg_temp.hata_bekle('select public.satis_gunu_sil(public.bugun() - 3)', 'yüklü satış kaydı yok');
select pg_temp.dogrula(public.kayip_ozeti() ->> 'durum' = 'sayim_yok', 'başka mekanın özeti sızdı');
