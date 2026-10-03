import { NavLink, Navigate, Route, Routes } from 'react-router-dom'
import Agenda from './pages/Agenda'
import Classi from './pages/Classi'
import ClasseDetail from './pages/ClasseDetail'
import Orario from './pages/Orario'
import Riunioni from './pages/Riunioni'
import Profilo from './pages/Profilo'

const SEZIONI = [
  { a: '/agenda', glifo: '🗓', nome: 'Agenda' },
  { a: '/classi', glifo: '👥', nome: 'Classi' },
  { a: '/orario', glifo: '⏱', nome: 'Orario' },
  { a: '/riunioni', glifo: '🏛', nome: 'Riunioni' },
  { a: '/profilo', glifo: '👤', nome: 'Profilo' },
]

export default function App() {
  return (
    <div className="impalcatura">
      <nav className="laterale">
        <div className="marchio">
          <img src="/icona.png" alt="" />
          <span>inSegna</span>
        </div>
        {SEZIONI.map((s) => (
          <NavLink key={s.a} to={s.a} className={({ isActive }) => 'voce-menu' + (isActive ? ' attiva' : '')}>
            <span className="glifo" aria-hidden>{s.glifo}</span>
            <span>{s.nome}</span>
          </NavLink>
        ))}
      </nav>

      <main className="contenuto">
        <Routes>
          <Route path="/" element={<Navigate to="/agenda" replace />} />
          <Route path="/agenda" element={<Agenda />} />
          <Route path="/classi" element={<Classi />} />
          <Route path="/classi/:id" element={<ClasseDetail />} />
          <Route path="/orario" element={<Orario />} />
          <Route path="/riunioni" element={<Riunioni />} />
          <Route path="/profilo" element={<Profilo />} />
          <Route path="*" element={<Navigate to="/agenda" replace />} />
        </Routes>
      </main>
    </div>
  )
}
