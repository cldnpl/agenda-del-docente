import { useMemo, useState } from 'react'
import { useNavigate, useParams } from 'react-router-dom'
import { useArchivio } from '../lib/archivio'
import {
  TIPI_PROVA, coloreVoto, haDueMaterie, mediaStudente, nomeMateria, nuovoId,
  numeroVoto, proveDi, studentiOrdinati, votoDi,
  type Classe, type Prova, type Studente, type TipoProva,
} from '../lib/model'
import { dataBreve, giornoMese, perInput } from '../lib/date'
import { analizzaElenco, csvVoti, scaricaCSV } from '../lib/csv'
import { ACCETTATI, FORMATI, testoDaFile } from '../lib/lettoreFile'
import { AggiuntaRapida, Finestra, Riquadro, Scelta, Vuoto } from '../components/Pezzi'
import { FinestraClasse } from './Classi'

export default function ClasseDetail() {
  const { id } = useParams()
  const navigate = useNavigate()
  const { dati, aggiorna } = useArchivio()

  const classe = dati.classi.find((c) => c.id === id)
  const [secondaria, setSecondaria] = useState(false)
  const [inAggiunta, setInAggiunta] = useState(false)
  const [provaAperta, setProvaAperta] = useState<Prova | 'nuova' | null>(null)
  const [cella, setCella] = useState<{ studente: Studente; prova: Prova } | null>(null)
  const [studenteAperto, setStudenteAperto] = useState<Studente | null>(null)
  const [modifica, setModifica] = useState(false)
  const [importa, setImporta] = useState(false)
  const [riordina, setRiordina] = useState(false)

  const prove = useMemo(() => (classe ? proveDi(classe, secondaria) : []), [classe, secondaria])
  const studenti = useMemo(() => (classe ? studentiOrdinati(classe) : []), [classe])

  if (!classe) {
    return (
      <div className="corpo">
        <Vuoto glifo="🔍" titolo="Classe non trovata" messaggio="Forse è stata eliminata."
               azione={{ testo: 'Torna alle classi', onClick: () => navigate('/classi') }} />
      </div>
    )
  }

  const cambia = (modificaClasse: (c: Classe) => void) =>
    aggiorna((d) => {
      const c = d.classi.find((x) => x.id === classe.id)
      if (c) modificaClasse(c)
    })

  const aggiungiStudente = (nome: string) =>
    cambia((c) => {
      const ordine = Math.max(0, ...c.studenti.map((s) => s.ordine)) + 1
      c.studenti.push({ id: nuovoId(), nome, cellulare: '', email: '', note: '', ordine })
    })

  return (
    <>
      <header className="testata">
        <button className="bottone vuoto minuto" onClick={() => navigate('/classi')}>←</button>
        <h1>{classe.nome}</h1>
        {haDueMaterie(classe) && (
          <Scelta
            valore={secondaria}
            onChange={setSecondaria}
            opzioni={[
              { valore: false, etichetta: nomeMateria(classe, false) },
              { valore: true, etichetta: nomeMateria(classe, true) },
            ]}
          />
        )}
        <div className="spinta">
          <button className="bottone vuoto minuto" onClick={() => setImporta(true)}>Importa elenco</button>
          <button className="bottone vuoto minuto" disabled={!classe.studenti.length}
                  onClick={() => scaricaCSV(`${classe.nome} ${nomeMateria(classe, secondaria)}`, csvVoti(classe, secondaria))}>
            Esporta CSV
          </button>
          <button className="bottone vuoto minuto" disabled={!classe.studenti.length} onClick={() => setRiordina(true)}>Riordina</button>
          <button className="bottone leggero minuto" onClick={() => setModifica(true)}>Modifica classe</button>
        </div>
      </header>

      <div className="corpo">
        <div className="colonna larga">
          {studenti.length === 0 ? (
            <Vuoto glifo="📋" titolo="Registro vuoto"
                   messaggio="Aggiungi gli studenti: il campo resta aperto per inserire tutta la classe di seguito. Ogni prova diventa una colonna."
                   azione={{ testo: 'Aggiungi studente', onClick: () => setInAggiunta(true) }} />
          ) : (
            <div className="riquadro registro">
              <div className="nomi">
                <div className="cella-testata nome" style={{ width: 230 }}>Alunno</div>
                {studenti.map((studente, i) => {
                  const media = mediaStudente(classe, studente.id, secondaria)
                  return (
                    <div className={'cella' + (i % 2 ? ' alternata' : '')} key={studente.id} style={{ width: 230 }}>
                      <span className="numero">{i + 1}</span>
                      <span className="nome-alunno" onClick={() => setStudenteAperto(studente)} title="Apri la scheda">
                        {studente.nome}
                      </span>
                      {media !== null && (
                        <span className="monospaziato piccolo" style={{ color: coloreVoto(media), fontWeight: 600 }}>
                          {media.toFixed(1)}
                        </span>
                      )}
                    </div>
                  )
                })}
              </div>

              <div className="prove">
                <div style={{ display: 'flex' }}>
                  {prove.map((prova) => (
                    <button className="cella-testata" key={prova.id} style={{ width: 76, border: 0, cursor: 'pointer' }}
                            onClick={() => setProvaAperta(prova)}>
                      <strong style={{ fontSize: 11.5 }}>{prova.titolo || '—'}</strong>
                      <span className="lieve" style={{ fontSize: 10 }}>{giornoMese(prova.data)}</span>
                      <span className="lieve" style={{ fontSize: 9.5 }}>{prova.tipo}</span>
                    </button>
                  ))}
                  <button className="cella-testata" style={{ width: 76, border: 0, cursor: 'pointer', color: 'var(--accento)' }}
                          onClick={() => setProvaAperta('nuova')}>
                    <span style={{ fontSize: 17 }}>+</span>
                    <span style={{ fontSize: 10 }}>Prova</span>
                  </button>
                </div>

                {studenti.map((studente, i) => (
                  <div style={{ display: 'flex' }} key={studente.id}>
                    {prove.map((prova) => {
                      const voto = votoDi(classe, studente.id, prova.id)
                      return (
                        <div
                          key={prova.id}
                          className={'cella voto' + (i % 2 ? ' alternata' : '')}
                          style={{ width: 76, color: coloreVoto(voto ? numeroVoto(voto.valore) : null) }}
                          onClick={() => setCella({ studente, prova })}
                          title={`${studente.nome} — ${prova.titolo || giornoMese(prova.data)}`}
                        >
                          {voto?.valore ?? ''}
                          {voto?.nota && <span className="segno-nota">❝</span>}
                        </div>
                      )
                    })}
                    <div className={'cella' + (i % 2 ? ' alternata' : '')} style={{ width: 76 }} />
                  </div>
                ))}
              </div>
            </div>
          )}

          <Riquadro>
            {inAggiunta ? (
              <AggiuntaRapida
                segnaposto="Cognome e nome"
                testoBottone="Aggiungi"
                identificatore="nuovo-studente"
                onAggiungi={aggiungiStudente}
                onChiudi={() => setInAggiunta(false)}
              />
            ) : (
              <div className="riga">
                <button className="bottone" data-test="aggiungi-studente" onClick={() => setInAggiunta(true)}>+ Studente</button>
                <button className="bottone leggero" disabled={!studenti.length} onClick={() => setProvaAperta('nuova')}>+ Prova</button>
              </div>
            )}
          </Riquadro>
        </div>
      </div>

      {provaAperta && (
        <FinestraProva
          classe={classe}
          prova={provaAperta === 'nuova' ? undefined : provaAperta}
          secondaria={provaAperta === 'nuova' ? secondaria : provaAperta.secondaria}
          onChiudi={() => setProvaAperta(null)}
        />
      )}

      {cella && <FinestraVoto classe={classe} studente={cella.studente} prova={cella.prova} onChiudi={() => setCella(null)} />}

      {studenteAperto && (
        <FinestraStudente classe={classe} studente={studenteAperto} onChiudi={() => setStudenteAperto(null)} />
      )}

      {modifica && (
        <FinestraClasse
          iniziali={{
            nome: classe.nome, materia: classe.materia, materiaDue: classe.materiaDue,
            coloreIndice: classe.coloreIndice, istitutoId: classe.istitutoId,
          }}
          onChiudi={() => setModifica(false)}
          onSalva={(valori) => { cambia((c) => Object.assign(c, valori)); setModifica(false) }}
          onElimina={() => {
            if (!confirm(`Eliminare la classe ${classe.nome}? Spariscono anche studenti e valutazioni.`)) return
            aggiorna((d) => { d.classi = d.classi.filter((c) => c.id !== classe.id) })
            navigate('/classi')
          }}
        />
      )}

      {importa && <FinestraImporta classe={classe} onChiudi={() => setImporta(false)} />}

      {riordina && <FinestraRiordina classe={classe} onChiudi={() => setRiordina(false)} />}
    </>
  )
}

/* ---------- Prova ---------- */

function FinestraProva({ classe, prova, secondaria, onChiudi }: {
  classe: Classe; prova?: Prova; secondaria: boolean; onChiudi: () => void
}) {
  const { aggiorna } = useArchivio()
  const [titolo, setTitolo] = useState(prova?.titolo ?? '')
  const [data, setData] = useState(perInput(prova?.data ?? new Date()))
  const [tipo, setTipo] = useState<TipoProva>(prova?.tipo ?? 'Orale')

  const salva = () =>
    aggiorna((d) => {
      const c = d.classi.find((x) => x.id === classe.id)
      if (!c) return
      if (prova) {
        const p = c.prove.find((x) => x.id === prova.id)
        if (p) Object.assign(p, { titolo, data: new Date(data).toISOString(), tipo })
      } else {
        c.prove.push({ id: nuovoId(), titolo, data: new Date(data).toISOString(), tipo, secondaria })
      }
      onChiudi()
    })

  return (
    <Finestra
      titolo={prova ? 'Modifica prova' : `Nuova prova di ${nomeMateria(classe, secondaria).toLowerCase()}`}
      onChiudi={onChiudi}
      azione={{ testo: 'Salva', onClick: salva }}
      pericolo={prova ? {
        testo: 'Elimina prova',
        onClick: () => {
          if (!confirm('Eliminare la colonna e tutti i voti che contiene?')) return
          aggiorna((d) => {
            const c = d.classi.find((x) => x.id === classe.id)
            if (!c) return
            c.prove = c.prove.filter((p) => p.id !== prova.id)
            c.voti = c.voti.filter((v) => v.provaId !== prova.id)
          })
          onChiudi()
        },
      } : undefined}
    >
      <Riquadro titolo="Prova">
        <label className="campo">
          <span>Titolo</span>
          <input value={titolo} placeholder="es. Verifica unità 1" onChange={(e) => setTitolo(e.target.value)} />
        </label>
        <label className="campo">
          <span>Data</span>
          <input type="date" value={data} onChange={(e) => setData(e.target.value)} />
        </label>
        <label className="campo">
          <span>Tipo</span>
          <select value={tipo} onChange={(e) => setTipo(e.target.value as TipoProva)}>
            {TIPI_PROVA.map((t) => <option key={t}>{t}</option>)}
          </select>
        </label>
      </Riquadro>
    </Finestra>
  )
}

/* ---------- Voto ---------- */

const VOTI_RAPIDI = ['4', '5', '5½', '6', '6½', '7', '7½', '8', '8½', '9', '10', 'NC']

function FinestraVoto({ classe, studente, prova, onChiudi }: {
  classe: Classe; studente: Studente; prova: Prova; onChiudi: () => void
}) {
  const { aggiorna } = useArchivio()
  const esistente = votoDi(classe, studente.id, prova.id)
  const [valore, setValore] = useState(esistente?.valore ?? '')
  const [nota, setNota] = useState(esistente?.nota ?? '')

  const primoNome = studente.nome.split(' ').slice(-1)[0]

  const salva = () =>
    aggiorna((d) => {
      const c = d.classi.find((x) => x.id === classe.id)
      if (!c) return
      const pulito = valore.trim()
      const notaPulita = nota.trim()
      const indice = c.voti.findIndex((v) => v.studenteId === studente.id && v.provaId === prova.id)

      if (!pulito && !notaPulita) {
        if (indice >= 0) c.voti.splice(indice, 1)
      } else if (indice >= 0) {
        c.voti[indice] = { ...c.voti[indice], valore: pulito, nota: notaPulita }
      } else {
        c.voti.push({ studenteId: studente.id, provaId: prova.id, valore: pulito, nota: notaPulita })
      }
      onChiudi()
    })

  return (
    <Finestra titolo={studente.nome} onChiudi={onChiudi} azione={{ testo: 'Salva', onClick: salva }}>
      <p className="piccolo tenue" style={{ margin: 0, textAlign: 'center' }}>
        {prova.titolo || giornoMese(prova.data)} · {dataBreve(prova.data)}
      </p>

      <Riquadro titolo="Voto" nota="Si può scrivere anche 7+, 6/7 o NC. Lasciare vuoto cancella il voto.">
        <div className="riga">
          <input
            className="piano"
            data-test="campo-voto"
            autoFocus
            style={{ fontSize: 26, fontWeight: 600, textAlign: 'center' }}
            value={valore}
            onChange={(e) => setValore(e.target.value)}
            onKeyDown={(e) => { if (e.key === 'Enter') salva() }}
          />
        </div>
        <div className="riga">
          <div className="griglia-voti" style={{ width: '100%' }}>
            {VOTI_RAPIDI.map((v) => (
              <button key={v} style={{ color: coloreVoto(numeroVoto(v)) }} onClick={() => setValore(v)}>{v}</button>
            ))}
          </div>
        </div>
      </Riquadro>

      <Riquadro titolo="Note" nota="Vale solo per questo voto: che cosa sapeva, dove ha sbagliato, che cosa riprendere.">
        <div className="campo">
          <textarea
            data-test="campo-nota-voto"
            placeholder={`Com'è andata questa prova per ${primoNome}…`}
            value={nota}
            onChange={(e) => setNota(e.target.value)}
          />
        </div>
      </Riquadro>
    </Finestra>
  )
}

/* ---------- Scheda dello studente ---------- */

function FinestraStudente({ classe, studente, onChiudi }: {
  classe: Classe; studente: Studente; onChiudi: () => void
}) {
  const { aggiorna } = useArchivio()

  const cambia = (parziale: Partial<Studente>) =>
    aggiorna((d) => {
      const s = d.classi.find((c) => c.id === classe.id)?.studenti.find((x) => x.id === studente.id)
      if (s) Object.assign(s, parziale)
    })

  const materie = haDueMaterie(classe) ? [false, true] : [false]

  return (
    <Finestra
      titolo={studente.nome}
      onChiudi={onChiudi}
      pericolo={{
        testo: 'Elimina studente',
        onClick: () => {
          if (!confirm(`Eliminare ${studente.nome}? Spariscono anche le sue valutazioni.`)) return
          aggiorna((d) => {
            const c = d.classi.find((x) => x.id === classe.id)
            if (!c) return
            c.studenti = c.studenti.filter((s) => s.id !== studente.id)
            c.voti = c.voti.filter((v) => v.studenteId !== studente.id)
          })
          onChiudi()
        },
      }}
    >
      <Riquadro titolo="Anagrafica">
        <label className="campo"><span>Cognome e nome</span>
          <input value={studente.nome} onChange={(e) => cambia({ nome: e.target.value })} /></label>
        <label className="campo"><span>Cellulare</span>
          <input value={studente.cellulare} onChange={(e) => cambia({ cellulare: e.target.value })} /></label>
        <label className="campo"><span>E-mail</span>
          <input value={studente.email} onChange={(e) => cambia({ email: e.target.value })} /></label>
      </Riquadro>

      <Riquadro titolo="Note">
        <div className="campo">
          <textarea placeholder="Osservazioni, BES, colloqui…" value={studente.note}
                    onChange={(e) => cambia({ note: e.target.value })} />
        </div>
      </Riquadro>

      {materie.map((secondaria) => {
        const prove = proveDi(classe, secondaria)
        const voti = prove
          .map((p) => ({ prova: p, voto: votoDi(classe, studente.id, p.id) }))
          .filter((x) => x.voto)
        if (!voti.length) return null
        const media = mediaStudente(classe, studente.id, secondaria)

        return (
          <Riquadro key={String(secondaria)} titolo={nomeMateria(classe, secondaria)}>
            {voti.map(({ prova, voto }) => (
              <div className="riga" key={prova.id}>
                <div>
                  <div>{prova.titolo || giornoMese(prova.data)}</div>
                  <div className="piccolo tenue">{dataBreve(prova.data)}</div>
                  {voto!.nota && <div className="piccolo tenue">{voto!.nota}</div>}
                </div>
                <div className="fine" style={{ color: coloreVoto(numeroVoto(voto!.valore)), fontWeight: 600 }}>
                  {voto!.valore}
                </div>
              </div>
            ))}
            {media !== null && (
              <div className="riga">
                <strong>Media</strong>
                <div className="fine monospaziato" style={{ color: coloreVoto(media), fontWeight: 600 }}>
                  {media.toFixed(2)}
                </div>
              </div>
            )}
          </Riquadro>
        )
      })}
    </Finestra>
  )
}

/* ---------- Importazione ---------- */

function FinestraImporta({ classe, onChiudi }: { classe: Classe; onChiudi: () => void }) {
  const { aggiorna } = useArchivio()
  const [testo, setTesto] = useState('')
  const [saltaDuplicati, setSaltaDuplicati] = useState(true)
  const [errore, setErrore] = useState('')
  const [inLettura, setInLettura] = useState(false)

  const voci = analizzaElenco(testo)
  const giaPresenti = new Set(classe.studenti.map((s) => s.nome.toLowerCase()))
  const daImportare = saltaDuplicati ? voci.filter((v) => !giaPresenti.has(v.nome.toLowerCase())) : voci

  const apriFile = async (file: File) => {
    setErrore('')
    setInLettura(true)
    try {
      setTesto(await testoDaFile(file))
    } catch (e) {
      setErrore(e instanceof Error ? e.message : 'Non riesco a leggere questo file.')
    } finally {
      setInLettura(false)
    }
  }

  return (
    <Finestra
      titolo="Importa elenco"
      onChiudi={onChiudi}
      azione={{
        testo: `Importa ${daImportare.length}`,
        disattivata: !daImportare.length,
        onClick: () => {
          aggiorna((d) => {
            const c = d.classi.find((x) => x.id === classe.id)
            if (!c) return
            let ordine = Math.max(0, ...c.studenti.map((s) => s.ordine)) + 1
            for (const voce of daImportare) {
              c.studenti.push({ id: nuovoId(), nome: voce.nome, cellulare: voce.cellulare, email: voce.email, note: '', ordine: ordine++ })
            }
          })
          onChiudi()
        },
      }}
    >
      <Riquadro
        titolo="Da un file"
        nota={`Si possono aprire: ${FORMATI.map((f) => f.estensioni.join(' ')).join(', ')}. Il contenuto finisce nel riquadro qui sotto, dove si può ancora correggere prima di importare.`}
      >
        <div className="riga">
          <input
            type="file"
            data-test="file-elenco"
            accept={ACCETTATI}
            onChange={(e) => { const f = e.target.files?.[0]; if (f) apriFile(f) }}
          />
          {inLettura && <span className="tenue piccolo">leggo…</span>}
        </div>
        {errore && (
          <div className="riga" style={{ color: 'var(--rosso)' }}>{errore}</div>
        )}
      </Riquadro>

      <Riquadro
        titolo="Oppure incolla l'elenco"
        nota="Un alunno per riga. Numerazione, intestazioni, punti e virgola in testa o in coda vengono tolti da sé; se la riga contiene anche cellulare ed e-mail finiscono nella scheda."
      >
        <div className="campo">
          <textarea
            data-test="campo-elenco"
            style={{ minHeight: 140 }}
            placeholder={'Alterio Andrea\nAnnunziata Fabio\nAsile Aurora…'}
            value={testo}
            onChange={(e) => setTesto(e.target.value)}
          />
        </div>
      </Riquadro>

      {voci.length > 0 && (
        <Riquadro titolo={`${voci.length} alunni riconosciuti`}>
          <label className="riga">
            <input type="checkbox" checked={saltaDuplicati} onChange={(e) => setSaltaDuplicati(e.target.checked)} />
            <span>Salta chi è già in elenco</span>
          </label>
          {voci.map((voce, i) => {
            const duplicato = giaPresenti.has(voce.nome.toLowerCase())
            return (
              <div className="riga" key={i}>
                <span className="numero lieve">{i + 1}</span>
                <div>
                  <div className={duplicato && saltaDuplicati ? 'tenue' : ''}>{voce.nome}</div>
                  {(voce.cellulare || voce.email) && (
                    <div className="piccolo tenue">{[voce.cellulare, voce.email].filter(Boolean).join(' · ')}</div>
                  )}
                </div>
                {duplicato && <div className="fine piccolo lieve">già in elenco</div>}
              </div>
            )
          })}
        </Riquadro>
      )}
    </Finestra>
  )
}

/* ---------- Riordino ---------- */

function FinestraRiordina({ classe, onChiudi }: { classe: Classe; onChiudi: () => void }) {
  const { aggiorna } = useArchivio()
  const studenti = studentiOrdinati(classe)

  const sposta = (indice: number, delta: number) => {
    const nuovo = indice + delta
    if (nuovo < 0 || nuovo >= studenti.length) return
    const ordinati = [...studenti]
    const [preso] = ordinati.splice(indice, 1)
    ordinati.splice(nuovo, 0, preso)
    aggiorna((d) => {
      const c = d.classi.find((x) => x.id === classe.id)
      if (!c) return
      ordinati.forEach((s, i) => {
        const trovato = c.studenti.find((x) => x.id === s.id)
        if (trovato) trovato.ordine = i
      })
    })
  }

  const alfabetico = () =>
    aggiorna((d) => {
      const c = d.classi.find((x) => x.id === classe.id)
      if (!c) return
      ;[...c.studenti]
        .sort((a, b) => a.nome.localeCompare(b.nome, 'it'))
        .forEach((s, i) => { const t = c.studenti.find((x) => x.id === s.id); if (t) t.ordine = i })
    })

  return (
    <Finestra titolo="Ordine dell'elenco" onChiudi={onChiudi}>
      <button className="bottone leggero" onClick={alfabetico}>Ordina alfabeticamente</button>
      <Riquadro>
        {studenti.map((studente, i) => (
          <div className="riga" key={studente.id}>
            <span className="numero lieve">{i + 1}</span>
            <span>{studente.nome}</span>
            <div className="fine">
              <button className="bottone vuoto minuto" onClick={() => sposta(i, -1)} disabled={i === 0} aria-label="Su">↑</button>
              <button className="bottone vuoto minuto" onClick={() => sposta(i, 1)} disabled={i === studenti.length - 1} aria-label="Giù">↓</button>
            </div>
          </div>
        ))}
      </Riquadro>
    </Finestra>
  )
}
