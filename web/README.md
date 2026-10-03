# inSegna — versione web

La stessa agenda dell'app iOS, da usare col computer: sezioni, griglia del
registro, import ed export sono gli stessi, riscritti in React.

```sh
npm install
npm run dev        # sviluppo su http://localhost:5173
npm run build      # produzione in dist/
npm run preview    # prova la build
```

Aggiungendo `?demo=1` all'indirizzo l'app si riempie di dati finti, come
l'argomento `-seedDemo` dell'app iOS: serve a guardarla senza inserire niente.

## Dove stanno i dati

Nel browser (`localStorage`), su quel computer: niente account, niente server,
niente che esca da lì. Due schede aperte restano allineate.

**Non c'è sincronizzazione con l'app iOS**: sono due archivi separati. Per
spostare tutto da un computer a un altro, in «Profilo» ci sono *Salva su file*
e *Carica da file* (un .json con dentro ogni cosa).

## Struttura

- `src/lib/model.ts` — i tipi e i conti (medie, lettura dei voti tipo `7+`, `6/7`)
- `src/lib/archivio.tsx` — lo stato dell'app e il salvataggio nel browser
- `src/lib/csv.ts` — importazione degli elenchi ed esportazione dei voti
- `src/lib/date.ts` — date all'italiana, settimana da lunedì, anno scolastico
- `src/pages/` — una pagina per sezione, come i tab dell'app iOS
