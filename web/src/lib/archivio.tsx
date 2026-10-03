// L'archivio: tiene i dati e li salva nel browser, come SwiftData fa sul telefono.

import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { type Dati, datiVuoti, MATERIA_CIVICA } from './model'
import { etichettaAnno } from './date'
import { datiDiProva } from './demo'

const CHIAVE = 'insegna.dati.v1'

function leggi(): Dati {
  // ?demo=1 riempie l'app di dati finti, per guardarla senza inserire niente.
  if (new URLSearchParams(location.search).has('demo')) return datiDiProva()

  try {
    const salvato = localStorage.getItem(CHIAVE)
    if (!salvato) return conAnnoCorrente(datiVuoti())
    const dati = { ...datiVuoti(), ...(JSON.parse(salvato) as Partial<Dati>) }
    return conAnnoCorrente(dati as Dati)
  } catch {
    return conAnnoCorrente(datiVuoti())
  }
}

function conAnnoCorrente(dati: Dati): Dati {
  if (!dati.profilo.annoScolastico) dati.profilo.annoScolastico = etichettaAnno()
  return dati
}

type Archivio = {
  dati: Dati
  aggiorna: (modifica: (dati: Dati) => void) => void
  sostituisci: (dati: Dati) => void
}

const Contesto = createContext<Archivio | null>(null)

export function FornitoreArchivio({ children }: { children: ReactNode }) {
  const [dati, setDati] = useState<Dati>(leggi)

  useEffect(() => {
    try {
      localStorage.setItem(CHIAVE, JSON.stringify(dati))
    } catch {
      // spazio finito o modalità privata: si continua senza salvare
    }
  }, [dati])

  // Due schede aperte restano allineate.
  useEffect(() => {
    const ascolta = (e: StorageEvent) => {
      if (e.key === CHIAVE && e.newValue) setDati(JSON.parse(e.newValue))
    }
    window.addEventListener('storage', ascolta)
    return () => window.removeEventListener('storage', ascolta)
  }, [])

  const aggiorna = useCallback((modifica: (dati: Dati) => void) => {
    setDati((precedente) => {
      const copia = structuredClone(precedente)
      modifica(copia)
      return copia
    })
  }, [])

  const valore = useMemo<Archivio>(() => ({ dati, aggiorna, sostituisci: setDati }), [dati, aggiorna])

  return <Contesto.Provider value={valore}>{children}</Contesto.Provider>
}

export function useArchivio(): Archivio {
  const archivio = useContext(Contesto)
  if (!archivio) throw new Error('useArchivio fuori dal fornitore')
  return archivio
}

export const materiaDuePredefinita = MATERIA_CIVICA
