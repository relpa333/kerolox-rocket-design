# Kerolox Apogee Rekoru — Tasarım Denklemleri ve Çözüm Akışı

**Sabit girdiler:** Apogee = 30.480 m (100.000 ft) | Yakıt: RP-1/LOX | O/F = 2.56 | D = 25 cm | m0 ≤ 100 kg

Bu doküman yukarıdaki akış diyagramının **her kutusunu** açar: o adımda hangi değişkenler bilinmeli, hangi denklemle bulunur, çıktısı bir sonraki adıma nasıl girdi olur. Sıra önemli — bu bir "önce şunu çöz, çıkan sayıyla şunu çöz" zinciridir, ama 3-6. adımlar arasında **iterasyon** gerekir (ilk turda tahmini Isp ile başlarsınız, sonda gerçek değerle geri dönersiniz).

---

## ADIM 1 — Sabit girdiler (verilen)
Değişken yok, sadece tanım: apogee hedefi h_apogee, O/F, D_gövde, m0_max. Bunlara ek olarak şimdi karar vermeniz gereken tek şey **başlangıç varsayımı**: bir T/W_kalkış (kalkış itki/ağırlık oranı) seçin — amatör sıvı roketlerde tipik **5-8** aralığı. Bu değeri Adım 4'te kullanacaksınız, gerekirse sonradan değiştirip tüm zinciri tekrar çalıştırırsınız.

---

## ADIM 2 — Gerekli ΔV ve kütle oranı

**Bulunacak değişkenler:** ΔV_gerekli, kütle oranı (m0/mf), mp (propellant kütlesi), md (dry kütle)

**Denklem zinciri:**

1. Kayıpsız (ideal) apogee için gereken burnout hızı, enerji korunumu ile:
   ```
   v_burnout² = 2·g·(h_apogee − h_burnout)
   ```
   h_burnout burnout irtifası (bilinmiyor, ilk turda 0 varsayılır, sonra Adım 7'deki simülasyondan güncellenir).

2. Gerçek ΔV, kayıplarla:
   ```
   ΔV_gerekli = v_burnout + ΔV_yerçekimi_kaybı + ΔV_sürüklenme_kaybı
   ```
   Bu iki kayıp **kapalı formda çözülmez** — dikey uçuşta yerçekimi kaybı ≈ g·t_yanma, sürüklenme kaybı ise hıza ve irtifaya bağlı integral olduğu için sayısal entegrasyon (Adım 7) gerektirir. İlk iterasyon için kaba tahmin: ΔV_kayıp_toplam ≈ %15-25 fazlası (amatör sondaj roketleri için tipik bant).

3. **Tsiolkovsky roket denklemi** (bu adımın kalbi):
   ```
   ΔV_ideal = Isp · g0 · ln(m0/mf)
   →  m0/mf = exp(ΔV_gerekli / (Isp·g0))
   ```
   Isp burada **henüz bilinmiyor** — Adım 3'ten gelecek. İlk turda literatür değeri kullanın (kerolox pressure-fed için ~220-240 s makul başlangıç tahmini), Adım 3 sonucu farklı çıkarsa buraya geri dönüp tekrar hesaplayın.

4. Kütle dağılımı:
   ```
   mf = m0/(m0/mf)          (burnout kütlesi = dry kütle + kalan yakıt, basit modelde mf≈md)
   mp = m0 − md
   ```

**Çıktı:** mp, md (ör. önceki analizde mp≈57 kg, md≈43 kg çıkmıştı) → Adım 5 ve 6'ya girdi.

---

## ADIM 3 — Motor performansı (Pc, ε → Isp)

**Bulunacak değişkenler:** Tc, γ, MW (yanma gazı özellikleri), c*, Cf, Isp_ideal, Isp_teslim

**Adım 3a — Yanma termokimyası:**
Tc, γ, MW; O/F ve Pc'nin bir fonksiyonudur ve **kapalı formda hesaplanamaz** — kimyasal denge (equilibrium) çözümü gerekir. Bunun için:
- **NASA CEA** (ücretsiz, web tabanlı) veya **RPA (Rocket Propulsion Analysis)** yazılımına O/F=2.56 ve seçtiğiniz Pc'yi girip Tc, γ, MW, c* çıktısını alın — bu proje için **yapmanız gereken ilk somut hesap işlemi budur.**
- Referans (kerolox, O/F~2.56, yaklaşık): Tc≈3670 K, γ≈1.24, MW≈21.9 g/mol → bunlar bizim önceki analizde kullandığımız değerlerdi, CEA çıktınızla teyit edin.

**Adım 3b — Karakteristik hız:**
```
c* = √(γ·R·Tc) / [γ·√((2/(γ+1))^((γ+1)/(γ-1)))]      ,  R = R_u/MW
```

**Adım 3c — Genişleme oranı seçimi (ε) ve nozzle akışı:**
Deniz seviyesinde ayrılma (flow separation) yaşamamak için **ε'yi deniz seviyesi optimumuna göre seçin** (Pe=Pa):
```
Me = √[ (2/(γ-1)) · ((Pc/Pa)^((γ-1)/γ) − 1) ]
ε = (1/Me)·[(2/(γ+1))·(1+((γ-1)/2)Me²)]^((γ+1)/(2(γ-1)))
```
Bu, Pc seçiminize bağlı bir çıktıdır (bkz. önceki mesajdaki Panel 1 — Pc=20-35 bar için ε≈3.4-5.0).

**Adım 3d — İtki katsayısı ve Isp:**
```
Pe/Pc = (1+((γ-1)/2)Me²)^(−γ/(γ-1))
Cf = √[ (2γ²/(γ-1))·(2/(γ+1))^((γ+1)/(γ-1))·(1−(Pe/Pc)^((γ-1)/γ)) ] + ε·(Pe−Pa)/Pc
Isp_ideal = c*·Cf / g0
```

**Adım 3e — Gerçek (teslim edilen) Isp:**
```
Isp_teslim = Isp_ideal · η_c* · η_Cf
```
η_c* (yanma verimliliği, enjektör kalitesine bağlı) amatör pressure-fed motorlarda tipik **0.88-0.95**; η_Cf (nozzle sürtünme/ıraksama kaybı) tipik **0.95-0.98**. Gerçek değeri ancak **statik ateşleme testi** ile ölçersiniz (Adım 8'e bağlanır — geri besleme).

**Çıktı:** Isp_teslim → Adım 2'ye geri besleyin (kütle oranını güncelleyin), ayrıca Cf, Pc, c* → Adım 4'e girdi.

---

## ADIM 4 — İtki, kütle debisi, yanma süresi, boğaz alanı

**Bulunacak değişkenler:** F (itki), mdot (kütle debisi), t_yanma, At (boğaz alanı), Dt

**Denklemler:**
```
F0 = T/W_kalkış · m0 · g0                    (Adım 1'de seçtiğiniz T/W ile)
mdot = F0 / (Isp_teslim · g0)
t_yanma = mp / mdot
At = F0 / (Cf · Pc)
Dt = √(4·At/π)
```

Bu adımda ayrıca **enjektör basınç düşümü** kararını verin: ΔP_enjektör ≈ %15-25 · Pc (kararlı yanma / "chugging" önleme için gerekli — düşük ΔP dengesiz yanmaya yol açar).

**Çıktı:** F0, mdot, t_yanma, At → Adım 5 (tank boyutlandırma, ayrıca chamber/enjektör tasarımı) ve Adım 6'ya girdi.

---

## ADIM 5 — Tank, basınçlandırma ve chamber geometrisi

**5a — Propellant kütle bölüşümü (O/F'den):**
```
m_LOX = mp · O/F/(O/F+1)      m_RP1 = mp · 1/(O/F+1)
```

**5b — Tank hacmi ve boyutu** (D_gövde=25cm sabit, ρ_LOX≈1141 kg/m³, ρ_RP1≈810 kg/m³):
```
V_prop = m_LOX/ρ_LOX + m_RP1/ρ_RP1
V_tank = V_prop · (1 + f_ullage)        f_ullage tipik 0.03-0.10
L_tank = V_tank / (π/4 · D_tank_iç²)     (silindirik gövde + yarım küre kapak düzeltmesiyle)
```

**5c — Besleme/tank basıncı:**
```
P_feed = Pc + ΔP_enjektör + ΔP_hat_kayıpları
```
ΔP_hat_kayıpları boru çapı, uzunluk, vana sayısına bağlı — Darcy-Weisbach ile veya basitçe %5-10·Pc olarak öngörülebilir.

**5d — Basınçlandırma gazı miktarı** (ideal gaz, regüle edilmiş sabit basınç varsayımı):
```
n_gaz = (P_feed · V_prop) / (R_gaz · T_gaz)
```
He seçilirse daha hafif sistem (R_He=2077 J/kg·K), N2 daha ucuz ama daha ağır (R_N2=297 J/kg·K). Gerçek tasarımda adiabatik blowdown (P1·V1^γ=P2·V2^γ) ile daha hassas hesaplanır çünkü gaz genişlerken soğur.

**5e — Chamber geometrisi:**
```
Vc = L* · At              (L* karakteristik uzunluk, kerolox için tipik 0.75-1.5 m)
Ac = εc · At              (εc daralma oranı, tipik 2-6)
Lc ≈ Vc / Ac              (yaklaşık, yakınsama konisi hacmi dahil edilmeli)
```

**5f — Enjektör orifis boyutu** (sıkıştırılamaz akış, keskin kenarlı delik):
```
mdot_delik = Cd_orifis · A_orifis · √(2·ρ·ΔP_enjektör)
```
Cd_orifis tipik 0.6-0.8. Bunu her propellant hattı için ayrı çözün (LOX ve RP-1 debileri farklı).

**Çıktı:** Tank uzunlukları, chamber boyutları, pressurant miktarı → Adım 6'ya (yapısal kütle) girdi.

---

## ADIM 6 — Yapısal kütle ve KÜTLE YAKINSAMASI (kritik döngü)

**6a — Tank et kalınlığı** (ince-cidar basınçlı kap, hoop stress):
```
t = P_burst · r / σ_izin        ,  σ_izin = σ_akma / SF
P_burst = SF_basınç · P_feed     (tipik burst=2-4× MEOP, hidrostatik test=1.5× MEOP)
```
Al 6061-T6 için σ_akma≈276 MPa. Malzeme kütlesi:
```
m_tank = ρ_malzeme · Alan_yüzey · t
```

**6b — Toplam dry kütle toplamı:**
```
md_hesap = m_tank(LOX) + m_tank(RP1) + m_pressurant_tankı + m_motor(chamber+nozzle) 
         + m_valf/plambing + m_airframe+fin+nose + m_avionik+kurtarma + m_kontenjans
```

**6c — YAKINSAMA KONTROLÜ (bu adım bir denklem değil, bir karşılaştırma):**
```
md_hesap  vs.  md_hedef  (Adım 2'den)
```
- Eğer md_hesap > md_hedef → gerçek mp/m0 oranınız düştü → **Adım 2'ye dönün**, ya Isp beklentisini/T-W'yi değiştirin ya da m0'ı (bütçe izin veriyorsa) artırın ya da yapısal kütleyi azaltacak tasarım değişikliği yapın (daha ince ama daha güçlü malzeme, daha düşük Pc→daha hafif tank ama daha düşük Isp — bkz. önceki mesajdaki trade-off).
- Yakınsayana kadar (genelde 3-5 iterasyon) Adım 2→3→4→5→6 döngüsünü tekrarlayın.

**Çıktı (yakınsadıktan sonra):** Kesinleşmiş m0, mp, md, tüm alt sistem kütleleri → Adım 7'ye girdi.

---

## ADIM 7 — Aerodinamik, stabilite ve tam trajektori doğrulaması

**7a — Sürüklenme katsayısı (Cd) component buildup:**
```
Cd_toplam ≈ Cd_sürtünme + Cd_taban + Cd_dalga(transonik/süpersonik bölgede)
```
Kapalı formda hassas değildir — OpenRocket/RASAero (yarı-ampirik) veya CFD ile hesaplanmalı. Önceki analizden: **Cd ≤ 0.42-0.45** hedef tavan.

**7b — Stabilite marjini (Barrowman denklemleri):**
```
CP_burun = k · L_burun                    (k=0.466 ogive için, şekle göre değişir)
CP_kanatçık = X_f + (X_r/3)·[(Cr+2Ct)/(Cr+Ct)] + (1/6)·[(Cr+Ct) − (Cr·Ct)/(Cr+Ct)]
CP_toplam = Σ(CP_i · CN_i) / Σ(CN_i)      (normal kuvvet katsayılarıyla ağırlıklı ortalama)
Statik marj = (CP_toplam − CG) / D_gövde   → hedef: 1-2 cal
```
Cr, Ct, span, sweep kanatçık geometri değişkenleridir — bunları CP hedefini tutturacak şekilde tasarlarsınız (iteratif).

**7c — Tam hareket denklemleri (sayısal entegrasyon, ADIM 2'deki kaba tahminlerin yerini alır):**
```
dv/dt = (F(h,t) − D − m·g) / m
dh/dt = v
dm/dt = −mdot
D = 0.5 · ρ(h) · v·|v| · Cd · A
```
ρ(h) için katmanlı ABD Standart Atmosfer modeli kullanın (0-11km, 11-20km, 20-32km farklı formüller). Bu denklemi RK4 ile sayısal çözün — kapalı form çözümü yoktur. Çıktı: gerçek apogee, max-Q, max Mach, burnout irtifası (Adım 2'ye geri besleyin).

**Çıktı:** Doğrulanmış apogee, max-Q (=0.5·ρ·v²_maks), max hız → Adım 8'e girdi.

---

## ADIM 8 — Kurtarma, yapısal yük kontrolü ve test geri beslemesi

**8a — Paraşüt boyutlandırma:**
```
v_terminal = √(2·m·g / (ρ·Cd_paraşüt·A_paraşüt))
→ A_paraşüt = 2·m·g / (ρ·Cd_paraşüt·v_terminal_hedef²)
```
Cd_paraşüt tipik yuvarlak paraşüt için ~0.75-0.9.

**8b — Yapısal yük kontrolü (max-Q anında):**
```
σ_uygulanan = F_eksenel / A_kesit    (gövde borusu için)
SF_gerçek = σ_akma / σ_uygulanan     → SF_gerçek ≥ hedef (tipik 1.5-2) olmalı
```
F_eksenel = max(itki_kalkış, max-Q'daki aerodinamik kuvvet) — hangisi büyükse o kritik yük durumudur.

**8c — Test geri beslemesi (döngüyü kapatır):**
Statik ateşlemede ölçülen gerçek c* ve Cf verimlilikleri → **Adım 3e'ye geri koyun** → Isp_teslim güncellenir → tüm zincir (Adım 2-7) gerçek veriyle tekrar koşturulur. Bu, "tahminle tasarım"dan "ölçülmüş veriyle doğrulanmış tasarım"a geçişinizdir — rekor denemesinden önce mutlaka yapılmalı.

---

## Özet — Değişken Bağımlılık Tablosu

| Adım | Girdi (önceki adımdan) | Yeni belirlenen değişkenler | Yöntem |
|---|---|---|---|
| 1 | — | T/W_kalkış (seçim) | Mühendislik kararı |
| 2 | Isp (tahmini/gerçek) | ΔV, mp, md | Tsiolkovsky |
| 3 | Pc, ε (seçim) | Tc,γ,MW,c*,Cf,Isp | CEA/RPA + izentropik nozzle |
| 4 | Isp, Cf, Pc | F, mdot, t_yanma, At | Newton + süreklilik |
| 5 | F, mp, O/F | Tank/chamber geometrisi, pressurant | Hacim/kütle/ideal gaz |
| 6 | Tüm geometri | md_hesap, YAKINSAMA | Hoop stress + toplama + karşılaştırma |
| 7 | Yakınsamış kütleler | Cd, stabilite, gerçek apogee | Barrowman + RK4 sayısal entegrasyon |
| 8 | Trajektori sonuçları | Paraşüt alanı, SF kontrolü | Terminal hız + gerilme analizi |

Bu tablo aynı zamanda projenizin **Gantt/iş paketi sırası** olarak da kullanılabilir: 1-2-3-4-5-6 masa başında (hesap+CEA) tamamlanır, 7 simülasyon yazılımı gerektirir, 8'in test kısmı (8c) statik ateşlemeye kadar bekler.
