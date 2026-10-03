import React from 'react'
import ReactDOM from 'react-dom/client'
import { HashRouter } from 'react-router-dom'
import App from './App'
import { FornitoreArchivio } from './lib/archivio'
import './styles.css'

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <FornitoreArchivio>
      <HashRouter>
        <App />
      </HashRouter>
    </FornitoreArchivio>
  </React.StrictMode>,
)
