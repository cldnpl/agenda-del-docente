# Agenda del Docente

App iOS nativa (SwiftUI + SwiftData) che riproduce l'agenda cartacea del docente:
una sezione per ogni pagina dell'agenda di carta, tutto offline, sul telefono.

## Sezioni

| Sezione | Che cosa fa |
|---|---|
| **Agenda** | Vista settimanale, una riga per giorno, con spunta e «Note del docente» della settimana. Dall'icona calendario si apre l'anno scolastico intero (luglio → giugno). |
| **Classi** | Elenco delle classi. Dentro ogni classe: **Elenco studenti** (nome, cellulare, e-mail, note, media) e **Valutazioni**, la griglia alunni × prove come sul registro. |
| **Orario** | Orario provvisorio e definitivo, 6 giorni × 9 ore. Le celle prendono il colore della classe. |
| **Riunioni** | Consigli di classe, collegi, dipartimenti e scrutini, raggruppati per mese con il totale delle ore. |
| **Profilo** | Dati personali, contatti, istituto, più il riepilogo dell'anno. |

Ogni elenco ha il suo tasto **+**: aggiungi classi, studenti, prove (una colonna in più
nella griglia), impegni e voci di agenda senza uscire dalla schermata.

## Dettagli utili

- I voti sono testo libero: `7`, `7+`, `6/7`, `5½`, `NC`. La media li interpreta
  (`+` e `-` valgono ±0,25, `6/7` vale 6,5) e colora il risultato.
- Svuotare la cella di un voto lo cancella.
- Gli studenti si riordinano a mano (**Modifica**) o in ordine alfabetico dal menu **⋯**.
- L'orario definitivo si può copiare da quello provvisorio dal menu **⋯**.
- I dati restano sul dispositivo (SwiftData, nessun account, nessun server).

## Sviluppo

Il progetto Xcode è generato da `project.yml` con [XcodeGen](https://github.com/yonaskolb/XcodeGen),
quindi `AgendaDocente.xcodeproj` non è in repository.

```sh
brew install xcodegen   # una volta sola
./build.sh              # genera, compila e lancia sul simulatore
./build.sh --demo       # lancia con dati finti per vedere le schermate piene
./build.sh --device     # compila e installa su iPhone collegato
./build.sh --test       # esegue i test (unità + interfaccia)
```

I test dell'interfaccia ripetono i gesti veri: scrivere il nome di uno studente
e verificare che compaia in elenco, aggiungere un punto a un colloquio.

Requisiti: Xcode 16+, iOS 17 o successivo.
