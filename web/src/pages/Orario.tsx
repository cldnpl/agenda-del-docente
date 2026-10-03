import { useState } from 'react'
import { useArchivio } from '../lib/archivio'
import { colore } from '../lib/model'
import { GIORNI_SCUOLA, ORE_SCUOLA, SIGLE_GIORNI } from '../lib/date'
import { Finestra, Riquadro, Scelta } from '../components/Pezzi'

export default function Orario() {
  const { dati, aggiorna } = useArchivio()
  const [definitivo, setDefinitivo] = useState(true)
  const [slot, setSlot] = useState<{ giorno: number; ora: number } | null>(null)

  const trova = (giorno: number, ora: number) =>
    dati.orario.find((s) => s.giorno === giorno && s.ora === ora && s.definitivo === definitivo)

  const copia = (da: boolean) =>
    aggiorna((d) => {
      d.orario = d.orario.filter((s) => s.definitivo !== definitivo)
      for (const s of dati.orario.filter((x) => x.definitivo === da)) {
        d.orario.push({ ...s, definitivo })
      }
    })

  const svuota = () => {
    if (!confirm('Svuotare questo orario?')) return
    aggiorna((d) => { d.orario = d.orario.filter((s) => s.definitivo !== definitivo) })
  }

  return (
    <>
      <header className="testata">
        <h1>Orario</h1>
        <Scelta
          valore={definitivo}
          onChange={setDefinitivo}
          opzioni={[{ valore: false, etichetta: 'Provvisorio' }, { valore: true, etichetta: 'Definitivo' }]}
        />
        <div className="spinta">
          <button className="bottone vuoto minuto" onClick={() => copia(!definitivo)}>
            Copia dall'altro
          </button>
          <button className="bottone vuoto minuto" onClick={svuota}>Svuota</button>
        </div>
      </header>

      <div className="corpo">
        <div className="colonna larga">
          <Riquadro nota="Le celle prendono il colore della classe quando il nome corrisponde a una delle tue.">
            <table className="tabella-orario">
              <thead>
                <tr>
                  <th />
                  {SIGLE_GIORNI.map((g, i) => <th key={i} title={GIORNI_SCUOLA[i]}>{g}</th>)}
                </tr>
              </thead>
              <tbody>
                {ORE_SCUOLA.map((ora) => (
                  <tr key={ora}>
                    <td className="ora">{ora}</td>
                    {SIGLE_GIORNI.map((_, giorno) => {
                      const cella = trova(giorno, ora)
                      const classe = dati.classi.find(
                        (c) => c.nome.toLowerCase() === (cella?.testo ?? '').toLowerCase(),
                      )
                      return (
                        <td key={giorno}>
                          <button
                            className="slot"
                            style={classe ? { background: colore(classe.coloreIndice), color: '#fff' } : undefined}
                            onClick={() => setSlot({ giorno, ora })}
                          >
                            {cella?.testo ?? ''}
                          </button>
                        </td>
                      )
                    })}
                  </tr>
                ))}
              </tbody>
            </table>
          </Riquadro>
        </div>
      </div>

      {slot && (
        <FinestraSlot
          giorno={slot.giorno}
          ora={slot.ora}
          definitivo={definitivo}
          iniziale={trova(slot.giorno, slot.ora)?.testo ?? ''}
          onChiudi={() => setSlot(null)}
        />
      )}
    </>
  )
}

function FinestraSlot({ giorno, ora, definitivo, iniziale, onChiudi }: {
  giorno: number; ora: number; definitivo: boolean; iniziale: string; onChiudi: () => void
}) {
  const { dati, aggiorna } = useArchivio()
  const [testo, setTesto] = useState(iniziale)

  const salva = () =>
    aggiorna((d) => {
      const pulito = testo.trim().toUpperCase()
      d.orario = d.orario.filter((s) => !(s.giorno === giorno && s.ora === ora && s.definitivo === definitivo))
      if (pulito) d.orario.push({ giorno, ora, testo: pulito, definitivo })
      onChiudi()
    })

  return (
    <Finestra
      titolo={`${GIORNI_SCUOLA[giorno]} · ${ora}ª ora`}
      onChiudi={onChiudi}
      azione={{ testo: 'Salva', onClick: salva }}
    >
      <Riquadro nota="Lascia vuoto per svuotare l'ora.">
        <div className="riga">
          <input
            className="piano"
            autoFocus
            style={{ fontSize: 20, fontWeight: 600, textAlign: 'center' }}
            placeholder="Classe o attività"
            value={testo}
            onChange={(e) => setTesto(e.target.value)}
            onKeyDown={(e) => { if (e.key === 'Enter') salva() }}
          />
        </div>
        <div className="riga" style={{ flexWrap: 'wrap', gap: 8 }}>
          {dati.classi.map((c) => (
            <button key={c.id} className="bottone minuto" style={{ background: colore(c.coloreIndice) }}
                    onClick={() => setTesto(c.nome)}>{c.nome}</button>
          ))}
          <button className="bottone leggero minuto" onClick={() => setTesto('D')}>D</button>
        </div>
      </Riquadro>
    </Finestra>
  )
}
