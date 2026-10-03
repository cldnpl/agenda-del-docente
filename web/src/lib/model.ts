// I dati di inSegna sul web: stessi concetti dell'app iOS, salvati nel browser.

export type Studente = {
  id: string
  nome: string
  cellulare: string
  email: string
  note: string
  ordine: number
}

export type Prova = {
  id: string
  titolo: string
  data: string            // ISO
  tipo: TipoProva
  secondaria: boolean     // falso = materia principale
}

export type Voto = {
  studenteId: string
  provaId: string
  valore: string
  nota: string
}

export type TipoProva = 'Scritto' | 'Orale' | 'Pratico' | 'Altro'

export type Classe = {
  id: string
  nome: string
  materia: string
  materiaDue: string
  coloreIndice: number
  istitutoId: string | null
  studenti: Studente[]
  prove: Prova[]
  voti: Voto[]
}

export type Istituto = { id: string; nome: string; ordine: number }

export type VoceAgenda = { id: string; giorno: string; testo: string; completata: boolean; creataIl: string }
export type NotaSettimana = { inizioSettimana: string; testo: string }
export type SlotOrario = { giorno: number; ora: number; testo: string; definitivo: boolean }

export type TipoImpegno =
  | 'Consiglio di classe' | 'Collegio docenti' | 'Dipartimento'
  | 'Scrutini' | 'Colloqui' | 'Corso / formazione' | 'Altro'

export type Impegno = {
  id: string
  titolo: string
  data: string
  durata: string
  tipo: TipoImpegno
  note: string
  fatto: boolean
}

export type PuntoColloquio = { id: string; testo: string; detto: boolean; ordine: number }

export type Colloquio = {
  id: string
  data: string
  studenteId: string | null
  fatto: boolean
  esito: string
  punti: PuntoColloquio[]
}

export type Profilo = {
  nome: string; cognome: string; indirizzo: string; codiceFiscale: string
  cellulare: string; email: string; patente: string; targa: string
  numeroEmergenza: string; note: string; annoScolastico: string
}

export type Dati = {
  classi: Classe[]
  istituti: Istituto[]
  voci: VoceAgenda[]
  noteSettimana: NotaSettimana[]
  orario: SlotOrario[]
  impegni: Impegno[]
  colloqui: Colloquio[]
  profilo: Profilo
}

export const MATERIA_CIVICA = 'Educazione civica'

export const TIPI_PROVA: TipoProva[] = ['Scritto', 'Orale', 'Pratico', 'Altro']

export const TIPI_IMPEGNO: TipoImpegno[] = [
  'Consiglio di classe', 'Collegio docenti', 'Dipartimento',
  'Scrutini', 'Colloqui', 'Corso / formazione', 'Altro',
]

export const SIGLE_IMPEGNO: Record<TipoImpegno, string> = {
  'Consiglio di classe': 'CdC',
  'Collegio docenti': 'Collegio',
  'Dipartimento': 'Dip.',
  'Scrutini': 'Scrutini',
  'Colloqui': 'Colloqui',
  'Corso / formazione': 'Corso',
  'Altro': 'Altro',
}

// Gli stessi colori dell'app iOS.
export const COLORI_CLASSE = [
  '#4260b3', '#c7594a', '#408c6e', '#d79736',
  '#7b5ca3', '#338ba0', '#bd6b8f', '#6b7380',
]

export const colore = (indice: number) =>
  COLORI_CLASSE[((indice % COLORI_CLASSE.length) + COLORI_CLASSE.length) % COLORI_CLASSE.length]

/// Interpreta 7, 7+, 6/7, 5½, NC come fa l'app iOS.
export function numeroVoto(testo: string): number | null {
  const t = testo.trim().replace(',', '.').replace('½', '.5')
  if (!t) return null
  if (t.includes('/')) {
    const parti = t.split('/').map((p) => Number(p.trim()))
    if (parti.length !== 2 || parti.some(Number.isNaN)) return null
    return (parti[0] + parti[1]) / 2
  }
  if (t.endsWith('+')) {
    const base = Number(t.slice(0, -1))
    return Number.isNaN(base) ? null : base + 0.25
  }
  if (t.endsWith('-')) {
    const base = Number(t.slice(0, -1))
    return Number.isNaN(base) ? null : base - 0.25
  }
  const n = Number(t)
  return Number.isNaN(n) ? null : n
}

export function coloreVoto(numero: number | null): string {
  if (numero === null) return 'var(--testo-tenue)'
  if (numero < 5.5) return '#c7403a'
  if (numero < 6) return '#d98c1f'
  if (numero < 7.5) return '#408066'
  return '#2b7352'
}

export function mediaStudente(classe: Classe, studenteId: string, secondaria?: boolean): number | null {
  const proveValide = new Set(
    classe.prove
      .filter((p) => (secondaria === undefined ? true : p.secondaria === secondaria))
      .map((p) => p.id),
  )
  const numeri = classe.voti
    .filter((v) => v.studenteId === studenteId && proveValide.has(v.provaId))
    .map((v) => numeroVoto(v.valore))
    .filter((n): n is number => n !== null)

  if (!numeri.length) return null
  return numeri.reduce((a, b) => a + b, 0) / numeri.length
}

export const haDueMaterie = (classe: Classe) => classe.materiaDue.trim().length > 0

export function nomeMateria(classe: Classe, secondaria: boolean): string {
  const nome = (secondaria ? classe.materiaDue : classe.materia).trim()
  if (nome) return nome
  return secondaria ? MATERIA_CIVICA : 'Materia'
}

export const proveDi = (classe: Classe, secondaria: boolean) =>
  classe.prove
    .filter((p) => p.secondaria === secondaria)
    .sort((a, b) => a.data.localeCompare(b.data))

export const studentiOrdinati = (classe: Classe) =>
  [...classe.studenti].sort((a, b) => a.ordine - b.ordine || a.nome.localeCompare(b.nome))

export const votoDi = (classe: Classe, studenteId: string, provaId: string) =>
  classe.voti.find((v) => v.studenteId === studenteId && v.provaId === provaId)

export const nuovoId = () =>
  (crypto.randomUUID?.() ?? Math.random().toString(36).slice(2) + Date.now().toString(36))

export const datiVuoti = (): Dati => ({
  classi: [],
  istituti: [],
  voci: [],
  noteSettimana: [],
  orario: [],
  impegni: [],
  colloqui: [],
  profilo: {
    nome: '', cognome: '', indirizzo: '', codiceFiscale: '',
    cellulare: '', email: '', patente: '', targa: '',
    numeroEmergenza: '', note: '', annoScolastico: '',
  },
})
