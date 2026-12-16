# LokalniVodič: funkcionalna specifikacija

Elektronsko in mobilno poslovanje · 2026/27

| Podatek | Vrednost |
| --- | --- |
| **Člani** | Marija Trpkova, Siniša Savić |
| **Repozitorij** | [https://github.com/ssimpexx/LokalniVodic](https://github.com/ssimpexx/LokalniVodic) |
| **Platforma in orodja** | Android, Flutter, Dart, Material, Firebase Authentication in Cloud Firestore |
| **Različica dokumenta** | 0.4, 16. 12. 2026 |

## 1. Uvod

### 1.1 Namen

LokalniVodič povezuje turiste, ki iščejo manjše lokalne ture, z vodniki, ki želijo samostojno objaviti ponudbo in upravljati termine. Turist v aplikaciji izbere termin in odda rezervacijo s simuliranim plačilom. Vodnik prejme zahtevek in odloči o potrditvi.

### 1.2 Uporabniki

| Vloga | Opis |
| --- | --- |
| Turist | Išče aktivne ture, rezervira mesta, spremlja status in po opravljeni turi odda oceno. |
| Vodnik | Upravlja svoje ture in termine ter pregleduje, potrjuje ali zavrača prejete zahtevke. |

### 1.3 Obseg

- Registracija in prijava z e-pošto in geslom za dve vlogi, objava tur, upravljanje terminov in pregled lastnih rezervacij.
- Iskanje po naslovu ali mestu ter filtri za mesto, kategorijo, najvišjo ceno in datum z razpoložljivimi mesti.
- Rezervacija z nadzorom kapacitete, simulirano plačilo, odločitev vodnika, preklic turista in ocena po izvedbi.
- Zunaj obsega so pravo plačilo, spletni uporabniški vmesnik, zemljevidi, klepet in obvestila. Turist vidi ocene pri turi. Vodnik ocene svojih tur odpre prek **Profil → Ocene**. Vodnik lahko zavrne čakajočo rezervacijo, potrjene pa v tej različici ne more preklicati. Zadnji dve točki sta razliki glede na prijavo seminarske naloge.

### 1.4 Slovar pojmov

| Pojem | Pomen v tej aplikaciji |
| --- | --- |
| Tura | Vodnikova ponudba z opisom, krajem, kategorijo, trajanjem in ceno na osebo. |
| Termin | Posamezna izvedba ture z datumom, uro začetka in kapaciteto. |
| Prosta mesta | Kapaciteta termina, zmanjšana za število rezerviranih mest. |
| Čakajoča rezervacija | Oddana rezervacija, ki že zaseda mesta in čaka na odločitev vodnika. |
| Simulirano vračilo | Oznaka pri preklicu ali zavrnitvi. Denar se ne nakaže. |

## 2. Funkcionalne zahteve

Prednost **Must** označuje obvezni potek za zagovor. **Should** označuje pomembne dopolnitve. **Could** označuje dodatka v zvezi z ocenami.

### US-01: Registracija uporabnika

Kot novi uporabnik želim ustvariti račun z izbrano vlogo, da dobim dostop do ustreznega začetnega zaslona.

**Prioriteta** Must

**Scenario: Uspešna registracija**

- **Given** uporabnik ima veljaven, še neuporabljen e-poštni naslov.
- **When** vnese ime, geslo in potrditev ter izbere vlogo Turist.
- **Then** Firebase ustvari račun in profil, aplikacija pa odpre Razišči.

**Scenario: Podvojen račun**

- **Given** e-poštni naslov že pripada računu.
- **When** uporabnik poskusi ponovno ustvariti račun z istim naslovom.
- **Then** prikaže se »Račun s tem e-poštnim naslovom že obstaja.« Nov profil se ne ustvari.

### US-02: Prijava in odjava

Kot registrirani uporabnik želim začeti in končati svojo sejo, da svoje rezervacije uporabljam v svojem računu.

**Prioriteta** Must

**Scenario: Prijava in odjava**

- **Given** vodnik ima aktiven račun.
- **When** se prijavi s pravilnimi podatki in nato izbere Profil → Odjava.
- **Then** najprej se odpre Moje ture, po odjavi pa se ponovno prikaže prijavni obrazec.

**Scenario: Napačno geslo**

- **Given** uporabnik je na prijavnem zaslonu.
- **When** vnese napačno geslo, ki je dovolj dolgo za oddajo obrazca.
- **Then** ostane na prijavi in vidi »E-poštni naslov ali geslo ni pravilno.«

### US-03: Objava in upravljanje ture

Kot vodnik želim objaviti in vzdrževati svojo ponudbo, da turistom prikažem aktualne ture.

**Prioriteta** Must

**Scenario: Objava ture**

- **Given** vodnik je prijavljen.
- **When** shrani naslov, opis, mesto, kategorijo, veljavno ceno in trajanje.
- **Then** tura je aktivna in odpre se zaslon Termini.

**Scenario: Prekratek naslov**

- **Given** vodnik izpolnjuje obrazec za novo turo.
- **When** poskusi shraniti naslov z dvema znakoma.
- **Then** obrazec pokaže napako in nova tura se ne zapiše.

**Scenario: Zaščiten umik**

- **Given** vodnikova tura ima zaseden termin pred iztekom zaščite.
- **When** odpre kartico ture in poišče možnost umika.
- **Then** namesto možnosti umika vidi pojasnilo o zasedenih terminih.

### US-04: Upravljanje terminov

Kot vodnik želim določiti datum, uro in kapaciteto termina, da lahko turisti izberejo razpoložljivo izvedbo.

**Prioriteta** Must

**Scenario: Termin z desetimi mesti**

- **Given** vodnik ima svojo turo.
- **When** doda prihodnji datum, uro in kapaciteto 10.
- **Then** termin se shrani in na njem je 10 prostih mest.

**Scenario: Kapaciteta pod številom rezerviranih mest**

- **Given** na terminu sta rezervirani dve mesti.
- **When** vodnik poskusi zmanjšati kapaciteto na eno mesto.
- **Then** sprememba je zavrnjena in obstoječi mesti ostaneta rezervirani.

### US-05: Iskanje in pregled tur

Kot turist želim najti objavljeno turo in pregledati termine, da izberem primerno ponudbo.

**Prioriteta** Must

**Scenario: Najdena tura**

- **Given** objavljena je kulinarična tura v Ljubljani s prostim terminom.
- **When** turist poišče Ljubljano, nastavi ustrezne filtre in odpre Podrobnosti.
- **Then** vidi opis, vodnika, ceno in število prostih mest za termin.

**Scenario: Brez zadetkov**

- **Given** za izbrano mesto in datum ni ustreznega termina.
- **When** turist uporabi filtre.
- **Then** prikaže se prazno stanje in možnost Ponastavi filtre.

### US-06: Rezervacija in simulirano plačilo

Kot turist želim rezervirati mesta s simuliranim plačilom, da vodniku oddam zahtevek.

**Prioriteta** Must

**Scenario: Rezervacija za dve osebi**

- **Given** termin ima 10 prostih mest in cena je 15,00 € na osebo.
- **When** turist izbere dve osebi in pritisne Simuliraj plačilo.
- **Then** ena rezervacija za 30,00 € čaka na potrditev, prosta mesta se zmanjšajo na osem.

**Scenario: Mesta medtem zasede drug turist**

- **Given** turist ima odprto simulirano plačilo za dve osebi, prosto pa je le še eno mesto.
- **When** poskusi oddati rezervacijo.
- **Then** prikaže se »Za toliko oseb ni več prostih mest.« Nova rezervacija se ne zapiše.

### US-07: Odločitev vodnika

Kot vodnik želim potrditi ali zavrniti prejeti zahtevek, da turist dobi odločitev za svojo rezervacijo.

**Prioriteta** Must

**Scenario: Potrditev**

- **Given** vodnik ima čakajoč zahtevek za svojo turo in termin še ni nastopil.
- **When** izbere Potrdi.
- **Then** oba računa vidita Potrjeno in število prostih mest se dodatno ne zmanjša.

**Scenario: Zavrnitev zahtevka**

- **Given** vodnik ima čakajoč zahtevek za dve osebi za prihodnji termin.
- **When** izbere in potrdi Zavrni.
- **Then** oba računa vidita Zavrnjeno in Simulirano vračilo, sprostita se dve mesti.

**Scenario: Odločitev po začetku**

- **Given** čakajoči termin se je že začel.
- **When** vodnik odpre Rezervacije.
- **Then** gumba Potrdi in Zavrni nista na voljo.

### US-08: Pregled lastnih rezervacij

Kot turist želim spremljati lastne rezervacije, da vem, ali je vodnik potrdil mojo udeležbo.

**Prioriteta** Must

**Scenario: Potrjena rezervacija po ponovnem zagonu**

- **Given** vodnik je potrdil turistovo rezervacijo za dve osebi.
- **When** turist po ponovnem zagonu odpre Moje rezervacije.
- **Then** vidi svojo rezervacijo z dvema osebama in statusom Potrjeno.

**Scenario: Rezervacija drugega turista**

- **Given** rezervacijo je oddal drug turist.
- **When** prijavljeni turist odpre Moje rezervacije.
- **Then** tuja rezervacija se ne prikaže, neposredno branje pa Firestore zavrne.

### US-09: Oddaja ocene

Kot turist želim oceniti opravljeno turo, da drugim turistom posredujem svojo izkušnjo.

**Prioriteta** Could

**Scenario: Ocena opravljene ture**

- **Given** turist ima potrjeno rezervacijo, termin se je končal in rezervacija še ni ocenjena.
- **When** izbere Oceni turo, izbere štiri zvezdice in objavi oceno.
- **Then** ocena se prikaže pri turi, pri rezervaciji pa je označeno, da je ocenjena.

**Scenario: Druga ocena iste rezervacije**

- **Given** turist je rezervacijo že ocenil.
- **When** znova odpre kartico te rezervacije.
- **Then** gumba Oceni turo ni, število ocen se ne spremeni.

### US-10: Pregled ocen svojih tur

Kot vodnik želim pregledati ocene svojih tur, da vidim odziv udeležencev.

**Prioriteta** Could

**Scenario: Prikaz prejetih ocen**

- **Given** vodnikova tura ima objavljeno oceno.
- **When** vodnik izbere Profil → Ocene.
- **Then** vidi oceno svoje ture, morebitni komentar in povprečje.

**Scenario: Vodnik brez ocen**

- **Given** vodnikove ture še nimajo ocen.
- **When** vodnik odpre Ocene.
- **Then** prikaže se »Vaše ture še nimajo ocen.«

### US-11: Preklic svoje rezervacije

Kot turist želim preklicati svojo prihodnjo rezervacijo, da lahko spremenim načrt in sprostim mesta.

**Prioriteta** Should

**Scenario: Preklic pred začetkom**

- **Given** turist ima potrjeno prihodnjo rezervacijo za dve osebi.
- **When** v Moje rezervacije izbere in potrdi Prekliči rezervacijo.
- **Then** status je Preklicano, plačilo je označeno kot Simulirano vračilo in sprostita se dve mesti.

**Scenario: Prepozni preklic**

- **Given** termin turistove rezervacije se je začel.
- **When** turist odpre kartico rezervacije.
- **Then** možnost preklica ni na voljo, stanje rezervacije ostane prikazano.

### Won't (zavestno izpuščeno)

- Pravo plačilo in vračilo sta izpuščena, ker je pri seminarski predstavitvi transakcija simulirana.
- Spletni vmesnik, javni profil vodnika, zemljevidi, obvestila in klepet so zunaj obsega različice za Android.
- Vodnik po potrditvi zahtevka nima možnosti preklica. Preklic prihodnje potrjene rezervacije je na voljo njenemu turistu.

## 3. Nefunkcionalne zahteve

| Oznaka | Kategorija | Zahteva | Kako preverimo |
| --- | --- | --- | --- |
| NFR-01 | Združljivost | APK zahteva Android API 24 ali novejši. | Preberi minSdk iz APK-ja in namesti na testni Android. |
| NFR-02 | Varnost (MASVS-AUTH) | Profil je vezan na UID. Turist bere svoje rezervacije, vodnik pa zahtevke za svoje ture. Vloge po registraciji ni mogoče zamenjati. | Z drugim UID poskusi prebrati rezervacijo in poskusi zapisati drugo vlogo. Oba posega morata biti zavrnjena. |
| NFR-03 | Varnost (MASVS-NETWORK) | Oblačna konfiguracija uporablja varno povezavo SDK-ja Firebase. Demonstracijski način je vezan na lokalna emulatorja Auth in Firestore na vratih 9099 in 8080. | Preglej konfiguracijo Firebase in demonstracijski zagon z ADB. Oblačni zagon preveri po priklopu lastnega projekta. |
| NFR-04 | Zanesljivost | Ob dveh sočasnih zahtevkih za zadnje mesto je lahko uspešna največ ena rezervacija. | Zaženi preskus sočasnosti v paketu rules-test in primerjaj stanje termina. |
| NFR-05 | Obnašanje brez povezave | Firestore lahko prikaže predhodno prebrane podatke iz lokalnega predpomnilnika. Rezervacija in sprememba statusa potrebujeta dosegljivo storitev. | Prekini povezavo s Firebase in poskusi potrditi plačilo. Nova uspešna rezervacija se ne sme prikazati. |
| NFR-06 | Jezik in oblika | Glavni zasloni so v slovenščini, cene v evrih, čas termina pa v časovnem pasu Europe/Ljubljana. | Preveri, da dve osebi po 15,00 € pomenita 30,00 € in da se izbrana ura pravilno prikaže. |
| NFR-07 | Zanesljivost shrambe | Po ponovnem zagonu prijavljeni turist znova vidi shranjeno rezervacijo. | Potrdi rezervacijo za dve osebi in znova zaženi aplikacijo. Status Potrjeno in 8 od 10 prostih mest ostaneta. |

Kategorije MASVS so uporabljene za opis kontrol. Zunanja presoja skladnosti ni del seminarskega preverjanja.

### 3.1 Osebni podatki in dovoljenja

| Podatek ali dovoljenje | Zakaj ga potrebujemo | Kdaj ga zahtevamo | Kje je shranjen |
| --- | --- | --- | --- |
| Ime in priimek | Identifikacija profila. Ime vodnika je prikazano pri turi in ime turista pri rezervaciji. | Ob registraciji oziroma dokončanju profila. | Firestore users. Prikazno ime se kopira v zadevne zapise ture ali rezervacije. |
| E-pošta in geslo | Registracija in prijava. | Ob registraciji in prijavi. | Račun upravlja Firebase Authentication. E-pošta je tudi v users. Geslo se ne zapisuje v Firestore. |
| UID, vloga in povezave rezervacije | Lastništvo in prikaz pravih menijev ter rezervacij. | UID se ustvari ob registraciji. Povezave nastanejo ob rezervaciji. | Firebase Authentication in Firestore. |
| Zvezdice in neobvezni komentar | Prikaz uporabniške ocene. | Ko turist objavi oceno. | Firestore reviews. Ocene so vidne prijavljenim turistom in zadevnemu vodniku. |
| Android INTERNET | Povezava s Firebase. | Ob namestitvi brez pogovornega okna. | Deklaracija v AndroidManifest.xml. |
| Stanje omrežja (Android) | Knjižnici Firebase preverjata stanje omrežja. | Ob namestitvi brez pogovornega okna. | Združeni manifest APK-ja. |
| Dovoljenji odvisnosti | Deklaracija reCAPTCHA in zaščita notranjih sprejemnikov AndroidX. | Aplikacija zanju ne odpre pogovornega okna. | Združeni manifest APK-ja. |

Tehnična imena dodatnih dovoljenj v APK-ju so `ACCESS_NETWORK_STATE`, `READ_GSERVICES` (reCAPTCHA) in `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (AndroidX). Aplikacija za opisani potek ne zahteva dovoljenj za lokacijo, kamero ali mikrofon.

## 4. Uporabniški vmesnik

### 4.1 Tok zaslonov

```mermaid
flowchart TB
    P["Prijava"] <-->|"zamenjava obrazca"| R["Ustvari račun"]
    P -->|"manjka profil"| F["Dokončaj profil"]
    R -->|"profil shranjen"| V{"Vloga"}
    F --> V
    P -->|"prijava s profilom"| V
    V -->|"Turist"| T["Razišči"]
    V -->|"Vodnik"| G["Moje ture"]
    T --> D["Podrobnosti → rezervacija → simulacija"]
    G --> S["Obrazec ture → termini → obrazec termina"]
    T --> BT["Moje rezervacije → ocena"]
    G --> BG["Rezervacije vodnika"]
    T --> X["Profil → odjava"]
    G --> X
    X --> P
```

### 4.2 Zasloni

Skice so pripravljene po zgradbi izvedenih zaslonov. Odločitve o rezervaciji in izbira datuma ali ure uporabljajo pogovorna okna znotraj prikazanih tokov.

#### Prijava

![Skica zaslona Prijava](img/prijava.png)

Vnos e-pošte in gesla ter prehod na registracijo. **Pokriva** US-02.

#### Ustvari račun

![Skica zaslona Ustvari račun](img/racun.png)

Vnos uporabniških podatkov in izbira vloge. **Pokriva** US-01.

#### Dokončaj profil

![Skica zaslona Dokončaj profil](img/dokoncaj.png)

Uporabnik po prijavi dopolni manjkajoč profil z imenom in vlogo. **Pokriva** US-01, US-02.

#### Razišči

![Skica zaslona Razišči](img/razisci.png)

Iskanje po naslovu ali mestu ter dostop do filtrov in ponudbe. **Pokriva** US-05.

#### Filtri

![Skica zaslona Filtri](img/filtri.png)

Izbira mesta, kategorije, najvišje cene in datuma. **Pokriva** US-05.

#### Podrobnosti ture

![Skica zaslona Podrobnosti ture](img/podrobnosti.png)

Ogled opisa, vodnika, cene, terminov in ocen. **Pokriva** US-05, US-06, US-09.

#### Rezervacija

![Skica zaslona Rezervacija](img/rezervacija.png)

Izbira števila oseb za izbrani termin in pregled skupne cene. **Pokriva** US-06.

#### Simulirano plačilo

![Skica zaslona Simulirano plačilo](img/placilo.png)

Prikaz zneska in oddaja zahtevka ali prikaz napake. **Pokriva** US-06.

#### Moje rezervacije

![Skica zaslona Moje rezervacije](img/moje-rezervacije.png)

Turist vidi statuse, prekliče prihodnjo rezervacijo ali oceni zaključeno turo. **Pokriva** US-06, US-07, US-08, US-09, US-11.

#### Oceni turo

![Skica zaslona Oceni turo](img/oceni.png)

Izbira ocene od ene do pet in vnos neobveznega komentarja. **Pokriva** US-09.

#### Moje ture

![Skica zaslona Moje ture](img/moje-ture.png)

Pregled lastnih tur, dostop do ustvarjanja, urejanja, objave in terminov. **Pokriva** US-03, US-04.

#### Nova tura in Uredi turo

![Skica zaslona Nova tura in Uredi turo](img/tura.png)

Vnos podatkov o turi. Isti obrazec se uporablja tudi pri urejanju. **Pokriva** US-03.

#### Termini

![Skica zaslona Termini](img/termini.png)

Pregled terminov in vstop v dodajanje, urejanje ali odstranitev prostega termina. **Pokriva** US-04.

#### Nov termin in Uredi termin

![Skica zaslona Nov termin in Uredi termin](img/termin.png)

Izbira datuma in ure ter vnos kapacitete. **Pokriva** US-04.

#### Rezervacije vodnika

![Skica zaslona Rezervacije vodnika](img/vodnik-rezervacije.png)

Seznam zahtevkov za lastne ture in odločanje o čakajočih zahtevkih. **Pokriva** US-07.

#### Profil

![Skica zaslona Profil](img/profil.png)

Prikaz računa in odjava. Vodnik tu odpre ocene. **Pokriva** US-02, US-10.

#### Ocene vodnika

![Skica zaslona Ocene vodnika](img/ocene.png)

Prikaz povprečja in ocen lastnih tur z morebitnimi komentarji. **Pokriva** US-10.

## 5. Arhitektura

### 5.1 Kontekst (C4, raven 1)

```mermaid
flowchart LR
    T(["Turist"]) -->|"najde in rezervira turo"| APP["LokalniVodič<br/>mobilna aplikacija"]
    V(["Vodnik"]) -->|"objavi ture in odloča"| APP
    APP -->|"prijava in identiteta"| AUTH["Firebase Authentication"]
    APP -->|"podatki in transakcije"| DB["Cloud Firestore"]
```

### 5.2 Vsebniki (C4, raven 2)

Aplikacija nima lastnega aplikacijskega strežnika. Mobilni odjemalec prek FlutterFire kliče upravljani storitvi Firebase. Pri zagovoru sta ti storitvi lahko zagnani kot lokalna emulatorja. Demonstracijski APK dostopa do njiju prek posredovanja vrat ADB na razvojnem računalniku.

```mermaid
flowchart LR
    APP["Android<br/>Flutter + FlutterFire"] -->|"Firebase Auth SDK"| AUTH["Firebase Authentication<br/>seja in UID"]
    APP -->|"Firestore SDK"| DB[("Firestore<br/>dokumenti in pravila")]
    APP --- CACHE[("Lokalni predpomnilnik<br/>Firestore SDK")]
```

### 5.3 Plasti aplikacije

Zasloni v `lib/screens/` so sestavljeni iz gradnikov Material in uporabljajo lokalno stanje Flutterja, tokove Firebase ter skupne gradnike iz `lib/widgets/`. `Marketplace` v `lib/services/` združuje prijavo, poizvedbe in pravila aplikacijskih transakcij. `firebase_connection.dart` nastavi odjemalca. `domain.dart` vsebuje podatkovne tipe, filtre in pretvorbo datuma. Dodatna plast ViewModel ni uporabljena.

```mermaid
flowchart LR
    UI["Zasloni Material"] --> ST["Stanje gradnikov<br/>in življenjski cikel tokov"]
    ST --> M["Marketplace<br/>poizvedbe in transakcije"]
    M --> F["FlutterFire<br/>Auth in Firestore"]
    M --> D["Domenski modeli<br/>in pretvorbe"]
```

## 6. Podatkovni model

Pravila zahtevajo navedena polja v vsakem dokumentu. Polji `comment` in začetni `lastBookingId` imata lahko prazen niz. Cena se hrani v centih. Datum in čas se hranita kot Firestore Timestamp in se prikazujeta v časovnem pasu Europe/Ljubljana.

```mermaid
erDiagram
    direction LR
    USERS ||--o{ TOURS : "vodnik objavi"
    TOURS ||--o{ TOUR_SLOTS : "ima"
    USERS ||--o{ BOOKINGS : "turist odda"
    TOURS ||--o{ BOOKINGS : "prejme"
    TOUR_SLOTS ||--o{ BOOKINGS : "je izbran"
    BOOKINGS ||--o| REVIEWS : "lahko dobi"
    TOURS ||--o{ REVIEWS : "je ocenjena"
```

### `users`

| Atribut | Tip | Obvezen | Opis |
| --- | --- | --- | --- |
| `uid` | string | da | Firebase UID in ID dokumenta. |
| `fullName` | string | da | Ime in priimek, od 2 do 80 znakov. |
| `email` | string | da | E-poštni naslov računa v Firebase Authentication. |
| `role` | string | da | tourist ali guide. Po ustvarjanju profila se ne spreminja. |
| `createdAt` | Timestamp | da | Strežniški čas nastanka profila. |

### `tours`

| Atribut | Tip | Obvezen | Opis |
| --- | --- | --- | --- |
| `id` | string | da | ID dokumenta ture. |
| `guideId` | string | da | UID lastnika, povezava na users. |
| `guideName` | string | da | Kopija imena vodnika za prikaz. |
| `title` | string | da | Naslov, od 3 do 90 znakov. |
| `description` | string | da | Opis, od 10 do 1500 znakov. |
| `city` | string | da | Mesto, od 2 do 60 znakov. |
| `category` | string | da | food, history, culture, nature ali other. |
| `pricePerPerson` | integer | da | Cena na osebo, od 1 do 1.000.000 centov. |
| `durationMinutes` | integer | da | Trajanje, od 1 do 1440 minut. |
| `isActive` | boolean | da | Ali je tura objavljena. |
| `heldSeats` | integer | da | Skupni števec zasedenih mest za preverjanje umika ture. |
| `holdUntil` | Timestamp | da | Čas zaščite pred umikom, ponastavljen, ko števec pade na nič. |
| `lastBookingId` | string | da | ID rezervacije, ki je nazadnje spremenila števec. Ob ustvarjanju je prazen. |
| `createdAt` | Timestamp | da | Strežniški čas nastanka ture. |

### `tour_slots`

| Atribut | Tip | Obvezen | Opis |
| --- | --- | --- | --- |
| `id` | string | da | ID dokumenta termina. |
| `tourId` | string | da | Povezava na tours. |
| `startDateTime` | Timestamp | da | Začetek termina. |
| `capacity` | integer | da | Kapaciteta, od 1 do 999 oseb. |
| `reservedSeats` | integer | da | Število rezerviranih mest, od nič do kapacitete. |
| `lastBookingId` | string | da | ID zadnje spremembe števca. Ob ustvarjanju je prazen. |

### `bookings`

| Atribut | Tip | Obvezen | Opis |
| --- | --- | --- | --- |
| `id` | string | da | ID rezervacije. Ponovni poskus iste oddaje ga ponovno uporabi. |
| `touristId` | string | da | UID turista, povezava na users. |
| `touristName` | string | da | Kopija imena turista za prikaz vodniku. |
| `guideId` | string | da | UID vodnika, povezava na users. |
| `tourId` | string | da | Povezava na tours. |
| `tourTitle` | string | da | Naslov ture ob oddaji. |
| `slotId` | string | da | Povezava na tour_slots. |
| `startDateTime` | Timestamp | da | Začetek ob oddaji. |
| `endDateTime` | Timestamp | da | Začetek + trajanje ture ob oddaji. |
| `numberOfPeople` | integer | da | Število oseb, od 1 do števila prostih mest ob oddaji. |
| `pricePerPerson` | integer | da | Cena na osebo ob oddaji, v centih. |
| `totalPrice` | integer | da | Skupna cena v centih. |
| `status` | string | da | pending, confirmed, rejected ali cancelled. |
| `paymentStatus` | string | da | paid ali refunded. Obe vrednosti sta simulirani. |
| `reviewed` | boolean | da | Ali je turist že oddal oceno. |
| `createdAt` | Timestamp | da | Strežniški čas oddaje. |

### `reviews`

| Atribut | Tip | Obvezen | Opis |
| --- | --- | --- | --- |
| `id` | string | da | ID dokumenta je enak ID-ju rezervacije. |
| `bookingId` | string | da | Povezava na bookings. Največ ena ocena na rezervacijo. |
| `tourId` | string | da | Povezava na tours. |
| `tourTitle` | string | da | Kopija naslova iz rezervacije. |
| `guideId` | string | da | UID vodnika iz rezervacije. |
| `touristId` | string | da | UID avtorja ocene. |
| `rating` | integer | da | Od 1 do 5 zvezdic. |
| `comment` | string | da | Do 300 znakov. Prazen niz, če ni komentarja. |
| `createdAt` | Timestamp | da | Strežniški čas oddaje. |

**Hramba.** Vir resnice je Firestore, v demonstracijskem načinu njegov lokalni emulator na računalniku. Odjemalec lahko bere podatke iz predpomnilnika SDK-ja. Ob sočasni spremembi se transakcija ponovi z aktualnimi podatki ali se zahtevek zavrne. Pretekle rezervacije ohranijo zapisano ceno, naziv in čas izvedbe.

## 7. Zunanji vmesniki

Aplikacija uporablja odjemalce FlutterFire. Nima lastnega strežnika ali lastne specifikacije OpenAPI. Spodnji primeri prikazujejo klice SDK-ja in polja, ki jih aplikacija uporablja.

### 7.1 Firebase Authentication

| Podatek | Vrednost |
| --- | --- |
| Namen | Registracija, prijava in odjava z e-pošto in geslom. |
| Dokumentacija | [Firebase Authentication za Flutter](https://firebase.google.com/docs/auth/flutter/password-auth) |
| Avtentikacija | E-pošta in geslo. SDK vzdržuje prijavljeno sejo in pridobi identiteto za Firestore. |
| Omejitve | Obrazec zahteva najmanj šest znakov za geslo. Firebase lahko zavrne preveč poskusov. Lokalni emulator uporablja vrata 9099. |

**Primer zahteve** `signInWithEmailAndPassword(email: email, password: password)`. Pri registraciji aplikacija pokliče `createUserWithEmailAndPassword`.

**Primer uporabljenega odziva** `UserCredential.user`.

```json
{
  "uid": "u_turist_01",
  "email": "turist@example.test"
}
```

Pri napačnih podatkih se uporabnik ne prijavi. Pri nedosegljivi storitvi se prikaže napaka. Če je račun že ustvarjen, profil pa manjka, je na voljo **Dokončaj profil**.

### 7.2 Cloud Firestore

| Podatek | Vrednost |
| --- | --- |
| Namen | Branje tur, terminov, profilov, rezervacij in ocen ter atomski zapisi. |
| Dokumentacija | [Transakcije Firestore](https://firebase.google.com/docs/firestore/manage-data/transactions) |
| Avtentikacija | SDK uporabi sejo Firebase Authentication. Firestore Security Rules preverijo UID, vlogo in lastništvo. |
| Omejitve | Turist lahko rezervira od enega mesta do vseh še prostih mest izbranega termina. Lokalni emulator uporablja vrata 8080. |

**Primer zahteve** `tour_slots.where('tourId', isEqualTo: 'tura_01').snapshots()`. Pri oddaji rezervacije `runTransaction` bere dokumente in v istem zapisu uskladi rezervacijo ter števca ture in termina.

**Primer uporabljenega odziva po rezervaciji za dve osebi**.

```json
{
  "id": "termin_01",
  "tourId": "tura_01",
  "startDateTime": "2027-01-16T14:00:00Z",
  "capacity": 10,
  "reservedSeats": 2
}
```

Čas v primeru je berljiva predstavitev vrednosti Timestamp. Ob zavrnitvi pravila ali sočasni spremembi aplikacija prikaže napako. Brez povezave lahko vidi predpomnjene podatke, transakcija pa se ne zaključi kot uspešna.

### 7.3 API-ji naprave

| API | Dovoljenje | Za kaj |
| --- | --- | --- |
| Omrežje Android | INTERNET in ACCESS_NETWORK_STATE | Komunikacija s Firebase in preverjanje stanja povezave. |
| Sistemska tipkovnica in izbirniki Flutter | Brez posebnega dovoljenja | Vnos besedila, datuma in ure. |

## 8. Dinamika

### 8.1 Prijava in usmerjanje po vlogi

```mermaid
sequenceDiagram
    actor U as Uporabnik
    participant A as LokalniVodič
    participant F as Firebase Auth
    participant D as Firestore
    U->>A: Vnese e-pošto in geslo
    A->>F: signInWithEmailAndPassword
    alt Veljavna prijava
        F-->>A: Seja in UID
        A->>D: Posluša users po UID-ju
        alt Obstaja profil
            D-->>A: Vloga uporabnika
            A-->>U: Razišči ali Moje ture
        else Manjka profil
            D-->>A: Profil ne obstaja
            A-->>U: Dokončaj profil
        end
    else Napačni podatki ali ni povezave
        F-->>A: Napaka prijave
        A-->>U: Sporočilo na prijavi
    end
```

### 8.2 Oddaja in potrditev rezervacije

```mermaid
sequenceDiagram
    actor T as Turist
    participant A as Aplikacija
    participant F as Firestore
    actor V as Vodnik
    T->>A: Izbere termin in dve osebi
    T->>A: Simuliraj plačilo
    A->>F: Transakcija s stalnim ID-jem oddaje
    alt Termin in kapaciteta sta veljavna
        F-->>A: Zapis pending / paid in števci
        A-->>T: Zahtevek oddan, 8 od 10 prostih
        F-->>A: Čakajoči zahtevek v toku vodnika
        A-->>V: Rezervacija čaka
        V->>A: Potrdi
        A->>F: Preveri lastništvo in zapiše confirmed
        F-->>A: Status confirmed, ista kapaciteta
        A-->>T: Potrjeno
        A-->>V: Potrjeno
    else Kapaciteta se je spremenila ali ni povezave
        F-->>A: Neuspešna oddaja
        A-->>T: Sporočilo, brez nove rezervacije
    end
```

Če je bila oddaja že uspešna, ponovitev z istim ID-jem ne ustvari dodatne rezervacije. Če pri potrditvi termin že teče ali stanje ni več čakajoče, se potrditev ne zapiše.

### 8.3 Stanja

**Rezervacija**. Potrditev zasedenosti ne spremeni. Zavrnitve in preklici pred začetkom sprostijo mesta in zapišejo simulirano vračilo. Po koncu termina lahko turist potrjeno rezervacijo oceni. Status pri tem ostane Potrjeno.

```mermaid
stateDiagram-v2
    direction LR
    state "Čaka na potrditev" as Pending
    state "Potrjeno" as Confirmed
    state "Zavrnjeno" as Rejected
    state "Preklicano" as Cancelled
    [*] --> Pending: Oddaja in zasedba mest
    Pending --> Confirmed: Vodnik potrdi
    Pending --> Rejected: Vodnik zavrne
    Pending --> Cancelled: Turist prekliče
    Confirmed --> Cancelled: Turist prekliče pred začetkom
```

**Simulirano plačilo in objava ture**.

```mermaid
stateDiagram-v2
    direction LR
    state "Simulirano plačilo" as Paid
    state "Simulirano vračilo" as Refunded
    state "Objavljena" as Active
    state "Umaknjena" as Inactive
    Paid --> Refunded: Zavrnjeno ali preklicano
    Active --> Inactive: Vodnik umakne, če ni aktivne zaščite
    Inactive --> Active: Vodnik znova objavi
```

### 8.4 Algoritem izračuna in zasedbe mest

- **Vhod.** Kapaciteta in zasedenost termina v osebah, zahtevano število oseb, cena v centih, izbrani prihodnji termin in ID oddaje.
- **Izhod.** Skupna cena v centih, status nove rezervacije in posodobljena zasedenost ali napaka.
- **Pravilo.** Prosta mesta = kapaciteta − zasedenost. Zahtevek je veljaven, če je število oseb od 1 do števila prostih mest. Skupna cena = cena na osebo × število oseb. Transakcija po ponovnem branju podatkov zapiše rezervacijo in poveča zasedenost. Po potrditvi se zasedenost ne spreminja.
- **Robni primeri.** Za pretekli ali premaknjen termin, neaktivno turo, spremenjeno ponudbo ali premalo mest je oddaja zavrnjena. Ponovitev oddaje z istim ID-jem ne spremeni zasedenosti še enkrat.
- **Primer.** Pri kapaciteti 10, brez zasedenih mest, in ceni 1500 centov je rezervacija dveh oseb vredna 3000 centov. Po zapisu ostane 8 prostih mest.

## 9. Sledljivost

Status **Narejeno** pomeni, da je bil osnovni potek preverjen na emulatorju Android ali v lokalnih preskusih Firebase. Stolpec **Preverjanje** navaja uporabljeni način in robne primere za ročni preizkus. Preverjanje je bilo izvedeno 14. 12. 2026.

| Zgodba | Prioriteta | Zasloni | Preverjanje | Stanje |
| --- | --- | --- | --- | --- |
| US-01 | Must | Ustvari račun, Dokončaj profil | Android je ustvaril obe vlogi. Podvojen naslov v obrazcu je ročni preskus. | Narejeno, robni primer za ročni preizkus |
| US-02 | Must | Prijava, Profil | Android je izvedel prijavo, odjavo in obnovitev seje. Napačno geslo je ročni preskus. | Narejeno, robni primer za ročni preizkus |
| US-03 | Must | Moje ture, Nova tura | Android je ustvaril turo. Firebase preskusi so preverili lastništvo, urejanje in neveljavne zapise. Prikaz napake v obrazcu je ročni preskus. | Narejeno |
| US-04 | Must | Termini, Nov termin | Android je ustvaril termin z 10 mesti. Firebase je preveril zavrnitev prenizke kapacitete. | Narejeno |
| US-05 | Must | Razišči, Filtri, Podrobnosti | Android je prebral objavljeno turo in uporabil iskanje. Flutter preskus filtrov je v kodi, izvedbo v tem okolju je preprečil zaganjalnik. | Narejeno, prazno stanje za ročni preizkus |
| US-06 | Must | Rezervacija, Simulirano plačilo | Android je rezerviral dve mesti. Lokalni preskusi Firebase so preverili sočasnost, prekoračitev kapacitete in varno ponovitev. Dopolnjeni preskusi 16. 12. 2026 so preverili rezervaciji za 7 in 13 oseb na terminu z 20 mesti, skupno ceno in sprostitev mest. | Narejeno |
| US-07 | Must | Rezervacije vodnika, Moje rezervacije | Android je potrdil rezervacijo in jo znova prebral po zagonu. Firebase preskusi pokrivajo zavrnitev in omejitev časa. | Narejeno |
| US-08 | Must | Moje rezervacije | Android je po zagonu prebral potrjeno lastno rezervacijo. Firebase preskusi so preverili zasebnost rezervacij. | Narejeno |
| US-09 | Could | Moje rezervacije, Oceni turo, Podrobnosti | Firebase preskusi pokrivajo upravičenost, enkratno oceno in branje ocen. | Narejeno |
| US-10 | Could | Profil, Ocene | Na Androidu je bil preverjen dostop do zaslona prek profila. Firebase preskusi pokrivajo branje lastnih ocen. | Narejeno |
| US-11 | Should | Moje rezervacije | Firebase preskusi so preverili preklic in enkratno sprostitev mest. Prikaz po začetku termina je ročni preskus. | Narejeno |

Analiza Flutter in sedem preskusov lokalnega sistema Firebase so prestali preverjanje. Preizkus na Androidu je po ponovnem zagonu prebral potrjeno rezervacijo in 8 prostih mest iz Firestore. Izvedba ločenih Flutter enotnih in gradniških preskusov je bila v tem okolju omejena zaradi Windows Application Control in zastoja pri nadomestnem brskalniškem zagonu.

## 10. Zgodovina sprememb

| Različica | Datum | Spremembe |
| --- | --- | --- |
| 0.1 | 14. 12. 2026 | Prva funkcionalna specifikacija seminarske različice. |
| 0.2 | 14. 12. 2026 | Uskladitev s predlogo, imena članov, zgodbe z robnimi scenariji, skice, diagrami, atributi in sledljivost. |
| 0.3 | 15. 12. 2026 | Dodana povezava do javnega repozitorija in natančnejši opis preskusnega okolja. |
| 0.4 | 16. 12. 2026 | Število oseb pri rezervaciji je omejeno s prostimi mesti izbranega termina. |
