-- 42'yi geri alır. Kasa üyesi varsa önce kaldırılmalı (rol kısıtı). Veri silinmez; yeni tablolar yerinde kalır.
begin;
delete from public.uyeler where rol = 'kasa';
alter table public.uyeler drop constraint if exists uyeler_rol_check;
alter table public.uyeler add constraint uyeler_rol_check check (rol in ('patron', 'barista'));
create or replace function public.benim_mekanim() returns uuid
language sql stable security definer set search_path = public as $$
  select mekan_id from public.uyeler where user_id = auth.uid()
$$;
drop trigger if exists kayip_degismez_tetik on public.girisler;
drop function if exists public.kayip_degismez();
drop policy if exists uyeler_kendi on public.uyeler;
drop policy if exists mekan_kasa on public.mekanlar;
drop function if exists public.satis_yukle(jsonb, jsonb, text), public.satis_gunu_sil(date), public.satis_gunu_kapali(date),
  public.satis_gunleri_durumu(int), public.satis_urun_listesi(), public.satis_eslesme_listesi(), public.kayip_ozeti(uuid),
  public.kayip_hesap(uuid), public.kayip_kayitlari(date, date), public.benim_girislerim(), public.kasa_davet_kodu(),
  public.kasa_davet_kodu_yenile(), public._tr_gun(date), public.kasa_muyum(), public.kasa_mekani();
-- mekana_katil ve satis_raporu_isle_v26'yı 01 ve 40'taki tanımlarıyla yeniden oluştur (sql/01 ve sql/40'tan).
commit;
