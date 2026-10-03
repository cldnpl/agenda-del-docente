import { useRef, useState } from 'react'
import { useArchivio } from '../lib/archivio'
import { nuovoId, type Profilo as DatiProfilo } from '../lib/model'
import { AggiuntaRapida, Riquadro } from '../components/Pezzi'

export default function Profilo() {
  const { dati, aggiorna, sostituisci } = useArchivio()
  const [inAggiunta, setInAggiunta] = useState(false)
  const fileSalvataggio = useRef<HTMLInputElement>(null)

  const profilo = dati.profilo
  const istituti = [...dati.istituti].sort((a, b) => a.ordine - b.ordine)

  const campo = (etichetta: string, chiave: keyof DatiProfilo, tipo = 'text') => (
    <label className="campo">
      <span>{etichetta}</span>
      <input type={tipo} value={profilo[chiave]} onChange={(e) =>
        aggiorna((d) => { d.profilo[chiave] = e.target.value })} />
    </label>
  )

  const salvaSuFile = () => {
    const blob = new Blob([JSON.stringify(dati, null, 2)], { type: 'application/json' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = `inSegna ${new Date().toISOString().slice(0, 10)}.json`
    a.click()
    URL.revokeObjectURL(url)
  }

  const leggiDaFile = async (file: File) => {
    try {
      const letti = JSON.parse(await file.text())
      if (!confirm('Sostituire tutto quello che c’è adesso con il contenuto del file?')) return
      sostituisci(letti)
    } catch {
      alert('Il file non sembra un salvataggio di inSegna.')
    }
  }

  const studenti = dati.classi.reduce((n, c) => n + c.studenti.length, 0)
  const valutazioni = dati.classi.reduce((n, c) => n + c.voti.length, 0)

  return (
    <>
      <header className="testata"><h1>Profilo</h1></header>

      <div className="corpo">
        <div className="colonna">
          <Riquadro titolo="Dati personali">
            {campo('Nome', 'nome')}
            {campo('Cognome', 'cognome')}
            {campo('Indirizzo', 'indirizzo')}
            {campo('Codice fiscale', 'codiceFiscale')}
          </Riquadro>

          <Riquadro titolo="Contatti">
            {campo('Cellulare', 'cellulare', 'tel')}
            {campo('E-mail', 'email', 'email')}
            {campo('N. emergenza', 'numeroEmergenza', 'tel')}
          </Riquadro>

          <Riquadro
            titolo={istituti.length > 1 ? 'Scuole' : 'Scuola'}
            nota={istituti.length > 1
              ? 'Con più scuole, ogni classe può dire a quale appartiene: lo si sceglie nella scheda della classe.'
              : undefined}
          >
            {istituti.map((istituto) => (
              <div className="riga" key={istituto.id}>
                <input
                  style={{ flex: 1, border: 0, background: 'none', outline: 'none' }}
                  value={istituto.nome}
                  onChange={(e) => aggiorna((d) => {
                    const i = d.istituti.find((x) => x.id === istituto.id)
                    if (i) i.nome = e.target.value
                  })}
                />
                <button className="bottone vuoto minuto" onClick={() => aggiorna((d) => {
                  d.istituti = d.istituti.filter((x) => x.id !== istituto.id)
                  d.classi.forEach((c) => { if (c.istitutoId === istituto.id) c.istitutoId = null })
                })}>Elimina</button>
              </div>
            ))}

            {inAggiunta ? (
              <AggiuntaRapida
                segnaposto="Nome della scuola"
                testoBottone="Aggiungi"
                identificatore="nuova-scuola"
                onAggiungi={(nome) => aggiorna((d) => {
                  d.istituti.push({ id: nuovoId(), nome, ordine: d.istituti.length })
                })}
                onChiudi={() => setInAggiunta(false)}
              />
            ) : (
              <button className="riga cliccabile" data-test="aggiungi-scuola"
                      style={{ width: '100%', border: 0, background: 'none', color: 'var(--accento)' }}
                      onClick={() => setInAggiunta(true)}>
                + {istituti.length ? 'Aggiungi un’altra scuola' : 'Aggiungi scuola'}
              </button>
            )}

            {campo('Anno scolastico', 'annoScolastico')}
          </Riquadro>

          <Riquadro titolo="Altro">
            {campo('Patente', 'patente')}
            {campo('Targa', 'targa')}
            <div className="campo">
              <span>Note</span>
              <textarea placeholder="Classi di concorso, sedi, promemoria…" value={profilo.note}
                        onChange={(e) => aggiorna((d) => { d.profilo.note = e.target.value })} />
            </div>
          </Riquadro>

          <Riquadro titolo="Anno in corso">
            {istituti.length > 1 && istituti.map((i) => (
              <div className="riga" key={i.id}>
                <span>{i.nome}</span>
                <span className="fine tenue">{dati.classi.filter((c) => c.istitutoId === i.id).length} classi</span>
              </div>
            ))}
            <div className="riga"><span>Classi</span><span className="fine tenue">{dati.classi.length}</span></div>
            <div className="riga"><span>Studenti</span><span className="fine tenue">{studenti}</span></div>
            <div className="riga"><span>Valutazioni registrate</span><span className="fine tenue">{valutazioni}</span></div>
            <div className="riga"><span>Impegni in calendario</span><span className="fine tenue">{dati.impegni.length}</span></div>
          </Riquadro>

          <Riquadro
            titolo="I tuoi dati"
            nota="Tutto resta in questo browser, su questo computer: niente account, niente server. Il salvataggio serve a portarli su un altro computer o a tenerne una copia."
          >
            <div className="riga">
              <button className="bottone leggero" onClick={salvaSuFile}>Salva su file</button>
              <button className="bottone vuoto" onClick={() => fileSalvataggio.current?.click()}>Carica da file</button>
              <input
                ref={fileSalvataggio}
                type="file"
                accept="application/json,.json"
                style={{ display: 'none' }}
                onChange={(e) => { const f = e.target.files?.[0]; if (f) leggiDaFile(f) }}
              />
            </div>
          </Riquadro>
        </div>
      </div>
    </>
  )
}
