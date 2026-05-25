// Main bottom-tab screens: Inicio, Rutina, Nutrición, Liga, Perfil.

// ────────────────────────────── INICIO ──────────────────────────────
function InicioScreen({ data, onStartWorkout, onTab, hasRivals = false, onInvite }) {
  return (
    <div className="scroll-y" style={{ height: '100%', paddingTop: 54, paddingBottom: 110 }}>
      <PageHeader
        eyebrow="Buen día"
        title={
          <span style={{ display: 'inline-flex', alignItems: 'baseline', gap: 8 }}>
            {data.nickname || 'Ander'}
            <span style={{ fontSize: 13, fontWeight: 500, color: 'var(--c-text-sec)' }}>12 ºC</span>
          </span>
        }
        right={
          <button className="press" style={{
            width: 40, height: 40, borderRadius: 14, border: '1px solid var(--c-border)',
            background: 'var(--c-surface)', display: 'flex', alignItems: 'center', justifyContent: 'center',
          }}>
            <Icon name="bell" size={20} />
          </button>
        }
      />

      <div style={{ padding: '0 20px 8px' }}>
        <div style={{
          background: 'var(--c-surface)', border: '1px solid var(--c-border)',
          borderRadius: 16, padding: '12px 14px', display: 'flex', alignItems: 'flex-start', gap: 10,
        }}>
          <Icon name="sparkle" size={18} color="var(--c-primary-press)" />
          <div style={{ fontSize: 13, color: 'var(--c-ink)', lineHeight: 1.4 }}>
            Dormiste 5&nbsp;h. Bajé la intensidad de hoy un <strong>15%</strong> — sin culpa.
          </div>
        </div>
      </div>

      {/* Today workout */}
      <div style={{ padding: '14px 20px 0' }}>
        <Card dark style={{ position: 'relative', overflow: 'hidden' }}>
          <div style={{
            position: 'absolute', right: -60, top: -60,
            width: 200, height: 200, borderRadius: 999,
            background: 'radial-gradient(circle, rgba(224,86,31,0.45), transparent 70%)',
            filter: 'blur(8px)',
          }} />
          <div style={{ position: 'relative' }}>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <div style={{ fontSize: 11, fontWeight: 700, letterSpacing: '0.18em', color: '#e0b18d' }}>HOY · MARTES</div>
              <div style={{ fontSize: 12, color: '#a39b8b' }}>Día 3 de 5</div>
            </div>
            <h2 style={{ fontSize: 26, margin: '10px 0 4px', letterSpacing: '-0.02em' }}>Tren superior</h2>
            <div style={{ fontSize: 13, color: '#a39b8b' }}>
              <span>8 ejercicios</span><span style={{ margin: '0 8px', opacity: 0.4 }}>·</span><span>45 min</span>
            </div>
            <div style={{ marginTop: 18, display: 'flex', flexDirection: 'column', gap: 8 }}>
              <button className="btn" onClick={onStartWorkout}>
                <Icon name="play" size={16} color="#fff" />
                Empezar entrenamiento
              </button>
              <button
                className="btn"
                style={{ background: 'rgba(251,249,245,0.08)', color: '#FBF9F5', border: '1px solid rgba(251,249,245,0.12)' }}
                onClick={() => onTab('rutina')}
              >
                Ver o cambiar ejercicios
              </button>
            </div>
          </div>
        </Card>
      </div>

      {/* Week stats */}
      <SectionTitle>Tu semana</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div>
              <div style={{ fontSize: 30, fontWeight: 700, letterSpacing: '-0.02em' }} className="num">340 <span style={{ fontSize: 14, fontWeight: 500, color: 'var(--c-text-sec)' }}>puntos</span></div>
              <div style={{ fontSize: 12, color: 'var(--c-success)', marginTop: 2, fontWeight: 600 }}>+25 hoy</div>
            </div>
            <div style={{ textAlign: 'right' }}>
              <div className="eyebrow">Meta semanal</div>
              <div style={{ fontSize: 15, fontWeight: 700, marginTop: 2 }}>4 de 5 entrenos</div>
            </div>
          </div>
          <div className="bar-track" style={{ marginTop: 14 }}>
            <div className="bar-fill" style={{ width: '80%' }} />
          </div>
          <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 12 }}>
            {['L','M','M','J','V','S','D'].map((d, i) => (
              <div key={i} style={{ textAlign: 'center', flex: 1 }}>
                <div style={{ fontSize: 10, color: 'var(--c-text-faint)', marginBottom: 6 }}>{d}</div>
                <div style={{
                  width: 22, height: 22, borderRadius: 999, margin: '0 auto',
                  background: i < 4 ? 'var(--c-primary)' : (i === 4 ? 'var(--c-primary-tint)' : 'var(--c-inset)'),
                  border: i === 4 ? '2px solid var(--c-primary)' : 'none',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                }}>
                  {i < 4 && <Icon name="check" size={12} color="#fff" strokeWidth={3} />}
                </div>
              </div>
            ))}
          </div>
        </Card>
      </div>

      {/* Rivals */}
      <SectionTitle>Tu liga</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        {hasRivals ? (
          <Card>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10 }}>
                <Avatar letter="S" color="var(--c-info)" />
                <div>
                  <div style={{ fontSize: 14, fontWeight: 700 }}>Sofi va 1ª</div>
                  <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>A 18 pts de vos · racha 14d</div>
                </div>
              </div>
              <div className="tag primary">2º</div>
            </div>
            <div style={{ marginTop: 14, fontSize: 13, color: 'var(--c-text-sec)' }}>
              Sumá hoy para acortar la distancia. Sin matarte.
            </div>
            <button className="btn sm tertiary" style={{ marginTop: 12, width: 'auto' }} onClick={() => onTab('liga')}>
              Ver la liga
            </button>
          </Card>
        ) : (
          <Card>
            <div style={{ fontSize: 16, fontWeight: 700 }}>Aún no tienes rivales</div>
            <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 4, lineHeight: 1.45 }}>
              Compite con tus amigos y peleen por el primer puesto de la liga.
            </div>
            <button className="btn sm" style={{ marginTop: 14, width: 'auto', padding: '0 16px' }} onClick={onInvite}>
              <Icon name="plus" size={16} color="#fff" />
              Invitar amigos
            </button>
          </Card>
        )}
      </div>

      <div style={{ height: 20 }} />
    </div>
  );
}

// ────────────────────────────── RUTINA ──────────────────────────────
function RutinaScreen({ onStartWorkout, onViewExercises, onCalendar, onLibrary, onHistory, onAdjust }) {
  return (
    <div className="scroll-y" style={{ height: '100%', paddingTop: 54, paddingBottom: 110 }}>
      <PageHeader title="Rutina" sub="Tu entrenamiento · martes" />

      {/* Today big card */}
      <div style={{ padding: '0 20px' }}>
        <Card dark style={{ position: 'relative', overflow: 'hidden' }}>
          <div style={{
            position: 'absolute', right: -80, bottom: -60,
            width: 200, height: 200, borderRadius: 999,
            background: 'radial-gradient(circle, rgba(224,86,31,0.45), transparent 70%)',
            filter: 'blur(10px)',
          }} />
          <div style={{ position: 'relative' }}>
            <div style={{ fontSize: 11, fontWeight: 700, letterSpacing: '0.18em', color: '#e0b18d' }}>
              HOY · DÍA 3 DE 5
            </div>
            <h2 style={{ fontSize: 26, margin: '10px 0 4px', letterSpacing: '-0.02em' }}>Tren superior</h2>
            <div style={{ fontSize: 13, color: '#a39b8b' }}>
              Pecho · hombros · tríceps
            </div>
            <div style={{ display: 'flex', gap: 6, marginTop: 14, flexWrap: 'wrap' }}>
              <span className="tag carbon" style={{ background: 'rgba(251,249,245,0.1)', color: '#FBF9F5' }}>8 ejercicios</span>
              <span className="tag carbon" style={{ background: 'rgba(251,249,245,0.1)', color: '#FBF9F5' }}>45 min</span>
              <span className="tag carbon" style={{ background: 'rgba(224,86,31,0.18)', color: '#F4B292' }}>Intensidad media</span>
            </div>
            <div style={{ marginTop: 18, display: 'flex', flexDirection: 'column', gap: 8 }}>
              <button className="btn" onClick={onStartWorkout}>
                <Icon name="play" size={16} color="#fff" /> Empezar entrenamiento
              </button>
              <button
                className="btn"
                style={{ background: 'rgba(251,249,245,0.08)', color: '#FBF9F5', border: '1px solid rgba(251,249,245,0.12)' }}
                onClick={onViewExercises}
              >
                Ver o cambiar ejercicios
              </button>
            </div>
          </div>
        </Card>
        <CoachQuote style={{ marginTop: 12 }}>
          Dormiste poco, así que hoy bajamos un poco la intensidad. Mejor constante que destruido.
        </CoachQuote>
      </div>

      {/* This week */}
      <SectionTitle>Esta semana</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 12 }}>
            <Stat label="Entrenos" value="4/5" />
            <Stat label="Puntos" value="340" />
            <Stat label="Racha" value="13" unit="d" />
          </div>
          <div className="divider" />
          <div style={{ fontSize: 13, color: 'var(--c-text-sec)' }}>
            Te falta 1 entreno para completar tu meta semanal.
          </div>
          <GhostBtn style={{ marginTop: 10, display: 'inline-flex', alignItems: 'center', gap: 4 }}>
            Ver progreso <Icon name="chevron-right" size={14} color="var(--c-primary-press)" />
          </GhostBtn>
        </Card>
      </div>

      {/* Next workouts */}
      <SectionTitle right={<GhostBtn>Ver todo</GhostBtn>}>Próximos entrenamientos</SectionTitle>
      <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {[
          { d: 'MIÉ', n: '04', t: 'Pierna y core', sub: '7 ejercicios · 50 min' },
          { d: 'VIE', n: '06', t: 'Espalda y bíceps', sub: '8 ejercicios · 45 min' },
          { d: 'DOM', n: '08', t: 'Cardio suave', sub: '25 min · recuperación' },
        ].map((w, i) => (
          <Card key={i} style={{ padding: 14, display: 'flex', alignItems: 'center', gap: 14 }}>
            <div style={{
              width: 56, height: 56, borderRadius: 14,
              background: 'var(--c-inset)',
              display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center',
            }}>
              <div style={{ fontSize: 10, fontWeight: 600, color: 'var(--c-text-sec)' }}>{w.d}</div>
              <div style={{ fontSize: 20, fontWeight: 700, lineHeight: 1, letterSpacing: '-0.02em' }}>{w.n}</div>
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ fontWeight: 700, fontSize: 15 }}>{w.t}</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{w.sub}</div>
            </div>
            <Icon name="chevron-right" size={18} color="var(--c-text-faint)" />
          </Card>
        ))}
      </div>

      {/* Shortcuts */}
      <SectionTitle>Accesos rápidos</SectionTitle>
      <div style={{ padding: '0 20px', display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
        {[
          { i: 'book',    t: 'Biblioteca',  s: 'Técnica y variantes', go: onLibrary },
          { i: 'history', t: 'Historial',   s: 'Sesiones anteriores', go: onHistory },
          { i: 'calendar',t: 'Calendario',  s: 'Tu mes en vista', go: onCalendar },
          { i: 'sliders', t: 'Ajustar plan',s: 'Días, lugar, foco', go: onAdjust },
        ].map(s => (
          <Card key={s.t} onClick={s.go} style={{ padding: 14 }}>
            <div style={{
              width: 36, height: 36, borderRadius: 12,
              background: 'var(--c-primary-tint)',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Icon name={s.i} size={18} color="var(--c-primary-press)" />
            </div>
            <div style={{ marginTop: 12, fontSize: 14, fontWeight: 700 }}>{s.t}</div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{s.s}</div>
          </Card>
        ))}
      </div>

      <div style={{ padding: '20px 20px 8px' }}>
        <CoachQuote tone="carbon">
          Tu plan no busca matarte en una semana. Busca que volvás mañana.
        </CoachQuote>
      </div>
    </div>
  );
}

// ────────────────────────────── NUTRICIÓN ──────────────────────────────
function NutricionScreen({ onRegister, onSuggestions, onSaved }) {
  const meals = [
    { type: 'DESAYUNO',  time: '08:00', kcal: 420, t: 'Avena con banano y yogur', sub: 'Energía sostenida para arrancar el día.' },
    { type: 'ALMUERZO',  time: '13:00', kcal: 620, t: 'Pollo, arroz y vegetales', sub: 'Mayor aporte de proteína del día.' },
    { type: 'SNACK',     time: '17:00', kcal: 180, t: 'Fruta y puñado de nueces', sub: 'Para evitar el bajón de media tarde.' },
    { type: 'CENA',      time: '20:30', kcal: 480, t: 'Tortilla con huevo y ensalada', sub: 'Cierre liviano y suficiente.' },
  ];
  return (
    <div className="scroll-y" style={{ height: '100%', paddingTop: 54, paddingBottom: 110 }}>
      <PageHeader title="Nutrición" sub="Tu alimentación · martes" />

      {/* Calories ring */}
      <div style={{ padding: '0 20px' }}>
        <Card>
          <div className="eyebrow" style={{ marginBottom: 12 }}>Calorías de hoy en objetivo</div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 20 }}>
            <ProgressRing value={1450} max={2300} size={104} stroke={10}>
              <div style={{ textAlign: 'center' }}>
                <div className="num" style={{ fontSize: 22, fontWeight: 700, letterSpacing: '-0.02em', lineHeight: 1 }}>1,450</div>
                <div style={{ fontSize: 10, color: 'var(--c-text-sec)', marginTop: 2 }}>de 2,300 kcal</div>
              </div>
            </ProgressRing>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 13, color: 'var(--c-text-sec)' }}>Te quedan</div>
              <div className="num" style={{ fontSize: 30, fontWeight: 700, letterSpacing: '-0.02em' }}>
                850 <span style={{ fontSize: 13, fontWeight: 500, color: 'var(--c-text-sec)' }}>kcal</span>
              </div>
              <div className="tag primary" style={{ marginTop: 6 }}>63%</div>
            </div>
          </div>
        </Card>
      </div>

      {/* Macros */}
      <SectionTitle>Macros del día</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
          <MacroBar label="Proteína" value={95}  target={140} color="var(--c-primary)" />
          <MacroBar label="Carbos"   value={150} target={220} color="var(--c-ocre)" />
          <MacroBar label="Grasas"   value={42}  target={70}  color="var(--c-info)" />
        </Card>
        <CoachQuote style={{ marginTop: 12 }}>
          Hoy priorizá proteína y no te peleés con el arroz.
        </CoachQuote>
      </div>

      {/* Meals */}
      <SectionTitle right={<span style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>4 registradas</span>}>
        Tus comidas de hoy
      </SectionTitle>
      <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {meals.map(m => (
          <Card key={m.type} style={{ padding: 14, display: 'flex', alignItems: 'center', gap: 12 }}>
            <div className="imgph" style={{ width: 52, height: 52, fontSize: 9, padding: 4, textAlign: 'center' }}>
              foto
            </div>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
                <div className="eyebrow">{m.type} · {m.time}</div>
                <div style={{ fontSize: 11, fontWeight: 700, color: 'var(--c-primary-press)' }}>{m.kcal} kcal</div>
              </div>
              <div style={{ fontWeight: 700, fontSize: 14, marginTop: 2, letterSpacing: '-0.01em' }}>{m.t}</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{m.sub}</div>
            </div>
          </Card>
        ))}
      </div>

      <div style={{ padding: '24px 20px 8px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        <button className="btn" onClick={onRegister}>
          <Icon name="plus" size={18} color="#fff" /> Registrar comida
        </button>
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
          <button className="btn tertiary" onClick={onSuggestions}>Ver sugerencias</button>
          <button className="btn tertiary" onClick={onSaved}>Recetas</button>
        </div>
      </div>
    </div>
  );
}

// ────────────────────────────── LIGA ──────────────────────────────
function LigaScreen({ hasRivals, onInvite, toggleRivals }) {
  if (!hasRivals) {
    return (
      <div className="scroll-y" style={{ height: '100%', paddingTop: 54, paddingBottom: 110 }}>
        <PageHeader title="Liga" sub="Competí con tus amigos · esta semana"
          right={<GhostBtn onClick={toggleRivals}>Demo: con rivales</GhostBtn>} />

        {/* podium empty */}
        <div style={{ padding: '8px 20px' }}>
          <Card style={{ textAlign: 'center', padding: '28px 20px' }}>
            <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'center', gap: 14, marginBottom: 18 }}>
              {[2,1,3].map(p => (
                <div key={p} style={{
                  width: 60, height: p === 1 ? 96 : (p === 2 ? 76 : 64), borderRadius: 14,
                  background: p === 1 ? 'var(--c-primary-tint)' : 'var(--c-inset)',
                  border: p === 1 ? '1px solid var(--c-primary)' : 'none',
                  color: p === 1 ? 'var(--c-primary-press)' : 'var(--c-text-faint)',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontSize: 28, fontWeight: 800, letterSpacing: '-0.04em',
                }}>{p}</div>
              ))}
            </div>
            <div style={{ fontSize: 18, fontWeight: 700, letterSpacing: '-0.01em' }}>Aún no tenés rivales</div>
            <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 6, lineHeight: 1.5, maxWidth: 300, margin: '6px auto 0' }}>
              Invitá amigos y arrancá una competencia semanal por constancia, puntos y entrenos completados.
            </div>
            <div style={{ fontSize: 12, color: 'var(--c-text-faint)', marginTop: 12, fontStyle: 'italic' }}>
              Acá no gana el que se destruye. Gana el que aparece.
            </div>
          </Card>
        </div>

        <SectionTitle>Cómo funciona</SectionTitle>
        <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
          {[
            { i: 'dumbbell', t: 'Entrená y sumá puntos', s: 'Cada entrenamiento completado te hace subir.' },
            { i: 'flame',    t: 'Mantené tu racha',      s: 'La constancia también cuenta.' },
            { i: 'trophy',   t: 'Subí en la tabla',      s: 'Competí con tus amigos sin compararte de más.' },
          ].map(item => (
            <Card key={item.t} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: 14 }}>
              <div style={{
                width: 38, height: 38, borderRadius: 12,
                background: 'var(--c-primary-tint)',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
              }}>
                <Icon name={item.i} size={20} color="var(--c-primary-press)" />
              </div>
              <div>
                <div style={{ fontWeight: 700, fontSize: 14 }}>{item.t}</div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{item.s}</div>
              </div>
            </Card>
          ))}
        </div>

        {/* QR invite */}
        <SectionTitle>Invitar</SectionTitle>
        <div style={{ padding: '0 20px' }}>
          <Card>
            <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
              <FakeQR />
              <div>
                <div className="eyebrow">Código de liga</div>
                <div className="num" style={{ fontSize: 22, fontWeight: 800, letterSpacing: '0.04em' }}>FIT-8K2L</div>
                <div style={{ fontSize: 11, color: 'var(--c-text-sec)', marginTop: 4 }}>
                  Tus amigos entran directo a competir con vos.
                </div>
              </div>
            </div>
            <div style={{ display: 'flex', gap: 8, marginTop: 14 }}>
              <button className="btn sm" style={{ flex: 1 }} onClick={onInvite}>
                <Icon name="share" size={16} color="#fff" /> Compartir
              </button>
              <button className="btn sm tertiary" style={{ flex: 1 }}>Copiar código</button>
            </div>
          </Card>
        </div>

        <div style={{ padding: '20px 20px 8px' }}>
          <CoachQuote>
            Invitá a alguien que también necesite dejar de decir “empiezo el lunes”.
          </CoachQuote>
        </div>
      </div>
    );
  }

  // With rivals
  const table = [
    { rank: 1, name: 'Sofi', initial: 'S', sub: 'racha 14 días', pts: 358, you: false, leader: true },
    { rank: 2, name: 'Vos',  initial: 'V', sub: 'racha 13 días', pts: 340, you: true },
    { rank: 3, name: 'Nico', initial: 'N', sub: '4 entrenos',     pts: 322 },
    { rank: 4, name: 'Vale', initial: 'V', sub: 'racha 6 días',   pts: 290 },
    { rank: 5, name: 'Juan', initial: 'J', sub: '3 entrenos',     pts: 268 },
  ];
  return (
    <div className="scroll-y" style={{ height: '100%', paddingTop: 54, paddingBottom: 110 }}>
      <PageHeader title="Liga" sub="Competí con tus amigos · esta semana"
        right={<GhostBtn onClick={toggleRivals}>Demo: sin rivales</GhostBtn>} />

      <div style={{ padding: '0 20px' }}>
        <Card dark style={{ position: 'relative', overflow: 'hidden' }}>
          <div style={{
            position: 'absolute', right: -50, top: -60,
            width: 180, height: 180, borderRadius: 999,
            background: 'radial-gradient(circle, rgba(224,86,31,0.45), transparent 70%)',
            filter: 'blur(10px)',
          }} />
          <div style={{ position: 'relative' }}>
            <div style={{ fontSize: 11, fontWeight: 700, letterSpacing: '0.18em', color: '#e0b18d' }}>Semana actual</div>
            <h2 style={{ fontSize: 24, margin: '10px 0 4px', letterSpacing: '-0.02em' }}>
              Vas 2º esta semana
            </h2>
            <div style={{ fontSize: 13, color: '#a39b8b' }}>A 18 puntos del primer puesto</div>
            <div style={{ display: 'flex', gap: 8, marginTop: 14, flexWrap: 'wrap' }}>
              <span className="tag" style={{ background: 'rgba(251,249,245,0.1)', color: '#FBF9F5' }}>340 pts</span>
              <span className="tag" style={{ background: 'rgba(251,249,245,0.1)', color: '#FBF9F5' }}>13d racha</span>
              <span className="tag" style={{ background: 'rgba(209,64,44,0.18)', color: '#F4B292' }}>+18 al 1º</span>
            </div>
          </div>
        </Card>
      </div>

      <SectionTitle>Tabla semanal</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card style={{ padding: '4px 14px' }}>
          {table.map((r, i) => (
            <div key={i} style={{
              display: 'flex', alignItems: 'center', gap: 12,
              padding: '12px 0',
              borderBottom: i === table.length - 1 ? 'none' : '1px solid var(--c-border)',
            }}>
              <div className="num" style={{
                width: 22, fontSize: 13, fontWeight: 700,
                color: r.leader ? 'var(--c-primary-press)' : 'var(--c-text-sec)',
              }}>{r.rank}</div>
              <Avatar
                letter={r.initial}
                color={r.you ? 'var(--c-primary)' : (r.leader ? 'var(--c-info)' : 'var(--c-inset)')}
                dark={!r.you && !r.leader}
                size={32}
              />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 14, fontWeight: 700, display: 'flex', alignItems: 'center', gap: 6 }}>
                  {r.name}
                  {r.leader && <span className="tag primary" style={{ padding: '2px 6px', fontSize: 9 }}>LÍDER</span>}
                  {r.you && <span className="tag" style={{ padding: '2px 6px', fontSize: 9, background: 'var(--c-primary-tint)', color: 'var(--c-primary-press)' }}>VOS</span>}
                </div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>{r.sub}</div>
              </div>
              <div className="num" style={{ fontSize: 15, fontWeight: 700 }}>
                {r.pts} <span style={{ fontSize: 11, fontWeight: 500, color: 'var(--c-text-sec)' }}>pts</span>
              </div>
            </div>
          ))}
        </Card>
      </div>

      {/* Reto semanal */}
      <SectionTitle>Reto semanal</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div>
              <div style={{ fontWeight: 700, fontSize: 15 }}>Completá 4 entrenos esta semana</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>3 de 4 entrenos</div>
            </div>
            <div className="tag primary" style={{ fontSize: 11 }}>+40 pts</div>
          </div>
          <div className="bar-track" style={{ marginTop: 12 }}>
            <div className="bar-fill" style={{ width: '75%' }} />
          </div>
          <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 10, lineHeight: 1.4 }}>
            Te falta una sesión para sumar el reto. Ganá por aparecer, no por matarte.
          </div>
        </Card>
      </div>

      <div style={{ padding: '20px 20px 8px' }}>
        <CoachQuote tone="carbon">
          Tu rival no es Juan. Es tu excusa de las 6 p.m.
        </CoachQuote>
      </div>
    </div>
  );
}

function FakeQR() {
  // procedural-ish QR
  const dots = [];
  const seed = 0x4f1a;
  for (let y = 0; y < 9; y++) {
    for (let x = 0; x < 9; x++) {
      const h = ((x * 31 + y * 17 + seed) * 2654435761) >>> 0;
      if ((h % 3) === 0) dots.push({ x, y });
    }
  }
  return (
    <div style={{
      width: 96, height: 96, padding: 8,
      background: 'var(--c-surface)', border: '1px solid var(--c-border)',
      borderRadius: 14, position: 'relative',
    }}>
      <svg viewBox="0 0 9 9" width="80" height="80" style={{ display: 'block' }}>
        {/* corners */}
        {[[0,0],[6,0],[0,6]].map(([x,y], i) => (
          <g key={i}>
            <rect x={x} y={y} width="3" height="3" fill="var(--c-ink)" rx="0.4"/>
            <rect x={x+0.6} y={y+0.6} width="1.8" height="1.8" fill="var(--c-surface)" rx="0.3"/>
            <rect x={x+1} y={y+1} width="1" height="1" fill="var(--c-ink)" rx="0.1"/>
          </g>
        ))}
        {dots.map((d,i) => {
          // skip corners
          if ((d.x < 3 && d.y < 3) || (d.x > 5 && d.y < 3) || (d.x < 3 && d.y > 5)) return null;
          return <rect key={i} x={d.x} y={d.y} width="0.9" height="0.9" fill="var(--c-ink)" rx="0.1"/>;
        })}
      </svg>
    </div>
  );
}

// ────────────────────────────── PERFIL ──────────────────────────────
function PerfilScreen({ data, onSub, onAdjust, onLogout }) {
  return (
    <div className="scroll-y" style={{ height: '100%', paddingTop: 54, paddingBottom: 110 }}>
      <PageHeader title="Perfil" sub="Tu plan, tus datos y tus ajustes" />

      {/* identity */}
      <div style={{ padding: '0 20px' }}>
        <Card>
          <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <Avatar letter={(data.nickname || 'A')[0].toUpperCase()} size={56} />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 18, fontWeight: 700, letterSpacing: '-0.01em' }}>{data.nickname || 'Ander'}</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>Semana 3 · foco en bajar grasa</div>
            </div>
            <button className="press" style={{
              background: 'transparent', border: '1px solid var(--c-border)',
              borderRadius: 12, width: 38, height: 38, display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Icon name="settings" size={18} />
            </button>
          </div>

          <div className="divider" />

          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 12 }}>
            <Stat label="Días" value="13" />
            <Stat label="Puntos" value="340" />
            <Stat label="Semana" value="4/5" />
          </div>
          <div style={{ marginTop: 12 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 12, color: 'var(--c-text-sec)', marginBottom: 6 }}>
              <span>Constancia semanal</span>
              <span><strong style={{ color: 'var(--c-ink)' }}>82%</strong></span>
            </div>
            <div className="bar-track"><div className="bar-fill" style={{ width: '82%' }} /></div>
          </div>
        </Card>
      </div>

      {/* current plan */}
      <SectionTitle right={<span className="tag ok">Activo</span>}>Plan actual</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card style={{ padding: 0 }}>
          {[
            ['Objetivo', data.goal || 'Bajar grasa'],
            ['Entrenás', `${data.days || 4} días/semana`],
            ['Lugar', data.place || 'Gimnasio'],
            ['Calorías sugeridas', '2,300 kcal'],
            ['Coach', data.coach || 'Amigable y tranquilo'],
          ].map(([k, v], i, arr) => (
            <div key={k} style={{
              display: 'flex', justifyContent: 'space-between', alignItems: 'center',
              padding: '14px 16px',
              borderBottom: i === arr.length - 1 ? 'none' : '1px solid var(--c-border)',
            }}>
              <span style={{ fontSize: 13, color: 'var(--c-text-sec)' }}>{k}</span>
              <span style={{ fontSize: 14, fontWeight: 600 }}>{v}</span>
            </div>
          ))}
        </Card>
        <button className="btn tertiary" style={{ marginTop: 10 }} onClick={onAdjust}>
          Ajustar plan
        </button>
      </div>

      <SectionTitle>Datos y preferencias</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card style={{ padding: '0 14px' }}>
          <ListRow icon="user"     title="Sobre vos"        sub="Edad, peso, altura y actividad diaria" onClick={() => onSub('sobre_vos')} />
          <ListRow icon="shield"   title="Cuidado personal" sub="Límites y preferencias importantes"   onClick={() => onSub('cuidado')} />
          <ListRow icon="fork"     title="Alimentación"     sub="Preferencias y restricciones"          onClick={() => onSub('alimentacion')} />
          <ListRow icon="dumbbell" title="Entrenamiento"    sub="Lugar, días e intensidad"               onClick={() => onSub('entrenamiento')} />
        </Card>
      </div>

      <SectionTitle>App y cuenta</SectionTitle>
      <div style={{ padding: '0 20px' }}>
        <Card style={{ padding: '0 14px' }}>
          <ListRow icon="bell"     title="Notificaciones" sub="Recordatorios de entreno y comidas" />
          <ListRow icon="shield"   title="Privacidad"     sub="Controlá qué datos compartís" />
          <ListRow icon="info"     title="Ayuda"          sub="Preguntas y soporte" />
          <ListRow icon="logout"   title="Cerrar sesión"  sub="Salir de tu cuenta" danger onClick={onLogout} />
        </Card>
      </div>

      <div style={{ padding: '20px 20px 8px' }}>
        <CoachQuote>
          Si tu rutina cambia, ajustamos el plan. No hace falta empezar de cero.
        </CoachQuote>
      </div>
    </div>
  );
}

Object.assign(window, {
  InicioScreen, RutinaScreen, NutricionScreen, LigaScreen, PerfilScreen,
});
