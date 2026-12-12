-- Çekirdek demo (yalnız yerel): kasa hesabı, bu haftanın kayıp kayıtları, eksik bir satış günü. 42 kurulduktan sonra çalışır.
reset role;
insert into auth.users values ('d0000000-0000-4000-8000-000000000009', 'kasa@demo.kafe');
select set_config('request.jwt.claim.sub', 'd0000000-0000-4000-8000-000000000001', false),
       set_config('request.jwt.claim.email', 'patron@demo.kafe', false);
set role authenticated;
select public.kasa_davet_kodu() as kkod \gset
select set_config('request.jwt.claim.sub', 'd0000000-0000-4000-8000-000000000009', false),
       set_config('request.jwt.claim.email', 'kasa@demo.kafe', false);
select public.mekana_katil(:'kkod', 'Elif');
select set_config('request.jwt.claim.sub', 'd0000000-0000-4000-8000-000000000001', false),
       set_config('request.jwt.claim.email', 'patron@demo.kafe', false);
-- Bu haftanın (son sayımdan sonra) kayıtları: kayıtlı kayıp
do $$
declare v_sut uuid; v_kahve uuid; v_son date;
begin
  select max(tarih) into v_son from girisler where tur = 'sayim' and iptal_zamani is null;
  select id into v_sut from malzemeler where ad ilike 'süt%' order by ad limit 1;
  select id into v_kahve from malzemeler where ad ilike '%çekirdeği%' or ad ilike 'kahve%' order by ad limit 1;
  perform giris_kaydet('fire', least(v_son - 1, bugun() - 1), 'Zayi', jsonb_build_array(jsonb_build_object('malzeme_id', v_sut, 'miktar', 2000)));
  perform giris_kaydet('fire', least(v_son - 2, bugun() - 2), 'İkram', jsonb_build_array(jsonb_build_object('malzeme_id', v_sut, 'miktar', 800)));
  perform giris_kaydet('fire', least(v_son - 3, bugun() - 3), 'Kırılan', jsonb_build_array(jsonb_build_object('malzeme_id', v_kahve, 'miktar', 150)));
end $$;
reset role;
