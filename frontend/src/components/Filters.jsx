const CICLOS = ['', 'DAW', 'DAM', 'ASIR', 'SMR'];

export default function Filters({ value, onChange }) {
  return (
    <div className="filters">
      <label>
        Localidad
        <input
          value={value.localidad}
          placeholder="p. ej. Sevilla"
          onChange={(e) => onChange({ ...value, localidad: e.target.value })}
        />
      </label>
      <label>
        Ciclo
        <select value={value.ciclo} onChange={(e) => onChange({ ...value, ciclo: e.target.value })}>
          {CICLOS.map((c) => (
            <option key={c} value={c}>{c || 'Todos'}</option>
          ))}
        </select>
      </label>
    </div>
  );
}
