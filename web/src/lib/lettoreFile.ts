// Legge l'elenco della classe da quello che la scuola manda davvero:
// CSV, testo, Excel, Word, pagine incollate, PDF scritti al computer.

import { leggiZip } from './zip'

export type Formato = {
  estensioni: string[]
  descrizione: string
  tipiMime: string[]
}

export const FORMATI: Formato[] = [
  { estensioni: ['.csv'], descrizione: 'CSV (Excel, registro elettronico)', tipiMime: ['text/csv'] },
  { estensioni: ['.txt'], descrizione: 'Testo semplice', tipiMime: ['text/plain'] },
  { estensioni: ['.tsv'], descrizione: 'Testo separato da tabulazioni', tipiMime: ['text/tab-separated-values'] },
  { estensioni: ['.xlsx'], descrizione: 'Excel', tipiMime: ['application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'] },
  { estensioni: ['.docx'], descrizione: 'Word', tipiMime: ['application/vnd.openxmlformats-officedocument.wordprocessingml.document'] },
  { estensioni: ['.pdf'], descrizione: 'PDF (se il testo è selezionabile)', tipiMime: ['application/pdf'] },
]

/// Tutto quello che si può scegliere nella finestra «apri file».
export const ACCETTATI = [
  ...FORMATI.flatMap((f) => f.estensioni),
  ...FORMATI.flatMap((f) => f.tipiMime),
].join(',')

export async function testoDaFile(file: File): Promise<string> {
  const nome = file.name.toLowerCase()

  if (nome.endsWith('.xlsx')) return testoDaExcel(await file.arrayBuffer())
  if (nome.endsWith('.docx')) return testoDaWord(await file.arrayBuffer())
  if (nome.endsWith('.pdf')) return testoDaPdf(await file.arrayBuffer())
  if (nome.endsWith('.xls')) {
    throw new Error('I file .xls vecchi non si leggono: aprilo in Excel e salvalo come .xlsx o .csv.')
  }
  if (nome.endsWith('.numbers')) {
    throw new Error('Numbers non si legge: esporta l’elenco in CSV o Excel.')
  }
  return file.text()
}

/* ---------- Excel ---------- */

async function testoDaExcel(dati: ArrayBuffer): Promise<string> {
  const file = await leggiZip(dati)

  const condivise = stringheCondivise(file.get('xl/sharedStrings.xml') ?? '')
  const nomeFoglio = [...file.keys()]
    .filter((n) => n.startsWith('xl/worksheets/sheet') && n.endsWith('.xml'))
    .sort()[0]
  const foglio = nomeFoglio ? file.get(nomeFoglio) ?? '' : ''
  if (!foglio) throw new Error('Il file Excel non ha fogli leggibili.')

  const righe: string[] = []
  for (const riga of foglio.split('<row').slice(1)) {
    const celle: string[] = []
    for (const cella of riga.split('<c ').slice(1)) {
      const tipo = cella.match(/t="([^"]+)"/)?.[1]
      const valore = cella.match(/<v>([\s\S]*?)<\/v>/)?.[1]
      if (tipo === 'inlineStr') {
        celle.push(testoSemplice(cella.match(/<is>([\s\S]*?)<\/is>/)?.[1] ?? ''))
      } else if (valore === undefined) {
        celle.push('')
      } else if (tipo === 's') {
        celle.push(condivise[Number(valore)] ?? '')
      } else {
        celle.push(valore)
      }
    }
    righe.push(celle.join(';'))
  }
  return righe.join('\n')
}

function stringheCondivise(xml: string): string[] {
  if (!xml) return []
  return xml
    .split('<si>')
    .slice(1)
    .map((pezzo) => testoSemplice(pezzo.split('</si>')[0]))
}

/* ---------- Word ---------- */

async function testoDaWord(dati: ArrayBuffer): Promise<string> {
  const file = await leggiZip(dati)
  const documento = file.get('word/document.xml')
  if (!documento) throw new Error('Il file Word non ha un documento leggibile.')

  // Ogni paragrafo e ogni riga di tabella diventano una riga di testo.
  return documento
    .replace(/<\/w:p>/g, '\n')
    .replace(/<\/w:tr>/g, '\n')
    .replace(/<\/w:tc>/g, ';')
    .split('\n')
    .map((paragrafo) => testoSemplice(paragrafo).trim())
    .filter(Boolean)
    .join('\n')
}

/* ---------- PDF ---------- */

async function testoDaPdf(dati: ArrayBuffer): Promise<string> {
  const bytes = new Uint8Array(dati)
  const grezzo = new TextDecoder('latin1').decode(bytes)
  const pezzi: string[] = []

  // Gli stream compressi vanno sgonfiati prima di cercarci dentro il testo.
  const inizi = [...grezzo.matchAll(/stream\r?\n/g)]
  for (const inizio of inizi) {
    const da = (inizio.index ?? 0) + inizio[0].length
    const a = grezzo.indexOf('endstream', da)
    if (a < 0) continue
    const porzione = new Uint8Array(bytes.subarray(da, a))
    try {
      const flusso = new Blob([porzione.buffer as ArrayBuffer])
        .stream()
        .pipeThrough(new DecompressionStream('deflate'))
      pezzi.push(new TextDecoder('latin1').decode(await new Response(flusso).arrayBuffer()))
    } catch {
      pezzi.push(new TextDecoder('latin1').decode(porzione))   // stream non compresso
    }
  }

  const righe = pezzi.flatMap(righeDaContenutoPdf)
  if (!righe.length) {
    throw new Error('In questo PDF non c’è testo da leggere: se è la scansione di un foglio, l’elenco va incollato a mano.')
  }
  return righe.join('\n')
}

/// Dagli operatori di testo del PDF: (…) Tj  e  [(…) … (…)] TJ
function righeDaContenutoPdf(contenuto: string): string[] {
  const righe: string[] = []

  for (const blocco of contenuto.split(/\bTd\b|\bTD\b|\bT\*\b|\bTJ\b|\bTj\b/)) {
    const pezzi = [...blocco.matchAll(/\(((?:\\.|[^\\()])*)\)/g)].map((m) => sciogliEscape(m[1]))
    const riga = pezzi.join('').trim()
    if (riga) righe.push(riga)
  }
  return righe
}

const sciogliEscape = (testo: string) =>
  testo
    .replace(/\\([()\\])/g, '$1')
    .replace(/\\n/g, ' ')
    .replace(/\\r/g, ' ')
    .replace(/\\t/g, ' ')
    .replace(/\\(\d{1,3})/g, (_, ottale) => String.fromCharCode(parseInt(ottale, 8)))

/* ---------- Comune ---------- */

const testoSemplice = (xml: string) =>
  xml
    .replace(/<[^>]+>/g, '')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .replace(/&apos;/g, "'")
