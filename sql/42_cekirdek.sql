-- 42_cekirdek.sql: çekirdek sadeleştirme — kayıp görünür ve kayıtlı olsun.
--  * KASA rolü: tek işi satış raporu yüklemek. Sunucuda da kısıtlı: benim_mekanim() kasa için NULL döner, bu yüzden
--    stok, giriş, ürün, fiyat, fark okuyan her fonksiyon ve her RLS kuralı kasaya kapalıdır. Kasa yalnız aşağıdaki
--    satis_* fonksiyonlarını çağırır (kasa_mekani()).
--  * Tek tarih = tek satış kaydı (satis_gunleri). Çakışan gün varsa HİÇBİR gün yüklenmez. Silme pasifleştirir:
--    eski satırlar satis_satirlari_silinen'e taşınır, kim yükledi / kim sildi satis_gunleri'nde durur.
--  * Kayıp (fire) kaydı değiştirilemez / iptal edilemez (zayi · ikram · kırılan).
--  * kayip_ozeti: kayıtlı kayıp + açıklanamayan fark + kayıt oranı. Dönemde satış günü eksikse fark hesaplanmaz.
-- Geri alma: scripts/geri-al-42.sql
begin;

-- ======================= KASA ROLÜ =======================
alter table public.uyeler drop constraint if exists uyeler_rol_check;
alter table public.uyeler add constraint uyeler_rol_check check (rol in ('patron', 'barista', 'kasa'));

create or replace function public.benim_mekanim() returns uuid
language sql stable security definer set search_path = public as $$
  select mekan_id from public.uyeler where user_id = auth.uid() and rol <> 'kasa'
$$;
create or replace function public.kasa_mekani() returns uuid
language sql stable security definer set search_path = public as $$
  select mekan_id from public.uyeler where user_id = auth.uid() and rol = 'kasa'
$$;
create or replace function public.kasa_muyum() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.uyeler where user_id = auth.uid() and rol = 'kasa')
$$;

-- Kasa kendi üyelik satırını ve mekan adını görür (başka hiçbir şeyi).
drop policy if exists uyeler_kendi on public.uyeler;
create policy uyeler_kendi on public.uyeler for select to authenticated using (user_id = auth.uid());
drop policy if exists mekan_kasa on public.mekanlar;
create policy mekan_kasa on public.mekanlar for select to authenticated using (id = public.kasa_mekani());

-- Kasa davet kodu: barista kodundan ayrı, yalnız patron görür (tablo kimseye açık değil).
create table if not exists public.kasa_davetleri (
  mekan_id uuid primary key references public.mekanlar(id) on delete cascade,
  kod text not null unique
);
alter table public.kasa_davetleri enable row level security;
revoke all on public.kasa_davetleri from anon, authenticated;

create or replace function public.kasa_davet_kodu() returns text
language plpgsql security definer set search_path = public as $$
declare v_kod text;
begin
  if not patron_muyum() then raise exception 'Bu işlemi yalnızca patron yapabilir.'; end if;
  select kod into v_kod from kasa_davetleri where mekan_id = benim_mekanim();
  if v_kod is null then
    v_kod := 'K' || upper(encode(extensions.gen_random_bytes(4), 'hex'));
    insert into kasa_davetleri (mekan_id, kod) values (benim_mekanim(), v_kod);
  end if;
  return v_kod;
end $$;
create or replace function public.kasa_davet_kodu_yenile() returns text
language plpgsql security definer set search_path = public as $$
declare v_kod text := 'K' || upper(encode(extensions.gen_random_bytes(4), 'hex'));
begin
  if not patron_muyum() then raise exception 'Bu işlemi yalnızca patron yapabilir.'; end if;
  insert into kasa_davetleri (mekan_id, kod) values (benim_mekanim(), v_kod)
    on conflict (mekan_id) do update set kod = excluded.kod;
  return v_kod;
end $$;

create or replace function public.mekana_katil(p_kod text, p_ad text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_rol text := 'barista'; v_kod text := upper(trim(p_kod));
begin
  if auth.uid() is null then raise exception 'Önce giriş yapmalısın.'; end if;
  if coalesce(trim(p_ad), '') = '' then raise exception 'Adın boş olamaz.'; end if;
  if exists (select 1 from uyeler where user_id = auth.uid()) then
    raise exception 'Bu hesap zaten bir mekana bağlı.';
  end if;
  select id into v_id from mekanlar where davet_kodu = v_kod;
  if v_id is null then
    select mekan_id into v_id from kasa_davetleri where kod = v_kod;
    v_rol := 'kasa';
  end if;
  if v_id is null then raise exception 'Davet kodu geçersiz.'; end if;
  insert into uyeler (user_id, mekan_id, rol, ad, eposta)
    values (auth.uid(), v_id, v_rol, trim(p_ad), auth.jwt() ->> 'email');
  return v_id;
end $$;

-- ======================= SATIŞ GÜNLERİ: tek tarih, tek kayıt =======================
create table if not exists public.satis_gunleri (
  id            bigint generated always as identity primary key,
  mekan_id      uuid not null references public.mekanlar(id) on delete cascade,
  tarih         date not null,
  belge_id      uuid references public.belgeler(id),
  kapali        boolean not null default false,      -- "o gün kapalıydı" (satış yok, eksik sayılmaz)
  yukleyen      uuid,
  yukleyen_ad   text not null default '?',
  zaman         timestamptz not null default now(),
  aktif         boolean not null default true,
  silen         uuid,
  silen_ad      text,
  silme_zamani  timestamptz
);
create unique index if not exists satis_gunleri_aktif_tek on public.satis_gunleri (mekan_id, tarih) where aktif;
create index if not exists satis_gunleri_mekan_idx on public.satis_gunleri (mekan_id, tarih);
alter table public.satis_gunleri enable row level security;
revoke all on public.satis_gunleri from anon, authenticated;

create table if not exists public.satis_satirlari_silinen (like public.satis_satirlari including defaults);
alter table public.satis_satirlari_silinen add column if not exists silme_zamani timestamptz not null default now();
alter table public.satis_satirlari_silinen add column if not exists silen uuid;
alter table public.satis_satirlari_silinen enable row level security;
revoke all on public.satis_satirlari_silinen from anon, authenticated;

-- Mevcut satış günleri (bu kurala kadar satır bazlı yüklenenler ve eski usul günlük satış girişleri) kayda geçer.
insert into public.satis_gunleri (mekan_id, tarih, belge_id, yukleyen, yukleyen_ad, zaman)
select g.mekan_id, g.tarih,
       (select s.belge_id from public.satis_satirlari s where s.mekan_id = g.mekan_id and s.tarih = g.tarih and s.belge_id is not null limit 1),
       (array_agg(g.giren order by g.olusturma))[1], coalesce((array_agg(g.giren_ad order by g.olusturma))[1], '?'), min(g.olusturma)
  from public.girisler g
 where g.tur = 'satis' and g.iptal_zamani is null
 group by g.mekan_id, g.tarih
on conflict do nothing;

-- satış raporu işleme (40'ın hâli): patron YA DA kasa işleyebilir.
create or replace function public.satis_raporu_isle_v26(p_belge uuid, p_satirlar jsonb, p_eslesmeler jsonb default '[]')
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  b belgeler;
  k jsonb;
  v_kurulum boolean := kurulumcu_muyum();
  v_ad_k text; v_urun uuid; v_tarih date; v_zaman timestamp; v_fis text; v_tur text; v_adet int; v_tutar numeric;
  v_anahtar text; v_grup text; v_ad text;
  v_eklenen int := 0; v_mukerrer int := 0;
  v_gunler date[] := '{}';
  v_gun date;
  v_giren_ad text := coalesce((select ad from uyeler where user_id = auth.uid()), 'Kurulum');
begin
  select * into b from belgeler where id = p_belge for update;
  if not found or b.tur <> 'satis_raporu' or (not v_kurulum and b.mekan_id is distinct from coalesce(benim_mekanim(), kasa_mekani())) then
    raise exception 'Satış raporu bulunamadı.';
  end if;
  if not v_kurulum and not (patron_muyum() or kasa_muyum()) then raise exception 'Satış raporunu yalnız patron ya da kasa işleyebilir.'; end if;
  -- 42: tek tarih tek kayıt kuralını atlatan doğrudan çağrı yok; yalnız satis_yukle (ya da kurulum hesabı) işler.
  if not v_kurulum and coalesce(current_setting('servio.satis_yukle', true), '') <> '1' then
    raise exception 'Satış raporu yalnız "Satış raporu yükle" ekranından işlenir.';
  end if;
  if b.iptal_zamani is not null then raise exception 'Bu rapor iptal edilmiş.'; end if;
  if b.durum <> 'bekliyor' then raise exception 'Bu rapor zaten işlenmiş.'; end if;
  if jsonb_typeof(p_satirlar) is distinct from 'array' or jsonb_array_length(p_satirlar) = 0 then
    raise exception 'Raporda satış satırı yok.';
  end if;
  if jsonb_array_length(p_satirlar) > 20000 then raise exception 'Bir raporda en fazla 20.000 satır olabilir.'; end if;
  if p_eslesmeler is not null and jsonb_typeof(p_eslesmeler) is distinct from 'array' then raise exception 'Geçersiz eşleşme.'; end if;

  for k in select value from jsonb_array_elements(p_satirlar) loop
    if jsonb_typeof(k) is distinct from 'object' then raise exception 'Geçersiz satır.'; end if;
    begin v_tarih := (k ->> 'tarih')::date; exception when others then v_tarih := null; end;
    if v_tarih is null or v_tarih > bugun() or v_tarih < bugun() - 366 then
      raise exception 'Satırlardan birinin tarihi geçersiz (bugünden ileri ya da bir yıldan eski olamaz).';
    end if;
    begin v_zaman := nullif(k ->> 'zaman', '')::timestamp; exception when others then v_zaman := null; end;
    if v_zaman is not null and v_zaman::date <> v_tarih then raise exception 'Satırlardan birinin saati ile tarihi uyuşmuyor.'; end if;
    v_fis := nullif(left(trim(coalesce(k ->> 'fis_no', '')), 60), '');
    v_ad := left(trim(coalesce(k ->> 'ad', '')), 200);
    v_ad_k := left(lower(trim(coalesce(k ->> 'ad_anahtar', ''))), 200);
    if v_ad = '' or v_ad_k = '' then raise exception 'Satırlardan birinin ürün adı boş.'; end if;
    v_tur := coalesce(k ->> 'tur', 'satis');
    if v_tur not in ('satis', 'iptal', 'iade') then raise exception 'Geçersiz satır türü.'; end if;
    v_adet := case when jsonb_typeof(k -> 'adet') = 'number' and (k ->> 'adet')::numeric = trunc((k ->> 'adet')::numeric)
                   and (k ->> 'adet')::numeric between 1 and 100000 then (k ->> 'adet')::int end;
    if v_adet is null then raise exception 'Adetler 1 ile 100.000 arasında tam sayı olmalı (%).', v_ad; end if;
    v_tutar := case when jsonb_typeof(k -> 'tutar') = 'number' then round((k ->> 'tutar')::numeric, 2) end;
    v_urun := null;
    if k ->> 'urun_id' is not null then
      select id into v_urun from urunler where id::text = k ->> 'urun_id' and mekan_id = b.mekan_id;
      if v_urun is null then raise exception 'Satırlarda bu mekana ait olmayan bir ürün var.'; end if;
    end if;
    v_grup := case when v_fis is not null then 'F|' || to_char(v_tarih, 'YYYY-MM-DD') || '|' || v_fis   -- 40: fiş no günlük sıfırlanabilir
                   when v_zaman is not null then 'Z|' || to_char(v_zaman, 'YYYY-MM-DD HH24:MI:SS')
                   else 'T|' || v_tarih end || '|' || v_ad_k;
    v_anahtar := case when v_fis is not null then v_grup || '|' || v_tur
                      else v_grup || '|' || v_adet || '|' || coalesce(v_tutar::text, '') || '|' || v_tur end;
    insert into satis_satirlari (mekan_id, belge_id, anahtar, grup, fis_no, zaman, tarih, ad, ad_anahtar, urun_id, adet, tutar, tur)
      values (b.mekan_id, b.id, v_anahtar, v_grup, v_fis, v_zaman, v_tarih, v_ad, v_ad_k, v_urun, v_adet, v_tutar, v_tur)
      on conflict (mekan_id, anahtar) do nothing;
    if found then
      v_eklenen := v_eklenen + 1;
      if not v_tarih = any(v_gunler) then v_gunler := v_gunler || v_tarih; end if;
    else
      v_mukerrer := v_mukerrer + 1;
    end if;
  end loop;

  foreach v_gun in array v_gunler loop
    perform satis_gunu_yenile(b.mekan_id, v_gun, auth.uid(), v_giren_ad);
  end loop;

  for k in select value from jsonb_array_elements(coalesce(p_eslesmeler, '[]')) loop
    if jsonb_typeof(k) is distinct from 'object' then raise exception 'Geçersiz eşleşme.'; end if;
    v_ad_k := left(lower(trim(coalesce(k ->> 'ad', ''))), 200);
    if v_ad_k = '' then raise exception 'Geçersiz eşleşme.'; end if;
    v_urun := null;
    if k ->> 'urun_id' is not null then
      select id into v_urun from urunler where id::text = k ->> 'urun_id' and mekan_id = b.mekan_id;
      if v_urun is null then raise exception 'Eşleşmede bu mekana ait olmayan bir ürün var.'; end if;
    end if;
    insert into satis_eslesmeleri (mekan_id, ad_anahtar, urun_id) values (b.mekan_id, v_ad_k, v_urun)
      on conflict (mekan_id, ad_anahtar) do update set urun_id = excluded.urun_id, guncelleme = now();
  end loop;

  update belgeler set durum = 'tamam' where id = p_belge;
  return jsonb_build_object('eklenen', v_eklenen, 'mukerrer', v_mukerrer,
    'gunler', (select coalesce(jsonb_agg(d order by d), '[]') from unnest(v_gunler) d),
    'tarifsiz', coalesce((select jsonb_agg(distinct u.ad) from satis_satirlari s join urunler u on u.id = s.urun_id
                          where s.belge_id = p_belge and s.tur = 'satis'
                            and not exists (select 1 from tarif_surumleri t where t.urun_id = s.urun_id)), '[]'));
end $$;

create or replace function public._tr_gun(p date) returns text language sql immutable as $$
  select extract(day from p)::int || ' ' || (array['Ocak','Şubat','Mart','Nisan','Mayıs','Haziran','Temmuz','Ağustos','Eylül','Ekim','Kasım','Aralık'])[extract(month from p)::int]
$$;

-- Patron ya da kasa: raporu yükler. Çakışan gün varsa hiçbir şey yazılmaz.
create or replace function public.satis_yukle(p_satirlar jsonb, p_eslesmeler jsonb default '[]', p_dosya text default null)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_mekan uuid := coalesce(benim_mekanim(), kasa_mekani());
  v_ad text := coalesce((select ad from uyeler where user_id = auth.uid()), '?');
  v_gunler date[]; v_gun date; v_belge uuid; v_sonuc jsonb; v_cak text; v_ay text[] := array['Oca','Şub','Mar','Nis','May','Haz','Tem','Ağu','Eyl','Eki','Kas','Ara'];
begin
  if v_mekan is null or not (patron_muyum() or kasa_muyum()) then raise exception 'Satış raporunu yalnız patron ya da kasa yükleyebilir.'; end if;
  if jsonb_typeof(p_satirlar) is distinct from 'array' or jsonb_array_length(p_satirlar) = 0 then raise exception 'Raporda satış satırı yok.'; end if;
  perform pg_advisory_xact_lock(hashtext('satis_yukle:' || v_mekan::text));
  begin
    select coalesce(array_agg(distinct (x ->> 'tarih')::date), '{}') into v_gunler from jsonb_array_elements(p_satirlar) x;
  exception when others then raise exception 'Satırlardan birinin tarihi geçersiz.'; end;
  if cardinality(v_gunler) = 0 then raise exception 'Raporda tarih yok.'; end if;
  select string_agg(_tr_gun(g.tarih) || ' zaten ' || case when g.kapali then 'kapalı olarak işaretli' else 'yüklü' end
                    || ' (' || g.yukleyen_ad || ', ' || extract(day from g.zaman at time zone 'Europe/Istanbul')::int || ' '
                    || v_ay[extract(month from g.zaman at time zone 'Europe/Istanbul')::int] || ' '
                    || to_char(g.zaman at time zone 'Europe/Istanbul', 'HH24:MI') || ').', ' ' order by g.tarih)
    into v_cak from satis_gunleri g where g.mekan_id = v_mekan and g.aktif and g.tarih = any(v_gunler);
  if v_cak is not null then raise exception '% Değiştirmek için önce sil.', v_cak; end if;

  insert into belgeler (id, mekan_id, tur, kaynak, istek_id, dosya_ozeti, tedarikci_anahtar, durum, giren, giren_ad, irsaliye)
    values (gen_random_uuid(), v_mekan, 'satis_raporu', 'dosya', gen_random_uuid(),
            encode(sha256(convert_to(gen_random_uuid()::text || coalesce(p_dosya, ''), 'UTF8')), 'hex'), '', 'bekliyor', auth.uid(), v_ad, false)
    returning id into v_belge;
  perform set_config('servio.satis_yukle', '1', true);
  v_sonuc := satis_raporu_isle(v_belge, p_satirlar, p_eslesmeler);
  perform set_config('servio.satis_yukle', '', true);
  foreach v_gun in array v_gunler loop
    insert into satis_gunleri (mekan_id, tarih, belge_id, yukleyen, yukleyen_ad) values (v_mekan, v_gun, v_belge, auth.uid(), v_ad);
  end loop;
  return v_sonuc || jsonb_build_object('yuklenen_gunler', to_jsonb(v_gunler));
end $$;

-- Bir günü sil: satırlar silinen tablosuna taşınır, o günün stok düşümü kalkar; kim sildi kayıtta kalır.
create or replace function public.satis_gunu_sil(p_tarih date) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_mekan uuid := coalesce(benim_mekanim(), kasa_mekani());
  v_ad text := coalesce((select ad from uyeler where user_id = auth.uid()), '?');
  v_girisler uuid[];
begin
  if v_mekan is null or not (patron_muyum() or kasa_muyum()) then raise exception 'Satış kaydını yalnız patron ya da kasa silebilir.'; end if;
  perform pg_advisory_xact_lock(hashtext('satis_yukle:' || v_mekan::text));
  if not exists (select 1 from satis_gunleri where mekan_id = v_mekan and tarih = p_tarih and aktif) then
    raise exception 'Bu tarihte yüklü satış kaydı yok.';
  end if;
  perform set_config('servio.satis_sil', '1', true);
  select coalesce(array_agg(distinct giris_id) filter (where giris_id is not null), '{}') into v_girisler
    from satis_satirlari where mekan_id = v_mekan and tarih = p_tarih;
  insert into satis_satirlari_silinen select s.*, now(), auth.uid() from satis_satirlari s where s.mekan_id = v_mekan and s.tarih = p_tarih;
  delete from satis_satirlari where mekan_id = v_mekan and tarih = p_tarih;
  delete from malzeme_hareketleri where giris_id = any(v_girisler);
  delete from giris_kalemleri where giris_id = any(v_girisler);
  update girisler set iptal_zamani = now(), iptal_eden = auth.uid(), iptal_eden_ad = v_ad
    where id = any(v_girisler) and iptal_zamani is null;
  update satis_gunleri set aktif = false, silen = auth.uid(), silen_ad = v_ad, silme_zamani = now()
    where mekan_id = v_mekan and tarih = p_tarih and aktif;
  perform set_config('servio.satis_sil', '', true);
end $$;

-- "O gün kapalıydı": satış yok, eksik sayılmaz.
create or replace function public.satis_gunu_kapali(p_tarih date) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_mekan uuid := coalesce(benim_mekanim(), kasa_mekani());
  v_ad text := coalesce((select ad from uyeler where user_id = auth.uid()), '?');
begin
  if v_mekan is null or not (patron_muyum() or kasa_muyum()) then raise exception 'Bu işlemi yalnız patron ya da kasa yapabilir.'; end if;
  if p_tarih is null or p_tarih >= bugun() or p_tarih < bugun() - 366 then raise exception 'Tarih geçersiz.'; end if;
  perform pg_advisory_xact_lock(hashtext('satis_yukle:' || v_mekan::text));
  if exists (select 1 from satis_gunleri where mekan_id = v_mekan and tarih = p_tarih and aktif) then
    raise exception 'Bu tarihte zaten kayıt var. Değiştirmek için önce sil.';
  end if;
  insert into satis_gunleri (mekan_id, tarih, kapali, yukleyen, yukleyen_ad) values (v_mekan, p_tarih, true, auth.uid(), v_ad);
end $$;

-- Son N günün durumu (bugün hariç: bugünün raporu ertesi gün gelir).
create or replace function public.satis_gunleri_durumu(p_gun int default 14) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('tarih', d::date,
      'durum', case when g.id is null then 'eksik' when g.kapali then 'kapali' else 'yuklu' end,
      'yukleyen', g.yukleyen_ad, 'zaman', g.zaman) order by d desc), '[]')
  from generate_series(bugun() - least(greatest(p_gun, 1), 60), bugun() - 1, interval '1 day') d
  left join satis_gunleri g on g.mekan_id = coalesce(benim_mekanim(), kasa_mekani()) and g.tarih = d::date and g.aktif
  where coalesce(benim_mekanim(), kasa_mekani()) is not null and (patron_muyum() or kasa_muyum())
$$;

-- Kasa / patron için menü listesi ve hatırlanan kasa adları (yalnız ad; stok, fiyat, tarif yok).
create or replace function public.satis_urun_listesi() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'ad', ad, 'aktif', aktif)), '[]')
  from urunler where mekan_id = coalesce(benim_mekanim(), kasa_mekani()) and (patron_muyum() or kasa_muyum())
$$;
create or replace function public.satis_eslesme_listesi() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('ad_anahtar', ad_anahtar, 'urun_id', urun_id)), '[]')
  from satis_eslesmeleri where mekan_id = coalesce(benim_mekanim(), kasa_mekani()) and (patron_muyum() or kasa_muyum())
$$;

-- ======================= KAYIP (fire) DEĞİŞTİRİLEMEZ =======================
create or replace function public.kayip_degismez() returns trigger language plpgsql as $$
begin
  if old.tur = 'fire' and (new.iptal_zamani is distinct from old.iptal_zamani or new.tarih is distinct from old.tarih
      or new.aciklama is distinct from old.aciklama or new.giren is distinct from old.giren) then
    raise exception 'Kayıp kaydı silinemez ve değiştirilemez.';
  end if;
  -- Satır bazlı satış günü yalnız "satış günü sil" ile kalkar (satis_gunleri ile tutarlı kalsın).
  if old.tur = 'satis' and old.iptal_zamani is null and new.iptal_zamani is not null
     and coalesce(current_setting('servio.satis_sil', true), '') <> '1'
     and exists (select 1 from satis_satirlari s where s.giris_id = old.id) then
    raise exception 'Satış günü bu şekilde silinmez: Satış raporu ekranından günü sil.';
  end if;
  return new;
end $$;
drop trigger if exists kayip_degismez_tetik on public.girisler;
create trigger kayip_degismez_tetik before update on public.girisler for each row execute function public.kayip_degismez();

-- ======================= KAYIP ÖZETİ =======================
-- Bir sayım dönemi için: kayıtlı kayıp (zayi · ikram · kırılan, TL), açıklanamayan fark (TL), kayıt oranı.
create or replace function public.kayip_hesap(p_sayim uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  v_mekan uuid := benim_mekanim();
  sf jsonb; v_bas date; v_bit date;
  v_zayi numeric; v_ikram numeric; v_kirilan numeric; v_kayitli numeric; v_acik numeric; v_oran numeric;
  v_eksik jsonb;
begin
  sf := stok_farki(p_sayim);
  if sf ->> 'durum' <> 'tamam' then return jsonb_build_object('durum', 'sayim_yok'); end if;
  v_bas := nullif(sf ->> 'baslangic', '')::date; v_bit := (sf ->> 'bitis')::date;
  if v_bas is null then return jsonb_build_object('durum', 'ilk_sayim', 'sayim_id', sf ->> 'sayim_id', 'bitis', v_bit); end if;

  select coalesce(sum(tl) filter (where k = 'zayi'), 0), coalesce(sum(tl) filter (where k = 'ikram'), 0),
         coalesce(sum(tl) filter (where k = 'kirilan'), 0)
    into v_zayi, v_ikram, v_kirilan
  from (select case when g.aciklama ~* '^[iİ]kram' then 'ikram' when g.aciklama ~* '^k[ıi]r[ıi]lan' then 'kirilan' else 'zayi' end k,
               h.miktar * coalesce(malzeme_birim_maliyet(h.malzeme_id, v_bit), 0) tl
        from malzeme_hareketleri h join girisler g on g.id = h.giris_id
        where g.mekan_id = v_mekan and g.tur = 'fire' and g.iptal_zamani is null and g.tarih > v_bas and g.tarih <= v_bit) x;
  v_zayi := round(v_zayi, 2); v_ikram := round(v_ikram, 2); v_kirilan := round(v_kirilan, 2);
  v_kayitli := v_zayi + v_ikram + v_kirilan;
  v_acik := round(abs((sf ->> 'toplam_acik_tl')::numeric), 2);

  select coalesce(jsonb_agg(to_char(d, 'YYYY-MM-DD') order by d), '[]') into v_eksik
    from generate_series(v_bas + 1, v_bit, interval '1 day') d
    where not exists (select 1 from satis_gunleri g where g.mekan_id = v_mekan and g.tarih = d::date and g.aktif);

  if jsonb_array_length(v_eksik) = 0 and v_kayitli + v_acik > 0 then v_oran := round(v_kayitli / (v_kayitli + v_acik) * 100, 0); end if;
  return jsonb_build_object('durum', case when jsonb_array_length(v_eksik) > 0 then 'satis_eksik' else 'tamam' end,
    'sayim_id', sf ->> 'sayim_id', 'baslangic', v_bas, 'bitis', v_bit, 'eksik_gunler', v_eksik,
    'zayi', v_zayi, 'ikram', v_ikram, 'kirilan', v_kirilan, 'kayitli', v_kayitli,
    'aciklanamayan', case when jsonb_array_length(v_eksik) = 0 then v_acik end,
    'toplam', case when jsonb_array_length(v_eksik) = 0 then v_kayitli + v_acik end,
    'kayit_orani', v_oran,
    'sayimlar', sf -> 'sayimlar',
    'malzemeler', case when jsonb_array_length(v_eksik) = 0 then
        coalesce((select jsonb_agg(jsonb_build_object('malzeme_id', x ->> 'malzeme_id', 'ad', x ->> 'ad', 'birim', x ->> 'birim',
                    'fark', (x ->> 'fark')::numeric, 'fark_tl', (x ->> 'fark_tl')::numeric) order by (x ->> 'fark_tl')::numeric)
                  from jsonb_array_elements(sf -> 'satirlar') x where (x ->> 'fark_tl')::numeric < 0), '[]') else '[]'::jsonb end);
end $$;

create or replace function public.kayip_ozeti(p_sayim uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v jsonb; v_once uuid; v_o jsonb; v_son date;
begin
  if benim_mekanim() is null or not patron_muyum() then raise exception 'Bu özeti yalnızca patron görebilir.'; end if;
  v := kayip_hesap(p_sayim);
  select max(tarih) into v_son from girisler where mekan_id = benim_mekanim() and tur = 'sayim' and iptal_zamani is null;
  v := v || jsonb_build_object('son_sayim', v_son);
  if v ->> 'durum' in ('tamam', 'satis_eksik') then
    select (x ->> 'id')::uuid into v_once from jsonb_array_elements(v -> 'sayimlar') with ordinality t(x, i)
      where (x ->> 'genis')::boolean and (x ->> 'tarih')::date < (v ->> 'bitis')::date order by i limit 1;
    if v_once is not null then
      v_o := kayip_hesap(v_once);
      v := v || jsonb_build_object('onceki_oran', v_o -> 'kayit_orani', 'onceki_toplam', v_o -> 'toplam');
    end if;
  end if;
  return v - 'sayimlar';
end $$;

-- Kayıt listesi (açıklanamayan farka dokununca "hesaba giren kayıtlar").
create or replace function public.kayip_kayitlari(p_bas date, p_bit date) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('tarih', g.tarih, 'ad', m.ad, 'birim', m.birim, 'miktar', h.miktar, 'giren_ad', g.giren_ad,
    'neden', case when g.aciklama ~* '^[iİ]kram' then 'ikram' when g.aciklama ~* '^k[ıi]r[ıi]lan' then 'kirilan' else 'zayi' end,
    'tl', round(h.miktar * coalesce(malzeme_birim_maliyet(h.malzeme_id, p_bit), 0), 2)) order by g.tarih desc, g.olusturma desc), '[]')
  from malzeme_hareketleri h join girisler g on g.id = h.giris_id join malzemeler m on m.id = h.malzeme_id
  where g.mekan_id = benim_mekanim() and patron_muyum() and g.tur = 'fire' and g.iptal_zamani is null and g.tarih > p_bas and g.tarih <= p_bit
$$;

-- ======================= BARİSTA: kendi girişlerinin durumu (sonuç yok) =======================
create or replace function public.benim_girislerim() returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('bugun', bugun(),
    'son_mal', (select max(tarih) from girisler where mekan_id = benim_mekanim() and tur = 'fatura' and iptal_zamani is null),
    'son_kayip', (select max(tarih) from girisler where mekan_id = benim_mekanim() and tur = 'fire' and iptal_zamani is null),
    'son_sayim', (select max(tarih) from girisler where mekan_id = benim_mekanim() and tur = 'sayim' and iptal_zamani is null),
    'bugun_mal', (select count(*) from girisler where mekan_id = benim_mekanim() and tur = 'fatura' and iptal_zamani is null and tarih = bugun()),
    'bugun_kayip', (select count(*) from girisler where mekan_id = benim_mekanim() and tur = 'fire' and iptal_zamani is null and tarih = bugun()))
  where benim_mekanim() is not null
$$;

revoke all on function public.kasa_mekani(), public.kasa_muyum(), public.kasa_davet_kodu(), public.kasa_davet_kodu_yenile(),
  public.satis_yukle(jsonb, jsonb, text), public.satis_gunu_sil(date), public.satis_gunu_kapali(date), public.satis_gunleri_durumu(int),
  public.satis_urun_listesi(), public.satis_eslesme_listesi(), public.kayip_hesap(uuid), public.kayip_ozeti(uuid),
  public.kayip_kayitlari(date, date), public.benim_girislerim(), public.satis_raporu_isle_v26(uuid, jsonb, jsonb) from public, anon;
grant execute on function public.kasa_mekani(), public.kasa_muyum(), public.kasa_davet_kodu(), public.kasa_davet_kodu_yenile(),
  public.satis_yukle(jsonb, jsonb, text), public.satis_gunu_sil(date), public.satis_gunu_kapali(date), public.satis_gunleri_durumu(int),
  public.satis_urun_listesi(), public.satis_eslesme_listesi(), public.kayip_ozeti(uuid),
  public.kayip_kayitlari(date, date), public.benim_girislerim() to authenticated;
revoke all on function public.satis_raporu_isle_v26(uuid, jsonb, jsonb), public.kayip_hesap(uuid), public.kayip_degismez() from authenticated;

commit;
