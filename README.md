# inSegna

App iOS nativa (SwiftUI + SwiftData) che riproduce l'agenda cartacea del docente:
una sezione per ogni pagina dell'agenda di carta, tutto offline, sul telefono.

C'è anche la **versione web**, con le stesse funzioni ma pensata per il computer:
<https://insegna-docente.vercel.app> — il codice sta in [`web/`](web/).

## Sezioni

| Sezione | Che cosa fa |
|---|---|
| **Agenda** | Vista settimanale, una riga per giorno, con spunta e «Note del docente» della settimana. Dall'icona calendario si apre l'anno scolastico intero (luglio → giugno). |
| **Classi** | Elenco delle classi. Dentro ogni classe c'è **una griglia per materia** — quella principale ed educazione civica — con il selettore in alto: prove, voti e media sono separati. Gli alunni stanno in riga (numero, nome, media della materia aperta), le prove in colonna. Il nome porta alla scheda dello studente con cellulare, e-mail, note e lo storico dei voti. |
| **Orario** | Orario provvisorio e definitivo, 6 giorni × 9 ore. Le celle prendono il colore della classe. |
| **Riunioni** | Consigli di classe, collegi, dipartimenti e scrutini, raggruppati per mese con il totale delle ore. |
| **Profilo** | Dati personali, contatti, le **scuole** (se ne possono tenere più d'una) e il riepilogo dell'anno. |

Ogni elenco ha il suo tasto **+**: nella griglia, **Studente** aggiunge una riga e
**Prova** una colonna (c'è anche la colonna **+** in fondo alla griglia); altrove si
aggiungono classi, impegni, colloqui e voci di agenda senza uscire dalla schermata.

## Elenchi da fuori, voti verso fuori

Dal menu **⋯** della classe:

- **Importa elenco…** — si incollano i nomi (uno per riga) oppure si apre un file:
  **CSV, TXT, TSV, Excel (.xlsx), Word (.docx) e PDF** con testo selezionabile.
  Quello che arriva viene ripulito prima di diventare un elenco:
  - la numerazione sparisce, sia «1.» davanti al nome sia il numero in una
    colonna a parte (`;1;Rossi Mario;`);
  - niente punti e virgola, virgolette o trattini ai bordi;
  - le intestazioni («N.», «Cognome e nome») e i titoli del foglio («Elenco 1A»)
    non diventano alunni;
  - cognome e nome in due colonne tornano un nome solo;
  - un elenco numerato tutto su una riga torna a essere un alunno per nome;
  - cellulare ed e-mail sulla stessa riga finiscono nella scheda dello studente.

  Chi è già in elenco viene segnalato e saltato. I .xls vecchi e i file Numbers
  non si leggono: l'app lo dice e chiede di salvarli in .xlsx o .csv.
- **Esporta voti in CSV…** — la griglia così com'è: una riga per alunno, una
  colonna per prova, più la media. Punto e virgola e virgola decimale, con il BOM
  UTF-8 perché Excel non storpi gli accenti.

Argo non ha API pubbliche per i docenti, quindi il collegamento diretto al
registro elettronico non è possibile: il CSV è la strada che funziona davvero.

## Dettagli utili

- Ogni classe nasce con **due materie**: la tua e «Educazione civica», che in Italia
  tocca a chiunque insegni. Ognuna ha la sua griglia, le sue prove e la sua media;
  nella scheda dell'alunno le valutazioni sono divise per materia. Se per una classe
  la seconda non serve, basta svuotare il campo nella scheda della classe.
- L'esportazione in CSV riguarda la materia che stai guardando.
- Chi insegna in due scuole le aggiunge entrambe nel **Profilo**; da quel momento
  la scheda della classe mostra il campo **Scuola**, l'elenco delle classi dice a
  quale appartengono e il riepilogo conta le classi per scuola. Con una sola
  scuola non cambia nulla: viene assegnata da sé e il campo resta nascosto.
- I voti sono testo libero: `7`, `7+`, `6/7`, `5½`, `NC`. La media li interpreta
  (`+` e `-` valgono ±0,25, `6/7` vale 6,5) e colora il risultato.
- Ogni voto porta con sé le sue **note**: che cosa sapeva quell'alunno in quella
  prova, dove ha sbagliato, che cosa riprendere. Le celle con una nota hanno un
  segno in alto a destra.
- Svuotare la cella di un voto lo cancella.
- Gli studenti si riordinano dal menu **⋯**: «Ordina alfabeticamente» o «Riordina elenco» per trascinarli a mano.
- L'orario definitivo si può copiare da quello provvisorio dal menu **⋯**.
- I dati restano sul dispositivo (SwiftData, nessun account, nessun server).

## Sviluppo

Il target e il bundle identifier si chiamano ancora `AgendaDocente` /
`com.cldnpl.agendadocente`: cambiarli farebbe perdere i dati già inseriti sui
telefoni dove l'app è installata. Il nome che si legge sotto l'icona (**inSegna**)
sta in `INFOPLIST_KEY_CFBundleDisplayName`.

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

### La versione web

```sh
cd web
npm install
npm run dev     # http://localhost:5173
```

Si pubblica da sé su Vercel a ogni `vercel deploy --prod` dalla cartella `web/`
(progetto «insegna»). Con `?demo=1` nell'indirizzo si riempie di dati finti.

I due archivi sono separati: l'app sul telefono tiene i dati in SwiftData, il
sito nel browser. Per spostarli, in «Profilo» del sito ci sono *Salva su file* e
*Carica da file*.

### Installarla su un iPhone

1. Collega l'iPhone al Mac e sbloccalo (la prima volta: «Autorizza» questo computer).
2. Sul telefono: **Impostazioni → Privacy e sicurezza → Modalità sviluppatore**,
   attivala e riavvia. La voce compare solo dopo che Xcode ha provato una volta
   a usare quel telefono.
3. Su Xcode: **Settings → Accounts**, controlla che l'Apple ID non chieda «Sign In»
   (la sessione scade da sola ogni tanto).
4. `./build.sh --device`, oppure scegli il telefono in alto in Xcode e premi Run.

Il team di firma è fissato in `project.yml` (`DEVELOPMENT_TEAM`): senza quello
ogni `xcodegen generate` cancellerebbe la scelta fatta a mano in Xcode.
