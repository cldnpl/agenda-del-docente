// Un lettore di zip ridotto all'osso: .xlsx e .docx sono zip pieni di XML.
// Decomprime con DecompressionStream('deflate-raw'), senza librerie esterne.

type Voce = { nome: string; inizioDati: number; compresso: number; metodo: number }

export async function leggiZip(dati: ArrayBuffer): Promise<Map<string, string>> {
  const bytes = new Uint8Array(dati)
  const vista = new DataView(dati)
  const voci = elencaVoci(bytes, vista)

  const file = new Map<string, string>()
  for (const voce of voci) {
    const grezzo = bytes.subarray(voce.inizioDati, voce.inizioDati + voce.compresso)
    const contenuto = voce.metodo === 0 ? grezzo : await sgonfia(grezzo)
    file.set(voce.nome, new TextDecoder().decode(contenuto))
  }
  return file
}

/// Scorre la «central directory» in fondo al file, dove stanno i nomi.
function elencaVoci(bytes: Uint8Array, vista: DataView): Voce[] {
  const fine = trovaFineDirectory(bytes, vista)
  if (fine < 0) throw new Error('Non sembra un file zip valido.')

  const quante = vista.getUint16(fine + 10, true)
  let posizione = vista.getUint32(fine + 16, true)
  const voci: Voce[] = []

  for (let i = 0; i < quante; i++) {
    if (vista.getUint32(posizione, true) !== 0x02014b50) break
    const metodo = vista.getUint16(posizione + 10, true)
    const compresso = vista.getUint32(posizione + 20, true)
    const lunghezzaNome = vista.getUint16(posizione + 28, true)
    const lunghezzaExtra = vista.getUint16(posizione + 30, true)
    const lunghezzaCommento = vista.getUint16(posizione + 32, true)
    const inizioIntestazione = vista.getUint32(posizione + 42, true)
    const nome = new TextDecoder().decode(bytes.subarray(posizione + 46, posizione + 46 + lunghezzaNome))

    // L'intestazione locale dice quanto spazio occupano nome ed extra lì.
    const nomeLocale = vista.getUint16(inizioIntestazione + 26, true)
    const extraLocale = vista.getUint16(inizioIntestazione + 28, true)
    voci.push({
      nome,
      metodo,
      compresso,
      inizioDati: inizioIntestazione + 30 + nomeLocale + extraLocale,
    })

    posizione += 46 + lunghezzaNome + lunghezzaExtra + lunghezzaCommento
  }
  return voci
}

function trovaFineDirectory(bytes: Uint8Array, vista: DataView): number {
  for (let i = bytes.length - 22; i >= 0 && i > bytes.length - 65558; i--) {
    if (vista.getUint32(i, true) === 0x06054b50) return i
  }
  return -1
}

async function sgonfia(dati: Uint8Array): Promise<Uint8Array> {
  const copia = new Uint8Array(dati)       // una vista sola, così TypeScript è contento
  const flusso = new Blob([copia.buffer as ArrayBuffer])
    .stream()
    .pipeThrough(new DecompressionStream('deflate-raw'))
  return new Uint8Array(await new Response(flusso).arrayBuffer())
}
