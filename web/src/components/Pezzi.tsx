// Pezzi riusati in tutte le pagine.

import { useEffect, useRef, useState, type ReactNode } from 'react'

export function Riquadro({ titolo, nota, children }: { titolo?: string; nota?: ReactNode; children: ReactNode }) {
  return (
    <section>
      {titolo && <h2 className="titolo-sezione">{titolo}</h2>}
      <div className="riquadro">{children}</div>
      {nota && <p className="nota-sezione">{nota}</p>}
    </section>
  )
}

export function Vuoto({ glifo, titolo, messaggio, azione }: {
  glifo: string; titolo: string; messaggio: string
  azione?: { testo: string; onClick: () => void }
}) {
  return (
    <div className="vuoto">
      <div className="glifo">{glifo}</div>
      <h3>{titolo}</h3>
      <p>{messaggio}</p>
      {azione && <button className="bottone" onClick={azione.onClick}>+ {azione.testo}</button>}
    </div>
  )
}

export function Scelta<T extends string | number | boolean>({ valore, opzioni, onChange }: {
  valore: T
  opzioni: { valore: T; etichetta: string }[]
  onChange: (v: T) => void
}) {
  return (
    <div className="scelta" role="tablist">
      {opzioni.map((o) => (
        <button
          key={String(o.valore)}
          role="tab"
          aria-selected={o.valore === valore}
          className={o.valore === valore ? 'attiva' : ''}
          onClick={() => onChange(o.valore)}
        >
          {o.etichetta}
        </button>
      ))}
    </div>
  )
}

export function Finestra({ titolo, onChiudi, azione, children, pericolo }: {
  titolo: string
  onChiudi: () => void
  azione?: { testo: string; onClick: () => void; disattivata?: boolean }
  pericolo?: { testo: string; onClick: () => void }
  children: ReactNode
}) {
  // Esc chiude, come ci si aspetta da una finestra su computer.
  useEffect(() => {
    const tasto = (e: KeyboardEvent) => { if (e.key === 'Escape') onChiudi() }
    window.addEventListener('keydown', tasto)
    return () => window.removeEventListener('keydown', tasto)
  }, [onChiudi])

  return (
    <div className="velo" onMouseDown={(e) => { if (e.target === e.currentTarget) onChiudi() }}>
      <div className="finestra" role="dialog" aria-modal="true" aria-label={titolo}>
        <div className="testata-finestra">
          <button className="bottone vuoto minuto" onClick={onChiudi}>Annulla</button>
          <h2>{titolo}</h2>
          {azione
            ? <button className="bottone minuto" onClick={azione.onClick} disabled={azione.disattivata}>{azione.testo}</button>
            : <span style={{ width: 70 }} />}
        </div>
        <div className="corpo-finestra">
          {children}
          {pericolo && (
            <button className="bottone pericolo" onClick={pericolo.onClick}>{pericolo.testo}</button>
          )}
        </div>
      </div>
    </div>
  )
}

export function Campo({ etichetta, children }: { etichetta: string; children: ReactNode }) {
  return (
    <label className="campo">
      <span>{etichetta}</span>
      {children}
    </label>
  )
}

export function CampoTesto({ etichetta, valore, onChange, segnaposto, tipo = 'text' }: {
  etichetta: string; valore: string; onChange: (v: string) => void
  segnaposto?: string; tipo?: string
}) {
  return (
    <Campo etichetta={etichetta}>
      <input type={tipo} value={valore} placeholder={segnaposto} onChange={(e) => onChange(e.target.value)} />
    </Campo>
  )
}

/// Campo che resta aperto dopo ogni invio: serve per elenchi lunghi.
export function AggiuntaRapida({ segnaposto, testoBottone, onAggiungi, onChiudi, identificatore }: {
  segnaposto: string
  testoBottone: string
  onAggiungi: (testo: string) => void
  onChiudi?: () => void
  identificatore?: string
}) {
  const [testo, setTesto] = useState('')
  const campo = useRef<HTMLInputElement>(null)

  useEffect(() => { campo.current?.focus() }, [])

  const salva = () => {
    const pulito = testo.trim()
    if (!pulito) { onChiudi?.(); return }
    onAggiungi(pulito)
    setTesto('')
    campo.current?.focus()
  }

  return (
    <div className="riga">
      <input
        ref={campo}
        className="piano"
        data-test={identificatore}
        placeholder={segnaposto}
        value={testo}
        onChange={(e) => setTesto(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Enter') salva()
          if (e.key === 'Escape') onChiudi?.()
        }}
      />
      <button className="bottone" onClick={salva} disabled={!testo.trim()}>{testoBottone}</button>
      {onChiudi && <button className="bottone vuoto" onClick={() => { if (testo.trim()) onAggiungi(testo.trim()); onChiudi() }}>Fine</button>}
    </div>
  )
}
