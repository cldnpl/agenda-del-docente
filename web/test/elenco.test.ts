import { readFile } from 'node:fs/promises'
import { describe, expect, it } from 'vitest'
import { analizzaElenco } from '../src/lib/csv'
import { testoDaFile } from '../src/lib/lettoreFile'

describe('elenco incollato', () => {
  it('nomi semplici, uno per riga', () => {
    const voci = analizzaElenco('Alterio Andrea\nAnnunziata Fabio\n\nAsile Aurora')
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora'])
  })

  it('toglie numerazione e intestazione', () => {
    const voci = analizzaElenco('Cognome e nome\n1. Alterio Andrea\n2) Annunziata Fabio\n3 - Asile Aurora')
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora'])
  })

  // Il caso che non faceva confermare l'importazione.
  it('il numero d’elenco in una colonna a parte non finisce nel nome', () => {
    const voci = analizzaElenco(';1;Alterio Andrea;\n;2;Annunziata Fabio;\n;3;Asile Aurora;')
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora'])
  })

  it('niente punti e virgola, virgolette o trattini ai bordi', () => {
    const voci = analizzaElenco('"Alterio Andrea";\n- Annunziata Fabio -\n;;Asile Aurora;;')
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora'])
  })

  it('cellulare ed e-mail sulla stessa riga', () => {
    const voci = analizzaElenco(';1;Alterio Andrea;333 1234567;andrea@example.it')
    expect(voci[0]).toEqual({ nome: 'Alterio Andrea', cellulare: '333 1234567', email: 'andrea@example.it' })
  })

  it('«Rossi, Mario» resta un nome solo', () => {
    expect(analizzaElenco('Alterio, Andrea').map((v) => v.nome)).toEqual(['Alterio Andrea'])
  })

  it('file con soli ritorni a capo vecchio stile', () => {
    const voci = analizzaElenco('Alterio Andrea\rAnnunziata Fabio\rAsile Aurora')
    expect(voci).toHaveLength(3)
  })

  // Il caso «mi esce un alunno solo con dentro tutto l'elenco».
  it('elenco numerato tutto su una riga diventa un alunno per nome', () => {
    const voci = analizzaElenco('1. Alterio Andrea 2. Annunziata Fabio 3. Asile Aurora 4. Borriello Aurora')
    expect(voci.map((v) => v.nome)).toEqual([
      'Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora', 'Borriello Aurora',
    ])
  })

  it('righe senza lettere non diventano alunni', () => {
    expect(analizzaElenco('1\n;;;\n   \n42')).toHaveLength(0)
  })
})

describe('file di altri formati', () => {
  const comeFile = async (percorso: string, nome: string) =>
    new File([await readFile(percorso)], nome)

  it('legge un .xlsx saltando intestazione e colonna del numero', async () => {
    const testo = await testoDaFile(await comeFile('test/dati/elenco.xlsx', 'elenco.xlsx'))
    const voci = analizzaElenco(testo)
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora'])
    expect(voci[0].cellulare).toBe('333 1234567')
  })

  it('legge un .docx', async () => {
    const testo = await testoDaFile(await comeFile('test/dati/elenco.docx', 'elenco.docx'))
    const voci = analizzaElenco(testo)
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora'])
  })

  it('dice chiaramente che i .xls vecchi non si leggono', async () => {
    await expect(testoDaFile(new File(['x'], 'elenco.xls'))).rejects.toThrow(/\.xlsx o \.csv/)
  })
})

describe('rumore dei fogli veri', () => {
  it('scarta le intestazioni di colonna, anche «N.»', () => {
    const voci = analizzaElenco('N.;Cognome e nome;Cellulare\n1;Alterio Andrea;333 1234567')
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea'])
  })

  it('scarta il titolo in cima al foglio', () => {
    const voci = analizzaElenco('Elenco 1A\nClasse 2B\nAlterio Andrea')
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea'])
  })

  it('cognome e nome in due colonne diventano un nome solo', () => {
    const voci = analizzaElenco('Cognome;Nome;Cellulare\nAlterio;Andrea;333 1234567\nAsile;Aurora')
    expect(voci.map((v) => v.nome)).toEqual(['Alterio Andrea', 'Asile Aurora'])
    expect(voci[0].cellulare).toBe('333 1234567')
  })
})

describe('PDF', () => {
  const comeFilePdf = async () =>
    new File([await readFile('test/dati/elenco.pdf')], 'elenco.pdf')

  it('legge i nomi di un PDF stampato, in ordine e senza caratteri strani', async () => {
    const testo = await testoDaFile(await comeFilePdf())
    const voci = analizzaElenco(testo)

    expect(voci.map((v) => v.nome)).toEqual([
      'Alterio Andrea', 'Annunziata Fabio', 'Asile Aurora', 'Borriello Aurora',
      'Di Sieno Manuel', 'Fucile Gaia', 'Iannotti Silvia', 'Insogna Alfonso',
      'Lanzonica Lara', 'Lisena Andrea', 'Mottalano Anna', 'Pernasilico Giuseppe',
    ])
    // niente residui binari
    expect(voci.every((v) => /^[\p{L}\s''\-]+$/u.test(v.nome))).toBe(true)
    // il cellulare della prima riga finisce dove deve
    expect(voci[0].cellulare).toBe('333 1234500')
  })
})

describe('righe senza colonne (come le stampa un PDF)', () => {
  it('numero, nome e telefono tutti insieme', () => {
    const voci = analizzaElenco('1 Alterio Andrea 333 1234500')
    expect(voci[0]).toEqual({ nome: 'Alterio Andrea', cellulare: '333 1234500', email: '' })
  })

  it('numero, nome ed e-mail tutti insieme', () => {
    const voci = analizzaElenco('3 Asile Aurora aurora@example.it')
    expect(voci[0]).toEqual({ nome: 'Asile Aurora', cellulare: '', email: 'aurora@example.it' })
  })

  it('l’intestazione senza separatori non diventa un alunno', () => {
    expect(analizzaElenco('N. Cognome e nome Cellulare')).toHaveLength(0)
  })
})
