import { createClient } from '@supabase/supabase-js';
import { readFileSync,writeFileSync } from 'node:fs';
const dir=new URL('./',import.meta.url),a=JSON.parse(readFileSync(new URL('hesaplar.json',dir),'utf8')),out=[];
async function login(k){const s=createClient('http://localhost:8791','yerel',{auth:{persistSession:false,autoRefreshToken:false}});const r=await s.auth.signInWithPassword({email:a.emails[k],password:a.password});if(r.error)throw r.error;return s;}
const owner=await login('owner'),bar=await login('b1'),manager=await login('manager'),other=await login('other');
const venue=JSON.parse(readFileSync(new URL('sonuclar.json',dir),'utf8')).venue.id;
async function check(name,p){const r=await p;out.push({name,error:r.error?.message??null,empty:!r.data||(Array.isArray(r.data)&&r.data.length===0)||r.data?.durum==='sayim_yok',sample:JSON.stringify(r.data)?.slice(0,180)});}
await check('barista fiyat kolonu',bar.from('malzemeler').select('id,ad,fiyat').limit(1));
await check('barista özet',bar.rpc('gunluk_kontrol'));
await check('barista stok farkı',bar.rpc('stok_farki'));
await check('barista sayım iste',bar.rpc('sayim_iste'));
await check('müdür adayı özet',manager.rpc('gunluk_kontrol'));
await check('müdür adayı fark',manager.rpc('stok_farki'));
await check('başka mekan ürün',other.from('urunler').select('id,ad').eq('mekan_id',venue));
await check('başka mekan giriş',other.from('girisler').select('id,tur').eq('mekan_id',venue));
await check('başka mekan mekan kaydı',other.from('mekanlar').select('id,ad,davet_kodu').eq('id',venue));
await check('başka mekan rapor',other.rpc('stok_farki',{p_sayim:JSON.parse(readFileSync(new URL('sonuclar.json',dir),'utf8')).checks.stok_farki.sayim_id}));
writeFileSync(new URL('yetki-sonuclar.json',dir),JSON.stringify(out,null,2));console.log(JSON.stringify(out));
