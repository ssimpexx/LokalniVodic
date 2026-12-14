# Petminutni zagovor za dva študenta

## Priprava pred zagovorom

- Zaženita lokalni Firebase in aplikacijo. Na dveh napravah uporabita isti Firebase projekt. Na tem računalniku lahko kombinirata emulator in telefon, če sta na obeh posredovani vrati 9099 in 8080.
- Pripravita računa **Vodnik** in **Turist**. Če imata eno napravo, vadi zamenjavo računov prek **Profil → Odjava** in pripravi gesli za hiter vnos.
- Izberita enoličen naslov ture, npr. **Zagovor – Sprehod po Ljubljani**. Uporabita opis **Voden sprehod po starem mestnem jedru.**, mesto **Ljubljana**, kategorijo **Zgodovina**, ceno **15,00 €** in trajanje **60 minut**. Za termin izberita prihodnji dan ob **15:00**.
- Na telefonu po zadnji priključitvi odpri zaganjalnik za telefon. Na rezervni napravi pred nastopom preveri, da prijava uspe.

| Čas | Kdo | Kaj pokažeta |
| --- | --- | --- |
| 0:00–0:25 | Študent 1 | »LokalniVodič povezuje lokalne vodnike s turisti.« Prijavi se kot **Vodnik**. |
| 0:25–1:40 | Študent 1 | **Moje ture → Ustvari turo → Shrani turo**. V **Termini** izbere **Dodaj termin**, vnese prihodnji datum, uro in največ **10** udeležencev ter izbere **Shrani termin**. |
| 1:40–2:45 | Študent 2 | Prijavi se kot **Turist**. V **Razišči** poišče naslov ali mesto, odpre **Podrobnosti**, pokaže **Prosta mesta: 10 / 10** in izbere **Rezerviraj**. |
| 2:45–3:35 | Študent 2 | Izbere **2** osebi, nato **Nadaljuj na plačilo → Simuliraj plačilo**. Znesek je **30,00 €**. V **Rezervacije** pokaže **Čaka na potrditev**. Na terminu je že **8 / 10** mest prostih. |
| 3:35–4:25 | Študent 1 | V **Rezervacije** odpre zahtevek za isto turo in izbere **Potrdi**. Pokaže **Potrjeno**. |
| 4:25–5:00 | Študent 2 | Pokaže **Potrjeno** v svojem računu in **8 / 10** prostih mest v podrobnostih. Če ostane čas, ponovno odpre aplikacijo in pokaže shranjeno rezervacijo. |

**Pojasnilo za zagovor.** Rezervacija in zmanjšanje števila prostih mest se v Firestore zapišeta v isti transakciji. Potrditev spremeni status in mest ne odšteje še enkrat. Plačilo je simulirano.

**Rezerva.** Če med nastopom odpove USB, uporabi pripravljen emulator ali ponovno zaženi datoteko za telefon. Če zmanjka časa za vnos, uporabi ločeno vnaprej ustvarjeno turo z 10 prostimi mesti in povej, da je bila pripravljena vnaprej.
