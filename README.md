# MECE 401 – Proje 2 ve Proje 3 (Stäubli TX90XL robot kolu)

## Kodlar ve kısa açıklamaları (hoca sorarsa)

Kodu görmek için üstüne tıklayın. `//` (MATLAB'da `%`) ile başlayanlar açıklamadır.

### Ortak sorular

| Soru | Cevap |
|---|---|
| `sioGet` ne alıyor? | MATLAB'ın ağdan yolladığı mesajı, her seferinde 1 bayt. Gelen bayt `l_nByte`'a yazılır. **Proje 3:** harfin kodu (65 = A, 66 = B), sonra 13. **Proje 2:** `P`, 8 yuva, 2 kule, sonra 13. |
| 13 ne? | Mesajın bittiğini gösterir (CR). |
| `sioSet` ne? | Robotun yanıtını MATLAB'a yollar. |
| `siPC` ne? | MATLAB'ın bağlandığı soket (`MECE401`, port 5000). |
| Fotoğraf robota gidiyor mu? | Hayır. Fotoğrafı MATLAB işler, robota yalnızca sonuç gelir. |
| `movej` / `movel` | Eklem hareketi / düz çizgi hareketi. |
| `appro`, `compose` | Öğretilen noktayı kaydırır, örneğin 20 mm üstünü verir. |
| `pointToJoint` | Kol o noktaya yetişebiliyor mu diye bakar (ters kinematik). |
| `waitEndMove` | Hareket bitene kadar bekler. |
| 271, 272 gibi sayılar | Tuş kodları: F1 = 271, F2 = 272 … F8 = 278, Esc = 255. |
| Koordinatlar nerede? | Kodda değil. Kumandada **Here** ile öğretilir, robottaki `.dtx` dosyasında durur. |
| İsimlerin baş harfi | `p` nokta, `j` eklem duruşu, `n` sayı, `s` yazı, `b` doğru/yanlış, `t` takım, `m` hız. `l_` yerel, `x_` parametre. |

### Proje 2: rastgele al-yerleştir

Akış: durumu al → bitti mi bak → rastgele işlem seç → parçayı taşı → tekrarla.

<details>
<summary><code>start</code>: ana program</summary>

```c
begin
  // Ana program: rastgele al-yerlestir (A = palet, B = iki kule)
  // kumanda ekranini ac
  userPage()
  cls()
  title("MECE401 PROJE 2")
  // hizlar ve ilk degerler
  call init()
  // yuva ve kule konumlarini hesapla
  call calcPoints(l_bOk)
  if (l_bOk==false)
    return
  endIf
  // baslangic durumu: kameradan ya da elle
  call readState(l_bOk)
  if (l_bOk==false)
    putln("Iptal edildi.")
    return
  endIf
  call showState()
  putln("")
  putln("Tutucu BOS mu? Cevre bos mu?")
  putln("F1 = BASLA    baska tus = iptal")
  // F1 gelmeden robot hareket etmez
  l_nKey=get()
  if (l_nKey!=271)
    putln("Iptal edildi.")
    return
  endIf

  // paralel gorev: robot calisirken durdurma tusunu dinler
  taskCreate "stopKey",20,keyListener()

  // baslangic durusu, tutucuyu ac
  movej(jStart,tTool,mNomSpeed)
  open(tTool)
  // bitis kosuluna kadar tekrarla
  while (bFinish==false)
    call checkEnd()
    if (bFinish==false)
      // F8 / Esc basildiysa eldeki islem bitti, dur
      if (bStopReq==true)
        bFinish=true
        sReason="STOP tusuna basildi"
      else
        // rastgele islem sec
        call selectMove()
        call showState()
        if (nProcess==1)
          // islem 1: palet -> kule
          call pickNplace(nSlot,nTower)
        else
          // islem 2: kule -> palet
          call pickNback(nSlot,nTower)
        endIf
        nCount=nCount+1
      endIf
    endIf
  endWhile
  movej(jStart,tTool,mNomSpeed)
  // hareket bitince dinleyiciyi kapat
  waitEndMove()
  taskKill("stopKey")
  nProcess=0
  call showState()
  putln("")
  putln("BITTI: "+sReason)
end
```

</details>

<details>
<summary><code>init</code>: hızlar ve ilk değerler</summary>

```c
begin
  // Hizlar, ilk degerler ve rastgele sayi baslangici
  // normal hiz: % ve tvel = mm/s
  mNomSpeed.accel=20
  mNomSpeed.vel=20
  mNomSpeed.decel=20
  mNomSpeed.tvel=250
  mNomSpeed.rvel=60
  mNomSpeed.blend=off
  // parcaya yaklasirken yavas hiz
  mSlow=mNomSpeed
  mSlow.tvel=40
  // tutucu acilip kapaninca beklenen sure (s)
  tTool.otime=0.5
  tTool.ctime=0.5

  // durum degiskenlerini sifirla
  bStopReq=false
  bFinish=false
  sReason=""
  nCount=0
  nProcess=0

  // rastgele sayi tohumlari saatten alinir
  l_nT=roundDown(clock()*1000)
  nS1=1+(l_nT%30000)
  nS2=1+((l_nT*7+13)%30000)
  nS3=1+((l_nT*31+101)%30000)
  for l_nI=1 to 20
    call randInt(2,l_nDummy)
  endFor
end
```

</details>

<details>
<summary><code>calcPoints</code>: 5 noktadan 8 yuva ve 2 kuleyi hesaplar</summary>

```c
begin
  // 5 ogretilen noktadan 8 yuva, 2 kule ve guvenli yuksekligi hesaplar
  // denetim: hata varsa kol hareket etmez
  x_bOk=false
  if (nPartH<=0)
    putln("HATA: nPartH (parca boyu, mm) girin.")
    return
  endIf
  if (distance(pSlot1,pSlot4)<30 or distance(pSlot1,pSlot8)<15)
    putln("HATA: pSlot1/pSlot4/pSlot8 ogretilmemis")
    return
  endIf
  if (distance(pTower1,pTower2)<20 or distance(pSlot1,pTower1)<20)
    putln("HATA: pTower1/pTower2 ogretilmemis")
    return
  endIf
  // palet koordinat sistemi: merkez yuva 1, X yuva 4'e, Y yuva 8'e
  l_nErr=setFrame(pSlot1,pSlot4,pSlot8,fPallet)
  if (l_nErr!=0)
    putln("HATA: palet noktalari ayni hizada")
    return
  endIf
  // yuvalar arasi mesafe
  l_nDx=distance(pSlot1,pSlot4)/3
  l_nDy=distance(pSlot1,pSlot8)
  // dizilis: ust sira 8 7 6 5, alt sira 1 2 3 4
  for l_nI=1 to 4
    pA[l_nI]=compose(pSlot1,fPallet,{l_nDx*(l_nI-1),0,0,0,0,0})
    pA[9-l_nI]=compose(pSlot1,fPallet,{l_nDx*(l_nI-1),l_nDy,0,0,0,0})
  endFor
  // kule yerleri
  pB[1]=pTower1
  pB[2]=pTower2

  // en yuksek noktayi bul
  l_nTop=pB[1].trsf.z
  if (pB[2].trsf.z>l_nTop)
    l_nTop=pB[2].trsf.z
  endIf
  for l_nI=1 to 8
    if (pA[l_nI].trsf.z>l_nTop)
      l_nTop=pA[l_nI].trsf.z
    endIf
  endFor
  // guvenli yukseklik: 5 parcalik kulenin de ustu
  nZSafe=l_nTop+5*nPartH+nClear

  // jStart guvenli yukseklikte mi?
  l_pTest=jointToPoint(tTool,world,jStart)
  if (l_pTest.trsf.z<nZSafe-1)
    putln("HATA: jStart cok alcak.")
    put("En az z=")
    putln(roundUp(nZSafe))
    put("Su an z=")
    putln(roundDown(l_pTest.trsf.z))
    return
  endIf

  // kol butun yuva ve kulelere yetisiyor mu?
  for l_nI=1 to 8
    call reachable(pA[l_nI],x_bOk)
    if (x_bOk==false)
      put("HATA: erisilemiyor, yuva ")
      putln(l_nI)
      return
    endIf
  endFor
  for l_nI=1 to 2
    for l_nK=0 to 4
      l_pTest=compose(pB[l_nI],world,{0,0,nPartH*l_nK,0,0,0})
      call reachable(l_pTest,x_bOk)
      if (x_bOk==false)
        put("HATA: erisilemiyor, kule ")
        putln(l_nI)
        return
      endIf
    endFor
  endFor
end
```

</details>

<details>
<summary><code>reachable</code>: kol noktaya yetişiyor mu?</summary>

```c
begin
  // Kol noktaya ve onun ustune yetisebilir mi? (ters kinematik)
  l_pUp=x_pPos
  l_pUp.trsf.z=nZSafe
  x_bOk=pointToJoint(tTool,jStart,l_pUp,l_jRes)
  if (x_bOk==true)
    x_bOk=pointToJoint(tTool,l_jRes,x_pPos,l_jRes)
  endIf
end
```

</details>

<details>
<summary><code>readState</code>: başlangıç durumu: kamera mı, elle mi?</summary>

```c
begin
  // Baslangic durumunu sorar: F1 = kamera, F2 = elle
  x_bOk=false
  cls()
  putln("Baslangic durumu nereden gelsin?")
  putln("")
  putln("F1 = KAMERA (bilgisayardan)")
  putln("F2 = ELLE gir")
  putln("baska tus = iptal")
  l_nKey=get()
  if (l_nKey==271)
    call readCamera(x_bOk)
  elseIf (l_nKey==272)
    call readManual(x_bOk)
  endIf
end
```

</details>

<details>
<summary><code>readCamera</code>: durumu MATLAB'dan alır (sioGet burada)</summary>

```c
begin
  // Baslangic durumunu MATLAB'dan alir. Mesaj 12 bayt: P + 8 yuva + 2 kule + 13
  x_bOk=false
  cls()
  putln("Bilgisayar bekleniyor...")
  putln("Esc = iptal")
  // eski tus basimini temizle
  l_nKey=getKey()
  l_nLen=0
  // gecerli mesaj gelene kadar bekle, Esc = vazgec
  while (x_bOk==false)
    if (getKey()==255)
      l_nRet=clearBuffer(siPC)
      return
    endIf
    // soketten 1 bayt oku: l_nByte = gelen veri, l_nRet = okunan bayt sayisi
    l_nRet=sioGet(siPC,l_nByte)
    if (l_nRet==1)
      if (l_nLen<12)
        // bayti sakla
        l_nRx[l_nLen]=l_nByte
      endIf
      l_nLen=l_nLen+1
      // 13 = mesaj bitti, denetle (80 = P, 48 = '0', 53 = '5')
      if (l_nByte==13)
        l_bGood=(l_nLen==12)
        if (l_bGood==true)
          l_bGood=(l_nRx[0]==80)
          for l_nI=1 to 8
            if (l_nRx[l_nI]!=48 and l_nRx[l_nI]!=49)
              l_bGood=false
            endIf
          endFor
          for l_nI=9 to 10
            if (l_nRx[l_nI]<48 or l_nRx[l_nI]>53)
              l_bGood=false
            endIf
          endFor
        endIf
        if (l_bGood==true)
          for l_nI=1 to 8
            // ASCII kodunu sayiya cevir: '1' = 49, 49-48 = 1
            nA[l_nI]=l_nRx[l_nI]-48
          endFor
          nB[1]=l_nRx[9]-48
          nB[2]=l_nRx[10]-48
          x_bOk=true
        else
          // hatali: ilk bayt E (69) olur
          l_nRx[0]=69
          l_nRx[11]=13
          putln("Hatali mesaj, tekrar gonderin.")
        endIf
        // yaniti MATLAB'a yolla, baglantiyi kapat
        l_nRet=sioSet(siPC,l_nRx)
        delay(0.5)
        l_nRet=clearBuffer(siPC)
        l_nLen=0
      endIf
    else
      delay(0.05)
    endIf
  endWhile
end
```

</details>

<details>
<summary><code>readManual</code>: durumu kumandadan alır</summary>

```c
begin
  // Baslangic durumunu kumandadan alir
  x_bOk=false
  // her yuva: F1 = dolu (1), F2 = bos (0)
  for l_nI=1 to 8
    cls()
    put("YUVA ")
    put(l_nI)
    putln("  dolu mu?")
    putln("")
    putln("F1 = DOLU     F2 = BOS")
    putln("Esc = iptal")
    do
      l_nKey=get()
      if (l_nKey==255)
        return
      endIf
    until (l_nKey==271 or l_nKey==272)
    nA[l_nI]=272-l_nKey
  endFor
  // her kule: F1 = 0 parca ... F6 = 5 parca
  for l_nI=1 to 2
    cls()
    put("KULE ")
    put(l_nI)
    putln("  kac parca?")
    putln("")
    putln("F1=0  F2=1  F3=2  F4=3  F5=4  F6=5")
    putln("Esc = iptal")
    do
      l_nKey=get()
      if (l_nKey==255)
        return
      endIf
    until (l_nKey>=271 and l_nKey<=276)
    nB[l_nI]=l_nKey-271
  endFor
  x_bOk=true
end
```

</details>

<details>
<summary><code>checkEnd</code>: bitiş koşulları</summary>

```c
begin
  // Bitis kosullari: B = 7 parca, bir kule = 5 parca ya da A = 6 parca
  l_nSum=0
  // paletteki parcalari say
  for l_nI=1 to 8
    l_nSum=l_nSum+nA[l_nI]
  endFor
  if (nB[1]+nB[2]>=7)
    bFinish=true
    sReason="Sektor B = 7 parca"
  elseIf (nB[1]>=5)
    bFinish=true
    sReason="Kule 1 = 5 parca"
  elseIf (nB[2]>=5)
    bFinish=true
    sReason="Kule 2 = 5 parca"
  elseIf (l_nSum>=6)
    bFinish=true
    sReason="Sektor A = 6 parca"
  elseIf (l_nSum+nB[1]+nB[2]==0)
    bFinish=true
    sReason="hic parca yok"
  endIf
end
```

</details>

<details>
<summary><code>selectMove</code>: rastgele işlem, yuva ve kule seçer</summary>

```c
begin
  // Rastgele islem, yuva ve kule secer
  // dolu yuvalari say
  l_nFull=0
  for l_nI=1 to 8
    l_nFull=l_nFull+nA[l_nI]
  endFor
  // palet bossa islem 2, kuleler bossa islem 1, degilse rastgele
  if (l_nFull==0)
    nProcess=2
  elseIf (nB[1]+nB[2]==0)
    nProcess=1
  else
    call randInt(2,nProcess)
  endIf

  // islem 1: rastgele dolu yuva ve rastgele kule
  if (nProcess==1)
    call randInt(l_nFull,l_nK)
    for l_nI=1 to 8
      if (nA[l_nI]==1)
        l_nK=l_nK-1
        if (l_nK==0)
          nSlot=l_nI
        endIf
      endIf
    endFor
    call randInt(2,nTower)
  else
    // islem 2: bos olmayan kule ve rastgele bos yuva
    if (nB[1]==0)
      nTower=2
    elseIf (nB[2]==0)
      nTower=1
    else
      call randInt(2,nTower)
    endIf
    call randInt(8-l_nFull,l_nK)
    for l_nI=1 to 8
      if (nA[l_nI]==0)
        l_nK=l_nK-1
        if (l_nK==0)
          nSlot=l_nI
        endIf
      endIf
    endFor
  endIf
end
```

</details>

<details>
<summary><code>randInt</code>: rastgele sayı üretir</summary>

```c
begin
  // 1 ile x_nMax arasinda rastgele tam sayi (Wichmann-Hill yontemi)
  // uc tohumu yenile (% = kalan)
  nS1=(171*nS1)%30269
  nS2=(172*nS2)%30307
  nS3=(170*nS3)%30323
  // 0-1 arasi sayi: toplamin ondalik kismi
  l_nU=nS1/30269+nS2/30307+nS3/30323
  l_nU=l_nU-roundDown(l_nU)
  // 1 ... x_nMax araligina cevir
  x_nOut=1+roundDown(l_nU*x_nMax)
  if (x_nOut>x_nMax)
    x_nOut=x_nMax
  endIf
end
```

</details>

<details>
<summary><code>pickNplace</code>: işlem 1: palet → kule</summary>

```c
begin
  // Islem 1: paletten al, kulenin ustune koy
  // hedef: kuledeki parca sayisi x parca boyu kadar yukari
  l_pTo=compose(pB[x_nTower],world,{0,0,nPartH*nB[x_nTower],0,0,0})
  call transfer(pA[x_nSlot],l_pTo)
  // durumu guncelle: yuva bosaldi, kule bir artti
  nA[x_nSlot]=0
  nB[x_nTower]=nB[x_nTower]+1
end
```

</details>

<details>
<summary><code>pickNback</code>: işlem 2: kule → palet</summary>

```c
begin
  // Islem 2: kulenin ustunden al, bos yuvaya koy
  // kulenin en ustteki parcasi
  l_pFrom=compose(pB[x_nTower],world,{0,0,nPartH*(nB[x_nTower]-1),0,0,0})
  call transfer(l_pFrom,pA[x_nSlot])
  // durumu guncelle: kule bir azaldi, yuva doldu
  nB[x_nTower]=nB[x_nTower]-1
  nA[x_nSlot]=1
end
```

</details>

<details>
<summary><code>transfer</code>: parçayı alır ve bırakır</summary>

```c
begin
  // Bir parcayi alir ve birakir. Yana hareketler hep guvenli yukseklikte yapilir
  // parcanin ustu (guvenli yukseklik) ve 30 mm ustu
  l_pUp=x_pFrom
  l_pUp.trsf.z=nZSafe
  l_pNear=compose(x_pFrom,world,{0,0,30,0,0,0})
  // ilk harekette jStart'tan gelinir
  if (nCount==0)
    movej(l_pUp,tTool,mNomSpeed)
  else
    movel(l_pUp,tTool,mNomSpeed)
  endIf
  movel(l_pNear,tTool,mNomSpeed)
  // yavasca in, tut
  movel(x_pFrom,tTool,mSlow)
  close(tTool)
  // yukari kaldir
  movel(l_pNear,tTool,mSlow)
  movel(l_pUp,tTool,mNomSpeed)

  // ayni islem birakma yeri icin
  l_pUp=x_pTo
  l_pUp.trsf.z=nZSafe
  l_pNear=compose(x_pTo,world,{0,0,30,0,0,0})
  movel(l_pUp,tTool,mNomSpeed)
  movel(l_pNear,tTool,mNomSpeed)
  // 1 mm yukaridan birak, parca ezilmesin
  movel(compose(x_pTo,world,{0,0,1,0,0,0}),tTool,mSlow)
  open(tTool)
  // yukari cik
  movel(l_pNear,tTool,mSlow)
  movel(l_pUp,tTool,mNomSpeed)
  // hareket bitene kadar bekle
  waitEndMove()
end
```

</details>

<details>
<summary><code>keyListener</code>: F8 / Esc ile durdurma</summary>

```c
begin
  // Paralel gorev: F8 (278) ya da Esc (255) basilirsa durma istegi verir
  l_nKey=getKey()
  while (bStopReq==false)
    l_nKey=getKey()
    if (l_nKey==278 or l_nKey==255)
      // robot elindeki islemi bitirip durur
      bStopReq=true
      gotoxy(0,12)
      put("STOP ALINDI: bu islem bitince duracak")
    endIf
    delay(0.05)
  endWhile
end
```

</details>

<details>
<summary><code>showState</code>: durumu ekrana yazar</summary>

```c
begin
  // Paleti, kuleleri ve yapilan islemi ekrana yazar
  cls()
  put("Biten islem: ")
  putln(nCount)
  put("Palet  ")
  for l_nI=8 to 5 step -1
    put(l_nI)
    if (nA[l_nI]==1)
      put("[X] ")
    else
      put("[ ] ")
    endIf
  endFor
  putln("")
  put("       ")
  for l_nI=1 to 4
    put(l_nI)
    if (nA[l_nI]==1)
      put("[X] ")
    else
      put("[ ] ")
    endIf
  endFor
  putln("")
  put("Kule 1: ")
  put(nB[1])
  put("    Kule 2: ")
  putln(nB[2])
  if (nProcess==1)
    put("ISLEM 1: yuva ")
    put(nSlot)
    put(" -> kule ")
    putln(nTower)
  elseIf (nProcess==2)
    put("ISLEM 2: kule ")
    put(nTower)
    put(" -> yuva ")
    putln(nSlot)
  endIf
  if (nProcess!=0)
    putln("F8 veya Esc = islem bitince DUR")
  endIf
end
```

</details>

<details>
<summary><code>stop</code>: Stop tuşu</summary>

```c
begin
  // Stop tusunda calisir: bekleyen hareketleri iptal eder
  resetMotion()
end
```

</details>

<details>
<summary><code>durumBul.m</code>: MATLAB, fotoğraftan dolu yuvaları ve kuleleri bulur</summary>

```matlab
function [A, B, bilgi] = durumBul(k, paletImg, kuleImg, esik)
%DURUMBUL  Boş referans fotoğrafla karşılaştırıp dolu yerleri bulur.
%   A : 1x8 (0/1) yuvalar,  B : 1x2 kule yükseklikleri
%   Parçanın rengi önemli değildir; boş zeminden farklı olması yeter.
    c = yuvaMerkezleri(k.paletPts);
    d = min([norm(c(2,:)-c(1,:)), norm(c(8,:)-c(1,:)), norm(c(4,:)-c(3,:)), norm(c(5,:)-c(4,:))]);
    F = fark(k.paletRef, paletImg);
    puanA = zeros(1, 8);
    for i = 1:8
        puanA(i) = ortalama(F, c(i,:), 0.2*d);
    end
    A = double(puanA > esik);

    F = fark(k.kuleRef, kuleImg);
    puanB = zeros(2, 5);  B = [0 0];
    for t = 1:2
        for n = 1:5
            puanB(t,n) = ortalama(F, k.kuleTaban(t,:) + (n-0.5)*k.kuleAdim(t,:), 0.25*norm(k.kuleAdim(t,:)));
        end
        bos = find(puanB(t,:) <= esik, 1);          % alttan yukarı ilk boş kat
        if isempty(bos), B(t) = 5; else, B(t) = bos - 1; end
    end
    bilgi = struct('merkez', c, 'yaricap', 0.2*d, 'puanA', puanA, 'puanB', puanB);
end

function F = fark(ref, img)
    if ~isequal(size(ref), size(img))
        error('Fotoğraf boyutu kalibrasyondakinden farklı: aynı kamerayı kullanın.');
    end
    ref = double(ref);  img = double(img);
    for r = 1:3                                     % ortam ışığı değişimini dengele
        oran = (img(:,:,r) + 10) ./ (ref(:,:,r) + 10);
        img(:,:,r) = img(:,:,r) / median(oran(:));
    end
    F = max(abs(img - ref), [], 3);
end

function m = ortalama(F, p, r)
    [h, w] = size(F);
    [x, y] = meshgrid(max(1,floor(p(1)-r)):min(w,ceil(p(1)+r)), max(1,floor(p(2)-r)):min(h,ceil(p(2)+r)));
    ic = (x-p(1)).^2 + (y-p(2)).^2 <= r^2;
    if ~any(ic(:)), m = 0; return, end              % görüntünün dışında
    m = median(F(sub2ind([h w], y(ic), x(ic))));
end
```

</details>

<details>
<summary><code>robotaGonder.m</code>: MATLAB, durumu robota yollar</summary>

```matlab
function robotaGonder(ip, port, A, B)
%ROBOTAGONDER  Başlangıç durumunu robota yollar: 'P' + 8 yuva + 2 kule + CR
%   Robot aynı 12 baytı geri yollarsa kabul edilmiştir.
    if numel(A) ~= 8 || any(A ~= 0 & A ~= 1) || numel(B) ~= 2 || any(B < 0 | B > 5 | B ~= round(B))
        error('Durum geçersiz: A sekiz tane 0/1, B iki tane 0-5 olmalı.');
    end
    mesaj = uint8(['P' char('0' + [A(:)' B(:)']) 13]);
    try
        c = tcpclient(ip, port, "Timeout", 10, "ConnectTimeout", 10);
    catch
        error(['Robota bağlanılamadı (%s:%d). Robotta program "Bilgisayar bekleniyor" yazmalı, ' ...
               'kablo takılı ve IP doğru olmalı.'], ip, port);
    end
    write(c, mesaj);
    yanit = read(c, 12, "uint8");
    if ~isequal(uint8(yanit(:)'), mesaj)
        error('Robot mesajı kabul etmedi. Yeniden deneyin.');
    end
end
```

</details>

### Proje 3: harf tanıma ve çizim

Akış: MATLAB harfi tanır → robota yollar → robot F1 onayı bekler → çizer.
A ile B kapalı boşluk sayısından ayırt edilir: A'da 1, B'de 2.

<details>
<summary><code>start</code>: ana program</summary>

```c
begin
  // Ana program: menuyu gosterir, harfi alir, noktalari denetler, cizdirir
  // kumanda ekranini ac
  userPage()
  cls()
  title("HARF CIZIMI")
  // cizim hizi: % hizlanma, hiz, yavaslama, tvel = mm/s
  mDraw.accel=15
  mDraw.vel=15
  mDraw.decel=15
  mDraw.tvel=30
  mDraw.rvel=30
  // koseleri yuvarlatma
  mDraw.blend=off
  // kalem havadayken kullanilan hiz
  mTravel=mDraw
  mTravel.tvel=100
  // kalemin kagittan yuksekligi: 20 = havada deneme, 0 = gercek cizim
  nH=20
  sMsg=""
  l_nKey=0
  // F8'e basilana kadar menuyu goster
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
    // tus bekle (F1=271, F2=272, F3=273, F5=275, F8=278)
    l_nKey=get()
    // harf: 65 = A, 66 = B, 0 = yok
    l_nLetter=0
    if (l_nKey==271)
      // harfi MATLAB'dan al
      call readLetter(l_nLetter)
    elseIf (l_nKey==272)
      l_nLetter=65
    elseIf (l_nKey==273)
      l_nLetter=66
    elseIf (l_nKey==275)
      // F5: havada / gercek cizim degistir
      if (nH>10)
        nH=-nPress
      else
        nH=20
      endIf
    endIf
    l_nLast=0
    // harfin noktalarini listeye koy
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
    if (l_nLast>0)
      // denetim: hata varsa kol hareket etmez
      if (nPress<0 or nPress>2)
        sMsg="HATA: nPress 0 ile 2 arasi olmali"
      endIf
      // jStart kagittan yeterince yukarida mi?
      l_pUp=jointToPoint(tPen,world,jStart)
      l_nDz=l_pUp.trsf.z-l_pT[0].trsf.z
      if (l_nDz<60 or l_nDz>700)
        sMsg="HATA: jStart kagittan 10-60 cm yukarida olmali"
      endIf
      // her nokta: ayni yukseklikte mi, kalem dik mi, kol yetisiyor mu?
      for l_nI=0 to l_nLast
        l_pUp=appro(l_pT[l_nI],{0,0,-40,0,0,0})
        if (abs(l_pT[l_nI].trsf.z-l_pT[0].trsf.z)>10)
          sMsg="HATA: yuksekligi farkli, nokta "+toString("",l_nI+1)
        elseIf (l_pUp.trsf.z<l_pT[l_nI].trsf.z+35)
          sMsg="HATA: kalem dik degil, nokta "+toString("",l_nI+1)
        elseIf (pointToJoint(tPen,jStart,l_pUp,l_jRes)==false)
          sMsg="HATA: erisilemiyor, nokta "+toString("",l_nI+1)
        elseIf (pointToJoint(tPen,l_jRes,l_pT[l_nI],l_jRes)==false)
          sMsg="HATA: erisilemiyor, nokta "+toString("",l_nI+1)
        endIf
        // iki nokta ayni yerdeyse biri ogretilmemistir
        for l_nK=0 to l_nI-1
          if (distance(l_pT[l_nI],l_pT[l_nK])<5)
            sMsg="HATA: ogretilmemis ya da ayni, nokta "+toString("",l_nI+1)
          endIf
        endFor
      endFor
      // hata yoksa onay iste
      if (sMsg=="")
        cls()
        putln("HARF: "+chr(l_nLetter))
        if (nH>10)
          putln("Havada deneme: kalem kagida degmez")
        else
          putln("GERCEK CIZIM")
        endIf
        putln("")
        putln("Cevre bos, kol yuksekte mi?")
        putln("F1 = CIZ      baska tus = vazgec")
        // F1 gelmeden robot hareket etmez
        l_nKey=get()
        if (l_nKey==271)
          putln("Ciziliyor...")
          if (l_nLetter==65)
            // harfi ciz
            call A_drawing()
            sMsg="A bitti."
          else
            call B_drawing()
            sMsg="B bitti."
          endIf
        else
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

</details>

<details>
<summary><code>readLetter</code>: harfi MATLAB'dan alır (sioGet burada)</summary>

```c
begin
  // Harfi MATLAB'dan alir. Gelen mesaj: harf + 13 (65 = A, 66 = B)
  x_nLetter=0
  sMsg=""
  cls()
  putln("Bilgisayardan harf bekleniyor...")
  putln("Esc = geri don")
  // eski tus basimini temizle
  l_nKey=getKey()
  l_nLast=0
  l_nLen=0
  // gecerli harf gelene kadar bekle
  while (x_nLetter==0)
    // Esc: vazgec
    if (getKey()==255)
      l_nRet=clearBuffer(siPC)
      return
    endIf
    // soketten 1 bayt oku: l_nByte = gelen veri, l_nRet = okunan bayt sayisi
    l_nRet=sioGet(siPC,l_nByte)
    if (l_nRet==1)
      l_nLen=l_nLen+1
      // 13 = mesaj bitti
      if (l_nByte==13)
        // yanit: once '?' (63), harf dogruysa harfin kendisi
        l_nTx[0]=63
        l_nTx[1]=13
        // mesaj 2 bayt mi, harf A ya da B mi?
        if (l_nLen==2 and (l_nLast==65 or l_nLast==66))
          x_nLetter=l_nLast
          l_nTx[0]=l_nLast
        else
          putln("Gecersiz mesaj, tekrar gonderin.")
        endIf
        // yaniti MATLAB'a yolla
        l_nRet=sioSet(siPC,l_nTx)
        delay(0.5)
        // baglantiyi kapat
        l_nRet=clearBuffer(siPC)
        l_nLen=0
      endIf
      // bu bayti sakla, 13 gelince harf budur
      l_nLast=l_nByte
    else
      delay(0.05)
    endIf
  endWhile
end
```

</details>

<details>
<summary><code>A_drawing</code>: A'yı çizer</summary>

```c
begin
  // A harfini cizer: 1 -> 2 -> 3, kalem kalkar, 4 -> 5
  // movej = eklem hareketi, movel = duz cizgi, appro = noktanin ustu (eksi z = yukari)
  // baslangic durusu
  movej(jStart,tPen,mTravel)
  // 1'in ustune gel
  movej(appro(pA1,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // kagida in
  movel(appro(pA1,{0,0,-nH,0,0,0}),tPen,mDraw)
  // sol bacak
  movel(appro(pA2,{0,0,-nH,0,0,0}),tPen,mDraw)
  // sag bacak
  movel(appro(pA3,{0,0,-nH,0,0,0}),tPen,mDraw)
  // kalemi kaldir, 4'e gec
  movel(appro(pA3,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  movel(appro(pA4,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // kagida in
  movel(appro(pA4,{0,0,-nH,0,0,0}),tPen,mDraw)
  // orta cizgi
  movel(appro(pA5,{0,0,-nH,0,0,0}),tPen,mDraw)
  // kalemi kaldir, basa don
  movel(appro(pA5,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  movej(jStart,tPen,mTravel)
  // hareket bitene kadar bekle
  waitEndMove()
end
```

</details>

<details>
<summary><code>B_drawing</code>: B'yi çizer</summary>

```c
begin
  // B harfini tek cizgide cizer: 5 -> 1 -> 3 -> 4 -> 5 -> 2 -> 6 -> 4
  // baslangic durusu
  movej(jStart,tPen,mTravel)
  // 5'in ustune gel
  movej(appro(pB5,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  // kagida in
  movel(appro(pB5,{0,0,-nH,0,0,0}),tPen,mDraw)
  // sol ust kenar
  movel(appro(pB1,{0,0,-nH,0,0,0}),tPen,mDraw)
  // ust cizgi
  movel(appro(pB3,{0,0,-nH,0,0,0}),tPen,mDraw)
  // sag ust kenar
  movel(appro(pB4,{0,0,-nH,0,0,0}),tPen,mDraw)
  // orta cizgi
  movel(appro(pB5,{0,0,-nH,0,0,0}),tPen,mDraw)
  // sol alt kenar
  movel(appro(pB2,{0,0,-nH,0,0,0}),tPen,mDraw)
  // alt cizgi
  movel(appro(pB6,{0,0,-nH,0,0,0}),tPen,mDraw)
  // sag alt kenar
  movel(appro(pB4,{0,0,-nH,0,0,0}),tPen,mDraw)
  // kalemi kaldir, basa don
  movel(appro(pB4,{0,0,-nH-20,0,0,0}),tPen,mTravel)
  movej(jStart,tPen,mTravel)
  // hareket bitene kadar bekle
  waitEndMove()
end
```

</details>

<details>
<summary><code>stop</code>: Stop tuşu</summary>

```c
begin
  // Stop tusunda calisir: bekleyen hareketleri iptal eder
  resetMotion()
end
```

</details>

<details>
<summary><code>recognizeLetter.m</code>: MATLAB, harfi tanır</summary>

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

</details>

<details>
<summary><code>robotaHarf.m</code>: MATLAB, harfi robota yollar</summary>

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

</details>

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
