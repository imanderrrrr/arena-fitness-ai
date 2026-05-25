// Extras: Progress, Calendar, History, Exercise Library, Adjust Routine,
// Upcoming workouts, Pierna y core (planned workout detail),
// Invitation accepted, Invite friends sheet, Profile sub-pages.

// ──────────────────────────── PROGRESS ────────────────────────────
function ProgressScreen({ onBack }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Progreso" sub="Tu avance · esta semana" back="Rutina" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <Card>
          <div className="eyebrow">Resumen semanal · semana 3</div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 16, marginTop: 14 }}>
            <ProgressRing value={80} max={100} size={96} stroke={10}>
              <div className="num" style={{ fontSize: 22, fontWeight: 700, letterSpacing: '-0.02em' }}>80%</div>
            </ProgressRing>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 17, fontWeight: 700, letterSpacing: '-0.01em', lineHeight: 1.2 }}>
                Vas mejor de lo que creés
              </div>
              <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 6, lineHeight: 1.4 }}>
                Completaste 4 de 5 entrenos y mantuviste tus calorías cerca del objetivo.
              </div>
            </div>
          </div>
        </Card>

        <SectionTitle>Tus números</SectionTitle>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 10 }}>
          <Card style={{ padding: 14 }}>
            <div className="eyebrow">Peso actual</div>
            <div className="num" style={{ fontSize: 24, fontWeight: 700, marginTop: 4, letterSpacing: '-0.02em' }}>78.4 kg</div>
            <div style={{ fontSize: 12, color: 'var(--c-success)', marginTop: 2, fontWeight: 600 }}>−1.2 kg este mes</div>
          </Card>
          <Card style={{ padding: 14 }}>
            <div className="eyebrow">Entrenos</div>
            <div className="num" style={{ fontSize: 24, fontWeight: 700, marginTop: 4, letterSpacing: '-0.02em' }}>4 / 5</div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>meta semanal</div>
          </Card>
          <Card style={{ padding: 14 }}>
            <div className="eyebrow">Racha</div>
            <div className="num" style={{ fontSize: 24, fontWeight: 700, marginTop: 4, letterSpacing: '-0.02em' }}>13 días</div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>seguís activo</div>
          </Card>
          <Card style={{ padding: 14 }}>
            <div className="eyebrow">Calorías</div>
            <div className="num" style={{ fontSize: 24, fontWeight: 700, marginTop: 4, letterSpacing: '-0.02em' }}>89%</div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>en objetivo</div>
          </Card>
        </div>

        <SectionTitle right={<span style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>7 días</span>}>
          Evolución
        </SectionTitle>
        <Card>
          {/* Inline chart */}
          <div style={{ position: 'relative', height: 140 }}>
            <svg viewBox="0 0 280 140" style={{ width: '100%', height: '100%' }}>
              {/* grid lines */}
              {[0,1,2,3].map(i => (
                <line key={i} x1="0" y1={20 + i*30} x2="280" y2={20 + i*30}
                  stroke="var(--c-border)" strokeDasharray="2 4" />
              ))}
              {/* area */}
              <path
                d="M10,70 L50,55 L90,62 L130,40 L170,48 L210,32 L250,40 L270,28 L270,140 L10,140 Z"
                fill="rgba(224,86,31,0.12)"
              />
              <path
                d="M10,70 L50,55 L90,62 L130,40 L170,48 L210,32 L250,40 L270,28"
                fill="none" stroke="var(--c-primary)" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round"
              />
              {/* points */}
              {[[10,70],[50,55],[90,62],[130,40],[170,48],[210,32],[250,40],[270,28]].map(([x,y], i) => (
                <circle key={i} cx={x} cy={y} r="3" fill="var(--c-primary)" />
              ))}
            </svg>
          </div>
          <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 4, fontSize: 11, color: 'var(--c-text-sec)' }}>
            {['Lun','Mar','Mié','Jue','Vie','Sáb','Dom'].map(d => <span key={d}>{d}</span>)}
          </div>
          <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 10 }}>
            Los cambios reales se ven mejor por tendencia, no por un solo día.
          </div>
        </Card>

        <SectionTitle>Tu semana · resumen</SectionTitle>
        <Card style={{ padding: '4px 14px' }}>
          <ListRow icon="dumbbell" title="Entrenamiento" sub="4 sesiones completadas" right={<span className="tag ok">Bien</span>} />
          <ListRow icon="fork"     title="Nutrición"     sub="5 días cerca del objetivo" right={<span className="tag" style={{ background: 'rgba(63,126,140,0.14)', color: 'var(--c-info)' }}>Estable</span>} />
          <ListRow icon="clock"    title="Descanso"      sub="Promedio 6 h 20 min" right={<span className="tag warn">Mejorable</span>} />
        </Card>

        <div style={{ marginTop: 16 }}>
          <CoachQuote tone="ocre">
            Esta semana vas bien. No busqués perfección: repetí lo que sí pudiste sostener.
          </CoachQuote>
        </div>

        <div style={{ marginTop: 16, display: 'flex', flexDirection: 'column', gap: 8 }}>
          <button className="btn tertiary">Registrar peso</button>
        </div>
      </div>
    </div>
  );
}

// ──────────────────────────── CALENDAR ────────────────────────────
function CalendarScreen({ onBack }) {
  const [picked, setPicked] = useState(12);
  // 31 days, days of week start Mon
  const days = Array.from({ length: 31 }, (_, i) => i + 1);
  // status map for sample
  const states = {
    1: 'done', 4: 'done', 5: 'rest', 6: 'done', 8: 'done',
    11: 'done', 12: 'pending', 13: 'planned', 15: 'planned', 17: 'rest',
    18: 'planned', 19: 'planned', 21: 'planned', 23: 'planned',
  };
  const dotColor = (s) => ({
    done: 'var(--c-primary)',
    pending: 'var(--c-primary-tint)',
    planned: 'transparent',
    rest: 'var(--c-info)',
  }[s] || 'transparent');

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Calendario" sub="Tu rutina · mayo 2026" back="Rutina" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <Card>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', marginBottom: 8 }}>
            <div style={{ fontSize: 17, fontWeight: 700 }}>Mayo 2026</div>
            <span className="tag primary"><Icon name="flame" size={11} /> 14 días</span>
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8, marginBottom: 14 }}>
            <Stat label="Planificados" value="16" />
            <Stat label="Completados" value="11" color="var(--c-primary-press)" />
            <Stat label="Pendientes" value="5" />
          </div>
          <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 11, color: 'var(--c-text-sec)', marginBottom: 4 }}>
            <span>Mes en curso</span>
            <span><strong style={{ color: 'var(--c-ink)' }}>69%</strong></span>
          </div>
          <div className="bar-track"><div className="bar-fill" style={{ width: '69%' }} /></div>

          {/* Calendar grid */}
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7, 1fr)', gap: 4, marginTop: 16 }}>
            {['L','M','M','J','V','S','D'].map((d, i) => (
              <div key={i} style={{ textAlign: 'center', fontSize: 10, fontWeight: 700, color: 'var(--c-text-faint)', padding: 4 }}>{d}</div>
            ))}
            {/* offset for May 2026: starts Fri (4) */}
            {Array.from({ length: 4 }).map((_, i) => <div key={`off${i}`} />)}
            {days.map(d => {
              const s = states[d];
              const isSel = picked === d;
              return (
                <button
                  key={d}
                  onClick={() => setPicked(d)}
                  className="press"
                  style={{
                    aspectRatio: '1', borderRadius: 10,
                    background: isSel ? 'var(--c-primary)' : (s === 'done' ? 'var(--c-primary-tint)' : 'transparent'),
                    color: isSel ? '#fff' : 'var(--c-ink)',
                    border: 0, position: 'relative',
                    fontSize: 13, fontWeight: 600,
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                  }}
                >
                  {d}
                  {s && !isSel && (
                    <div style={{
                      position: 'absolute', bottom: 4, left: '50%', transform: 'translateX(-50%)',
                      width: 4, height: 4, borderRadius: 999,
                      background: dotColor(s),
                    }} />
                  )}
                </button>
              );
            })}
          </div>

          <div style={{
            display: 'flex', gap: 14, marginTop: 14, paddingTop: 12,
            borderTop: '1px solid var(--c-border)', flexWrap: 'wrap',
            fontSize: 10, color: 'var(--c-text-sec)',
          }}>
            {[
              ['completado','var(--c-primary)'],
              ['pendiente','var(--c-primary-tint)'],
              ['descanso','var(--c-info)'],
            ].map(([l,c]) => (
              <span key={l} style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                <span style={{ width: 8, height: 8, borderRadius: 999, background: c }} /> {l}
              </span>
            ))}
          </div>
        </Card>

        <SectionTitle>Martes 12</SectionTitle>
        <Card>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
            <span className="tag primary">Pendiente</span>
            <span style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>Mayo · 2026</span>
          </div>
          <div style={{ fontSize: 17, fontWeight: 700, marginTop: 8, letterSpacing: '-0.01em' }}>Tren superior</div>
          <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 2 }}>
            8 ejercicios · 45 min · intensidad media
          </div>
          <div style={{ fontSize: 12, color: 'var(--c-primary-press)', marginTop: 10, fontWeight: 600 }}>
            <Icon name="flame" size={12} color="var(--c-primary-press)" /> Racha activa · día 14
          </div>
          <CoachQuote style={{ marginTop: 12 }}>
            Buen día para mantener ritmo sin pasarte.
          </CoachQuote>
          <button className="btn" style={{ marginTop: 12 }}>Ver rutina</button>
        </Card>
      </div>
    </div>
  );
}

// ──────────────────────────── HISTORY ────────────────────────────
function HistoryScreen({ onBack }) {
  const sessions = [
    { dia: 'MAR', n: '12', t: 'Tren superior', sub: 'Pecho · hombros · tríceps', tag: 'Completada', pts: 10, note: 'Mantuviste los pesos de la semana pasada.', m: 42, ex: '8/8' },
    { dia: 'LUN', n: '11', t: 'Pierna y core', sub: 'Cuádriceps · glúteos · abdomen', tag: 'Completada', pts: 12, note: 'Subiste peso en sentadilla goblet.', m: 50, ex: '7/7' },
    { dia: 'SÁB', n: '09', t: 'Cardio suave', sub: 'Recuperación · movilidad', tag: 'Completada', pts: 6, note: 'Buen día para mantener la racha sin sobrecargarte.', m: 25, ex: 'Ligera' },
    { dia: 'VIE', n: '08', t: 'Espalda y bíceps', sub: 'Espalda alta · bíceps', tag: 'Completada', pts: 10, note: 'Mejor control en las últimas series.', m: 45, ex: '8/8' },
    { dia: 'MIÉ', n: '06', t: 'Tren superior', sub: 'Pecho · hombros · tríceps', tag: 'Parcial', pts: 8, note: 'Saltaste un ejercicio, pero mantuviste la constancia.', m: 39, ex: '7/8' },
  ];
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Historial" sub="Tus rutinas completadas" back="Rutina" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <Card>
          <div className="eyebrow">Este mes</div>
          <div style={{ fontSize: 22, fontWeight: 700, marginTop: 4, letterSpacing: '-0.02em' }}>
            Llevás <span className="num">11</span> sesiones completadas
          </div>
          <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 6, lineHeight: 1.45 }}>
            Sumaste 340 puntos y mantuviste una racha de 14 días.
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 12, marginTop: 14 }}>
            <Stat label="Sesiones" value="11" />
            <Stat label="Entrenadas" value="8h 20m" />
            <Stat label="Puntos" value="340" color="var(--c-primary-press)" />
            <Stat label="Racha" value="14d" />
          </div>
          <div className="bar-track" style={{ marginTop: 12 }}>
            <div className="bar-fill" style={{ width: '69%' }} />
          </div>
          <div style={{ fontSize: 11, color: 'var(--c-text-sec)', marginTop: 6 }}>69% completado del mes</div>
        </Card>

        <div style={{ display: 'flex', gap: 8, overflowX: 'auto', margin: '16px -20px 12px', padding: '0 20px' }}>
          {['Todos','Esta semana','Este mes','Fuerza'].map((t, i) => (
            <button key={t} className={`chip ${i === 0 ? 'active' : 'outline'}`} style={{ flexShrink: 0 }}>{t}</button>
          ))}
        </div>

        <SectionTitle>Últimas sesiones</SectionTitle>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {sessions.map((s, i) => (
            <Card key={i} style={{ padding: 14 }}>
              <div style={{ display: 'flex', alignItems: 'flex-start', gap: 12 }}>
                <div style={{
                  width: 50, height: 50, borderRadius: 12,
                  background: 'var(--c-inset)',
                  display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center',
                }}>
                  <div style={{ fontSize: 9, fontWeight: 700, color: 'var(--c-text-sec)' }}>{s.dia}</div>
                  <div style={{ fontSize: 18, fontWeight: 700, lineHeight: 1, letterSpacing: '-0.02em' }}>{s.n}</div>
                </div>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
                    <div style={{ fontSize: 14, fontWeight: 700 }}>{s.t}</div>
                    <span className={`tag ${s.tag === 'Parcial' ? 'warn' : 'ok'}`} style={{ fontSize: 9 }}>{s.tag}</span>
                  </div>
                  <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{s.sub}</div>
                  <div style={{ display: 'flex', gap: 10, fontSize: 11, color: 'var(--c-text-sec)', marginTop: 6 }}>
                    <span className="num">{s.m} min</span>
                    <span>·</span>
                    <span className="num">{s.ex}</span>
                    <span>·</span>
                    <span style={{ color: 'var(--c-primary-press)' }} className="num">+{s.pts} pts</span>
                  </div>
                  <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 8, fontStyle: 'italic' }}>
                    “{s.note}”
                  </div>
                </div>
              </div>
            </Card>
          ))}
        </div>

        <SectionTitle>Logros recientes</SectionTitle>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {[
            { i: 'flame', t: 'Racha de 14 días', s: 'Tu racha más larga del mes.' },
            { i: 'trophy', t: '11 sesiones este mes', s: 'Vas por encima de tu promedio.' },
            { i: 'medal', t: 'Primer mes constante', s: 'Mantuviste el ritmo cuatro semanas seguidas.' },
          ].map(a => (
            <Card key={a.t} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14 }}>
              <div style={{
                width: 40, height: 40, borderRadius: 12,
                background: 'var(--c-primary-tint)',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
              }}>
                <Icon name={a.i} size={20} color="var(--c-primary-press)" />
              </div>
              <div>
                <div style={{ fontWeight: 700, fontSize: 14 }}>{a.t}</div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{a.s}</div>
              </div>
            </Card>
          ))}
        </div>
      </div>
    </div>
  );
}

// ──────────────────────────── EXERCISE LIBRARY ────────────────────────────
function LibraryScreen({ onBack, onDetail }) {
  const [q, setQ] = useState('');
  const exercises = [
    { name: 'Press de pecho con mancuernas', tags: 'Pecho · tríceps',  equip: 'Mancuernas', diff: 'Medio' },
    { name: 'Press inclinado',               tags: 'Pecho superior',   equip: 'Mancuernas', diff: 'Medio' },
    { name: 'Sentadilla goblet',             tags: 'Pierna · glúteos', equip: 'Mancuernas', diff: 'Medio' },
    { name: 'Peso muerto rumano',            tags: 'Glúteos · femorales', equip: 'Mancuernas', diff: 'Medio' },
    { name: 'Elevaciones laterales',         tags: 'Hombros',          equip: 'Mancuernas', diff: 'Fácil' },
    { name: 'Plancha',                       tags: 'Core',             equip: 'Peso corporal', diff: 'Fácil' },
  ];

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Biblioteca" sub="Buscá técnica, músculos y variantes." back="Rutina" onBack={onBack} />

      <div style={{ padding: '0 20px' }}>
        <div style={{ position: 'relative' }}>
          <div style={{ position: 'absolute', left: 14, top: '50%', transform: 'translateY(-50%)' }}>
            <Icon name="search" size={18} color="var(--c-text-faint)" />
          </div>
          <input
            className="input"
            value={q}
            onChange={e => setQ(e.target.value)}
            placeholder="press, sentadilla, hombro, mancuernas…"
            style={{ paddingLeft: 40 }}
          />
        </div>
        <div style={{ display: 'flex', gap: 8, overflowX: 'auto', margin: '14px -20px 0', padding: '0 20px' }}>
          {['Todos','Pecho','Espalda','Pierna','Hombros','Brazos'].map((t, i) => (
            <button key={t} className={`chip ${i === 0 ? 'active' : 'outline'}`} style={{ flexShrink: 0 }}>{t}</button>
          ))}
        </div>
        <div style={{ display: 'flex', gap: 8, overflowX: 'auto', margin: '8px -20px 0', padding: '0 20px' }}>
          {['Todos','Mancuernas','Máquina','Polea','Peso corporal','Barra'].map((t, i) => (
            <button key={t} className={`chip ${i === 0 ? 'active' : 'outline'}`} style={{ flexShrink: 0 }}>{t}</button>
          ))}
        </div>
      </div>

      <div className="scroll-y" style={{ flex: 1, padding: '16px 20px 24px' }}>
        <CoachQuote>Elegí ejercicios que puedas hacer con buena técnica. No todo lo difícil es mejor.</CoachQuote>

        <SectionTitle>Todos los ejercicios</SectionTitle>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
          {exercises.map(e => (
            <button
              key={e.name}
              onClick={() => onDetail({ name: e.name, tags: e.tags })}
              className="press"
              style={{
                textAlign: 'left', width: '100%',
                background: 'var(--c-surface)', border: '1px solid var(--c-border)',
                borderRadius: 14, padding: 12,
                display: 'flex', alignItems: 'center', gap: 12,
              }}
            >
              <div style={{
                width: 44, height: 44, borderRadius: 10,
                background: 'var(--c-inset)',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
              }}>
                <Icon name="dumbbell" size={20} color="var(--c-text-sec)" />
              </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ fontWeight: 700, fontSize: 14 }}>{e.name}</div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>{e.tags}</div>
                <div style={{ fontSize: 11, color: 'var(--c-text-faint)', marginTop: 2 }}>
                  {e.equip} · {e.diff}
                </div>
              </div>
              <Icon name="chevron-right" size={18} color="var(--c-text-faint)" />
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}

// ──────────────────────────── ADJUST ROUTINE ────────────────────────────
function AdjustRoutineScreen({ onSave, onBack }) {
  const [days, setDays] = useState(4);
  const [place, setPlace] = useState('Gimnasio');
  const [intensity, setIntensity] = useState('Media');
  const [duration, setDuration] = useState('45 min');
  const [focus, setFocus] = useState('Bajar grasa');
  const [equipment, setEquipment] = useState(['Mancuernas','Máquina','Banco','Peso corporal']);

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Ajustar rutina" sub="Cambiá tu plan sin empezar de cero." back="Rutina" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px', display: 'flex', flexDirection: 'column', gap: 20 }}>
        <Card>
          <div className="eyebrow">Tu plan actual</div>
          <div style={{ fontSize: 16, fontWeight: 700, marginTop: 6, letterSpacing: '-0.01em' }}>
            {days} días por semana · {place}
          </div>
          <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 4 }}>
            Tren superior, pierna, espalda y cardio suave. Promedio 45 min.
          </div>
        </Card>

        <CoachQuote>Ajustar la rutina no es retroceder. Es hacer que el plan siga encajando con tu vida.</CoachQuote>

        <div>
          <label className="label">Frecuencia · ¿cuántos días querés entrenar?</label>
          <div style={{ display: 'flex', gap: 8 }}>
            {[2,3,4,5,6].map(d => (
              <button
                key={d}
                className="press"
                onClick={() => setDays(d)}
                style={{
                  flex: 1, height: 48, borderRadius: 14,
                  background: days === d ? 'var(--c-primary)' : 'var(--c-surface)',
                  border: `1px solid ${days === d ? 'var(--c-primary)' : 'var(--c-border)'}`,
                  color: days === d ? '#fff' : 'var(--c-ink)',
                  fontSize: 16, fontWeight: 700,
                }}
              >{d}</button>
            ))}
          </div>
          <div style={{ fontSize: 11, color: 'var(--c-text-faint)', marginTop: 6 }}>
            Más días no siempre significa mejores resultados. Lo importante es sostenerlo.
          </div>
        </div>

        <div>
          <label className="label">Lugar de entrenamiento</label>
          <ChipGroup options={['Casa','Gimnasio','Ambos']} value={place} onChange={setPlace} outline />
        </div>

        <div>
          <label className="label">Equipo disponible</label>
          <ChipGroup
            options={['Mancuernas','Máquina','Polea','Barra','Banco','Peso corporal']}
            value={equipment}
            onChange={setEquipment}
            multi outline
          />
        </div>

        <div>
          <label className="label">Intensidad</label>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
            {[
              { v: 'Suave', s: 'Para volver al ritmo o semanas cargadas.' },
              { v: 'Media', s: 'Balance entre esfuerzo y constancia.' },
              { v: 'Alta', s: 'Más exigente, si ya venís con ritmo.' },
            ].map(opt => (
              <button
                key={opt.v}
                className="press"
                onClick={() => setIntensity(opt.v)}
                style={{
                  textAlign: 'left', padding: 12, borderRadius: 14,
                  background: intensity === opt.v ? 'var(--c-primary-tint)' : 'var(--c-surface)',
                  border: `1px solid ${intensity === opt.v ? 'var(--c-primary)' : 'var(--c-border)'}`,
                }}
              >
                <div style={{ fontWeight: 700, fontSize: 14 }}>{opt.v}</div>
                <div style={{ fontSize: 11, color: 'var(--c-text-sec)', marginTop: 4, lineHeight: 1.3 }}>{opt.s}</div>
              </button>
            ))}
          </div>
        </div>

        <div>
          <label className="label">Duración por sesión</label>
          <ChipGroup options={['25 min','35 min','45 min','60 min']} value={duration} onChange={setDuration} outline />
        </div>

        <div>
          <label className="label">Enfoque del plan</label>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
            {[
              { v: 'Bajar grasa', s: 'Volumen liviano, más densidad.' },
              { v: 'Ganar músculo', s: 'Más volumen y descansos controlados.' },
              { v: 'Mejorar resistencia', s: 'Más cardio y circuitos.' },
              { v: 'Volver al ritmo', s: 'Sesiones cortas para retomar.' },
              { v: 'Mantenerme', s: 'Sostener lo que ya estás haciendo.' },
            ].map(opt => {
              const active = focus === opt.v;
              return (
                <button
                  key={opt.v}
                  onClick={() => setFocus(opt.v)}
                  className="press"
                  style={{
                    textAlign: 'left', width: '100%',
                    background: active ? 'var(--c-primary-tint)' : 'var(--c-surface)',
                    border: `1px solid ${active ? 'var(--c-primary)' : 'var(--c-border)'}`,
                    borderRadius: 14, padding: '12px 14px',
                    display: 'flex', alignItems: 'flex-start', gap: 10,
                  }}
                >
                  <div style={{
                    width: 18, height: 18, borderRadius: 999, marginTop: 2,
                    border: `2px solid ${active ? 'var(--c-primary)' : 'var(--c-border)'}`,
                    background: active ? 'var(--c-primary)' : 'transparent',
                    display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0,
                  }}>
                    {active && <div style={{ width: 6, height: 6, borderRadius: 999, background: '#fff' }} />}
                  </div>
                  <div>
                    <div style={{ fontWeight: 700, fontSize: 14 }}>{opt.v}</div>
                    <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{opt.s}</div>
                  </div>
                </button>
              );
            })}
          </div>
        </div>

        <Card style={{ background: 'var(--c-ocre-tint)', border: '1px solid var(--c-ocre)' }}>
          <div className="eyebrow" style={{ color: 'var(--c-ocre)' }}>Así quedaría</div>
          <div style={{ fontSize: 14, fontWeight: 700, marginTop: 6 }}>Resumen de tus ajustes</div>
          <div style={{ fontSize: 13, color: 'var(--c-ink)', marginTop: 8, lineHeight: 1.6 }}>
            {days} días por semana · {duration} por sesión<br/>
            {place} · Intensidad {intensity}<br/>
            Enfoque: {focus}
          </div>
        </Card>
      </div>

      <ActionBar>
        <button className="btn" onClick={onSave}>Guardar ajustes</button>
        <button className="btn ghost" onClick={onBack}>Cancelar</button>
      </ActionBar>
    </div>
  );
}

// ──────────────────────────── UPCOMING ────────────────────────────
function UpcomingScreen({ onBack, onPick }) {
  const list = [
    { dia: 'MIÉ', n: '13', t: 'Pierna y core',  type: 'Fuerza',        sub: '7 ejercicios · 50 min', body: 'Cuádriceps · glúteos · abdomen' },
    { dia: 'VIE', n: '15', t: 'Espalda y bíceps', type: 'Fuerza',      sub: '8 ejercicios · 45 min', body: 'Espalda alta · bíceps' },
    { dia: 'DOM', n: '17', t: 'Cardio suave',    type: 'Recuperación', sub: '25 min',                body: 'Movilidad · respiración' },
    { dia: 'MAR', n: '19', t: 'Tren superior',   type: 'Fuerza',       sub: '8 ejercicios · 45 min', body: 'Pecho · hombros · tríceps' },
    { dia: 'JUE', n: '21', t: 'Pierna completa', type: 'Fuerza',       sub: '9 ejercicios · 55 min', body: 'Pierna · glúteos' },
    { dia: 'SÁB', n: '23', t: 'Caminata activa', type: 'Recuperación', sub: '30 min',                body: 'Actividad ligera' },
  ];

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Próximos entrenamientos" sub="Tu rutina planificada" back="Rutina" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <Card>
          <div className="eyebrow">Lo que viene · 14 días</div>
          <div style={{ fontSize: 17, fontWeight: 700, marginTop: 6, letterSpacing: '-0.01em' }}>
            Tenés 6 entrenamientos planificados
          </div>
          <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 4 }}>
            Revisalos, preparate o ajustá alguno antes de que llegue el día.
          </div>
        </Card>

        <div style={{ display: 'flex', gap: 8, overflowX: 'auto', margin: '14px -20px 12px', padding: '0 20px' }}>
          {['Todos · 6','Fuerza','Cardio','Recuperación'].map((t, i) => (
            <button key={t} className={`chip ${i === 0 ? 'active' : 'outline'}`} style={{ flexShrink: 0 }}>{t}</button>
          ))}
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {list.map((w, i) => (
            <Card key={i} onClick={() => onPick(w)} style={{ padding: 14, display: 'flex', alignItems: 'center', gap: 12 }}>
              <div style={{
                width: 56, height: 56, borderRadius: 14,
                background: 'var(--c-inset)',
                display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center',
              }}>
                <div style={{ fontSize: 10, fontWeight: 600, color: 'var(--c-text-sec)' }}>{w.dia}</div>
                <div style={{ fontSize: 20, fontWeight: 700, lineHeight: 1, letterSpacing: '-0.02em' }}>{w.n}</div>
              </div>
              <div style={{ flex: 1, minWidth: 0 }}>
                <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
                  <div style={{ fontWeight: 700, fontSize: 14 }}>{w.t}</div>
                  <span className={`tag ${w.type === 'Recuperación' ? 'warn' : 'primary'}`} style={{ fontSize: 9 }}>{w.type}</span>
                </div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{w.sub}</div>
                <div style={{ fontSize: 12, color: 'var(--c-text-faint)', marginTop: 2 }}>{w.body}</div>
              </div>
              <Icon name="chevron-right" size={18} color="var(--c-text-faint)" />
            </Card>
          ))}
        </div>

        <CoachQuote tone="ocre" style={{ marginTop: 18 }}>
          Revisar tu semana antes te ayuda a llegar con menos excusas y mejor preparado.
        </CoachQuote>
      </div>
    </div>
  );
}

// ──────────────────────────── INVITATION ACCEPTED ────────────────────────────
function InvitationAcceptedScreen({ onClose }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <div style={{
          margin: '20px -20px 0', padding: '40px 20px 32px',
          background: 'linear-gradient(180deg, var(--c-primary-tint), var(--c-bg))',
          textAlign: 'center',
        }}>
          <div style={{
            width: 64, height: 64, borderRadius: 999, margin: '0 auto',
            background: 'var(--c-primary)',
            display: 'flex', alignItems: 'center', justifyContent: 'center',
          }}>
            <Icon name="trophy" size={32} color="#fff" strokeWidth={2.2} />
          </div>
          <div className="eyebrow" style={{ marginTop: 16, color: 'var(--c-primary-press)' }}>Invitación aceptada</div>
          <h1 style={{ marginTop: 6, fontSize: 26, letterSpacing: '-0.02em' }}>¡Ya estás dentro!</h1>
          <div style={{ fontSize: 14, color: 'var(--c-text-sec)', marginTop: 6, maxWidth: 280, marginInline: 'auto', lineHeight: 1.45 }}>
            Ahora competís con <strong style={{ color: 'var(--c-ink)' }}>Ander</strong> por constancia, puntos y retos semanales.
          </div>
        </div>

        <SectionTitle>Qué vas a encontrar</SectionTitle>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
          {[
            { i: 'dumbbell', t: 'Puntos por entrenar' },
            { i: 'flame',    t: 'Racha semanal' },
            { i: 'flag',     t: 'Reto compartido' },
          ].map(b => (
            <Card key={b.t} style={{ padding: 12, textAlign: 'center' }}>
              <div style={{
                width: 36, height: 36, borderRadius: 12, margin: '0 auto',
                background: 'var(--c-primary-tint)',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
              }}>
                <Icon name={b.i} size={18} color="var(--c-primary-press)" />
              </div>
              <div style={{ fontSize: 11, fontWeight: 700, marginTop: 8, lineHeight: 1.3 }}>{b.t}</div>
            </Card>
          ))}
        </div>

        <SectionTitle>Ya son 2 en esta liga · semana 1</SectionTitle>
        <Card style={{ padding: '4px 14px' }}>
          <div className="row">
            <Avatar letter="A" color="var(--c-info)" />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 14, fontWeight: 700 }}>Ander</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>Anfitrión</div>
            </div>
            <span className="tag">Host</span>
          </div>
          <div className="row">
            <Avatar letter="V" color="var(--c-primary)" />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 14, fontWeight: 700 }}>Vos</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>Te acabás de unir</div>
            </div>
            <span className="tag primary">VOS</span>
          </div>
        </Card>

        <CoachQuote style={{ marginTop: 16 }}>
          Competir con amigos ayuda más de lo que parece. Tener una razón extra para aparecer.
        </CoachQuote>
      </div>

      <ActionBar>
        <button className="btn" onClick={onClose}>Ver mi liga</button>
        <button className="btn ghost" onClick={onClose}>Ir al inicio</button>
      </ActionBar>
    </div>
  );
}

// ──────────────────────────── INVITE SHEET ────────────────────────────
function InviteSheet({ onClose }) {
  return (
    <div style={{ padding: '0 20px 24px' }}>
      <PageHeader title="Invitá amigos a tu liga" sub="Compartí tu código o dejá que escaneen el QR para unirse." />

      <Card style={{ textAlign: 'center', padding: '22px 20px' }}>
        <div className="eyebrow" style={{ marginBottom: 10 }}>Escaneá para unirte</div>
        <div style={{ display: 'flex', justifyContent: 'center', marginBottom: 14 }}>
          <FakeQR />
        </div>
        <div className="eyebrow" style={{ marginBottom: 4 }}>Código de liga</div>
        <div className="num" style={{ fontSize: 28, fontWeight: 800, letterSpacing: '0.06em' }}>FIT-8K2L</div>
        <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 6 }}>
          Tus amigos entran directo a competir con vos.
        </div>
      </Card>

      <SectionTitle>Al unirse a tu liga</SectionTitle>
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 8 }}>
        {[
          { i: 'dumbbell', t: 'Puntos' },
          { i: 'flame',    t: 'Racha' },
          { i: 'flag',     t: 'Reto sem.' },
        ].map(b => (
          <Card key={b.t} style={{ padding: 12, textAlign: 'center' }}>
            <div style={{
              width: 36, height: 36, borderRadius: 12, margin: '0 auto',
              background: 'var(--c-primary-tint)',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Icon name={b.i} size={18} color="var(--c-primary-press)" />
            </div>
            <div style={{ fontSize: 11, fontWeight: 700, marginTop: 8 }}>{b.t}</div>
          </Card>
        ))}
      </div>

      <div style={{ marginTop: 18, display: 'flex', flexDirection: 'column', gap: 8 }}>
        <button className="btn">
          <Icon name="share" size={16} color="#fff" /> Compartir invitación
        </button>
        <button className="btn tertiary">Copiar código</button>
        <button className="btn ghost" onClick={onClose}>Cerrar</button>
      </div>
    </div>
  );
}

// ──────────────────────────── PROFILE SUB ────────────────────────────
function ProfileSubScreen({ kind, data, setData, onSave, onBack }) {
  if (kind === 'sobre_vos') {
    return (
      <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
        <PageHeader title="Sobre vos" sub="Actualizá los datos que usamos para ajustar tu plan." back="Perfil" onBack={onBack} />
        <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px', display: 'flex', flexDirection: 'column', gap: 16 }}>
          <div>
            <label className="label">Sexo</label>
            <PillToggle options={['Hombre','Mujer']} value={data.sex} onChange={v => setData({ ...data, sex: v })} />
          </div>
          <div>
            <label className="label">Edad</label>
            <NumberField value={data.age} onChange={v => setData({ ...data, age: v })} />
          </div>
          <div>
            <label className="label">Peso</label>
            <NumberField value={data.weight} onChange={v => setData({ ...data, weight: v })} unit="kg" />
          </div>
          <div>
            <label className="label">Altura</label>
            <NumberField value={data.height} onChange={v => setData({ ...data, height: v })} unit="cm" />
          </div>
          <Card style={{ background: 'var(--c-ocre-tint)', border: '1px solid var(--c-border)' }}>
            <div className="eyebrow" style={{ color: 'var(--c-ocre)' }}>Tu plan se ajusta con estos datos</div>
            <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 6, lineHeight: 1.45 }}>
              Guardá los cambios para actualizar recomendaciones de calorías, intensidad y progreso.
            </div>
          </Card>
        </div>
        <ActionBar>
          <button className="btn" onClick={onSave}>Guardar cambios</button>
          <button className="btn ghost" onClick={onBack}>Cancelar</button>
        </ActionBar>
      </div>
    );
  }
  if (kind === 'cuidado') {
    return (
      <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
        <PageHeader title="Cuidado personal" sub="Contanos qué debemos considerar para cuidar mejor tu plan." back="Perfil" onBack={onBack} />
        <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px', display: 'flex', flexDirection: 'column', gap: 18 }}>
          <div>
            <label className="label">Molestias o lesiones</label>
            <ChipGroup
              options={['Rodilla','Espalda baja','Hombro','Muñeca','Tobillo','Ninguna','Otros']}
              value={data.injuries} onChange={v => setData({ ...data, injuries: v })} multi outline
            />
          </div>
          <div>
            <label className="label">Datos importantes</label>
            <ChipGroup
              options={['Problema cardíaco','Hipertensión','Diabetes','Embarazo','Cirugía reciente','Otros']}
              value={data.health} onChange={v => setData({ ...data, health: v })} multi outline
            />
          </div>
          <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>
            Estos datos no se muestran en la Liga ni se comparten con tus amigos.
          </div>
          <CoachQuote>Cuidarte también es parte del progreso. No todo lo difícil es mejor.</CoachQuote>
        </div>
        <ActionBar>
          <button className="btn" onClick={onSave}>Guardar cambios</button>
          <button className="btn ghost" onClick={onBack}>Cancelar</button>
        </ActionBar>
      </div>
    );
  }
  if (kind === 'alimentacion') {
    return (
      <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
        <PageHeader title="Alimentación" sub="Actualizá restricciones, alergias o detalles que tu coach debe saber." back="Perfil" onBack={onBack} />
        <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px', display: 'flex', flexDirection: 'column', gap: 18 }}>
          <div>
            <label className="label">Nota para tu coach</label>
            <textarea
              className="textarea"
              value={data.notes || ''}
              onChange={e => setData({ ...data, notes: e.target.value })}
              placeholder="Ej: prefiero evitar lácteos por la noche, me cae pesado cierto alimento..."
            />
          </div>
          <div>
            <label className="label">Alergias o restricciones</label>
            <ChipGroup
              options={['Lactosa','Gluten','Frutos secos','Mariscos','Vegetariano','Vegano','Ninguna','Otros']}
              value={data.allergies} onChange={v => setData({ ...data, allergies: v })} multi outline
            />
          </div>
        </div>
        <ActionBar>
          <button className="btn" onClick={onSave}>Guardar cambios</button>
          <button className="btn ghost" onClick={onBack}>Cancelar</button>
        </ActionBar>
      </div>
    );
  }
  // entrenamiento
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Entrenamiento y coach" sub="Actualizá cómo entrenás y cómo querés que te acompañemos." back="Perfil" onBack={onBack} />
      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px', display: 'flex', flexDirection: 'column', gap: 18 }}>
        <div>
          <label className="label">Tu objetivo principal</label>
          <ChipGroup
            options={['Bajar grasa','Ganar músculo','Mantenerme','Mejorar resistencia','Volver al ejercicio','Otros']}
            value={data.goal} onChange={v => setData({ ...data, goal: v })} outline
          />
        </div>
        <div>
          <label className="label">¿Dónde vas a entrenar?</label>
          <ChipGroup options={['Casa','Gimnasio','Ambos']} value={data.place} onChange={v => setData({ ...data, place: v })} outline />
        </div>
        <div>
          <label className="label">Días por semana</label>
          <div style={{ display: 'flex', gap: 8 }}>
            {[2,3,4,5,6].map(d => (
              <button
                key={d} className="press" onClick={() => setData({ ...data, days: d })}
                style={{
                  flex: 1, height: 48, borderRadius: 14,
                  background: data.days === d ? 'var(--c-primary)' : 'var(--c-surface)',
                  border: `1px solid ${data.days === d ? 'var(--c-primary)' : 'var(--c-border)'}`,
                  color: data.days === d ? '#fff' : 'var(--c-ink)',
                  fontSize: 16, fontWeight: 700,
                }}
              >{d}</button>
            ))}
          </div>
        </div>
        <div>
          <label className="label">¿Cómo querés que te motive?</label>
          <ChipGroup
            options={['Directo y exigente','Amigable y tranquilo','Con humor','Como entrenador serio']}
            value={data.coach} onChange={v => setData({ ...data, coach: v })} outline
          />
        </div>
        <CoachQuote>Tu plan no tiene que ser perfecto. Tiene que encajar con tu semana.</CoachQuote>
      </div>
      <ActionBar>
        <button className="btn" onClick={onSave}>Guardar cambios</button>
        <button className="btn ghost" onClick={onBack}>Cancelar</button>
      </ActionBar>
    </div>
  );
}

Object.assign(window, {
  ProgressScreen, CalendarScreen, HistoryScreen, LibraryScreen,
  AdjustRoutineScreen, UpcomingScreen, InvitationAcceptedScreen,
  InviteSheet, ProfileSubScreen,
});
