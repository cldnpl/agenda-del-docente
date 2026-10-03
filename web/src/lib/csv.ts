// Importazione degli elenchi ed esportazione dei voti: le stesse regole dell'app iOS.

import { type Classe, mediaStudente, proveDi, studentiOrdinati, votoDi } from './model'
import { dataBreve } from './date'

export type VoceElenco = { nome: string; cellulare: string; email: string }

const INTESTAZIONI = [
  'nome e cognome', 'cognome e nome', 'nome', 'cognome',
  'alunno', 'alunni', 'studente', 'studenti',
]

export function analizzaElenco(testo: string): VoceElenco[] {
  return testo
    .split(/\r?\n/)
    .map(voceDaRiga)
    .filter((v): v is VoceElenco => v !== null)
}

function voceDaRiga(riga: string): VoceElenco | null {
  const pulita = riga.trim()
  if (!pulita) return null

  const campi = separaCampi(pulita)
  const nome = ripulisciNome(campi[0] ?? '')
  if (!nome || INTESTAZIONI.includes(nome.toLowerCase())) return null

  const voce: VoceElenco = { nome, cellulare: '', email: '' }
  for (const campo of campi.slice(1)) {
    const valore = campo.trim()
    if (valore.includes('@')) voce.email = valore
    else if ((valore.match(/\d/g) ?? []).length >= 6) voce.cellulare = valore
  }
  return voce
}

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

function ripulisciNome(testo: string): string {
  return testo
    .trim()
    .replace(/^\d+\s*[.)\-:]?\s+/, '')   // via «1.», «2)», «3 -»
    .replace(/,/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
}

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
