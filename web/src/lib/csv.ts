// Importazione degli elenchi ed esportazione dei voti: le stesse regole dell'app iOS.

import { type Classe, mediaStudente, proveDi, studentiOrdinati, votoDi } from './model'
import { dataBreve } from './date'

export type VoceElenco = { nome: string; cellulare: string; email: string }

// Parole che nei file della scuola intestano le colonne: non sono alunni.
const INTESTAZIONI = [
  'n', 'n.', 'nr', 'num', 'numero', 'progr', 'progressivo', 'id',
  'nome', 'cognome', 'nome e cognome', 'cognome e nome', 'nominativo',
  'alunno', 'alunni', 'studente', 'studenti', 'allievo', 'allievi',
  'cellulare', 'cell', 'telefono', 'tel', 'email', 'e-mail', 'mail',
  'classe', 'sezione', 'note', 'data', 'voto', 'media',
]

// Righe di apertura dei fogli stampati: «Elenco 1A», «Classe 2B», «A.S. 2026/27».
const APERTURE = ['elenco', 'classe', 'istituto', 'scuola', 'anno', 'a.s.', 'as', 'materia', 'docente', 'prof']

export function analizzaElenco(testo: string): VoceElenco[] {
  return righeDi(testo)
    .map(voceDaRiga)
    .filter((v): v is VoceElenco => v !== null)
}

/// Divide in righe anche quando il file usa solo \r (vecchi Mac) o quando
/// l'elenco arriva tutto su una riga sola, numerato: «1. Rossi 2. Bianchi».
export function righeDi(testo: string): string[] {
  const righe = testo.split(/\r\n|\r|\n/)
  const utili = righe.filter((r) => r.trim())
  if (utili.length > 1) return righe

  const unica = utili[0] ?? ''
  const numerati = [...unica.matchAll(/\d+\s*[.)]\s*/g)]
  if (numerati.length >= 3) {
    const pezzi: string[] = []
    numerati.forEach((trovato, i) => {
      const da = (trovato.index ?? 0) + trovato[0].length
      const a = i + 1 < numerati.length ? numerati[i + 1].index : unica.length
      pezzi.push(unica.slice(da, a))
    })
    return pezzi
  }
  return righe
}

function voceDaRiga(riga: string): VoceElenco | null {
  if (!riga.trim()) return null
  if (sembraIntestazione(riga)) return null

  const campi = separaCampi(riga).map((c) => c.trim())

  // Prima colonna vuota, o che contiene solo il numero d'elenco: si saltano.
  const indiceNome = campi.findIndex((c) => !soloNumeroDiElenco(c) && contieneLettere(c))
  if (indiceNome < 0) return null

  const voce: VoceElenco = { nome: ripulisciNome(campi[indiceNome]), cellulare: '', email: '' }

  for (const campo of campi.slice(indiceNome + 1)) {
    if (campo.includes('@')) voce.email = ripulisciBordi(campo)
    else if ((campo.match(/\d/g) ?? []).length >= 6) voce.cellulare = ripulisciBordi(campo)
  }

  if (campi.length === 1) {
    // Riga senza colonne, come la stampa un PDF: «1 Alterio Andrea 333 1234500».
    const email = sfila(/[^\s;,]+@[^\s;,]+/, voce)
    if (email) voce.email = email
    const telefono = sfila(/[+(]?\d[\d ./()\-]{5,}$/, voce)
    if (telefono) voce.cellulare = telefono.trim()
    voce.nome = ripulisciNome(voce.nome)
  } else {
    // Cognome e nome in due colonne separate: «Rossi;Mario;333…».
    const seguente = campi[indiceNome + 1]
    if (seguente && soloParole(seguente) && !parolaDiIntestazione(seguente)) {
      voce.nome = `${voce.nome} ${ripulisciNome(seguente)}`.replace(/\s+/g, ' ').trim()
    }
  }

  return nomeDaPersona(voce.nome) ? voce : null
}

/// Toglie dal nome il primo pezzo che corrisponde e lo restituisce.
function sfila(espressione: RegExp, voce: VoceElenco): string | null {
  const trovato = voce.nome.match(espressione)
  if (!trovato) return null
  voce.nome = voce.nome.replace(espressione, '').trim()
  return trovato[0]
}

/// Una riga con due o più parole da intestazione di colonna — «N. Cognome e
/// nome Cellulare» — è il capo della tabella, non un alunno.
function sembraIntestazione(riga: string): boolean {
  const parole = riga
    .toLowerCase()
    .split(/[\s;,\t]+/)
    .map(ripulisciBordi)
    .filter(Boolean)
  return parole.filter((p) => INTESTAZIONI.includes(p)).length >= 2
}

/// «1», «1.», «12)», «3 -»: numerazione, non un nome.
/// Un nome di persona ha lettere, non ha cifre e non è l'intestazione di una
/// colonna né il titolo del foglio.
function nomeDaPersona(nome: string): boolean {
  if (!nome || /\d/.test(nome)) return false
  if ((nome.match(/\p{L}/gu) ?? []).length < 2) return false
  if (parolaDiIntestazione(nome)) return false
  return !APERTURE.includes(nome.split(' ')[0].toLowerCase())
}

const parolaDiIntestazione = (campo: string) =>
  INTESTAZIONI.includes(ripulisciBordi(campo).toLowerCase())

const soloParole = (campo: string) => /^[\p{L}\s''\-]+$/u.test(campo.trim())

/// «1», «1.», «12)», «3 -»: numerazione, non un nome.
const soloNumeroDiElenco = (campo: string) => /^\d+\s*[.)\-:]?$/.test(campo.trim())

const contieneLettere = (campo: string) => /[\p{L}]/u.test(campo)

function separaCampi(riga: string): string[] {
  if (riga.includes(';')) return riga.split(';')
  if (riga.includes('\t')) return riga.split('\t')

  // «Rossi, Mario» è un nome solo; «Rossi Mario, 333…, mail@x.it» sono tre colonne.
  if (riga.includes(',')) {
    const parti = riga.split(',')
    const altriHannoDati = parti
      .slice(1)
      .some((p) => p.includes('@') || (p.match(/\d/g) ?? []).length >= 6)
    if (altriHannoDati || parti.length > 2) return parti
  }
  return [riga]
}

/// Il nome arriva pulito: niente numerazione, niente punteggiatura ai bordi,
/// niente virgolette dei CSV, niente spazi doppi.
function ripulisciNome(testo: string): string {
  const senzaNumero = testo.trim().replace(/^\d+\s*[.)\-:]?\s+/, '')
  return ripulisciBordi(senzaNumero)
    .replace(/,/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
}

/// Via punti e virgola, virgole, trattini, punti e virgolette all'inizio e alla fine.
const ripulisciBordi = (testo: string) =>
  testo
    .trim()
    .replace(/^["'\s;,.\-|·•*]+/, '')
    .replace(/["'\s;,.\-|·•*]+$/, '')
    .trim()

/// La griglia in CSV: punto e virgola e virgola decimale, come vuole Excel in italiano.
export function csvVoti(classe: Classe, secondaria: boolean): string {
  const prove = proveDi(classe, secondaria)
  const righe: string[] = []

  righe.push(
    ['N.', 'Alunno', ...prove.map(intestazioneProva), 'Media'].map(protetto).join(';'),
  )

  studentiOrdinati(classe).forEach((studente, indice) => {
    const media = mediaStudente(classe, studente.id, secondaria)
    const riga = [
      String(indice + 1),
      studente.nome,
      ...prove.map((p) => votoDi(classe, studente.id, p.id)?.valore ?? ''),
      media === null ? '' : media.toFixed(2).replace('.', ','),
    ]
    righe.push(riga.map(protetto).join(';'))
  })

  return righe.join('\r\n')
}

const intestazioneProva = (prova: { titolo: string; data: string }) =>
  prova.titolo ? `${prova.titolo} (${dataBreve(prova.data)})` : dataBreve(prova.data)

const protetto = (campo: string) =>
  /[;"\n]/.test(campo) ? `"${campo.replace(/"/g, '""')}"` : campo

/// Scarica il CSV con il BOM, altrimenti Excel storpia gli accenti.
export function scaricaCSV(nomeFile: string, contenuto: string) {
  const blob = new Blob(['﻿' + contenuto], { type: 'text/csv;charset=utf-8' })
  const url = URL.createObjectURL(blob)
  const a = document.createElement('a')
  a.href = url
  a.download = nomeFile.endsWith('.csv') ? nomeFile : `${nomeFile}.csv`
  document.body.appendChild(a)
  a.click()
  document.body.removeChild(a)
  URL.revokeObjectURL(url)
}
