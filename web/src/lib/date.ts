// Date all'italiana, con la settimana che comincia di lunedì.

const IT = 'it-IT'

export const GIORNI_SCUOLA = ['Lunedì', 'Martedì', 'Mercoledì', 'Giovedì', 'Venerdì', 'Sabato']
export const SIGLE_GIORNI = ['LUN', 'MAR', 'MER', 'GIO', 'VEN', 'SAB']
export const ORE_SCUOLA = [1, 2, 3, 4, 5, 6, 7, 8, 9]

export const inizioGiorno = (d: Date) => new Date(d.getFullYear(), d.getMonth(), d.getDate())

export function inizioSettimana(d: Date): Date {
  const giorno = inizioGiorno(d)
  const differenza = (giorno.getDay() + 6) % 7   // lunedì = 0
  giorno.setDate(giorno.getDate() - differenza)
  return giorno
}

export function giorniSettimana(inizio: Date): Date[] {
  return Array.from({ length: 7 }, (_, i) => {
    const d = new Date(inizio)
    d.setDate(d.getDate() + i)
    return d
  })
}

export function numeroSettimana(d: Date): number {
  const data = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
  const giorno = (data.getUTCDay() + 6) % 7
  data.setUTCDate(data.getUTCDate() - giorno + 3)
  const primoGiovedi = new Date(Date.UTC(data.getUTCFullYear(), 0, 4))
  const scarto = (primoGiovedi.getUTCDay() + 6) % 7
  primoGiovedi.setUTCDate(primoGiovedi.getUTCDate() - scarto + 3)
  return 1 + Math.round((data.getTime() - primoGiovedi.getTime()) / (7 * 86400000))
}

export const iso = (d: Date) => inizioGiorno(d).toISOString()
export const stessoGiorno = (a: Date | string, b: Date | string) =>
  inizioGiorno(new Date(a)).getTime() === inizioGiorno(new Date(b)).getTime()

export const formatta = (d: Date | string, opzioni: Intl.DateTimeFormatOptions) =>
  new Intl.DateTimeFormat(IT, opzioni).format(new Date(d))

export const giornoMese = (d: Date | string) => formatta(d, { day: 'numeric', month: 'short' })
export const giornoEsteso = (d: Date | string) => formatta(d, { weekday: 'long', day: 'numeric' })
export const dataBreve = (d: Date | string) => formatta(d, { day: 'numeric', month: 'short', year: 'numeric' })
export const soloMese = (d: Date | string) => formatta(d, { month: 'long' })
export const soloOra = (d: Date | string) => formatta(d, { hour: '2-digit', minute: '2-digit' })
export const soloGiorno = (d: Date | string) => formatta(d, { day: 'numeric' })

export const oggi = (d: Date | string) => stessoGiorno(d, new Date())

/// L'anno scolastico comincia a settembre.
export function annoScolastico(riferimento = new Date()): { inizio: number; fine: number } {
  const anno = riferimento.getFullYear()
  return riferimento.getMonth() >= 8 ? { inizio: anno, fine: anno + 1 } : { inizio: anno - 1, fine: anno }
}

export function etichettaAnno(riferimento = new Date()): string {
  const a = annoScolastico(riferimento)
  return `${a.inizio}/${a.fine}`
}

/// I dodici mesi da luglio a giugno, come sull'agenda di carta.
export function mesiAnnoScolastico(riferimento = new Date()): Date[] {
  const a = annoScolastico(riferimento)
  return Array.from({ length: 12 }, (_, i) => {
    const mese = 6 + i                       // 6 = luglio
    return new Date(mese <= 11 ? a.inizio : a.fine, mese % 12, 1)
  })
}

export const stessoMese = (a: Date | string, b: Date | string) => {
  const x = new Date(a), y = new Date(b)
  return x.getFullYear() === y.getFullYear() && x.getMonth() === y.getMonth()
}

/// Per gli <input type="datetime-local"> e type="date".
export const perInput = (d: Date | string, conOra = false) => {
  const data = new Date(d)
  const p = (n: number) => String(n).padStart(2, '0')
  const giorno = `${data.getFullYear()}-${p(data.getMonth() + 1)}-${p(data.getDate())}`
  return conOra ? `${giorno}T${p(data.getHours())}:${p(data.getMinutes())}` : giorno
}
