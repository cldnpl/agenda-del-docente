// Nei test non c'è il browser: il worker di pdf.js si prende dal disco.
import { createRequire } from 'node:module'
import { GlobalWorkerOptions } from 'pdfjs-dist'

const richiedi = createRequire(import.meta.url)
GlobalWorkerOptions.workerSrc = richiedi.resolve('pdfjs-dist/build/pdf.worker.min.mjs')
