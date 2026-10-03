import { useMemo, useState } from 'react'
import { useArchivio } from '../lib/archivio'
import { nuovoId } from '../lib/model'
import {
  giorniSettimana, giornoEsteso, giornoMese, inizioSettimana, iso,
  mesiAnnoScolastico, numeroSettimana, oggi, soloGiorno, soloMese, stessoGiorno, etichettaAnno,
} from '../lib/date'
import { AggiuntaRapida, Finestra, Riquadro } from '../components/Pezzi'

export default function Agenda() {
  const { dati, aggiorna } = useArchivio()
  const [inizio, setInizio] = useState(() => inizioSettimana(new Date()))
  const [giornoAperto, setGiornoAperto] = useState<string | null>(null)
  const [anno, setAnno] = useState(false)

  const giorni = useMemo(() => giorniSettimana(inizio), [inizio])
  const nota = dati.noteSettimana.find((n) => stessoGiorno(n.inizioSettimana, inizio))

  const cambiaSettimana = (delta: number) => {
    const d = new Date(inizio)
    d.setDate(d.getDate() + delta * 7)
    setInizio(d)
    setGiornoAperto(null)
  }

  const scriviNota = (testo: string) =>
    aggiorna((d) => {
      const esistente = d.noteSettimana.find((n) => stessoGiorno(n.inizioSettimana, inizio))
      if (esistente) esistente.testo = testo
      else d.noteSettimana.push({ inizioSettimana: iso(inizio), testo })
    })

  const aggiungiVoce = (giorno: Date, testo: string) =>
    aggiorna((d) => {
      d.voci.push({ id: nuovoId(), giorno: iso(giorno), testo, completata: false, creataIl: new Date().toISOString() })
    })

  const settimanaCorrente = stessoGiorno(inizio, inizioSettimana(new Date()))

  return (
    <>
      <header className="testata">
        <button className="bottone vuoto minuto" onClick={() => cambiaSettimana(-1)} aria-label="Settimana precedente">←</button>
        <button className="bottone vuoto minuto" onClick={() => cambiaSettimana(1)} aria-label="Settimana successiva">→</button>
        <h1>{giornoMese(giorni[0])} – {giornoMese(giorni[6])}</h1>
        <span className="pillola">sett. {numeroSettimana(giorni[0])}</span>
        <div className="spinta">
          {!settimanaCorrente && (
            <button className="bottone leggero minuto" onClick={() => setInizio(inizioSettimana(new Date()))}>Oggi</button>
          )}
          <button className="bottone vuoto minuto" onClick={() => setAnno(true)}>Anno scolastico</button>
        </div>
      </header>

      <div className="corpo">
        <div className="colonna">
          <Riquadro titolo="Note del docente">
            <div className="campo">
              <textarea
                placeholder="Promemoria della settimana…"
                value={nota?.testo ?? ''}
                onChange={(e) => scriviNota(e.target.value)}
              />
            </div>
          </Riquadro>

          {giorni.map((giorno) => {
            const chiave = iso(giorno)
            const voci = dati.voci
              .filter((v) => stessoGiorno(v.giorno, giorno))
              .sort((a, b) => a.creataIl.localeCompare(b.creataIl))
            const daFare = voci.filter((v) => !v.completata).length

            return (
              <Riquadro
                key={chiave}
                titolo={`${giornoEsteso(giorno)}${oggi(giorno) ? ' · oggi' : ''}${daFare ? ` — ${daFare} da fare` : ''}`}
              >
                {voci.map((voce) => (
                  <div className="riga" key={voce.id}>
                    <button
                      className={'spunta' + (voce.completata ? ' accesa' : '')}
                      aria-label={voce.completata ? 'Da fare' : 'Fatto'}
                      onClick={() => aggiorna((d) => {
                        const v = d.voci.find((x) => x.id === voce.id)
                        if (v) v.completata = !v.completata
                      })}
                    >✓</button>
                    <input
                      className={voce.completata ? 'fatto' : ''}
                      style={{ flex: 1, border: 0, background: 'none', outline: 'none' }}
                      value={voce.testo}
                      onChange={(e) => aggiorna((d) => {
                        const v = d.voci.find((x) => x.id === voce.id)
                        if (v) v.testo = e.target.value
                      })}
                    />
                    <button
                      className="bottone vuoto minuto"
                      onClick={() => aggiorna((d) => { d.voci = d.voci.filter((x) => x.id !== voce.id) })}
                    >Elimina</button>
                  </div>
                ))}

                {giornoAperto === chiave ? (
                  <AggiuntaRapida
                    segnaposto="Cosa c'è da fare?"
                    testoBottone="Aggiungi"
                    identificatore="voce-agenda"
                    onAggiungi={(testo) => aggiungiVoce(giorno, testo)}
                    onChiudi={() => setGiornoAperto(null)}
                  />
                ) : (
                  <button className="riga cliccabile" style={{ width: '100%', border: 0, background: 'none', color: 'var(--accento)' }}
                          onClick={() => setGiornoAperto(chiave)}>
                    + Aggiungi
                  </button>
                )}
              </Riquadro>
            )
          })}
        </div>
      </div>

      {anno && <CalendarioAnno onChiudi={() => setAnno(false)} />}
    </>
  )
}

function CalendarioAnno({ onChiudi }: { onChiudi: () => void }) {
  const { dati } = useArchivio()

  const segnati = useMemo(() => {
    const insieme = new Set<string>()
    for (const v of dati.voci) insieme.add(new Date(v.giorno).toDateString())
    for (const i of dati.impegni) insieme.add(new Date(i.data).toDateString())
    for (const c of dati.colloqui) insieme.add(new Date(c.data).toDateString())
    return insieme
  }, [dati])

  return (
    <Finestra titolo={`Calendario ${etichettaAnno()}`} onChiudi={onChiudi}>
      <div className="mesi">
        {mesiAnnoScolastico().map((mese) => (
          <MiniMese key={mese.toISOString()} mese={mese} segnati={segnati} />
        ))}
      </div>
    </Finestra>
  )
}

function MiniMese({ mese, segnati }: { mese: Date; segnati: Set<string> }) {
  const primo = new Date(mese.getFullYear(), mese.getMonth(), 1)
  const giorniNelMese = new Date(mese.getFullYear(), mese.getMonth() + 1, 0).getDate()
  const scarto = (primo.getDay() + 6) % 7

  const celle: (Date | null)[] = Array(scarto).fill(null)
  for (let g = 1; g <= giorniNelMese; g++) celle.push(new Date(mese.getFullYear(), mese.getMonth(), g))
  while (celle.length % 7) celle.push(null)

  const settimane = Array.from({ length: celle.length / 7 }, (_, i) => celle.slice(i * 7, i * 7 + 7))

  return (
    <div className="mese">
      <h4>{soloMese(mese)}</h4>
      <table>
        <thead>
          <tr>{['L', 'M', 'M', 'G', 'V', 'S', 'D'].map((g, i) => <th key={i}>{g}</th>)}</tr>
        </thead>
        <tbody>
          {settimane.map((settimana, i) => (
            <tr key={i}>
              {settimana.map((giorno, j) => (
                <td key={j}>
                  {giorno && (oggi(giorno)
                    ? <span className="oggi">{soloGiorno(giorno)}</span>
                    : <>
                        {soloGiorno(giorno)}
                        {segnati.has(giorno.toDateString()) && <span className="punto" />}
                      </>)}
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  )
}
