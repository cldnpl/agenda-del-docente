// Dati finti per provare l'app senza inserire niente: si attivano con ?demo=1
// nell'indirizzo, come l'argomento -seedDemo dell'app iOS.

import { type Classe, type Dati, MATERIA_CIVICA, datiVuoti } from './model'
import { etichettaAnno, iso } from './date'

const NOMI = [
  'Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora', 'Borriello Aurora',
  'Di Sieno Manuel', 'Fucile Gaia', 'Iannotti Silvia', 'Insogna Alfonso',
]

const VALORI = ['5', '5½', '6', '6½', '7', '7+', '8', '9', '4']

const giornoScostato = (giorni: number) => {
  const d = new Date()
  d.setDate(d.getDate() + giorni)
  return d
}

export function datiDiProva(): Dati {
  const dati = datiVuoti()
  dati.profilo.annoScolastico = etichettaAnno()
  dati.profilo.nome = 'Barbara'
  dati.profilo.cognome = 'Neri'

  const classi = ['1A', '1B', '2A', '2C', '3B']

  classi.forEach((nome, indice) => {
    const classe: Classe = {
      id: `classe-${nome.toLowerCase()}`,
      nome,
      materia: 'Lettere',
      materiaDue: MATERIA_CIVICA,
      coloreIndice: indice,
      istitutoId: null,
      studenti: NOMI.slice(0, 6 + indice).map((n, i) => ({
        id: `${nome}-studente-${i}`,
        nome: n,
        cellulare: `333 000 00${i}`,
        email: '',
        note: '',
        ordine: i,
      })),
      prove: [],
      voti: [],
    }

    const prove = [
      { titolo: 'Verifica 1', tipo: 'Scritto' as const, secondaria: false },
      { titolo: 'Orale', tipo: 'Orale' as const, secondaria: false },
      { titolo: 'Tema', tipo: 'Scritto' as const, secondaria: false },
      { titolo: 'Costituzione', tipo: 'Orale' as const, secondaria: true },
      { titolo: 'Cittadinanza', tipo: 'Scritto' as const, secondaria: true },
    ]

    prove.forEach((p, k) => {
      const prova = {
        id: `${nome}-prova-${k}`,
        titolo: p.titolo,
        data: giornoScostato(-(k * 9)).toISOString(),
        tipo: p.tipo,
        secondaria: p.secondaria,
      }
      classe.prove.push(prova)

      classe.studenti.forEach((studente, j) => {
        if ((j + k) % 3 === 0) return
        classe.voti.push({
          studenteId: studente.id,
          provaId: prova.id,
          valore: VALORI[(j + k) % VALORI.length],
          nota: j === 0 && k === 0 ? 'Ha sbagliato le subordinate, da riprendere.' : '',
        })
      })
    })

    dati.classi.push(classe)
  })

  const orario: [number, number, string][] = [
    [0, 1, '2C'], [0, 2, '1B'], [1, 1, '3B'], [1, 2, '1B'], [1, 3, '1C'],
    [2, 1, '1A'], [2, 2, '2A'], [2, 3, '3B'], [3, 2, '3A'], [4, 1, '2B'],
  ]
  dati.orario = orario.map(([giorno, ora, testo]) => ({ giorno, ora, testo, definitivo: true }))

  dati.impegni = [
    { titolo: 'Consiglio di classe 1A', tipo: 'Consiglio di classe' as const, durata: '2h', scostamento: 2 },
    { titolo: 'Collegio docenti', tipo: 'Collegio docenti' as const, durata: '2h', scostamento: 9 },
    { titolo: 'Dipartimento di lettere', tipo: 'Dipartimento' as const, durata: '3h', scostamento: 16 },
  ].map((i, k) => ({
    id: `impegno-${k}`,
    titolo: i.titolo,
    data: giornoScostato(i.scostamento).toISOString(),
    durata: i.durata,
    tipo: i.tipo,
    note: '',
    fatto: false,
  }))

  dati.colloqui = [
    { scostamento: 1, punti: ['Compiti non consegnati da due settimane', 'Proporre il recupero del pomeriggio'] },
    { scostamento: 3, punti: ['Complimenti per i progressi in italiano'] },
    { scostamento: -6, punti: ['Parlare del comportamento in classe'] },
  ].map((c, k) => ({
    id: `colloquio-${k}`,
    data: giornoScostato(c.scostamento).toISOString(),
    studenteId: `1A-studente-${k}`,
    fatto: c.scostamento < 0,
    esito: '',
    punti: c.punti.map((testo, i) => ({ id: `punto-${k}-${i}`, testo, detto: false, ordine: i })),
  }))

  dati.voci = [
    { testo: 'Correggere i compiti della 2A', scostamento: 0 },
    { testo: 'Ricevimento genitori', scostamento: 1 },
  ].map((v, k) => ({
    id: `voce-${k}`,
    giorno: iso(giornoScostato(v.scostamento)),
    testo: v.testo,
    completata: false,
    creataIl: new Date().toISOString(),
  }))

  return dati
}
