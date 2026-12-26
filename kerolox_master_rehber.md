# KEROLOX TEK-STAGE APOGEE REKORU — SIFIRDAN MASTER REHBER

**Sabit hedefiniz:** 100.000 ft (30.480 m) apogee | RP-1/LOX | O/F=2.56 | D=25cm | m0≤100kg

Bu doküman projenizin başından sonuna kadar **tek bir akış** halinde her adımı: ne yapılacağını, neden yapılacağını, hangi denklem/kararla yapılacağını ve önerilen değeri anlatır. Sırayla okuyup uygulayın.

---

# BÖLÜM 0 — İşe Başlamadan Önce (Hafta 1-2)

## 0.1 Rekor kriterini netleştirin
**Ne:** Rekorunuzu hangi kurum tescilleyecek — Tripoli L3 Committee, FAI records commission, bağımsız/akademik doğrulama, ya da CSXT/GoFast tarzı bir sivil girişim.
**Neden:** Bu, sizden istenecek izleme (GPS/radar), tanıklık ve veri doğrulama standartlarını belirler — sonradan değiştirmek maliyetlidir.
**Nasıl:** İlgili kurumların web sitelerinden "altitude record" / "amateur rocketry record" kurallarını araştırın, gereken dokümantasyonu (barometrik veri + GPS + bağımsız tanık) listeleyin.
**Çıktı:** Test ve fırlatma planınıza (Bölüm 10-11) girecek doğrulama gereksinimleri.

## 0.2 Türkiye'de mevzuat ve izin araştırması
**Ne:** SHGM (Sivil Havacılık Genel Müdürlüğü) hava sahası izni/NOTAM, Türkiye Uzay Ajansı bildirimi, AFAD/emniyet patlayıcı-tehlikeli madde bildirimi, BTK telemetri frekans izni.
**Neden:** 30km irtifa kontrollü hava sahasına girer; LOX/RP-1 depolama ve statik test için resmi bildirim gerekebilir. Bu süreçler aylar sürebilir — **paralel başlatın.**
**Nasıl:** İlgili kurumlara yazılı başvuru, üniversite bağlantınız varsa akademik danışmanla birlikte resmi kanaldan ilerleyin.
**Çıktı:** Fırlatma sahası ve tarihi seçiminizi kısıtlayan resmi takvim.

## 0.3 Ekip ve araç kurulumu
- **Yazılım:** NASA CEA veya RPA (motor termokimyası), OpenRocket/RASAero (aero+trajektori ön çalışması), Python/MATLAB (özel hesaplar ve simülasyon — bu konuşmada birlikte kurduğumuz gibi).
- **Ekip rolleri:** Propulsion, Yapısal, Aero/Recovery, Avionik, Test/Güvenlik — 5 alt takım önerilir.

---

# BÖLÜM 1 — Performans Hedefleri ve Kütle Bütçesi

## 1.1 Kalkış T/W oranını seçin
**Ne:** Kalkış anındaki itki/ağırlık oranı.
**Artı/Eksi:** Düşük (3-5) → hafif motor ama rampa hızı/stabilite riski; Yüksek (10+) → hızlı kalkış ama şiddetli max-Q ve ısıl yük.
**Önerilen:** **T/W = 6-7**
**Çıktı:** Bölüm 2.7'de itki hesabına girdi.

## 1.2 Gerekli ΔV'yi tahmin edin
```
v_burnout² = 2·g·(h_apogee − h_burnout)      [ilk turda h_burnout=0]
ΔV_gerekli = v_burnout + ΔV_yerçekimi_kaybı + ΔV_sürüklenme_kaybı
```
**Nasıl:** İlk iterasyonda kayıpları %15-25 fazlalık payı olarak ekleyin; Bölüm 6'daki simülasyondan sonra gerçek değerle güncelleyin.

## 1.3 Tsiolkovsky ile kütle oranını bulun
```
m0/mf = exp(ΔV_gerekli / (Isp·g0))
```
**Nasıl:** İlk turda Isp≈230s (literatür tahmini) kullanın; Bölüm 2'den gerçek Isp çıkınca buraya dönün.
**Bizim önceki analizimizden referans:** m0=100kg için **mp/m0 ≈ 0.55-0.62** (yani mp≈55-62kg propellant, md≈38-45kg dry) — Isp 220-245s aralığında bu apogeeye ulaşıyor.
**Çıktı:** mp, md → Bölüm 3 ve 4'e girdi.

---

# BÖLÜM 2 — Motor Tasarımı

## 2.1 Besleme mimarisi: Pressure-fed seçin
**Neden:** Pump-fed bu ölçekte (100kg, amatör takım) gerçekçi değil — karmaşıklık/risk kazanca değmez. **Pressure-fed ile devam edin.**

## 2.2 Yanma odası basıncını (Pc) seçin
**Önerilen bant: 20-35 bar.** Bunun altı Isp'den fazla feragat ettirir, üstü tank/pressurant kütlesini gereksiz artırır (azalan getiri — 35→70 bar sadece +17s Isp getiriyor ama tank kütlesi ~2x artıyor).
**Karar:** Bandın içinden bir nokta seçin (ör. 25-30 bar) — sonraki tüm hesaplar buna göre yapılacak.

## 2.3 Termokimya hesabı (CEA/RPA)
**Ne:** O/F=2.56 ve seçtiğiniz Pc'yi NASA CEA'ya girip Tc, γ, MW, c* çıktısını alın.
**Referans (teyit için):** Tc≈3670K, γ≈1.24, MW≈21.9 g/mol, c*≈1799 m/s.
**Bu proje için yapmanız gereken ilk somut "dış araç" adımı budur — atlamayın.**

## 2.4 Genişleme oranı ve Isp hesabı
```
Me = √[(2/(γ-1))·((Pc/Pa)^((γ-1)/γ)−1)]                    [deniz seviyesi optimum, Pa=101325 Pa]
ε  = (1/Me)·[(2/(γ+1))·(1+((γ-1)/2)Me²)]^((γ+1)/(2(γ-1)))
Cf = √[(2γ²/(γ-1))(2/(γ+1))^((γ+1)/(γ-1))(1−(Pe/Pc)^((γ-1)/γ))] + ε(Pe−Pa)/Pc
Isp_ideal = c*·Cf/g0
Isp_teslim = Isp_ideal · η_c* · η_Cf          [η_c*≈0.88-0.95, η_Cf≈0.95-0.98]
```
**Pc=20-35 bar bandı için beklenen:** Isp_ideal (deniz seviyesi) ≈ 256-272s → Isp_teslim ≈ **220-245s** (gerçekçi verimlilikle).
**Çıktı:** Isp_teslim → Bölüm 1.3'e geri besleyin (kütle oranını güncelleyin).

## 2.5 Enjektör tasarımı
**Tip seçimi:** İkiye çarpıştırmalı (impinging doublet/triplet) — amatör camiada en kanıtlanmış, imalatı CNC ile yapılabilir.
**ΔP_enjektör:** Pc'nin **%15-25'i** (kararlı yanma için, chugging önleme).
**Orifis boyutlandırma (her propellant hattı için ayrı):**
```
mdot_delik = Cd_orifis · A_orifis · √(2·ρ·ΔP_enjektör)      [Cd_orifis≈0.6-0.8]
```

## 2.6 Soğutma stratejisi
**Önerilen:** **Ablatif liner + hafif film cooling.** Yanma süreniz muhtemelen 15-25s olacağı için rejeneratif soğutma gereksiz karmaşıklık; ablatif amatör camiada standart ve yeterli.

## 2.7 Ateşleme sistemi
**Önerilen:** Pirotekni igniter (elektrikli fünye) ile başlayın — basit ve güvenilir; ileride çoklu statik test için torch igniter'a geçmeyi değerlendirin.

## 2.8 İtki, kütle debisi, geometri
```
F0 = T/W · m0 · g0
mdot = F0/(Isp_teslim·g0)
t_yanma = mp/mdot
At = F0/(Cf·Pc)          Dt = √(4At/π)
Vc = L*·At               [L*≈1.0-1.2m, impinging enjektör için]
Ac = εc·At               [εc≈4]
```
**Çıktı:** F0, mdot, t_yanma, At, Vc → Bölüm 3 ve 4'e girdi.

---

# BÖLÜM 3 — Tank ve Besleme Sistemi

## 3.1 Propellant kütle bölüşümü
```
m_LOX = mp·2.56/3.56      m_RP1 = mp·1/3.56
```

## 3.2 Tank hacim ve boyutlandırma
```
V_prop = m_LOX/1141 + m_RP1/810        [kg/m³ yoğunluklar]
V_tank = V_prop·(1+f_ullage)           [f_ullage≈%5-8]
L_tank = V_tank/(π/4·D_tank_iç²)
```

## 3.3 Pressurant gazı seçimi
**Karar:** Bütçe izin veriyorsa **Helyum** (hafif, R=2077 J/kg·K); kısıtlıysa **Azot** (ucuz, kolay tedarik, R=297 J/kg·K, ~7x daha ağır sistem).
**Sizin 100kg bütçenizde kütle kıymetli — mümkünse He tercih edin.**

## 3.4 Basınçlandırma şeması ve boyutlandırma
**Önerilen:** Regüle edilmiş (sabit basınç) — öngörülebilir/tekrarlanabilir itki eğrisi için blowdown'a tercih edin.
```
P_feed = Pc + ΔP_enjektör + ΔP_hat_kayıpları     [hat kaybı ≈%5-10·Pc]
n_gaz = (P_feed·V_prop)/(R_gaz·T_gaz)
```
**Çıktı:** Tank boyutları, pressurant kütlesi → Bölüm 4'e girdi.

---

# BÖLÜM 4 — Yapısal Tasarım ve KÜTLE YAKINSAMASI

## 4.1 Tank malzemesi ve et kalınlığı
**Malzeme:** **Alüminyum 6061-T6** (ucuz, işlenebilir, LOX uyumlu, amatör standart — COPV'nin hafiflik avantajı bu ölçekte imalat riskine değmez).
**Güvenlik faktörü:** Burst=**3-4× MEOP**, Proof test=**1.5× MEOP** — buradan asla kısmayın (can güvenliği).
```
t = P_burst·r/σ_izin          σ_izin=σ_akma/SF, Al6061-T6: σ_akma≈276 MPa
m_tank = ρ_Al·Alan_yüzey·t     [ρ_Al=2700 kg/m³]
```

## 4.2 Dry kütle toplamı ve yakınsama kontrolü
```
md_hesap = Σ(tank + pressurant tankı + motor + valf/plambing + airframe + avionik/kurtarma + kontenjans)
```
**KARAR NOKTASI:** md_hesap'ı Bölüm 1.3'teki md_hedef ile karşılaştırın.
- Uyuşmuyorsa → **Bölüm 1.3'e dönün**, Isp/T-W/geometriyi güncelleyip zinciri tekrar koşturun.
- Tipik olarak **3-5 iterasyon** gerekir.
**Referans örnek bütçe (mp/m0=0.57):** 41kg LOX + 16kg RP-1 = 57kg propellant; tank 6.5kg + pressurant sis. 6kg + motor 4.5kg + valf/plambing 4.5kg + airframe 11kg + avionik/kurtarma 6.5kg ≈ 39kg dry (4kg marj).

## 4.3 Airframe malzemesi
**Önerilen: Fiberglass boru** — telemetri/GPS için RF şeffaflığı kritik (karbon fiber bunu engeller, alüminyum da engeller); ağırlık/mukavemet dengesi amatör yüksek-irtifa roketlerinde standart.

---

# BÖLÜM 5 — Aerodinamik ve Stabilite

## 5.1 Nose cone: Von Kármán şekli
**Neden:** Trajektorinizde muhtemel transonik geçiş var — Von Kármán geniş hız aralığında en dengeli düşük sürüklemeyi verir.

## 5.2 Cd hedefi ve component buildup
```
Cd_toplam ≈ Cd_sürtünme + Cd_taban + Cd_dalga(transonik/süpersonik)
```
**Hesap aracı:** OpenRocket/RASAero veya CFD.
**KRİTİK HEDEF: Cd ≤ 0.42-0.45.** Bu değerin üstüne çıkarsanız (ör. 0.55) apogee ~25 bin ft kaybedebilirsiniz — aerodinamik temizlik motor kadar önemli.

## 5.3 Fin tasarımı ve stabilite marjini (Barrowman)
```
CP_burun = k·L_burun                     [k≈0.466, Von Kármán için]
CP_kanatçık = X_f + (X_r/3)[(Cr+2Ct)/(Cr+Ct)] + (1/6)[(Cr+Ct)−(Cr·Ct)/(Cr+Ct)]
CP_toplam = Σ(CP_i·CN_i)/Σ(CN_i)
Statik marj = (CP_toplam−CG)/D_gövde     → hedef: 1-2 cal
```
**Nasıl:** Cr, Ct, span, sweep değerlerini bu marjini tutturacak şekilde iteratif ayarlayın (OpenRocket bunu otomatik hesaplar).

---

# BÖLÜM 6 — Tam Trajektori Simülasyonu

## 6.1 Hareket denklemleri (sayısal çözüm, RK4)
```
dv/dt = (F(h,t)−D−m·g)/m
dh/dt = v
dm/dt = −mdot
D = 0.5·ρ(h)·v|v|·Cd·A
```
ρ(h): katmanlı ABD Standart Atmosfer (0-11km, 11-20km, 20-32km ayrı formüller).
**Bu simülasyonu daha önce birlikte Python'da kurduk** — Pc, mp_frac, Isp, Cd, T/W girdilerini değiştirip apogeeyi doğrudan görebileceğiniz bir araca dönüştürebiliriz (isterseniz şimdi yapayım).

## 6.2 Doğrulama ve geri besleme
Çıktı: gerçek apogee, max-Q, max Mach, burnout irtifası → Bölüm 1.2'ye geri besleyin, tüm zinciri (1→6) yakınsayana kadar tekrarlayın.

---

# BÖLÜM 7 — Kurtarma Sistemi

## 7.1 Çift deployment (zorunlu)
**Neden:** 100.000 ft'ten tek paraşütle iniş roketi kilometrelerce sürükler — kayıp riski + rekor tescili için gereken fiziksel doğrulama imkansızlaşır. **Drogue apogeede, main düşük irtifada (~500-700m) açılmalı.**

## 7.2 Paraşüt boyutlandırma
```
A_paraşüt = 2·m·g/(ρ·Cd_paraşüt·v_terminal_hedef²)      [Cd_paraşüt≈0.75-0.9, yuvarlak paraşüt]
```
Ana paraşüt için hedef iniş hızı ~5-7 m/s, drogue için ~20-30 m/s tipik.

---

# BÖLÜM 8 — Avionik

## 8.1 Uçuş bilgisayarı ve sensörler
- **Redundans:** En az 2 bağımsız altimetre/flight computer (birincil+yedek deployment tetikleme).
- **GPS:** Yüksek-G ve yüksek-irtifa uyumlu modül şart (standart GPS modülleri belirli hız/irtifa üstünde kilitlenir — COCOM limitleri).
- **IMU + barometrik sensör:** Trajektori doğrulama ve rekor tescili için veri kaydı.

## 8.2 Telemetri
- Frekans seçimi için BTK'dan izin gerekebilir (Bölüm 0.2 ile birlikte planlayın).
- Fiberglass airframe (Bölüm 4.3) bu sinyalin sorunsuz geçmesini sağlar.

---

# BÖLÜM 9 — Yapısal Yük Kontrolü

```
σ_uygulanan = F_eksenel/A_kesit
SF_gerçek = σ_akma/σ_uygulanan     → hedef ≥1.5-2
```
F_eksenel = max(kalkış itkisi, max-Q'daki aero yük) — Bölüm 6'daki simülasyon sonucuyla kontrol edin.

---

# BÖLÜM 10 — Test Planı (Sıralı)

1. **Bileşen testleri:** Enjektör soğuk akış (cold flow) testi, tank hidrostatik proof testi (1.5×MEOP)
2. **Alt-ölçek/tam-ölçek statik ateşleme:** Gerçek c* ve Cf verimliliğini ölçün → **Bölüm 2.4'e geri besleyin**, tüm zinciri gerçek veriyle güncelleyin
3. **Avionik HIL testi**
4. **Entegrasyon + ıslak prova (wet dress rehearsal)**
5. **Düşük irtifa pathfinder test uçuşu** — rekor denemesinden önce tüm sistemi doğrulayın

---

# BÖLÜM 11 — Fırlatma Operasyonları

- Rampa hızı yeterliliği kontrolü (T/W=6-7 ile genelde yeterli)
- Güvenlik mesafeleri (blast radius hesabı, motor Pc ve propellant kütlesine göre)
- İzleme sistemi (GPS/radar) — **Bölüm 0.1'de belirlediğiniz rekor kriterine göre** hazırlanmalı
- Rüzgar/hava koşulu limitleri

---

# BÖLÜM 12 — Rekor Tescili ve Dokümantasyon

Bölüm 0.1'de belirlediğiniz kurumun istediği: bağımsız tanıklık, GPS/barometrik veri, roketin fiziksel kurtarılması (Bölüm 7 sayesinde mümkün olacak) — tüm test ve uçuş verilerinizi bu standarda göre arşivleyin.

---

## Genel İterasyon Haritası

```
Bölüm 0 (mevzuat, paralel) ⎬
Bölüm 1 ⇄ Bölüm 2 ⇄ Bölüm 3 ⇄ Bölüm 4  (kütle yakınsayana dek 3-5 tur)
        ↓ (yakınsadıktan sonra)
Bölüm 5 → Bölüm 6 (doğrulama, gerekirse Bölüm 1'e geri dön)
        ↓
Bölüm 7 → Bölüm 8 → Bölüm 9
        ↓
Bölüm 10 (test, gerçek veriyle Bölüm 2'ye geri besleme)
        ↓
Bölüm 11 → Bölüm 12
```
