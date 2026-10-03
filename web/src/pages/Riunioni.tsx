import { useMemo, useState } from 'react'
import { useArchivio } from '../lib/archivio'
import {
  SIGLE_IMPEGNO, TIPI_IMPEGNO, nuovoId,
  type Colloquio, type Impegno, type TipoImpegno,
} from '../lib/model'
import {
  dataBreve, etichettaAnno, mesiAnnoScolastico, perInput,
  soloGiorno, soloMese, soloOra, stessoMese,
} from '../lib/date'
import { AggiuntaRapida, Finestra, Riquadro, Scelta, Vuoto } from '../components/Pezzi'

export default function Riunioni() {
  const [famiglie, setFamiglie] = useState(false)

  return (
    <>
      <header className="testata">
        <h1>{famiglie ? 'Colloqui' : `Riunioni ${etichettaAnno()}`}</h1>
        <Scelta
          valore={famiglie}
          onChange={setFamiglie}
          opzioni={[{ valore: false, etichetta: 'Collegiali' }, { valore: true, etichetta: 'Scuola-famiglia' }]}
        />
      </header>
      {famiglie ? <Colloqui /> : <Collegiali />}
    </>
  )
}

/* ---------- Riunioni collegiali ---------- */

function Collegiali() {
  const { dati, aggiorna } = useArchivio()
  const [aperto, setAperto] = useState<Impegno | Date | null>(null)

  const mesi = useMemo(() => mesiAnnoScolastico(), [])

  const oreDelMese = (impegni: Impegno[]) => {
    const ore = impegni
      .map((i) => Number(i.durata.replace('h', '').replace(',', '.').trim()))
      .filter((n) => !Number.isNaN(n))
    if (!ore.length) return `${impegni.length} impegni`
    const totale = ore.reduce((a, b) => a + b, 0)
    return Number.isInteger(totale) ? `${totale}h` : `${totale.toFixed(1)}h`
  }

  return (
    <div className="corpo">
      <div className="colonna">
        {mesi.map((mese) => {
          const impegni = dati.impegni
            .filter((i) => stessoMese(i.data, mese))
            .sort((a, b) => a.data.localeCompare(b.data))

          return (
            <Riquadro
              key={mese.toISOString()}
              titolo={`${soloMese(mese)}${impegni.length ? ` — ${oreDelMese(impegni)}` : ''}`}
            >
              {impegni.map((impegno) => (
                <div className="riga cliccabile" key={impegno.id} onClick={() => setAperto(impegno)}>
                  <div className="monospaziato" style={{ width: 34, textAlign: 'center' }}>
                    <strong>{soloGiorno(impegno.data)}</strong>
                    <div className="piccolo lieve">{soloOra(impegno.data)}</div>
                  </div>
                  <div>
                    <div className={impegno.fatto ? 'fatto' : ''}>{impegno.titolo || impegno.tipo}</div>
                    <div className="piccolo tenue">
                      {SIGLE_IMPEGNO[impegno.tipo]}{impegno.durata && ` · ${impegno.durata}`}
                    </div>
                  </div>
                  <div className="fine">
                    <button
                      className={'spunta' + (impegno.fatto ? ' accesa' : '')}
                      onClick={(e) => {
                        e.stopPropagation()
                        aggiorna((d) => {
                          const i = d.impegni.find((x) => x.id === impegno.id)
                          if (i) i.fatto = !i.fatto
                        })
                      }}
                      aria-label="Fatto"
                    >✓</button>
                  </div>
                </div>
              ))}
              <button
                className="riga cliccabile"
                style={{ width: '100%', border: 0, background: 'none', color: 'var(--accento)' }}
                onClick={() => setAperto(mese)}
              >+ Aggiungi</button>
            </Riquadro>
          )
        })}
      </div>

      {aperto && (
        <FinestraImpegno
          impegno={aperto instanceof Date ? undefined : aperto}
          dataIniziale={aperto instanceof Date ? aperto : new Date(aperto.data)}
          onChiudi={() => setAperto(null)}
        />
      )}
    </div>
  )
}

function FinestraImpegno({ impegno, dataIniziale, onChiudi }: {
  impegno?: Impegno; dataIniziale: Date; onChiudi: () => void
}) {
  const { aggiorna } = useArchivio()
  const [titolo, setTitolo] = useState(impegno?.titolo ?? '')
  const [tipo, setTipo] = useState<TipoImpegno>(impegno?.tipo ?? 'Consiglio di classe')
  const [data, setData] = useState(perInput(impegno?.data ?? dataIniziale, true))
  const [durata, setDurata] = useState(impegno?.durata ?? '')
  const [note, setNote] = useState(impegno?.note ?? '')

  const salva = () =>
    aggiorna((d) => {
      const valori = { titolo, tipo, data: new Date(data).toISOString(), durata, note }
      if (impegno) {
        const i = d.impegni.find((x) => x.id === impegno.id)
        if (i) Object.assign(i, valori)
      } else {
        d.impegni.push({ id: nuovoId(), fatto: false, ...valori })
      }
      onChiudi()
    })

  return (
    <Finestra
      titolo={impegno ? 'Modifica impegno' : 'Nuovo impegno'}
      onChiudi={onChiudi}
      azione={{ testo: 'Salva', onClick: salva }}
      pericolo={impegno ? {
        testo: 'Elimina impegno',
        onClick: () => {
          aggiorna((d) => { d.impegni = d.impegni.filter((x) => x.id !== impegno.id) })
          onChiudi()
        },
      } : undefined}
    >
      <Riquadro titolo="Impegno">
        <label className="campo"><span>Tipo</span>
          <select value={tipo} onChange={(e) => setTipo(e.target.value as TipoImpegno)}>
            {TIPI_IMPEGNO.map((t) => <option key={t}>{t}</option>)}
          </select>
        </label>
        <label className="campo"><span>Titolo</span>
          <input value={titolo} onChange={(e) => setTitolo(e.target.value)} placeholder="facoltativo" /></label>
        <label className="campo"><span>Data e ora</span>
          <input type="datetime-local" value={data} onChange={(e) => setData(e.target.value)} /></label>
        <label className="campo"><span>Durata</span>
          <input value={durata} onChange={(e) => setDurata(e.target.value)} placeholder="es. 2h" /></label>
      </Riquadro>
      <Riquadro titolo="Note">
        <div className="campo">
          <textarea placeholder="Ordine del giorno, aula…" value={note} onChange={(e) => setNote(e.target.value)} />
        </div>
      </Riquadro>
    </Finestra>
  )
}

/* ---------- Colloqui con le famiglie ---------- */

function Colloqui() {
  const { dati, aggiorna } = useArchivio()
  const [aperto, setAperto] = useState<Colloquio | 'nuovo' | null>(null)

  const nomeStudente = (id: string | null) => {
    for (const classe of dati.classi) {
      const studente = classe.studenti.find((s) => s.id === id)
      if (studente) return `${studente.nome} · ${classe.nome}`
    }
    return 'Colloquio'
  }

  const colloqui = [...dati.colloqui].sort((a, b) => a.data.localeCompare(b.data))
  const inProgramma = colloqui.filter((c) => !c.fatto)
  const passati = colloqui.filter((c) => c.fatto).reverse()

  const sezione = (titolo: string, lista: Colloquio[]) =>
    lista.length > 0 && (
      <Riquadro titolo={titolo}>
        {lista.map((colloquio) => {
          const daDire = colloquio.punti.filter((p) => !p.detto).length
          return (
            <div className="riga cliccabile" key={colloquio.id} onClick={() => setAperto(colloquio)}>
              <div className="monospaziato" style={{ width: 34, textAlign: 'center' }}>
                <strong>{soloGiorno(colloquio.data)}</strong>
                <div className="piccolo lieve">{soloMese(colloquio.data).slice(0, 3)}</div>
              </div>
              <div>
                <div className={colloquio.fatto ? 'fatto' : ''}>{nomeStudente(colloquio.studenteId)}</div>
                <div className="piccolo tenue">{soloOra(colloquio.data)}</div>
              </div>
              <div className="fine">
                {daDire > 0 && <span className="pillola">{daDire} da dire</span>}
              </div>
            </div>
          )
        })}
      </Riquadro>
    )

  return (
    <div className="corpo">
      <div className="colonna">
        {colloqui.length === 0 ? (
          <Vuoto glifo="🤝" titolo="Nessun colloquio"
                 messaggio="Segna gli incontri con le famiglie e prepara, per ciascuno, i punti da ricordare."
                 azione={{ testo: 'Aggiungi colloquio', onClick: () => setAperto('nuovo') }} />
        ) : (
          <>
            {sezione('In programma', inProgramma)}
            {sezione('Già fatti', passati)}
            <button className="bottone" onClick={() => setAperto('nuovo')}>+ Aggiungi colloquio</button>
          </>
        )}
      </div>

      {aperto && (
        <FinestraColloquio
          colloquio={aperto === 'nuovo' ? undefined : aperto}
          onChiudi={() => setAperto(null)}
          onCrea={(colloquio) => aggiorna((d) => { d.colloqui.push(colloquio) })}
        />
      )}
    </div>
  )
}

function FinestraColloquio({ colloquio, onChiudi, onCrea }: {
  colloquio?: Colloquio; onChiudi: () => void; onCrea: (c: Colloquio) => void
}) {
  const { dati, aggiorna } = useArchivio()
  const [bozza, setBozza] = useState<Colloquio>(
    colloquio ?? { id: nuovoId(), data: new Date().toISOString(), studenteId: null, fatto: false, esito: '', punti: [] },
  )

  const corrente = colloquio ? dati.colloqui.find((c) => c.id === colloquio.id) ?? bozza : bozza

  const cambia = (parziale: Partial<Colloquio>) => {
    if (colloquio) {
      aggiorna((d) => {
        const c = d.colloqui.find((x) => x.id === colloquio.id)
        if (c) Object.assign(c, parziale)
      })
    } else {
      setBozza((b) => ({ ...b, ...parziale }))
    }
  }

  const aggiungiPunto = (testo: string) => {
    const punto = { id: nuovoId(), testo, detto: false, ordine: corrente.punti.length }
    cambia({ punti: [...corrente.punti, punto] })
  }

  return (
    <Finestra
      titolo={colloquio ? 'Colloquio' : 'Nuovo colloquio'}
      onChiudi={onChiudi}
      azione={colloquio ? undefined : { testo: 'Salva', onClick: () => { onCrea(bozza); onChiudi() } }}
      pericolo={colloquio ? {
        testo: 'Elimina colloquio',
        onClick: () => {
          aggiorna((d) => { d.colloqui = d.colloqui.filter((c) => c.id !== colloquio.id) })
          onChiudi()
        },
      } : undefined}
    >
      <Riquadro titolo="Incontro">
        <label className="campo"><span>Data e ora</span>
          <input type="datetime-local" value={perInput(corrente.data, true)}
                 onChange={(e) => cambia({ data: new Date(e.target.value).toISOString() })} /></label>
        <label className="campo"><span>Studente</span>
          <select value={corrente.studenteId ?? ''} onChange={(e) => cambia({ studenteId: e.target.value || null })}>
            <option value="">Nessuno</option>
            {dati.classi.map((classe) => (
              <optgroup key={classe.id} label={classe.nome}>
                {classe.studenti.map((s) => <option key={s.id} value={s.id}>{s.nome}</option>)}
              </optgroup>
            ))}
          </select>
        </label>
      </Riquadro>

      <Riquadro titolo="Da dire" nota="Spunta i punti durante il colloquio: il numero sulla riga mostra quanti ne restano.">
        {corrente.punti.map((punto) => (
          <div className="riga" key={punto.id}>
            <button
              className={'spunta' + (punto.detto ? ' accesa' : '')}
              onClick={() => cambia({ punti: corrente.punti.map((p) => p.id === punto.id ? { ...p, detto: !p.detto } : p) })}
              aria-label="Detto"
            >✓</button>
            <input
              className={punto.detto ? 'fatto' : ''}
              style={{ flex: 1, border: 0, background: 'none', outline: 'none' }}
              value={punto.testo}
              onChange={(e) => cambia({ punti: corrente.punti.map((p) => p.id === punto.id ? { ...p, testo: e.target.value } : p) })}
            />
            <button className="bottone vuoto minuto"
                    onClick={() => cambia({ punti: corrente.punti.filter((p) => p.id !== punto.id) })}>Elimina</button>
          </div>
        ))}
        <AggiuntaRapida
          segnaposto="Cosa dire alla famiglia…"
          testoBottone="Aggiungi"
          identificatore="punto-colloquio"
          onAggiungi={aggiungiPunto}
        />
      </Riquadro>

      <Riquadro titolo="Esito">
        <div className="campo">
          <textarea placeholder="Che cosa ci siamo detti" value={corrente.esito}
                    onChange={(e) => cambia({ esito: e.target.value })} />
        </div>
        <label className="riga">
          <input type="checkbox" checked={corrente.fatto} onChange={(e) => cambia({ fatto: e.target.checked })} />
          <span>Colloquio fatto</span>
          {colloquio && <span className="fine piccolo lieve">{dataBreve(corrente.data)}</span>}
        </label>
      </Riquadro>
    </Finestra>
  )
}
