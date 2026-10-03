// Il testo di un PDF, rimesso in righe come si vede sul foglio.
//
// Un PDF non contiene righe: contiene pezzetti di testo con le loro coordinate.
// Qui si rimettono insieme — stessa altezza = stessa riga, e un buco orizzontale
// largo vuol dire che si è passati alla colonna dopo.

type Pezzo = { testo: string; x: number; y: number; larghezza: number }

export async function righeDaPdf(dati: ArrayBuffer): Promise<string[]> {
  const pdfjs = await import('pdfjs-dist')

  // Il worker sta nel pacchetto: Vite lo impacchetta e ne dà l'indirizzo.
  // Fuori dal browser (nei test) l'indirizzo lo decide chi avvia la prova.
  if (!pdfjs.GlobalWorkerOptions.workerSrc) {
    const worker = await import('pdfjs-dist/build/pdf.worker.min.mjs?url')
    pdfjs.GlobalWorkerOptions.workerSrc = worker.default
  }

  const documento = await pdfjs.getDocument({ data: new Uint8Array(dati) }).promise
  const righe: string[] = []

  for (let numero = 1; numero <= documento.numPages; numero++) {
    const pagina = await documento.getPage(numero)
    const contenuto = await pagina.getTextContent()

    const pezzi: Pezzo[] = contenuto.items
      .filter((item): item is typeof item & { str: string; transform: number[]; width: number } =>
        'str' in item && typeof item.str === 'string')
      .filter((item) => item.str.trim().length > 0)
      .map((item) => ({
        testo: item.str,
        x: item.transform[4],
        y: item.transform[5],
        larghezza: item.width ?? 0,
      }))

    righe.push(...componiRighe(pezzi))
  }

  documento.cleanup()
  return righe
}

/// Raggruppa per altezza, ordina da sinistra a destra, separa le colonne con «;».
function componiRighe(pezzi: Pezzo[]): string[] {
  if (!pezzi.length) return []

  const tolleranza = 3            // punti: due pezzi a questa distanza stanno sulla stessa riga
  const ordinati = [...pezzi].sort((a, b) => b.y - a.y || a.x - b.x)

  const gruppi: Pezzo[][] = []
  for (const pezzo of ordinati) {
    const ultimo = gruppi[gruppi.length - 1]
    if (ultimo && Math.abs(ultimo[0].y - pezzo.y) <= tolleranza) ultimo.push(pezzo)
    else gruppi.push([pezzo])
  }

  return gruppi.map((gruppo) => {
    const riga = [...gruppo].sort((a, b) => a.x - b.x)
    let testo = ''
    let finePrecedente: number | null = null

    for (const pezzo of riga) {
      if (finePrecedente !== null) {
        const buco = pezzo.x - finePrecedente
        // Un buco ampio è il salto fra una colonna e l'altra.
        testo += buco > 12 ? ';' : buco > 1 ? ' ' : ''
      }
      testo += pezzo.testo
      finePrecedente = pezzo.x + pezzo.larghezza
    }
    return testo.replace(/\s+/g, ' ').trim()
  }).filter(Boolean)
}
