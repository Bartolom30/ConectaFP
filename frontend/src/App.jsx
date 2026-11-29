import DashboardContainer from './containers/DashboardContainer.jsx';

export default function App() {
  return (
    <div className="layout">
      <header className="header">
        <h1>ConectaFP</h1>
        <p>Prueba de Concepto · Frontend → Backend → Base de Datos</p>
      </header>
      <main>
        <DashboardContainer />
      </main>
      <footer className="footer">React + Vite · Spring Boot 3 · PostgreSQL 15 · Docker Compose</footer>
    </div>
  );
}
