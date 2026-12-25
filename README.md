# MECE 401 – Proje 2 ve Proje 3 (Stäubli TX90XL robot kolu)

## Proje 3 kodu ve açıklamaları (hoca sorarsa)

Bu bölümdeki kodlar `Proje 3/robot/Aytug_P3` ve `Proje 3/pc` klasörlerindekiyle aynıdır. `//` ile başlayan satırlar açıklamadır, robot onları atlar.

- [Program nasıl akıyor?](#program-nasıl-akıyor)
- [`sioGet` ne alıyor?](#sioget-ne-alıyor)
- [Sık sorulanlar](#sık-sorulanlar)
- [Değişkenler](#değişkenler)
- [Robot kodları](#robot-kodları-val3): [start](#1-start-ana-program), [readLetter](#2-readletter-harfi-matlabdan-alır), [A_drawing](#3-a_drawing-a-harfini-çizer), [B_drawing](#4-b_drawing-b-harfini-çizer), [stop](#5-stop)
- [MATLAB kodları](#matlab-kodları): [recognizeLetter](#6-recognizeletterm-harfi-tanır), [robotaHarf](#7-robotaharfm-harfi-robota-yollar)

### Program nasıl akıyor?

```
MATLAB (dizüstü)                                 ROBOT (VAL3)
HarfRobot:       kameradan fotoğraf çeker        start:      menüyü gösterir, F1'e basılır
recognizeLetter: boşlukları sayar, A mı B mi?    readLetter: sioGet ile harfi bekler
robotaHarf:      65 ve 13'ü yollar  ──────────>  sioGet:     65 ve 13'ü okur
robotaHarf:      yanıtı kontrol eder  <────────  sioSet:     aynı 2 baytı geri yollar
                                                 start:      noktaları denetler, F1 onayı bekler
                                                 A_drawing:  harfi çizer
```

### `sioGet` ne alıyor?

**Kısa cevap:** MATLAB'ın tanıdığı harfi alıyor. Harf ağ üzerinden **ASCII kodu** olarak, yani bir sayı olarak geliyor.

```c
l_nRet=sioGet(siPC,l_nByte)
```

| Parça | Anlamı |
|---|---|
| `sioGet` | Soketten (ağ bağlantısından) veri okuyan VAL3 komutu |
| `siPC` | Nereden okunacağı: kabinetteki `MECE401` soketi, port 5000 |
| `l_nByte` | **Gelen veri.** Her okumada 1 bayt: `65` = A, `66` = B, `13` = mesaj bitti |
| `l_nRet` | Kaç bayt okunduğu: `1` = veri geldi, `-1` = süre doldu ya da bağlantı yok |

A harfi için sırayla şunlar olur:

1. İlk `sioGet`: `l_nByte = 65`. Program bunu `l_nLast` içinde saklar.
2. İkinci `sioGet`: `l_nByte = 13`. Mesaj bitti demektir, program saklanan 65'e bakar ve harfin A olduğunu anlar.
3. `sioSet` aynı iki baytı (65, 13) MATLAB'a geri yollar. MATLAB böylece robotun harfi doğru aldığını bilir.

**Fotoğraf robota gitmez.** Görüntüyü MATLAB işler, robota yalnızca 2 bayt gelir.

### Sık sorulanlar

| Soru | Cevap |
|---|---|
| Robot harfi kendisi mi tanıyor? | Hayır. Harfi MATLAB tanır, robot yalnızca sonucu alır ve çizer. |
| A ile B nasıl ayırt ediliyor? | Kapalı boşluklar sayılır: A'da 1, B'de 2 tane vardır. Boşluğun yeri de kontrol edilir. |
| `movej` ile `movel` farkı ne? | `movej` eklemleri döndürerek gider, yol düz olmayabilir. `movel` kalemi düz çizgide götürür, harf bununla çizilir. |
| `appro` ne yapıyor? | Öğretilen noktanın biraz uzağındaki yeri hesaplar. `{0,0,-20,0,0,0}` noktanın 20 mm üstüdür. |
| Neden eksi z yukarı? | z ekseni kalemin gösterdiği yöndür, kalem aşağı bakar. Eksi z bu yüzden yukarıdır. |
| `nH` ne? | Kalemin öğretilen noktadan yüksekliği. Havada denemede 20 mm, gerçek çizimde 0. |
| `mDraw`, `mTravel` ne? | Hız ayarları. Çizerken en çok 30 mm/s, kalem havadayken en çok 100 mm/s. |
| `blend=off` ne? | Kol her noktaya tam gider, köşeleri yuvarlatmaz. |
| `waitEndMove` neden var? | Robot hareketleri sıraya koyar, program beklemeden ilerler. Bu komut çizim bitene kadar bekletir. |
| `jStart` ne? | Kağıttan yüksekte, güvenli başlangıç duruşu. Her çizim burada başlar ve biter. |
| `tPen` ne? | Takım (tool) tanımı: kalem ucunun robot bileğine göre yeri. |
| `pointToJoint` ne? | Kol o noktaya yetişebiliyor mu diye bakar (ters kinematik). Yetişemezse `false` verir. |
| 271, 272 gibi sayılar ne? | Kumanda tuşlarının kodları: F1 = 271, F2 = 272, F3 = 273, F5 = 275, F8 = 278, Esc = 255. |
| Koordinatlar kodda neden yok? | Noktalar kolu elle götürüp **Here** ile öğretilir, robottaki `.dtx` dosyasında durur. |

### Değişkenler

İsmin başındaki harf türünü gösterir: `p` nokta, `j` eklem duruşu, `n` sayı, `s` yazı, `t` takım, `m` hız ayarı, `si` soket. `l_` yalnızca o programda kullanılan (yerel), `x_` programlar arasında geçen (parametre) demektir.

| Değişken | Ne tutuyor? |
|---|---|
| `pA1` … `pA5`, `pB1` … `pB6` | A ve B'nin öğretilen noktaları ([yerleri](gorseller/aytug_p3_noktalar.svg)) |
| `jStart` | Başlangıç duruşu |
| `tPen` | Kalem ucu |
| `mDraw`, `mTravel` | Çizim hızı, havada geçiş hızı |
| `nH`, `nPress` | Kalemin yüksekliği, istenirse fazladan bastırma (mm) |
| `siPC` | MATLAB'ın bağlandığı soket |
| `sMsg` | Menüde gösterilen mesaj |
| `l_nKey` | Basılan tuşun kodu |
| `l_nLetter`, `x_nLetter` | Harf: 65 = A, 66 = B, 0 = yok |
| `l_pT`, `l_nLast` | Denetlenen harfin nokta listesi ve son sıra numarası |
| `l_nByte`, `l_nLast` (readLetter'da) | Şu an gelen bayt, bir önceki bayt |
| `l_nTx` | MATLAB'a geri yollanan yanıt |

### Robot kodları (VAL3)

#### 1. `start`: ana program

```c
begin
  // ===== PROJE 3 ANA PROGRAM: Run'a basinca burasi calisir =====
  // Gorevi: menuyu gosterir, harfi alir, noktalari denetler, cizim programini cagirir.

  // --- 1) EKRAN ---
  // userPage: kumandada kullanici ekranini acar, cls: ekrani siler, title: baslik yazar
  userPage()
  cls()
  title("HARF CIZIMI")

  // --- 2) HIZ AYARLARI (mdesc = hareket tanimi) ---
  // accel, vel, decel: hizlanma, hiz, yavaslama (robotun anma degerinin yuzdesi)
  mDraw.accel=15
  mDraw.vel=15
  mDraw.decel=15
  // tvel: kalem ucunun en yuksek hizi (mm/s), rvel: en yuksek donme hizi (derece/s)
  mDraw.tvel=30
  mDraw.rvel=30
  // blend=off: koseleri yuvarlatma, her noktaya tam git
  mDraw.blend=off
  // mTravel: kalem havadayken kullanilan hiz. mDraw ile ayni, yalnizca daha hizli
  mTravel=mDraw
  mTravel.tvel=100

  // --- 3) BASLANGIC DEGERLERI ---
  // nH: kalemin ogretilen noktadan yuksekligi (mm). 20 = havada deneme
  nH=20
  // sMsg: menude gosterilecek mesaj (hata ya da "bitti")
  sMsg=""
  // l_nKey: basilan tusun kodu. F1=271, F2=272, F3=273, F5=275, F8=278
  l_nKey=0

  // --- 4) ANA DONGU: F8'e basilana kadar menu tekrar gelir ---
  while (l_nKey!=278)
    cls()
    if (nH>10)
      putln("MOD: HAVADA DENEME")
    else
      putln("MOD: GERCEK CIZIM")
    endIf
    putln("")
    putln("F1 = bilgisayardan harf bekle")
    putln("F2 = elle A     F3 = elle B")
    putln("F5 = mod degistir")
    putln("F8 = cikis")
    putln("")
    putln(sMsg)
    sMsg=""
    // get(): bir tusa basilmasini bekler ve tusun kodunu verir
    l_nKey=get()

    // --- 5) HARFI AL. l_nLetter: 65 = A, 66 = B (ASCII kodu), 0 = harf yok ---
    l_nLetter=0
    if (l_nKey==271)
      // F1: harf MATLAB'dan gelir, sioGet bu programin icindedir
      call readLetter(l_nLetter)
    elseIf (l_nKey==272)
      l_nLetter=65
    elseIf (l_nKey==273)
      l_nLetter=66
    elseIf (l_nKey==275)
      // F5: havada deneme (20 mm yukari) ile gercek cizim (0 mm) arasinda gecis
      // nPress: kalem yazmazsa kac mm daha bastirilacagi, normalde 0
      if (nH>10)
        nH=-nPress
      else
        nH=20
      endIf
    endIf

    // --- 6) O HARFIN NOKTALARINI LISTEYE KOY (denetim dongusu icin) ---
    // l_nLast: listenin son sira numarasi. A'da 5 nokta (0-4), B'de 6 nokta (0-5)
    l_nLast=0
    if (l_nLetter==65)
      l_pT[0]=pA1
      l_pT[1]=pA2
      l_pT[2]=pA3
      l_pT[3]=pA4
      l_pT[4]=pA5
      l_nLast=4
    elseIf (l_nLetter==66)
      l_pT[0]=pB1
      l_pT[1]=pB2
      l_pT[2]=pB3
      l_pT[3]=pB4
      l_pT[4]=pB5
      l_pT[5]=pB6
      l_nLast=5
    endIf

    // --- 7) GUVENLIK DENETIMI: hata varsa kol hic hareket etmez ---
    if (l_nLast>0)
      if (nPress<0 or nPress>2)
        sMsg="HATA: nPress 0 ile 2 arasi olmali"
      endIf
      // jointToPoint: eklem acilarindan kalem ucunun x,y,z konumunu hesaplar
      l_pUp=jointToPoint(tPen,world,jStart)
      // l_nDz: jStart kagittan kac mm yukarida
      l_nDz=l_pUp.trsf.z-l_pT[0].trsf.z
      if (l_nDz<60 or l_nDz>700)
        sMsg="HATA: jStart kagittan 10-60 cm yukarida olmali"
      endIf
      // harfin butun noktalarini tek tek denetle
      for l_nI=0 to l_nLast
        // appro: noktanin 40 mm ustundeki yer
        l_pUp=appro(l_pT[l_nI],{0,0,-40,0,0,0})
        // a) yuksekligi 1. noktadan 10 mm'den fazla farkli mi? (abs = mutlak deger)
        if (abs(l_pT[l_nI].trsf.z-l_pT[0].trsf.z)>10)
          sMsg="HATA: yuksekligi farkli, nokta "+toString("",l_nI+1)
        // b) kalem asagi bakiyor mu? Bakiyorsa 40 mm geri cekilince z yaklasik 40 artar
        elseIf (l_pUp.trsf.z<l_pT[l_nI].trsf.z+35)
          sMsg="HATA: kalem dik degil, nokta "+toString("",l_nI+1)
        // c) kol oraya yetisir mi? pointToJoint: eklem acilarini bulamazsa false verir
        elseIf (pointToJoint(tPen,jStart,l_pUp,l_jRes)==false)
          sMsg="HATA: erisilemiyor, nokta "+toString("",l_nI+1)
        elseIf (pointToJoint(tPen,l_jRes,l_pT[l_nI],l_jRes)==false)
          sMsg="HATA: erisilemiyor, nokta "+toString("",l_nI+1)
        endIf
        // d) iki nokta 5 mm'den yakinsa biri ogretilmemis demektir (distance = uzaklik)
        for l_nK=0 to l_nI-1
          if (distance(l_pT[l_nI],l_pT[l_nK])<5)
            sMsg="HATA: ogretilmemis ya da ayni, nokta "+toString("",l_nI+1)
          endIf
        endFor
      endFor

      // --- 8) HATA YOKSA ONAY AL VE CIZ ---
      if (sMsg=="")
        cls()
        // chr: ASCII kodunu harfe cevirir, chr(65) = "A"
        putln("HARF: "+chr(l_nLetter))
        if (nH>10)
          putln("Havada deneme: kalem kagida degmez")
        else
          putln("GERCEK CIZIM")
        endIf
        putln("")
        putln("Cevre bos, kol yuksekte mi?")
        putln("F1 = CIZ      baska tus = vazgec")
        // kumandadan F1 gelmeden robot hareket etmez
        l_nKey=get()
        if (l_nKey==271)
          putln("Ciziliyor...")
          // call: baska bir programi calistirir, bitince buraya doner
          if (l_nLetter==65)
            call A_drawing()
            sMsg="A bitti."
          else
            call B_drawing()
            sMsg="B bitti."
          endIf
        else
          // F8 ile vazgecilirse program kapanmasin, menuye donsun
          l_nKey=0
          sMsg="Vazgecildi."
        endIf
      endIf
    endIf
  endWhile
  cls()
  putln("Program bitti.")
end
```

#### 2. `readLetter`: harfi MATLAB'dan alır

```c
begin
  // ===== HARFI BILGISAYARDAN (MATLAB) ALIR =====
  // MATLAB 2 bayt yollar: harf + 13.   65 = 'A', 66 = 'B', 13 = CR (mesaj bitti)
  // Robot kabul ederse ayni 2 bayti, etmezse '?' + 13 geri yollar.
  // siPC: sio turunde degisken, kabinetteki MECE401 soketine baglidir (port 5000)

  // x_nLetter: bulunan harf, start programina geri verilir. 0 = henuz harf yok
  x_nLetter=0
  sMsg=""
  cls()
  putln("Bilgisayardan harf bekleniyor...")
  putln("Esc = geri don")
  // getKey(): basili tusu okur ama beklemez. Burada onceden kalan tusu temizler
  l_nKey=getKey()
  // l_nLast: bir onceki gelen bayt,  l_nLen: su ana kadar kac bayt geldi
  l_nLast=0
  l_nLen=0

  // gecerli bir harf gelene kadar bekle
  while (x_nLetter==0)
    // 255 = Esc: beklemeyi birak, baglantiyi kapat, menuye don
    if (getKey()==255)
      l_nRet=clearBuffer(siPC)
      return
    endIf

    // sioGet: siPC soketinden 1 bayt okur.
    //   l_nByte = GELEN VERI (harfin ASCII kodu ya da 13)
    //   l_nRet  = kac bayt okundu: 1 = veri geldi, -1 = sure doldu ya da baglanti yok
    l_nRet=sioGet(siPC,l_nByte)
    if (l_nRet==1)
      l_nLen=l_nLen+1
      // 13 geldiyse mesaj bitti, simdi harfe bak
      if (l_nByte==13)
        // l_nTx: geri yollanacak yanit. Once "kabul etmedim" hazirlanir: 63 = '?'
        l_nTx[0]=63
        l_nTx[1]=13
        // mesaj tam 2 bayt mi ve 13'ten onceki bayt A ya da B mi?
        if (l_nLen==2 and (l_nLast==65 or l_nLast==66))
          x_nLetter=l_nLast
          l_nTx[0]=l_nLast
        else
          putln("Gecersiz mesaj, tekrar gonderin.")
        endIf
        // sioSet: yaniti MATLAB'a yollar. MATLAB ayni harfi gorunce "kabul edildi" der
        l_nRet=sioSet(siPC,l_nTx)
        // MATLAB'in yaniti okumasi icin yarim saniye bekle
        delay(0.5)
        // clearBuffer: kalan veriyi siler ve baglantiyi kapatir
        l_nRet=clearBuffer(siPC)
        l_nLen=0
      endIf
      // bu bayti sakla: 13 gelince harf burada duruyor olacak
      l_nLast=l_nByte
    else
      // veri yoksa islemciyi yormadan yeniden dene
      delay(0.05)
    endIf
  endWhile
end
```

#### 3. `A_drawing`: A harfini çizer

```c
begin
  // ===== A HARFINI CIZER:  1 -> 2 -> 3, kalem kalkar, 4 -> 5 =====
  // movej: eklem hareketi (yol duz olmayabilir), kalem havadayken kullanilir
  // movel: duz cizgi hareketi, harfin cizgileri bununla cizilir
  // Parantez ici: (gidilecek yer, takim = kalem ucu, hiz ayari)
  // appro(nokta,{x,y,z,rx,ry,rz}): noktanin kaydirilmis hali. Kalemin z ekseni
  //   kagida baktigi icin EKSI z = YUKARI demektir.
  // nH = 20 havada deneme, nH = 0 gercek cizim. "-nH-20" = 20 mm daha yukari

  // guvenli baslangic durusuna git
  movej(jStart,tPen,mTravel)
  // 1. noktanin ustune gel (kalem havada)
  movej(appro(pA1,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // 1. noktaya in (kalem kagida deger)
  movel(appro(pA1,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 1 -> 2: sol bacak
  movel(appro(pA2,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 2 -> 3: sag bacak
  movel(appro(pA3,{0,0,-nH,0,0,0}),tPen,mDraw)
  // kalemi 20 mm kaldir
  movel(appro(pA3,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // havadan 4. noktanin ustune gec
  movel(appro(pA4,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // 4. noktaya in
  movel(appro(pA4,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 4 -> 5: ortadaki yatay cizgi
  movel(appro(pA5,{0,0,-nH,0,0,0}),tPen,mDraw)
  // kalemi kaldir
  movel(appro(pA5,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // baslangic durusuna don
  movej(jStart,tPen,mTravel)
  // hareketler siraya konur. waitEndMove: hepsi bitene kadar programi bekletir
  waitEndMove()
end
```

#### 4. `B_drawing`: B harfini çizer

```c
begin
  // ===== B HARFINI KALEM KALKMADAN CIZER:  5 -> 1 -> 3 -> 4 -> 5 -> 2 -> 6 -> 4 =====
  // Noktalar: 1 sol ust, 2 sol alt, 3 sag ust, 4 sag orta, 5 sol orta, 6 sag alt
  // Neden 5'ten baslar? 4 ve 5'te ucer cizgi birlesir. Tek seferde cizmek icin
  //   bu iki noktanin birinde baslayip digerinde bitirmek gerekir.
  // movej, movel, appro ve nH'nin anlami A_drawing programindakiyle aynidir.

  // guvenli baslangic durusuna git
  movej(jStart,tPen,mTravel)
  // 5. noktanin ustune gel (kalem havada)
  movej(appro(pB5,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // 5. noktaya in (kalem kagida deger)
  movel(appro(pB5,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 5 -> 1: sol kenarin ust yarisi
  movel(appro(pB1,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 1 -> 3: ust cizgi
  movel(appro(pB3,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 3 -> 4: sag kenarin ust yarisi
  movel(appro(pB4,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 4 -> 5: orta cizgi
  movel(appro(pB5,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 5 -> 2: sol kenarin alt yarisi
  movel(appro(pB2,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 2 -> 6: alt cizgi
  movel(appro(pB6,{0,0,-nH,0,0,0}),tPen,mDraw)
  // 6 -> 4: sag kenarin alt yarisi
  movel(appro(pB4,{0,0,-nH,0,0,0}),tPen,mDraw)
  // kalemi 20 mm kaldir
  movel(appro(pB4,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // baslangic durusuna don
  movej(jStart,tPen,mTravel)
  // butun hareketler bitene kadar bekle
  waitEndMove()
end
```

#### 5. `stop`

```c
begin
  // ===== KUMANDADA STOP TUSUNA BASILINCA SISTEM BU PROGRAMI CAGIRIR =====
  // resetMotion: siradaki butun hareketleri iptal eder. Yoksa program yeniden
  // baslayinca kol eski hareketlere devam edebilirdi.
  resetMotion()
end
```

### MATLAB kodları

`HarfRobot.m` pencereyi açar, kameradan fotoğrafı çeker ve aşağıdaki iki fonksiyonu çağırır. Uzun olduğu için buraya konmadı, açıklamaları [dosyanın içindedir](Proje%203/pc/HarfRobot.m).

#### 6. `recognizeLetter.m`: harfi tanır

```matlab
function [letter,mask,holes,n] = recognizeLetter(roi)
%RECOGNIZELETTER  Fotoğraftaki harfin A mı B mi olduğunu bulur.
%   Fikir: A harfinde 1, B harfinde 2 kapalı boşluk vardır. Boşlukları say.
%   Girdi : roi    = fotoğrafın kesikli çerçeve içindeki kısmı
%   Çıktı : letter = 'A', 'B' ya da 'Unknown' (tanınmadı)
%           mask   = siyah beyaz harf,  holes = kapalı boşluklar,  n = boşluk sayısı

    % 1) Renkli görüntüyü griye çevir
    gray = im2gray(roi);
    % 2) Siyah beyaz yap: koyu yerler (kalem) 1, açık yerler (kağıt) 0 olur.
    %    'adaptive' = eşik her bölgede ayrı hesaplanır, gölge olsa da çalışır
    mask = ~imbinarize(gray,'adaptive', ...
        'ForegroundPolarity','dark','Sensitivity',0.55);

    % 3) Temizlik
    mask = imclearborder(mask);             % kenara değen şekilleri sil (parmak, arka plan)
    mask = imclose(mask,strel('disk',2));   % çizgideki küçük kopuklukları kapat
    mask = bwareaopen(mask,30);             % 30 pikselden küçük lekeleri sil
    mask = bwareafilt(mask,1);              % yalnızca en büyük şekli bırak: harf

    % 4) Kapalı boşlukları bul: içi doldurulmuş harf eksi harfin kendisi
    holes = imfill(mask,'holes') & ~mask;
    holes = bwareaopen(holes,50);           % 50 pikselden küçük boşlukları sayma
    cc = bwconncomp(holes);                 % ayrı duran boşlukları bul
    n = cc.NumObjects;                      % boşluk sayısı
    letter = 'Unknown';

    % Hiç şekil kalmadıysa çık
    if ~any(mask(:))
        return;
    end

    % 5) Şekil çok küçükse harf sayma (en az %25 yükseklik, %12 genişlik)
    s = regionprops(mask,'BoundingBox');    % harfi çevreleyen kutu [x y genişlik yükseklik]
    box = s(1).BoundingBox;
    if box(4) < 0.25*size(mask,1) || box(3) < 0.12*size(mask,2)
        return;
    end

    % 6) Karar: boşluk sayısı ve boşluğun yeri (0 = harfin tepesi, 1 = altı)
    p = regionprops(cc,'Centroid');         % boşlukların merkezi
    if n == 1
        y = (p(1).Centroid(2)-box(2))/box(4);
        if y < 0.60                         % A'nın üçgeni üst taraftadır
            letter = 'A';
        end
    elseif n == 2
        y = sort(arrayfun(@(q) (q.Centroid(2)-box(2))/box(4),p));
        % B: biri üstte biri altta ve aralarında yeterli mesafe var
        if y(1) < 0.55 && y(2) > 0.45 && diff(y) > 0.18
            letter = 'B';
        end
    end
end
```

#### 7. `robotaHarf.m`: harfi robota yollar

```matlab
function received = robotaHarf(ip, port, letter)
%ROBOTAHARF  Harfi robota yollar: harf + CR. Robot aynısını geri yollarsa tamamdır.
%   ip, port : robotun adresi ve MECE401 soketinin portu
%   letter   : 'A' ya da 'B'
%   Kamerasız deneme:  robotaHarf(ayarlar().robotIP, 5000, 'A')

    % A ya da B değilse hiç yollama
    if ~any(strcmp(letter, {'A', 'B'})), error('Harf A veya B olmalı.'); end

    % Yollanacak 2 bayt: harfin ASCII kodu (A = 65, B = 66) ve 13 (CR, mesaj bitti)
    tx = uint8([letter 13]);

    % Robota bağlan. Robot sunucu (server), bilgisayar istemcidir (client)
    try
        c = tcpclient(ip, port, "Timeout", 10, "ConnectTimeout", 10);
    catch
        error('Robota bağlanılamadı (%s:%d). Kumandada F1 ile "harf bekleniyor" ekranını açın.', ip, port);
    end

    % Yolla. Robotta bu baytları readLetter programındaki sioGet okur
    write(c, tx);

    % Robotun yanıtını oku (robotta sioSet yollar): kabul ettiyse aynı 2 bayt gelir
    rx = read(c, 2, "uint8");
    if ~isequal(uint8(rx(:)'), tx), error('Robot harfi kabul etmedi.'); end

    % Robotun kabul ettiği harf
    received = char(rx(1));
end
```

---

# Kurulum ve çalıştırma rehberi

Bu sayfa, hiç robot kullanmamış birinin iki projeyi **sıfırdan gerçek robotta çalıştırması** için yazıldı. Sırayla gidin, adım atlamayın.

> **Dürüst durum:** Robot programları (VAL3) bilgisayardaki sanal robotta test edildi ve geçti. 25.12.2026'da SRS denetiminden (VAL3 s7.6) 0 hatayla geçti, MATLAB kameradan A harfini tanıdı. **Gerçek robottaki çizimin sonucu buraya henüz yazılmadı**. İlk çalıştırma bu yüzden yavaş ve elle yapılır ([Bölüm 5](#5-programı-başlatma-her-iki-projede-aynı)).

## İçindekiler

0. [Klasörlerde ne var?](#0-klasörlerde-ne-var)
1. [Güvenlik](#1-güvenlik-önce-bunu-okuyun)
2. [Evde hazırlık (robot yok)](#2-evde-hazırlık-robot-yok)
3. [Robotu tanıma ve elle hareket ettirme](#3-robotu-tanıma-ve-elle-hareket-ettirme)
4. [Programı robota yükleme](#4-programı-robota-yükleme)
5. [Programı başlatma (her iki projede aynı)](#5-programı-başlatma-her-iki-projede-aynı)
6. [PROJE 2, baştan sona](#6-proje-2-baştan-sona)
7. [PROJE 3, baştan sona](#7-proje-3-baştan-sona)
8. [Sorun çıkarsa](#8-sorun-çıkarsa)
9. [Sunum günü kısa listesi](#9-sunum-günü-kısa-listesi)
10. [Kod nasıl çalışıyor? Hoca sorarsa](#10-kod-nasıl-çalışıyor-hoca-sorarsa)

---

## 0. Klasörlerde ne var?

| Klasör | İçinde ne var? | Nerede çalışır? |
|---|---|---|
| `Proje 2/simulasyon` | MATLAB simülasyonu. `main` yazınca açılır. | Bilgisayar, robot gerekmez |
| `Proje 2/robot/MECE401_P2` | **Robotun programı** | Robot |
| `Proje 2/pc` | Kamerayla paleti ve kuleleri okuyup robota yollar | Bilgisayar |
| `Proje 3/simulasyon` | MATLAB harf tanıma ve çizim önizlemesi. `LetterRecognition` yazınca açılır. | Bilgisayar, robot gerekmez |
| `Proje 3/robot/Aytug_P3` | **Robotun programı** (kağıttaki numaralı noktalarla, bunu kullanın) | Robot |
| `Proje 3/robot/Aytug_P3_kod.txt` | Aynı kodun metni. Klasör kopyalanamazsa SRS'e elle yapıştırmak için. | Robotun bilgisayarı |
| `Proje 3/robot/MECE401_P3` | Yedek program: yalnızca 3 kağıt noktası öğretilir, harf ölçüleri sabittir | Robot |
| `Proje 3/pc` | Kamerayla harfi tanıyıp robota yollar | Bilgisayar |
| `Ortak/val3_test` | Robot programlarını evde deneyen sanal robot | Bilgisayar |

Sistem üç parçadan oluşur:

```
 KAMERA ──> BİLGİSAYAR (MATLAB) ──ağ kablosu──> ROBOT KABİNETİ ──> ROBOT KOLU
            fotoğrafa bakar,                    VAL3 programı        hareket eder
            sonucu yollar                       karar verir
```

- **VAL3:** Stäubli robotunun programlama dili. Robot programı bilgisayarda değil, **kabinetin içinde** çalışır.
- **MCP (kumanda):** Robotun ekranlı ve tuşlu el kumandası.
- **Nokta öğretmek:** Kolu elle bir yere götürüp "burayı hatırla" demek.

---

## 1. Güvenlik: önce bunu okuyun

1. Robotu **laboratuvar sorumlusu yanınızdayken** çalıştırın.
2. Kol güçlüyken **kimse kolun uzanabileceği alana girmez** (yaklaşık 1,5 m). Tek istisna: manuel modda, en düşük hızda, **kumandayı elinde tutan kişi** nokta öğretirken yaklaşabilir. Elini tutucuyla masa arasına sokmaz.
3. Bir kişinin tek işi **kırmızı acil durdurma butonunun** başında beklemektir.
4. İlk çalıştırma her zaman **manuel modda ve en düşük hızda** yapılır.
5. Bir şey ters giderse: **Move/Hold tuşunu bırakın** (kol durur). Yetmezse kırmızı butona basın.
6. Öğrettiğiniz bir noktayı değiştirdiyseniz yine en yavaş hızdan başlayın.
7. **Her Run'dan önce kolu elle yukarı kaldırın** (`Z+`). Program ilk iş olarak `jStart` duruşuna gider. Kol kulelerin arasında ya da kağıdın dibindeyse yolda çarpabilir.

---

## 2. Evde hazırlık (robot yok)

### 2.1 Kurulacaklar

İşin içinde iki bilgisayar var:

| Bilgisayar | Ne yapar? | Ne kurulu olmalı? |
|---|---|---|
| **Robotun yanındaki bilgisayar** (laboratuvarın) | Robot programını robota yükler | SRS. Siz bir şey kurmazsınız. |
| **Götüreceğiniz dizüstü** (gruptan birinin) | Kamerayla bakar, sonucu robota yollar. Simülasyonları da gösterir. | Aşağıdaki 1, 2 ve 3 |

Dizüstünü **evde, internet varken** hazırlayın. MATLAB büyük bir indirmedir, laboratuvara bırakmayın. Windows'ta yönetici yetkiniz olsun, çünkü laboratuvarda IP ayarı değiştireceksiniz.

**1. MATLAB (şart, R2020b veya daha yeni)**

1. [mathworks.com](https://www.mathworks.com) sitesinde **okul e-postanızla** hesap açın. Okulun lisansı varsa hesabınızda görünür. Yoksa 30 günlük deneme sürümünü alın.
2. Kurulumda ürün listesi gelince **MATLAB** ve **Image Processing Toolbox** kutularını işaretleyin. İkincisi Proje 3 için şarttır.
3. MATLAB zaten kuruluysa komut penceresine `ver('images')` yazın. Altta `Image Processing Toolbox` satırı çıkmıyorsa **Add-Ons** düğmesinden kurun.

> Lisans herkesin kendi hesabına bağlıdır, dizüstünün sahibi **kendi hesabıyla** girmelidir. Bitiş tarihi sunumdan sonra olsun. Tarayıcıda çalışan MATLAB Online işe yaramaz, robotun kablosuna ulaşamaz.

**2. Python (kamera için)**

1. Başlat menüsüne `cmd` yazıp **Komut İstemi**'ni açın, şunu yapıştırın:

   ```
   winget install -e --id Python.Python.3.13
   ```

2. Komut İstemi'ni **kapatıp yeniden açın**, `python --version` yazın. `Python 3.13...` görmelisiniz.

`winget` bulunamazsa [python.org/downloads](https://www.python.org/downloads/) sayfasından **standalone installer**'ı indirin. İlk ekranda **"Add python.exe to PATH"** kutusunu işaretleyin.

**3. OpenCV (kamera için)**

1. Komut İstemi'ne `python -m pip install opencv-python` yazın.
2. `python -c "import cv2; print(cv2.__version__)"` yazın. Bir sürüm numarası çıkarsa tamamdır.
3. MATLAB açıksa **kapatıp yeniden açın**, yoksa Python'u görmez.

> **Python kurulamadıysa:** Fotoğrafı Windows'un **Kamera** uygulamasıyla çekip programda **dosya olarak seçin**. Proje 2'de pencerede **Dosyadan seç** deyin, Proje 3'te dosya penceresi kendiliğinden açılır. Proje 2'de kalibrasyon ve gösteri fotoğraflarının **hepsini** aynı yolla çekin.

### 2.2 Dosyaları indirme

Depo herkese açıktır, GitHub hesabı gerekmez.

1. [ZIP'i indirin](https://github.com/aytugsaygi/mece-401-project/archive/refs/heads/main.zip). Aynı dosya, [proje sayfasındaki](https://github.com/aytugsaygi/mece-401-project) yeşil **Code** düğmesi → **Download ZIP** ile de iner.
2. ZIP'e sağ tık → **Tümünü ayıkla** → Masaüstü. Dosyaları ZIP'in içinden çalıştırmayın.
3. Laboratuvara gitmeden önce son sürümü indirdiğinizden emin olun. Eski bir ZIP'te düzeltmeler eksik kalabilir.

Şu ikisi her bilgisayarda yeniden ayarlanır, indirilen dosyalarda hazır gelmez:

- **`ayarlar.m`** (`Proje 2/pc` ve `Proje 3/pc`): robotun IP'si ve kamera numarası. ZIP'i yeniden indirirseniz bunları yeniden yazın.
- **Kamera kalibrasyonu** ([6.3](#63-kamerayı-hazırlama-kalibrasyon-bir-kez)): laboratuvarda, **sunumda kullanılacak dizüstünde** yapılır. Dizüstü ya da kamera değişirse baştan yapılır.

### Dizüstü hazır mı? (evde deneyin, 5 dakika)

MATLAB'da klasörü açmak için üstteki klasör çubuğunu kullanın, sonra komutu yazın.

| # | Klasör | Yazın | Görmeniz gereken |
|---|---|---|---|
| 1 | `Proje 2/simulasyon` | `main` | Simülasyon penceresi açılır |
| 2 | `Proje 2/pc` | `test_pc` | `ok  PC: 256 palet...` |
| 3 | `Proje 2/pc` | `imshow(fotografAl(0,'Deneme'))` → **Kamera** | Kameranın çektiği fotoğraf |
| 4 | `Proje 3/pc` | `HarfRobot` → kağıda A yazıp tutun → **CAPTURE & RECOGNIZE** | `LETTER: A` |

- 4. adımda **SEND TO ROBOT** evde hata verir. Normaldir, robot bağlı değil.
- USB kamera kullanacaksanız 3. adımda `0` yerine `1` yazın. Çalışan numarayı iki `ayarlar.m` dosyasına da yazın.
- Kamera açılmazsa: **Windows Ayarlar → Gizlilik ve güvenlik → Kamera** → masaüstü uygulamalarına izin verin.

### 2.3 Robotsuz prova (çok faydalı, 10 dakika)

Robottaki programın **aynısını** bilgisayarda çalıştırır. Kumandanın ekranında ne göreceğinizi önceden öğrenirsiniz.

1. `Ortak/val3_test` klasörünü açın. Üstteki adres çubuğuna `cmd` yazıp Enter'a basın.
2. Siyah pencereye `python sanal_robot.py 2` yazın (Proje 3 için `3`, yedek programı için `3y`).
3. Program tuş sorunca `F1`, `F2` gibi yazıp Enter'a basın.
4. Bilgisayar programını da denemek isterseniz `pc/ayarlar.m` içinde `robotIP` değerini `"127.0.0.1"` yapın. **Sonra geri değiştirmeyi unutmayın.**

Kodda bir şey değiştirdiyseniz `python test_projeler.py` yazın. En sonda `TUM TESTLER GECTI` görmelisiniz.

**Yalnızca simülasyonları göstermek için:** MATLAB'da üstteki klasör çubuğundan `Proje 2/simulasyon` klasörünü açıp `main` yazın ya da `Proje 3/simulasyon` klasörünü açıp `LetterRecognition` yazın (bu ikincisi kamera ister).

### 2.4 SRS varsa (isteğe bağlı, önerilir)

Bu adım **robotun yanındaki bilgisayarda** yapılır, kendi dizüstünüze SRS kurmayın. O bilgisayarda SRS varsa kodu Stäubli'nin kendi denetleyicisinden geçirin:

1. SRS'i açın → **New** ile yeni hücre → kontrolör **CS8C**, robot **TX90XL**, sürüm laboratuvardaki robotla aynı (s7.x).
2. Hücreyi kapatın. Windows'ta `Proje 2/robot/MECE401_P2` ve `Proje 3/robot/Aytug_P3` klasörlerini hücrenin `usr\usrapp` klasörüne kopyalayın. Hücreyi yeniden açın.
   - **`usrapp` nerede?** SRS'te elle bir uygulama açtıysanız (bizde adı `Aytug`), Windows'ta onun bir dosyasını aratın, örneğin `A_drawing.pgx`. Dosyanın durduğu `Aytug` klasörünün bir üstü `usrapp` klasörüdür.
   - Elle açılan `Aytug` uygulaması bu depoda yoktur, yalnızca o bilgisayardadır. `Aytug_P3` onun yerine geçer.
3. Cell Explorer'da `Controller1`'e sağ tıklayın → **Open Application** → uygulamanın klasöründeki PJX dosyasını seçin. Her uygulama için tekrarlayın.
4. Uygulamaya sağ tıklayın → **Check**. Hata sayısı 0 olmalı. `siPC ... IO not linked` uyarısı normaldir, soket SRS'te değil robotta tanımlıdır. Hata çıkarsa ekran görüntüsünü saklayın.

> SRS'te değişiklik **kaydetmek** için USB lisans anahtarı (dongle) gerekir. Bakmak ve denetlemek için gerekmez.

### 2.5 Laboratuvara götürülecekler

- [ ] İçinde `MECE401_P2` ve `Aytug_P3` klasörleri olan **USB bellek**: FAT32, tercihen 2 GB veya altı. Biçimlendirmek için: Bu Bilgisayar → belleğe sağ tık → Biçimlendir → FAT32 (**içindeki her şey silinir**).
- [ ] [2.1](#21-kurulacaklar)'deki gibi hazırlanmış, [denemesi yapılmış](#dizüstü-hazır-mı-evde-deneyin-5-dakika) **dizüstü** ve şarj aleti. Proje klasörü içinde olsun.
- [ ] Varsa USB kamera ve onu sabitleyecek ayak ya da bant
- [ ] Mümkünse yedek olarak hazırlanmış ikinci bir dizüstü
- [ ] **Ağ (ethernet) kablosu**, gerekiyorsa USB-ethernet çevirici
- [ ] Cetvel veya kumpas
- [ ] Proje 2: en az **7 eş silindir parça**, 8 yuvalı palet (2 sıra × 4 yuva, **yuva aralıkları eşit**)
- [ ] Proje 3: keçeli kalem, A4 kağıt, **bant**, harf yazılı kağıtlar

### 2.6 Laboratuvar sorumlusuna sorulacaklar

1. Robotun **IP adresi** nedir?
2. Tutucu hangi **valfe** bağlı? (Kod `valve1` varsayar.)
3. Tutucu bizim **parçayı ve kalemi** tutabiliyor mu? Hava basıncı açık mı?
4. Kabinetteki **VAL3 sürümü** nedir? Kumandada Control panel'de de yazar. Kod **s7** içindir. s8 (CS9 kabinet) ise dosyaların SRS ile çevrilmesi gerekir. s6 ise bu dosyalar açılmaz.

---

## 3. Robotu tanıma ve elle hareket ettirme

### 3.1 Kumandadaki (MCP) tuşlar

| Tuş | Ne yapar? |
|---|---|
| **Kırmızı mantar buton** | Acil durdurma. Çevirince geri çıkar. |
| **Arkadaki onay butonu (dead man)** | Manuel modda **yarıya kadar basılı tutulur**. Bırakınca **ya da sonuna kadar sıkınca** kolun gücü kesilir. |
| **Yeşil ışıklı güç tuşu** | Kola güç verir. Sabit yanıyorsa kol güçlü demektir. |
| **Joint / Frame / Tool / Point** | Elle hareketin türü |
| **+ ve − tuşları** (1-6 / X Y Z RX RY RZ) | Kolu elle hareket ettirir |
| **Hız tuşları (+ / −)** | Hızı değiştirir. Hız, ekranın üstünde % olarak yazar. |
| **Run / Stop** | Programı başlatır / hemen keser |
| **Move/Hold** | Programın hareketine izin verir |
| **F1 … F8** | Ekranın altında, üstlerinde yazan işi yapar |
| **1, 2, 3 (beyaz tuşlar)** | Valfleri, yani tutucuyu elle açıp kapatır |
| **Menu / User / Esc / Return** | Ana menü / programın ekranı / geri / onay |
| **Ok tuşları** | Listelerde gezer. Sağ ok `+` olan satırı açar, sol ok kapatır. |
| **Shift** | **Rakamlar ve eksi işareti Shift ile yazılır.** Shift'siz basarsanız harf çıkar. |

### 3.2 Robotu açma

1. Kabinetin ana şalterini açın. Kumandada **Main menu** gelene kadar bekleyin (birkaç dakika).
2. Kabinetteki anahtarı **manuel** (el simgesi) konumuna çevirin.
3. Kırmızı butonların hepsi çekili olsun.
4. Kumandayı yuvasına takıp çıkarın. Arkadaki onay butonunu **yarıya kadar** basılı tutun.
5. **15 saniye içinde** güç tuşuna basın. Yeşil ışık önce yanıp söner, sonra **sabit** yanar. Kol hazır.

Güç gelmiyorsa onay butonunu bırakıp yeniden yarıya basın ve tekrar deneyin.

### 3.3 Kolu elle hareket ettirme

Onay butonu hep yarıya basılıyken:

- **Kaba hareket:** **Joint** tuşu → `+`/`−` tuşları her eklemi ayrı döndürür.
- **Düz hareket:** **Frame** tuşu → `X`, `Y`, `Z` tuşları kolu masaya göre düz götürür. `Z+` yukarı, `Z−` aşağıdır.
- **Hız:** Masaya yaklaşırken en düşüğe indirin.

**Tutucuyu dik aşağı çevirme:**

1. **Joint** moduyla kolu, tutucu gözle bakınca aşağı bakacak hale getirin. Çevresi boş ve yüksekte olsun.
2. Kolay yol: **Point** tuşu → **Mode** menüsüyle **Align** seçin → **Move/Hold** tuşunu basılı tutun. Kol, ucunu yerinde tutup en yakın eksene hizalar, yani tam dik olur.
3. Kontrol: **Frame** moduna geçin. `RX` = 180 (veya −180) ve `RY` = 0 yazmalı. Yazmıyorsa RX ve RY tuşlarıyla düzeltin.

> **Altın kural:** Tutucuyu bir kez dik aşağı çevirdikten sonra, bütün noktaları öğretirken **RX, RY, RZ tuşlarına bir daha dokunmayın**. Yalnızca X, Y, Z kullanın. Böylece tutucunun boyunu (TCP) ayrıca ölçmeniz de gerekmez.

---

## 4. Programı robota yükleme

Menü adları robotun yazılım sürümüne göre biraz değişebilir.

> **Bizim laboratuvarda önerilen yol** (24.12.2026'da robotu kullanan bir gruptan öğrenildi): VAL3 işi **robotun yanındaki bilgisayarda** yapılıyor, robota **ethernet** ile bağlanılıyor. Kendi bilgisayarınıza SRS kurmanız gerekmez.
>
> 1. `MECE401_P2` ve `Aytug_P3` klasörlerini USB bellekle **robotun bilgisayarına** götürün. Kodu elle yazmayın.
> 2. Soketi kurun ([4.1](#41-soket-ayarı-bir-kez-yapılır-programı-açmadan-önce)).
> 3. SRS'te denetleyin ([2.4](#24-srs-varsa-isteğe-bağlı-önerilir)) ve robota gönderin ([4.3](#43-usb-yerine-ağ-kablosuyla-yükleme-srs-ya-da-filezilla)).
> 4. Kendi dizüstünüz yalnızca **MATLAB ve kamera** için bağlanır ([4.4](#44-bilgisayarı-robota-bağlama)). Ethernet girişi yoksa laboratuvar sorumlusunda USB-ethernet çevirici var.
>
> Bu yol olmazsa USB'yi doğrudan kabinete takın ([4.2](#42-programı-usb-ile-kopyalama)).

### 4.1 Soket ayarı (bir kez yapılır, **programı açmadan ÖNCE**)

Bilgisayardan gelen mesaj bu "kapıdan" girer. İki proje de aynı kapıyı kullanır.

1. **Main menu → Control panel → I/O → Socket → TCP Servers**
2. Yeni ekleyin (**New** ya da **+**):

| Alan | Değer |
|---|---|
| Name | `MECE401` (aynen böyle, büyük harfle) |
| Port | `5000` |
| Clients (en çok bağlantı) | `1` |
| Timeout | `2` saniye. **0 yazmayın**, yoksa Esc tuşu çalışmaz. |
| End of string | `13` |

3. **OK** ve kaydedin.

Başka grupların soketlerini **silmeyin**. Listede `5000` portunu kullanan başka bir soket varsa bizimkine `5001` verin ve iki `ayarlar.m` dosyasında `port` değerini de `5001` yapın.

### 4.2 Programı USB ile kopyalama

1. USB belleğin **ana dizininde** `MECE401_P2` ve `Aytug_P3` klasörleri olsun. İçlerindeki dosyaları tek tek değil, **klasörü bütün olarak** kopyalayın.
2. Belleği kabinetin USB girişine takın.
3. **Main menu → Application manager → Open** → disk olarak **USB** → `MECE401_P2` → **OK**.
4. Programın adı üzerindeyken **Exp.** (Export) → hedef olarak **Disk** seçin, adı değiştirmeyin → **OK**. Program artık robotun içinde.
5. USB'den açtığınızı **Clo.** (Close) ile kapatın. Belleği çıkarın.
6. **Open** → **Disk** → `MECE401_P2` → **OK**. **Bundan sonra hep Disk'tekini kullanın.**

`Aytug_P3` için de aynısını yapın. Çalışırken **aynı anda yalnızca bir program açık olsun**: Proje 3'e geçerken Proje 2'yi **Clo.** ile kapatın.

### 4.3 USB yerine ağ kablosuyla yükleme (SRS ya da FileZilla)

Önce bilgisayarı robota bağlayın ([4.4](#44-bilgisayarı-robota-bağlama)). `ping` yanıt vermeli.

**SRS ile.** Aktarma için USB lisans anahtarı (dongle) gerekmez. Anahtar yalnızca SRS'in içinde kod düzenleyip **kaydetmek** için gerekir.

1. `MECE401_P2` ve `Aytug_P3` klasörlerini SRS hücresinin `usr\usrapp` klasörüne kopyalayın ([2.4](#24-srs-varsa-isteğe-bağlı-önerilir)).
2. Üstteki **Home** şeridinden **Transfer Manager**'ı açın. Robotun IP'sini yazın. Kullanıcı `default`, şifre boş (okul değiştirmediyse).
3. Solda bilgisayar, sağda robot görünür. **Soldaki** iki uygulamayı işaretleyin, oku **soldan sağa** çevirin, **Transfer**'e basın.

**SRS yoksa FileZilla ile** (ücretsiz, lisanssız): sunucu = robotun IP'si, kullanıcı `default`, şifre boş, port `21`. İki klasörü `/usr/usrapp` içine sürükleyin.

İkisinde de sonra kumandada **Application manager → Open → Disk** ile programı açın.

### Dikkat: programı ikinci kez yüklerken

Öğrettiğiniz noktalar robottaki `.dtx` dosyasında durur. Klasörün tamamını yeniden kopyalarsanız **bütün noktalar silinir**.

- **Açıklama eklenen sürümü robota almak için** `Aytug_P3` klasöründen yalnızca 5 `.pgx` dosyasını kopyalayın.
- Kod düzeltmesinde yalnızca değişen **`.pgx`** dosyalarını kopyalayın, `.dtx` dosyasına dokunmayın.
- Sonra kumandada **Rld.** (Reload) yapın ya da programı kapatıp açın.
- Noktaları öğretip **Save** yaptıktan sonra uygulamayı **Exp.** ile USB'ye de kaydedin. Yedeğiniz olur.

### 4.4 Bilgisayarı robota bağlama

1. Robotun IP'sine bakın: **Control panel → Controller configuration** (fabrika değeri `192.168.0.254`).
2. Ağ kablosunu dizüstünden kabinetin **J204** girişine takın.
3. Windows: **Ayarlar → Ağ ve İnternet → Ethernet → IP ataması → Düzenle → El ile → IPv4 açık**:
   - IP adresi: robotunkiyle ilk üç sayı aynı, son sayı farklı. Örnek: `192.168.0.10`
   - Alt ağ maskesi: `255.255.255.0` (bazı ekranlarda ön ek uzunluğu `24`)
   - Ağ geçidi ve DNS: boş bırakın
4. Komut satırına `ping 192.168.0.254` yazın. **"Reply / Yanıt"** görüyorsanız bağlantı tamam.
5. `Proje 2/pc/ayarlar.m` ve `Proje 3/pc/ayarlar.m` içindeki `robotIP` değerini robotun IP'si yapın.
6. Bağlantıyı kamerasız denemek için: robotta Proje 3'ü açıp **F1** ile "harf bekleniyor" ekranına gelin. MATLAB'da `Proje 3/pc` klasöründe şunu yazın: `robotaHarf(ayarlar().robotIP, 5000, 'A')`. Kumandada **HARF: A** çıkarsa her şey tamamdır.

> Bağlantı kurulamazsa sunum yanmaz: iki programda da **elle giriş** seçeneği var.

İşiniz bitince dizüstünde **IP ataması**'nı yeniden **Otomatik (DHCP)** yapın. Yoksa o girişten internete bağlanamaz.

---

## 5. Programı başlatma (her iki projede aynı)

**Önce noktaları öğretmiş olmanız gerekir** ([6.2](#62-noktaları-öğretme) veya [7.2](#72-noktaları-öğretme)). Eksik nokta varsa program ekrana yazar ve **kolu hiç hareket ettirmez**.

### İlk çalıştırma: manuel mod (her zaman önce bu)

1. Kolu elle, etrafında hiçbir şey olmayan **yüksek** bir yere getirin. **Bunu her Run'dan önce yapın**, çünkü program önce `jStart`'a gider.
2. Hızı en düşüğe indirin (%1-%5).
3. **Application manager**'da programı seçin → **Run** → **OK**.
4. **User** tuşuna basın: programın ekranı gelir. Tuş beklediğinde F1, F2… ile yanıtlayın.
5. Onay butonu yarıya basılı ve kol güçlüyken **Move/Hold tuşunu basılı tutun**. Kol yalnızca bastığınız sürece hareket eder. **Bırakınca durur, basınca kaldığı yerden devam eder.** Onay butonunu bırakırsanız kolun gücü de kesilir: gücü yeniden verip Move/Hold'a basın.
6. Kol yanlış yere gidiyorsa Move/Hold'u bırakın, **Stop** ile programı kesin ve noktayı yeniden öğretin.

### Sorunsuz bitince: yerel (local) mod

1. Herkes alandan çıkar, hücre kapısı kapanır, kumanda yuvasına takılır.
2. Anahtarı **local** konumuna çevirin. Güç tuşuna basın.
3. Hızı **%10** yapın → **Run** → **OK**.
4. Move/Hold'a **bir kez** basın: hareket başlar. Yeniden basınca duraklar.
5. Sorun yoksa hızı kademeli artırın.

> Güç kesilip geri geldiyse Move/Hold'a iki kez basmak gerekir: ilki kolu kaldığı yere yavaşça götürür, ikincisi programı sürdürür.

### Program yarıda kesildiyse (Stop, hata, acil durdurma)

1. Kol güçlüyken `Z+` ile **dümdüz yukarı** çıkın. Önce yana gitmeyin.
2. Tutucuda parça kaldıysa altına elinizi değil, bir kutu koyup beyaz **1** tuşuyla bıraktırın. Parçayı bir yuvaya elle yerleştirin. (Proje 3'te kalem tutucuda kalsın.)
3. Programı **Run** ile baştan başlatın. Proje 2'de başlangıç durumunu yeniden girersiniz, program eski durumu hatırlamaz.

---

## 6. PROJE 2, baştan sona

**Ne yapıyor?** Robot, 8 yuvalı palet (Sektör A) ile iki kule (Sektör B) arasında silindir parçaları rastgele taşır. B'de toplam 7 parça, bir kulede 5 parça ya da A'da 6 parça olunca kendiliğinden durur.

### 6.1 Masayı hazırlama

1. Paleti ve kule yerlerini robotun rahat uzanacağı bir yere koyun ve **bantlayın**. Oynarsa noktaları yeniden öğretirsiniz.
2. Kule 1 ile Kule 2 arasında ve kulelerle palet arasında **tutucunun açık parmaklarının sığacağı kadar** boşluk bırakın.
3. Paletin 4 yuvası arasındaki mesafe **eşit** ve iki sıra **paralel** olmalı. Program yalnızca köşelerden hesap yaptığı için ara yuvaları buna göre bulur.
4. Bir parçanın **boyunu (mm)** ölçün. En doğrusu: 5 parçayı üst üste koyup ölçün, 5'e bölün.

### 6.2 Noktaları öğretme

![Proje 2 noktaları](gorseller/proje2_noktalar.svg)

Paletin hangi köşesine "1" diyeceğinizi siz seçersiniz. Önemli olan sıra: **1-2-3-4 bir kenarda**, 5 numara 4'ün yanında, 8 numara 1'in yanında.

**Hazırlık (bir kez):**

1. **Application manager**'da `MECE401_P2` programını **açın** (çalıştırmayın). Açık değilse noktalar listede görünmez.
2. Kola güç verin, tutucuyu dik aşağı çevirin ([3.3](#33-kolu-elle-hareket-ettirme)).
3. Hareket ekranında **Sel.** menüsünden tool olarak `tTool`, frame olarak `world` seçin.
4. Beyaz **1** tuşuyla tutucuyu açın, araya bir parça koyun, yine **1** ile kapatın. Parça düz ve ortada dursun.

**Beş kartezyen nokta** (`pSlot1`, `pSlot4`, `pSlot8`, `pTower1`, `pTower2`). Her biri için:

1. **Frame** moduyla kolu götürün. Tutucudaki parça tam o yuvanın (ya da kule yerinin) **üstünde** olsun.
2. Hızı en düşüğe alın. `Z−` ile, parça zemine **tam değene kadar** inin. Bastırmayın.
3. Hareket ekranındaki **nokta listesinden** adı seçin (örneğin `pSlot1`).
4. Alttaki **Here** tuşuna basın → **OK** ile onaylayın.
5. `Z+` ile yukarı çıkın. Sıradaki noktaya geçin.

**Başlangıç duruşu `jStart`:**

1. Kolu masanın ortasına doğru, **yüksek** bir yere götürün: 5 parçalık kuleden en az 10 cm yukarıda, tutucu dik aşağı.
2. Eklem (joint) listesinden `jStart` seçin → **Here** → **OK**. Yeterince yüksek değilse program size gereken en düşük `z` değerini yazar.

**Parça boyu `nPartH`:**

1. **Application manager → MECE401_P2 → Global data → num → `nPartH`** → **Return**.
2. Ölçtüğünüz boyu mm olarak yazın (örneğin `40`) → **Return** → **OK**. Bu değer 0 iken program çalışmaz.

**Kaydedin: Save** (hareket ekranında ve Application manager'da vardır). Kaydetmezseniz robot kapanınca hepsi silinir.

**Bitince tutucudaki parçayı çıkarın** (beyaz **1**).

### 6.3 Kamerayı hazırlama (kalibrasyon, bir kez)

Kamera başlangıçta hangi yuvaların dolu olduğunu ve kulelerin boyunu okur. **Tek kamera** kullanacaksanız paleti ve iki kuleyi aynı karede, biraz yukarıdan ve önden görsün. **İki kamera** varsa biri palete, biri kulelere baksın.

1. Kamerayı **sabitleyin**. Kalibrasyondan sonra oynarsa baştan yapılır.
2. `Proje 2/pc/ayarlar.m`: kamera numaralarını yazın (dizüstünün kendi kamerası `0`, USB kamera genelde `1`).
3. MATLAB'da `Proje 2/pc` klasörünü açın, `kalibrasyon` yazın.
4. **Palet ve kuleler boşken** ilk fotoğrafı çekin: çıkan pencerede **Kamera** deyin (kamera yoksa **Dosyadan seç**). Sırayla yuva **1, 4, 5, 8** merkezlerine tıklayın. İki kamera varsa boş kulelerin fotoğrafını ayrıca ister.
5. **Her kuleye 3 parça** koyup ikinci fotoğrafı çekin. Sırayla Kule 1'in altına ve üstüne, Kule 2'nin altına ve üstüne tıklayın.
6. `Kalibrasyon tamam` yazmalı.

Robot kolu fotoğraflarda **görünmesin**. Işığı da değiştirmeyin.

### 6.4 Çalıştırma

1. Parçaları istediğiniz gibi dizin. **Toplam 7-9 parça** iyi bir gösteri olur. 5'ten az parçayla hiçbir bitiş koşuluna ulaşılamaz, program yalnızca F8 ile durur.
2. Tutucu **boş** ve kol **yüksekte** olsun. Programı [Bölüm 5](#5-programı-başlatma-her-iki-projede-aynı)'teki gibi başlatın.
3. Ekran sorar: **F1 = KAMERA**, **F2 = ELLE gir**.
   - **F1:** Ekranda "Bilgisayar bekleniyor" yazar. MATLAB'da `kameraGonder` yazın, fotoğrafı çekin. Okunan durumu kontrol edin, yanlışsa düzeltip **OK** deyin.
   - **F2:** Her yuva için F1 = dolu, F2 = boş. Kuleler için F1 = 0 parça, F2 = 1 parça… F6 = 5 parça.
4. Ekranda durum görünür. Masayla aynıysa **F1 = BASLA**.
5. Kol taşımaya başlar. Ekranda her işlem yazar.
6. **Durdurmak için F8 ya da Esc:** robot **elindeki işlemi bitirir**, başlangıç duruşuna döner ve durur. Projenin istediği "stop" budur.
   - Tuşun çalışması için programın ekranı açık olmalı (**User** tuşu).
   - Manuel modda eliniz yetmiyorsa Move/Hold'u bırakın, F8'e basın, sonra Move/Hold'a yeniden basın.

> Kumandanın **Stop** tuşu farklıdır: işlemi bitirmez, programı **hemen** keser. Tutucuda parça kalabilir.

---

## 7. PROJE 3, baştan sona

**Ne yapıyor?** Kağıda yazılmış A ya da B harfini kamera görür, MATLAB tanır, robota yollar. Robot aynı harfi kalemle çizer.

### 7.1 Masayı ve kalemi hazırlama

1. A4 kağıdı masaya **dört köşesinden bantlayın**. Altına ince bir karton ya da mouse pad koyarsanız kalem daha yumuşak basar.
2. Kola güç verin, tutucuyu dik aşağı çevirin ([3.3](#33-kolu-elle-hareket-ettirme)).
3. Tutucuyu beyaz **1** tuşuyla açın, **kalemi** yerleştirip kapatın. Kalem dik dursun ve kaymasın. Gerekirse bantla kalınlaştırın.

### 7.2 Noktaları öğretme

![Proje 3 noktaları](gorseller/aytug_p3_noktalar.svg)

**Hazırlık:** **Application manager**'da Proje 2 açıksa **Clo.** ile kapatın, `Aytug_P3` programını **açın** (çalıştırmayın). Hareket ekranında **Sel.** menüsünden tool olarak `tPen`, frame olarak `world` seçin.

Kağıda kurşun kalemle ince bir A ve B çizip noktaları numaralayın. İki harf aynı kağıtta ya da yan yana iki kağıtta olabilir, yükseklikleri aynı olmalı. Sonra A için `pA1` … `pA5`, B için `pB1` … `pB6` noktalarının her birinde:

1. **Frame** moduyla kalemi noktanın üstüne getirin.
2. En düşük hızda `Z−` ile, kalem kağıda **hafifçe değene kadar** inin. Kağıtta küçük bir nokta oluşsun, yeter.
3. Hareket ekranındaki listeden noktayı seçin → **Here** → **OK**.
4. `Z+` ile yukarı çıkın.

**`jStart`:** Kalemi kağıttan 10-60 cm yukarı kaldırın → `jStart` → **Here** → **OK**.

**Save** ile kaydedin. Yalnızca A'yı öğretip önce onu deneyebilirsiniz. Eksik, eğik ya da erişilemeyen nokta varsa program numarasını yazar ve hareket etmez. Numaraları karıştırırsanız program bunu **anlamaz**, harf bozuk çizilir. Havada deneme bu yüzden önemlidir.

> **Zaman azsa:** Yedek program `MECE401_P3` 11 nokta yerine 3 kağıt noktası ister ([çizimi](gorseller/proje3_noktalar.svg)): `pOrigin`, `pPaperX`, `pPaperY` ve `jStart`. Çalıştırması aynıdır, kalem baskısı `nPenZ` ile ayarlanır (`-0.5` daha çok bastırır). X ile Y'yi ters öğretirseniz "kagit yonu ters" yazar ve hareket etmez.

### 7.3 Çalıştırma

1. Programı [Bölüm 5](#5-programı-başlatma-her-iki-projede-aynı)'teki gibi başlatın. Ekranda **"MOD: HAVADA DENEME"** yazar: robot harfi kağıdın 20 mm **üstünde** çizer, kalem değmez. Program her açılışta bu modla başlar.
2. **F2** (elle A) → **F1 = CIZ**. Kolun yolunu izleyin. Sonra **F3** (elle B) ile aynısını yapın.
3. İkisi de düzgünse **F5** ile **"GERCEK CIZIM"** moduna geçin. Yine F2 → F1 ile A çizdirin.
4. Kalem yazmıyorsa ya da fazla bastırıyorsa: önce **F8** ile programdan çıkın. **Application manager → Aytug_P3 → Global data → num → `nPress`** değerini değiştirin: `0.5` yarım milimetre daha bastırır. 0 ile 2 arası kabul edilir. Fazla bastırıyorsa noktaları kağıda daha hafif değerek yeniden öğretin. **Save** yapıp programı yeniden başlatın.
5. Eski kağıdın **aynı yerine** yeni kağıt bantlayın (noktaları yeniden öğretmek gerekmez). Ekranda "GERCEK CIZIM" yazdığından emin olun. Şimdi asıl gösteri:
   1. Kumandada **F1**: "Bilgisayardan harf bekleniyor".
   2. MATLAB'da `Proje 3/pc` klasörünü açın, `HarfRobot` yazın.
   3. Beyaz kağıda **koyu renk keçeli kalemle**, büyük ve boşlukları tam kapalı bir A ya da B yazın. Harf görüntünün yaklaşık yarısını kaplasın. Kameraya tutun, **CAPTURE & RECOGNIZE**'a basın (3 saniye sonra çeker).
   4. Harf doğru tanındıysa **SEND TO ROBOT**.
   5. Kumandada gelen harf görünür. **F1 = CIZ**.
6. **F8** ile programdan çıkın.

> Robot, bilgisayardan harf gelse bile siz kumandada F1'e basmadan **hareket etmez**.

---

## 8. Sorun çıkarsa

| Gördüğünüz | Nedeni ve çözümü |
|---|---|
| Kola güç gelmiyor | Onay butonunu bırakıp yarıya basın, 15 saniye içinde güç tuşuna basın. Kırmızı butonlar çekili mi? Acil durdurmadan sonra kumandayı bir kez yuvasına takın. |
| Program çalışıyor ama kol kıpırdamıyor | Manuel modda Move/Hold **basılı tutulur**. Local modda bir kez basılır. |
| `HATA: ... ogretilmemis` ya da `... ogretin` | O nokta öğretilmemiş ya da kaydedilmemiş. [6.2](#62-noktaları-öğretme) / [7.2](#72-noktaları-öğretme) |
| Noktalar listede görünmüyor | Program açık değil. **Application manager → Open** ile açın, **Sel.** menüsünden tool ve frame seçin. |
| Rakam yerine harf çıkıyor | **Shift** ile birlikte basın. |
| Program hiç açılmıyor ya da "version" hatası veriyor | Ekranın ve Control panel'deki VAL3 sürümünün fotoğrafını çekin. Dosyalar o sürüme göre düzenlenmeli. |
| Program satır hatası (syntax) veriyor | Dosya adı ve satır numarası görünecek şekilde fotoğraf çekin. Düzeltilen `.pgx` dosyası [böyle](#dikkat-programı-ikinci-kez-yüklerken) yüklenir. |
| `HATA: nPartH ...` | Parça boyunu girin ([6.2](#62-noktaları-öğretme)). |
| `HATA: jStart cok alcak` | Kolu daha yukarı alıp `jStart`'ı yeniden öğretin. |
| `HATA: erisilemiyor` | O yer robota çok uzak. Paleti ya da kağıdı yaklaştırıp noktaları yeniden öğretin. |
| `HATA: jStart kagittan 10-60 cm ...` | `jStart` öğretilmemiş, çok alçak ya da çok yüksek. Yeniden öğretin. |
| `HATA: yuksekligi farkli, nokta 3` | O nokta kağıda değmeden öğretilmiş ya da hiç öğretilmemiş. Yazan numarayı yeniden öğretin. 1 numara hiç öğretilmediyse de başka bir numara yazabilir. |
| `HATA: kalem dik degil` | Tutucu dik aşağı değil ([3.3](#33-kolu-elle-hareket-ettirme)). |
| `HATA: kagit yonu ters` (yedek program) | `pPaperX` ile `pPaperY` karışmış. |
| Program açılırken `siPC` ya da `Socket` hatası | Soketi ([4.1](#41-soket-ayarı-bir-kez-yapılır-programı-açmadan-önce)) programı açmadan önce kurun. Adı tam `MECE401` olmalı. Sonra programı kapatıp açın. |
| Tutucu **ters** çalışıyor (açması gerekirken kapanıyor) | Sorumluya söyleyin: hava hortumları yer değiştirebilir ya da Control panel → I/O'da valfin mantığı *inversed* yapılabilir. |
| Tutucu hiç çalışmıyor | Başka valfe bağlı olabilir. **Global data → tool → `tTool` → Edit** içinde çıkışı değiştirin. |
| Parçayı ortalamadan tutuyor | O noktayı yeniden öğretin. Yuva 2, 3, 6, 7 kötüyse `pSlot4` ve `pSlot8`'i daha özenli öğretin. |
| Üst katlarda parça düşüyor ya da eziliyor | `nPartH` yanlış. 5 parçayı üst üste ölçüp 5'e bölün. |
| MATLAB: "Robota bağlanılamadı" | Önce robot ekranı "bekleniyor" demeli, sonra gönderin. `ping` yanıt veriyor mu? IP doğru mu? Olmazsa Windows güvenlik duvarını kısa süre kapatıp deneyin, sonra yeniden açın. |
| Kamera açılmıyor | Zoom, Teams, Kamera uygulamasını kapatın. `ayarlar.m`'de numarayı 0/1 değiştirin. Proje 3'te telefonla çektiğiniz fotoğrafı **Dosyadan seç** ile verebilirsiniz. Proje 2'de kamera sabit olmak zorunda, orada **F2 = ELLE gir** kullanın. |
| MATLAB: `Unrecognized function ... 'im2gray'` ya da `'imbinarize'` | Image Processing Toolbox kurulu değil ya da MATLAB çok eski ([2.1](#21-kurulacaklar)). |
| `python` yazınca Microsoft Store açılıyor ya da "Python was not found" | Python kurulu değil ya da pencere eski. Kurup ([2.1](#21-kurulacaklar)) Komut İstemi'ni ve MATLAB'ı kapatıp açın. |
| `No module named 'cv2'` | `python -m pip install opencv-python` yazın. |
| Harf tanınmıyor | Koyu keçeli kalem, beyaz kağıt, düz tutun. Harf kadrajı doldurmasın, çok kalın ve gri baskı harf kullanmayın; kağıdı biraz uzaklaştırın. A'nın bir, B'nin iki deliği **tam kapalı** olmalı. |
| Hareket sırasında program hata verip durdu | Önce [yarıda kesilme adımlarını](#program-yarıda-kesildiyse-stop-hata-acil-durdurma) uygulayın. |
| Hatanın nedenini öğrenmek | **Main menu → Events logger**: son mesajın fotoğrafını çekin. **Task manager** hangi satırda durduğunu gösterir. |

---

## 9. Sunum günü kısa listesi

1. [ ] Robotu aç, manuel mod, güç ver ([3.2](#32-robotu-açma))
2. [ ] Soket `MECE401` duruyor, programlar **Disk**'ten açılıyor, noktalar kayıtlı
3. [ ] Palet, kuleler ve kağıt yerinden oynamış mı? Oynadıysa noktaları yeniden öğret
4. [ ] `ping` çalışıyor, `ayarlar.m`'de `robotIP` doğru (**`127.0.0.1` kalmamış**)
5. [ ] MATLAB açılıyor, lisans geçerli, kamera çalışıyor
6. [ ] **Proje 2:** önce F2 (elle giriş) ile manuel modda bir deneme → sonra kamerayla asıl gösteri → bir kez F8 ile durdurmayı göster
7. [ ] **Proje 3:** havada A ve B → gerçek çizim → kamerayla asıl gösteri
8. [ ] Yedek plan: ağ ya da kamera bozulursa iki programda da elle giriş var. Robot da olmazsa `Proje 2/simulasyon` ve `Proje 3/simulasyon`

---

## 10. Kod nasıl çalışıyor? (Hoca sorarsa)

### Proje 2: istenen → nerede yapılıyor

| Ödevde istenen | Dosya (`Proje 2/robot/MECE401_P2`) |
|---|---|
| İki işlemden birinin, yuvanın ve kulenin rastgele seçimi | `selectMove.pgx` |
| 1…n arası rastgele tam sayı üreten kendi kodumuz (Wichmann-Hill) | `randInt.pgx` |
| İşlem 1: palet → kule | `pickNplace.pgx` |
| İşlem 2: kule → palet | `pickNback.pgx` |
| Bitiş koşulları (B = 7, kule = 5, A = 6) | `checkEnd.pgx` |
| Paralel çalışan tuş dinleyici, son işlem bitince durma | `keyListener.pgx`, `taskCreate` ile `start.pgx`'ten başlatılır |
| Başlangıç durumunun kamerayla okunması | `Proje 2/pc/durumBul.m` → ağ → `readCamera.pgx` |

- **8 yuva için neden 3 nokta yetiyor?** `calcPoints.pgx`, yuva 1, 4 ve 8'den `setFrame` ile paletin kendi koordinat sistemini kurar, aradaki yuvaları `compose` ile hesaplar. Palet masada dönük dursa da çalışır.
- **Kulelere neden çarpmıyor?** Yana giden her hareket, 5 parçalık kulenin de üstünde kalan sabit bir yükseklikte (`nZSafe`) yapılır. Kol yalnızca hedefin tam üstündeyken iner.
- **Ulaşılamayan nokta varsa?** Hareketten önce bütün noktalar `pointToJoint` ile denenir.

### Proje 3: istenen → nerede yapılıyor

| Ödevde istenen | Dosya |
|---|---|
| A ile B'yi ayırt etmek | `Proje 3/pc/recognizeLetter.m`: harfteki kapalı bölgeleri sayar (A = 1, B = 2) ve yerlerine bakar |
| Bilgiyi robota yollamak | `Proje 3/pc/robotaHarf.m` → TCP, port 5000 → `readLetter.pgx` |
| Harfi çizmek | `A_drawing.pgx`, `B_drawing.pgx`: öğretilen noktalar arasında düz çizgi (`movel`) |
| Kalemi kaldırmak, havada deneme | `appro` ile noktanın 20 mm üstü |
| Hareketten önce noktaları denetlemek | `start.pgx` |

Harfin boyutu öğretilen noktalar kadardır, B köşelidir. Yedek program `MECE401_P3` ise ölçüleri raporla aynı tutar (A 60 × 80 mm, B 35 × 80 mm, yay yarıçapı 20 mm). Bunu `preparePaths.pgx` içinde 3 noktadan `setFrame` ile hesaplar, B'nin yaylarını `movec` ile çizer.

### Bilgisayar ile robot arasındaki mesajlar

| Proje | Bilgisayar yollar | Robot yanıtlar |
|---|---|---|
| 2 | `P` + 8 yuva (0/1) + 2 kule (0-5) + CR. Örnek: `P1011000121` | Kabul: aynı mesaj. Ret: `E` ile başlar |
| 3 | `A` ya da `B` + CR | Kabul: aynı mesaj. Ret: `?` |

### Neler denendi?

`Ortak/val3_test`, robota giden `.pgx` dosyalarını satır satır çalıştırır: 120 rastgele koşu, yaklaşık 2.000 taşıma, çarpışma denetimi, STOP, yanlış öğretilmiş noktalar, TCP mesajları ve harflerin ölçüsü. Bu test Stäubli'nin kendi derleyicisinin ve gerçek robotun **yerini tutmaz**. Kolun eklem sınırları, tutucu ve kablolar yalnızca laboratuvarda görülür.

### Kaynaklar

Ders notları ve VAL3 eğitim sunumları (MECE 401), *VAL3 Reference Manual* D28077101A, *CS8C Controller Manual* D28070504A, *SRS 2016* kullanım kılavuzu. Dosya biçimi için açık kaynak [staubli_val3_driver](https://github.com/ros-industrial/staubli_val3_driver) örnek alındı.
