import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import { useArchivio } from '../lib/archivio'
import { COLORI_CLASSE, MATERIA_CIVICA, colore, nuovoId, type Classe } from '../lib/model'
import { Finestra, Riquadro, Vuoto } from '../components/Pezzi'

export default function Classi() {
  const { dati, aggiorna } = useArchivio()
  const navigate = useNavigate()
  const [nuova, setNuova] = useState(false)

  const classi = [...dati.classi].sort((a, b) => a.nome.localeCompare(b.nome))
  const piuScuole = dati.istituti.length > 1

  return (
    <>
      <header className="testata">
        <h1>Classi</h1>
        <div className="spinta">
          <button className="bottone" onClick={() => setNuova(true)}>+ Classe</button>
        </div>
      </header>

      <div className="corpo">
        <div className="colonna">
          {classi.length === 0 ? (
            <Vuoto
              glifo="👥"
              titolo="Nessuna classe"
              messaggio="Aggiungi le tue classi: dentro ciascuna trovi l'elenco degli studenti e la griglia delle valutazioni."
              azione={{ testo: 'Aggiungi classe', onClick: () => setNuova(true) }}
            />
          ) : (
            <Riquadro>
              {classi.map((classe) => {
                const scuola = dati.istituti.find((i) => i.id === classe.istitutoId)
                return (
                  <div className="riga cliccabile" key={classe.id} onClick={() => navigate(`/classi/${classe.id}`)}>
                    <div className="pastiglia-classe" style={{ background: colore(classe.coloreIndice) }}>{classe.nome}</div>
                    <div>
                      <div>{[classe.materia, classe.materiaDue].filter(Boolean).join(' + ') || '—'}</div>
                      <div className="piccolo tenue">
                        {classe.studenti.length} studenti · {classe.prove.length} valutazioni
                      </div>
                      {piuScuole && scuola && <div className="piccolo lieve">🏛 {scuola.nome}</div>}
                    </div>
                    <div className="fine lieve">›</div>
                  </div>
                )
              })}
            </Riquadro>
          )}
        </div>
      </div>

      {nuova && (
        <FinestraClasse
          onChiudi={() => setNuova(false)}
          onSalva={(valori) => {
            const classe: Classe = {
              id: nuovoId(),
              ...valori,
              studenti: [], prove: [], voti: [],
            }
            aggiorna((d) => { d.classi.push(classe) })
            setNuova(false)
            navigate(`/classi/${classe.id}`)
          }}
        />
      )}
    </>
  )
}

export type ValoriClasse = {
  nome: string; materia: string; materiaDue: string
  coloreIndice: number; istitutoId: string | null
}

export function FinestraClasse({ iniziali, onChiudi, onSalva, onElimina }: {
  iniziali?: ValoriClasse
  onChiudi: () => void
  onSalva: (valori: ValoriClasse) => void
  onElimina?: () => void
}) {
  const { dati } = useArchivio()
  const [valori, setValori] = useState<ValoriClasse>(
    iniziali ?? {
      nome: '', materia: '', materiaDue: MATERIA_CIVICA,
      coloreIndice: 0,
      istitutoId: dati.istituti.length === 1 ? dati.istituti[0].id : null,
    },
  )

  const cambia = (parziale: Partial<ValoriClasse>) => setValori((v) => ({ ...v, ...parziale }))

  return (
    <Finestra
      titolo={iniziali ? 'Modifica classe' : 'Nuova classe'}
      onChiudi={onChiudi}
      azione={{ testo: 'Salva', onClick: () => onSalva({ ...valori, nome: valori.nome.trim(), materiaDue: valori.materiaDue.trim() }), disattivata: !valori.nome.trim() }}
      pericolo={onElimina ? { testo: 'Elimina classe', onClick: onElimina } : undefined}
    >
      <Riquadro
        titolo="Classe"
        nota="La seconda materia ha una griglia e una media tutte sue. Lasciala vuota se per questa classe non serve."
      >
        <label className="campo">
          <span>Nome</span>
          <input value={valori.nome} placeholder="es. 1A" onChange={(e) => cambia({ nome: e.target.value.toUpperCase() })} />
        </label>
        <label className="campo">
          <span>Materia</span>
          <input value={valori.materia} onChange={(e) => cambia({ materia: e.target.value })} />
        </label>
        <label className="campo">
          <span>Seconda materia</span>
          <input data-test="materia-due" value={valori.materiaDue} onChange={(e) => cambia({ materiaDue: e.target.value })} />
        </label>
        {dati.istituti.length > 1 && (
          <label className="campo">
            <span>Scuola</span>
            <select value={valori.istitutoId ?? ''} onChange={(e) => cambia({ istitutoId: e.target.value || null })}>
              <option value="">Nessuna</option>
              {dati.istituti.map((i) => <option key={i.id} value={i.id}>{i.nome}</option>)}
            </select>
          </label>
        )}
      </Riquadro>

      <Riquadro titolo="Colore">
        <div className="colori">
          {COLORI_CLASSE.map((c, i) => (
            <button
              key={c}
              style={{ background: c }}
              aria-label={`Colore ${i + 1}`}
              onClick={() => cambia({ coloreIndice: i })}
            >{i === valori.coloreIndice ? '✓' : ''}</button>
          ))}
        </div>
      </Riquadro>
    </Finestra>
  )
}
