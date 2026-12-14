# LokalniVodič

**Funkcionalna specifikacija**  
Elektronsko in mobilno poslovanje · Univerzitetni seminarski projekt

## Namen in vloge

LokalniVodič je mobilna aplikacija za objavo in rezervacijo lokalnih vodenih tur. Poveže ponudbo, rezervacijo, simulirano plačilo in potrditev v en postopek. Uporabniški vmesnik je v slovenščini.

- **Turist** poišče objavljeno turo, izbere termin, rezervira mesta in spremlja status rezervacije.
- **Vodnik** objavi svojo turo, doda termine in obravnava prejete rezervacije. Vlogo uporabnik izbere ob registraciji.

## Pet uporabniških zgodb

**MoSCoW.** Vseh pet zgodb ima prednost **Must**, saj skupaj tvorijo osnovni postopek. Dodatki s prednostjo **Could** so navedeni v obsegu.

| Zgodba in prednost | Dano / Ko / Potem |
| --- | --- |
| **US1 · Račun in vloga · Must.** Kot uporabnik se želim registrirati, prijaviti in odjaviti. | **Dano** veljavni in prosti podatki za registracijo. **Ko** izberem vlogo in ustvarim račun. **Potem** se odpre začetni zaslon izbrane vloge in odjava konča sejo. |
| **US2 · Objava ture · Must.** Kot vodnik želim objaviti turo z razpoložljivim terminom. | **Dano** prijavljen vodnik. **Ko** shrani veljavne podatke o turi in prihodnji termin z 10 mesti. **Potem** je tura objavljena, termin pa ima 10 prostih mest. |
| **US3 · Izbor ture · Must.** Kot turist želim najti turo in pregledati termine. | **Dano** objavljena tura v Ljubljani. **Ko** turist poišče mesto in odpre podrobnosti. **Potem** vidi ceno, datume in število prostih mest. |
| **US4 · Rezervacija · Must.** Kot turist želim rezervirati mesta s simuliranim plačilom. | **Dano** termin z 10 prostimi mesti. **Ko** turist izbere 2 osebi in potrdi simulacijo. **Potem** se prikaže čakajoča rezervacija in ostane 8 mest. Zahtevek z več osebami od prostih mest je zavrnjen. |
| **US5 · Potrditev in pregled · Must.** Kot vodnik želim potrditi zahtevek, kot turist pa videti rezultat. | **Dano** čakajoča rezervacija pred začetkom termina. **Ko** jo vodnik ture potrdi. **Potem** oba računa vidita status **Potrjeno**, število prostih mest pa ostane 8. |

## Zahteve

- **Funkcionalne.** E-pošta in geslo za prijavo, izbira vloge, ustvarjanje ture in termina, ogled ponudbe, rezervacija za eno do šest oseb v okviru prostih mest, simulacija plačila, potrditev, pregled lastnih rezervacij in odjava.
- **Nefunkcionalne.** Android API 24 ali novejši, slovenski vmesnik in prikaz eur, termini v časovnem pasu Europe/Ljubljana, trajna hramba v Firestore, nadzor dostopa po vlogi in lastništvu ter atomski zapis rezervacije in kapacitete.

<!-- pagebreak -->

## Zasloni in navigacija

- **Prijava / Ustvari račun** vodi na začetni zaslon izbrane vloge.
- **Turist** odpre **Razišči → Podrobnosti ture → Rezervacija → Simulirano plačilo**. Zavihka **Rezervacije** in **Profil** sta v spodnji navigaciji.
- **Vodnik** odpre **Moje ture → Ustvari turo → Termini**. V spodnji navigaciji sta tudi **Rezervacije** in **Profil**. Ocene so dosegljive prek **Profil → Ocene**.
- **Profil** pokaže račun in omogoča **Odjava**. Tura vsebuje naslov, opis, mesto, kategorijo, ceno in trajanje. Termin vsebuje datum, uro in največje število udeležencev.

## Arhitektura

```text
Turist / Vodnik
      |
      v
Aplikacija Flutter (Android)
      |---> Firebase Authentication  (prijava, UID)
      |
      +---> Cloud Firestore           (podatki, transakcije, pravila)
```

Demonstracijski APK uporablja lokalna emulatorja obeh storitev. ADB posreduje vrata 9099 in 8080 z naprave na razvojni računalnik. Aplikacija podpira tudi konfiguracijo lastnega projekta Cloud Firebase.

## Podatkovni model Firestore

```text
users (vodnik) 1 -------- N tours 1 -------- N tour_slots
users (turist) 1 -------- N bookings N ----- 1 tour_slots
                              |
                              +-- 1 : 0..1 reviews
```

| Zbirka | Podatki in povezave |
| --- | --- |
| `users` | Ključ je Firebase UID. Profil hrani ime, e-pošto in vlogo. |
| `tours` | `guideId`, naslov, opis, mesto, kategorija, trajanje, cena v centih in stanje objave. |
| `tour_slots` | `tourId`, začetek, kapaciteta in število rezerviranih mest. |
| `bookings` | `touristId`, `guideId`, `tourId`, `slotId`, število oseb, cena ob rezervaciji, status in stanje simuliranega plačila. |
| `reviews` | En zapis na rezervacijo, s številom zvezdic in neobveznim komentarjem. |

<!-- pagebreak -->

## Rezervacija in statusi

1. Turist izbere prihodnji termin in od ene do šest oseb. Aplikacija prikaže skupni znesek in omogoči **Simuliraj plačilo**.
2. Ena Firestore transakcija preveri termin in prosta mesta, ustvari rezervacijo **Čaka na potrditev** s simuliranim plačilom ter takoj zasede mesta. Neuspešen zapis mest ne spremeni.
3. Vodnik pred začetkom termina izbere **Potrdi**. Status se spremeni v **Potrjeno** in zasedenost ostane enaka.
4. Vodnik lahko čakajočo rezervacijo **zavrne**, turist pa svojo čakajočo ali potrjeno rezervacijo pred začetkom **prekliče**. Mesta se sprostijo v isti transakciji, plačilo pa dobi status **Simulirano vračilo**.

## Zunanje storitve in varnost

Firebase Authentication preverja e-pošto in geslo. Firestore Security Rules omejujejo dostop do profilov in rezervacij, zahtevajo ustrezno vlogo in lastništvo ter preverjajo dovoljene spremembe statusov in stanja kapacitete. Vloga se po registraciji ne spreminja. Prikaz simuliranega plačila ne zahteva kartičnih podatkov in ne izvede transakcije z denarjem. Javna koda vsebuje pravila in ukaze za zagon. Zasebna konfiguracija, ključi in izvoženi uporabniški podatki ostanejo lokalno.

## Preverjanje

Flutter testi pokrivajo prikaz cen in datumov, filtre ter pot od iskanja ture do zaslona za plačilo. Testi z lokalnima emulatorjema Firebase preverjajo prijavo, objavo ture, lastništvo, sočasne rezervacije, potrditev, sprostitev mest in pravila za oddajo ocen. Kontrolni koraki za zagovor so prijava obeh vlog, objava nove ture z 10 mesti, rezervacija za 2 osebi, potrditev, prikaz 8 prostih mest in ponovni zagon aplikacije.

## Obseg in uskladitev s predlogom

- **Ohranjene funkcije iz predloga** so iskanje in filtri, preklic, simulirano plačilo, ocene ter neobvezni komentar. Ohranjena sta tudi urejanje in umik tur. V glavnem petminutnem prikazu sta v ospredju rezervacija in potrditev.
- **Izven izvedenega obsega** so resnična plačila, fotografije, zemljevidi, obvestila, klepet, analitika in napredno upravljanje profila. Za funkcije, navedene v predlogu, ni predlaganih odstranitev. Morebitno poznejšo odstranitev je treba prej uskladiti z asistentom.
