import { createClient } from '@supabase/supabase-js';
import { randomUUID } from 'node:crypto';
import { writeFileSync, mkdirSync } from 'node:fs';
import { join } from 'node:path';
const ENDPOINT = process.env.SIM_URL || 'http://localhost:8791';
const OUT = new URL('./', import.meta.url).pathname.replace(/^\/([A-Z]:)/, '$1');
const password = randomUUID() + 'Aa1';
const clients = {};
const log = [];
const raw = async (sb, name, args={}) => { const r=await sb.rpc(name,args); if(r.error) throw Error(`${name}: ${r.error.message}`); return r.data; };
async function account(key, email) { const sb=createClient(ENDPOINT,'yerel',{auth:{persistSession:false,autoRefreshToken:false}}); let r=await sb.auth.signUp({email,password}); if(r.error) throw r.error; r=await sb.auth.signInWithPassword({email,password}); if(r.error) throw r.error; clients[key]=sb; return sb; }
const owner=await account('owner','owner@demo-kafe.invalid');
await raw(owner,'mekan_olustur',{p_mekan_ad:'Demo Kafe Alanya',p_ad:'Patron'});
const venue=(await owner.from('mekanlar').select('id,davet_kodu').single()).data;
for(const [key,name] of [['manager','Müdür adayı'],['b1','Deniz'],['b2','Ece'],['b3','Mert'],['b4','Sena']]) {const sb=await account(key,`${key}@demo-kafe.invalid`);await raw(sb,'mekana_katil',{p_kod:venue.davet_kodu,p_ad:name});}
const other=await account('other','other@demo-kafe.invalid'); await raw(other,'mekan_olustur',{p_mekan_ad:'Demo Kafe Alanya İkinci Mekan',p_ad:'İkinci Patron'});
const ING=[['milk','Süt','ml',48,120000],['espresso','Espresso çekirdeği','g',980,30000],['filter','Filtre kahve','g',820,10000],['syrup','Vanilya şurubu','ml',640,12000],['icecream','Dondurma','ml',360,60000],['water','Su 50 cl','adet',12,800],['soda','Maden suyu','adet',17,600],['bread','Sandviç ekmeği','adet',11,200],['ham','Jambon','g',460,5000],['turkey','Hindi füme','g',510,5000],['rocket','Roka','g',160,3000],['olive','Zeytin','g',240,3000]];
for(const [key,ad,birim,fiyat] of ING){const r=await owner.from('malzemeler').insert({ad,birim,fiyat}).select('id').single();if(r.error)throw r.error; ING.find(x=>x[0]===key).push(r.data.id);}
const ids=Object.fromEntries(ING.map(x=>[x[0],x[5]]));
const rec={
 Espresso:{espresso:18},Americano:{espresso:18},Latte:{espresso:18,milk:200},Cappuccino:{espresso:18,milk:150},'Flat White':{espresso:18,milk:150},'Filtre Kahve':{filter:15},'Vanilyalı Latte':{espresso:18,milk:200,syrup:20},'Dondurmalı Kahve':{espresso:18,milk:200,icecream:60},'Buzlu Latte':{espresso:18,milk:250},Su:{water:1},'Maden Suyu':{soda:1},'Jambonlu Sandviç':{bread:1,ham:45,rocket:10,olive:10},'Hindi Füme Sandviç':{bread:1,turkey:45,rocket:10,olive:10}
};
const actualRec=structuredClone(rec);actualRec['Buzlu Latte'].milk=150;
const product={};for(const [ad,recipe] of Object.entries(rec)){product[ad]=await raw(owner,'urun_kaydet',{p_id:null,p_ad:ad,p_kalemler:Object.entries(recipe).map(([k,miktar])=>({malzeme_id:ids[k],miktar}))});}
const physical=Object.fromEntries(ING.map(x=>[x[0],x[4]]));
const count=async (date,who=owner)=>raw(who,'giris_kaydet_tek',{p_istek:randomUUID(),p_tur:'sayim',p_tarih:date,p_aciklama:null,p_kalemler:ING.map(x=>({malzeme_id:ids[x[0]],miktar:Math.round(physical[x[0]]*1000)/1000}))});
await count('2026-11-02');
await raw(owner,'mekan_ayar_kaydet',{p_sayim_sikligi:7,p_fark_esigi:5,p_fark_siniri_tl:500});
const shifts=[];const days=[];const peak={7:3,8:9,9:9,10:5,11:4,12:4,13:4,14:4,15:4,16:5,17:8,18:9,19:8,20:5,21:4,22:2};
const drinkNames=['Espresso','Americano','Latte','Cappuccino','Flat White','Filtre Kahve','Vanilyalı Latte','Dondurmalı Kahve','Buzlu Latte','Su','Maden Suyu'];
const drinkWeight=[8,13,25,14,7,9,8,6,6,2,2];
const totals=[216,228,205,232,342,371,219,224,218,207,231,354,328,211];
const milkLeakDays=[];const salesFiles=[];let totalDrinks=0;
for(let d=0;d<14;d++){
 const date=`2026-11-${String(3+d).padStart(2,'0')}`; const dayTotal=totals[d];totalDrinks+=dayTotal;
 const morning=['b1','b2','b3','b4'][d%4]; const evening=['b3','b4','b1','b2'][d%4];shifts.push({date,morning:`${morning} 07–15`,evening:`${evening} 15–23`});
 if(evening==='b3'){physical.milk-=1500;milkLeakDays.push(date);}
 if(d===7)physical.milk-=3000;
 // Mal girişleri: üç günlük süt; haftalık diğer mallar. Biçimler test/kabul belgelerine benzer, marka içermez.
 const goods=[];if([0,3,6,9,12].includes(d))goods.push(['milk',80000,48,'SÜT 1 L', 'Süt Tedarikçisi']);
 if([0,7].includes(d))goods.push(['espresso',20000,980,'ESPRESSO ÇEKİRDEĞİ 1 KG','Kahve Tedarikçisi'],['filter',6000,820,'FİLTRE KAHVE 1 KG','Kahve Tedarikçisi'],['icecream',30000,d>=7?388.8:360,'DONDURMA 5 L','Dondurma Tedarikçisi']);
 if([2,9].includes(d))goods.push(['syrup',9000,640,'VANİLYA ŞURUBU 750 ML*12','Şurup Tedarikçisi'],['water',500,12,'SU 50 CL 24LÜ','Toptancı'],['soda',300,17,'MADEN SUYU 20Lİ','Toptancı']);
 if([4,11].includes(d))goods.push(['bread',150,11,'SANDVİÇ EKMEĞİ','Toptancı'],['ham',4000,460,'JAMBON KG','Toptancı'],['turkey',4000,510,'HİNDİ FÜME KG','Toptancı'],['rocket',2000,160,'ROKA KG','Manav'],['olive',2000,240,'ZEYTİN KG','Manav']);
 for(const [key,qty,price,label,supplier] of goods){physical[key]+=qty; const p={istek_id:randomUUID(),tur:'fatura',kaynak:'xml',fatura_no:`${date}-${key}`,tedarikci:supplier,tarih:date,teslim_tarihi:date,toplamlar:{genel:Math.round(qty*price/(ING.find(x=>x[0]===key)[2]==='adet'?1:1000)*100)/100},satirlar:[{metin:label,miktar:qty,birim:ING.find(x=>x[0]===key)[2],tutar_dahil:Math.round(qty*price/(ING.find(x=>x[0]===key)[2]==='adet'?1:1000)*100)/100,sinif:'eslesti',malzeme_id:ids[key],carpan:1,barista_onayi:true,sayim:'sayildi',gelen_miktar:qty,teslimat:'tam'}]};
  try{const r=await raw(owner,'belge_kaydet',{p});log.push({date,type:'delivery',key,result:r});}catch(e){log.push({date,type:'delivery-error',key,error:e.message});}
 }
 const productCount={};const rows=[];let fi=0;const hourWeight=Object.values(peak).reduce((a,b)=>a+b,0);
 for(const [hour,w] of Object.entries(peak)){const hTotal=Math.round(dayTotal*w/hourWeight); for(let i=0;i<drinkNames.length;i++){const n=Math.round(hTotal*drinkWeight[i]/100);if(!n)continue;const ad=drinkNames[i];productCount[ad]=(productCount[ad]||0)+n;rows.push({tarih:date,zaman:`${date} ${String(hour).padStart(2,'0')}:30:00`,fis_no:String(++fi),ad,ad_anahtar:ad.toLocaleLowerCase('tr-TR'),urun_id:product[ad],adet:n,tur:'satis'});}}
 for(const ad of ['Jambonlu Sandviç','Hindi Füme Sandviç']){const n=dayTotal>300?13:8;productCount[ad]=n;rows.push({tarih:date,zaman:`${date} 13:00:00`,fis_no:String(++fi),ad,ad_anahtar:ad.toLocaleLowerCase('tr-TR'),urun_id:product[ad],adet:n,tur:'satis'});}
 for(const [ad,n] of Object.entries(productCount))for(const [key,qty] of Object.entries(actualRec[ad]))physical[key]-=qty*n;
 const csv=['Tarih;Saat;Fiş No;Ürün;Adet',...rows.map(r=>`${date};${r.zaman.slice(11,16)};${r.fis_no};${r.ad};${r.adet}`)].join('\n');const filename=`z-raporu-${date}.csv`;writeFileSync(join(OUT,filename),csv);salesFiles.push({date,filename,rows:rows.length,drinks:Object.entries(productCount).filter(([k])=>drinkNames.includes(k)).reduce((a,[,v])=>a+v,0)});
 if(d!==8){ // 11 Kasım raporu bilinçli olarak yüklenmez.
  const sb=clients[evening];const path=`${venue.id}/${randomUUID()}/${filename}`;let up=await sb.storage.from('fatura-belgeleri').upload(path,new Blob([csv]),{contentType:'text/csv'});if(up.error)log.push({date,type:'upload-error',error:up.error.message});
  else {try{const b=await raw(sb,'belge_kaydet',{p:{istek_id:randomUUID(),tur:'satis_raporu',kaynak:'dosya',dosyalar:[path]}}); const r=await raw(owner,'satis_raporu_isle',{p_belge:b.id,p_satirlar:rows,p_eslesmeler:[]});log.push({date,type:'sales',barista:evening,result:r});}catch(e){log.push({date,type:'sales-error',error:e.message});}}
 }
 if([2,5,10,12].includes(d)){const qty=300;physical.milk-=qty;try{await raw(owner,'giris_kaydet_tek',{p_istek:randomUUID(),p_tur:'fire',p_tarih:date,p_aciklama:'Dökülme',p_kalemler:[{malzeme_id:ids.milk,miktar:qty}]});}catch(e){log.push({date,type:'fire-error',error:e.message});}}
 if(d===3||(d===13 && !process.env.SKIP_FINAL_COUNT)){try{await count(date,d===13?clients.b2:owner);log.push({date,type:'count',physicalMilk:physical.milk,report:await raw(owner,'stok_farki',{})});}catch(e){log.push({date,type:'count-error',error:e.message});}}
 days.push({date,total:dayTotal,productCount,physicalMilk:physical.milk,evening});
}
const checks={};for(const name of ['stok_farki','acik_trendi','gunluk_kontrol','fiyat_degisimleri','sayim_talebi'])try{checks[name]=await raw(owner,name,{});}catch(e){checks[name]={error:e.message};}
const bar=clients.b1;
for(const [name,fn] of [['barista_stok_farki',()=>bar.rpc('stok_farki',{})],['barista_fiyatlar',()=>bar.rpc('malzeme_fiyatlari',{})],['barista_ozet',()=>bar.rpc('gunluk_kontrol',{})],['baska_mekan_urun',()=>other.from('urunler').select('*').eq('mekan_id',venue.id)],['baska_mekan_sayim',()=>other.rpc('stok_farki',{p_sayim:log.find(x=>x.type==='count')?.report?.sayimlar?.at(-1)?.id??randomUUID()})]]){const r=await fn();checks[name]={error:r.error?.message??null,data:r.data};}
writeFileSync(join(OUT,'cevap-anahtari.json'),JSON.stringify({period:'2026-11-03..2026-11-16',shifts,days,milkLeakDays,unloggedSpill:'2026-11-10: 3000 ml',missingZ:'2026-11-11',lateCount:'2026-11-13 due / 2026-11-16 actual',wrongRecipe:'Buzlu Latte 250 ml entered / 150 ml actual',actualDrinks:salesFiles.reduce((n,x)=>n+x.drinks,0),physical},null,2));
writeFileSync(join(OUT,'sonuclar.json'),JSON.stringify({venue,log,checks,salesFiles},null,2));
writeFileSync(join(OUT,'hesaplar.json'),JSON.stringify({password,emails:{owner:'owner@demo-kafe.invalid',manager:'manager@demo-kafe.invalid',b1:'b1@demo-kafe.invalid',b2:'b2@demo-kafe.invalid',b3:'b3@demo-kafe.invalid',b4:'b4@demo-kafe.invalid',other:'other@demo-kafe.invalid'}},null,2));
console.log(JSON.stringify({totalDrinks,shifts:shifts.length,leakDays:milkLeakDays.length,errors:log.filter(x=>x.error).length,sales:salesFiles.length,checks:Object.fromEntries(Object.entries(checks).map(([k,v])=>[k,!!v?.error]))}));



