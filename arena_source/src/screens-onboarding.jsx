// Onboarding flow — welcome, intro, 4 steps, loading, plan ready.

// ─── Welcome / login ─────────────────────────────────────────
function WelcomeScreen({ onContinue }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column', paddingBottom: 24 }}>
      {/* HERO Card */}
      <div style={{ padding: '20px 20px 0' }}>
        <div style={{
          background: 'var(--c-carbon)',
          borderRadius: 28,
          padding: '24px 22px',
          color: 'var(--c-surface)',
          position: 'relative',
          overflow: 'hidden',
          minHeight: 380,
        }}>
          {/* faint orange glow */}
          <div style={{
            position: 'absolute', right: -80, top: -80,
            width: 260, height: 260, borderRadius: 999,
            background: 'radial-gradient(circle, rgba(224,86,31,0.55), transparent 70%)',
            filter: 'blur(8px)',
          }} />
          <div style={{ position: 'relative', display: 'flex', flexDirection: 'column', height: '100%', gap: 12 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
              <div style={{
                width: 8, height: 8, borderRadius: 999, background: 'var(--c-primary)',
              }} />
              <div style={{ fontSize: 11, fontWeight: 600, letterSpacing: '0.22em', color: '#e0b18d' }}>
                FIT · AI · ARENA
              </div>
            </div>

            {/* mock cards floating */}
            <div style={{ position: 'relative', height: 200, marginTop: 8 }}>
              {/* AI Boost chip */}
              <div style={{
                position: 'absolute', top: 0, right: 0,
                background: 'rgba(251,249,245,0.08)', backdropFilter: 'blur(10px)',
                border: '1px solid rgba(251,249,245,0.12)',
                borderRadius: 999, padding: '6px 12px',
                display: 'inline-flex', alignItems: 'center', gap: 6,
                fontSize: 11, fontWeight: 600, letterSpacing: 0.4,
              }}>
                <Icon name="sparkle" size={12} color="#E0561F" />
                AI Boost
              </div>

              {/* Fuerza chip */}
              <div style={{
                position: 'absolute', top: 38, left: 0,
                background: 'rgba(224,86,31,0.16)', border: '1px solid rgba(224,86,31,0.35)',
                borderRadius: 999, padding: '6px 12px',
                fontSize: 11, fontWeight: 600, letterSpacing: 0.4, color: '#F4B292',
                display: 'inline-flex', alignItems: 'center', gap: 6,
              }}>
                <Icon name="dumbbell" size={12} color="#F4B292" />
                Fuerza
              </div>

              {/* Plan card */}
              <div style={{
                position: 'absolute', bottom: 0, right: 0,
                background: 'var(--c-surface)', color: 'var(--c-ink)',
                borderRadius: 18, padding: 14, width: 200,
                boxShadow: '0 20px 40px rgba(0,0,0,0.4)',
              }}>
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
                  <div className="eyebrow">AI Plan</div>
                  <div style={{
                    background: 'var(--c-primary-tint)', color: 'var(--c-primary-press)',
                    padding: '3px 8px', borderRadius: 999, fontSize: 11, fontWeight: 700,
                  }}>87%</div>
                </div>
                <div style={{ fontSize: 15, fontWeight: 700, marginTop: 8, letterSpacing: '-0.01em' }}>
                  Plan personalizado
                </div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 4 }}>
                  Listo para tu próxima sesión
                </div>
                <div className="bar-track" style={{ marginTop: 10 }}>
                  <div className="bar-fill" style={{ width: '87%' }} />
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* title block */}
      <div style={{ padding: '24px 20px 16px' }}>
        <h1 style={{
          fontSize: 32, fontWeight: 700, letterSpacing: '-0.025em',
          margin: 0, lineHeight: 1.05, color: 'var(--c-ink)',
        }}>
          Tu plan fitness,<br/>hecho para vos
        </h1>
        <p style={{ fontSize: 15, color: 'var(--c-text-sec)', marginTop: 10, lineHeight: 1.45 }}>
          Entrená, comé mejor y medí tu progreso con un coach IA hecho para vos.
        </p>
      </div>

      {/* buttons */}
      <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 10, marginTop: 'auto' }}>
        <button className="btn tertiary" style={{ background: 'var(--c-surface)' }} onClick={onContinue}>
          <Icon name="google" size={18} />
          Continuar con Google
        </button>
        <button className="btn secondary" onClick={onContinue}>
          <Icon name="mail" size={18} color="#FBF9F5" />
          Crear cuenta con correo
        </button>
        <button className="btn ghost" onClick={onContinue} style={{ marginTop: 4 }}>
          ¿Ya tenés cuenta? Iniciá sesión
        </button>
        <div style={{ textAlign: 'center', fontSize: 12, color: 'var(--c-text-faint)', marginTop: 4 }}>
          Tu plan se adapta a tu objetivo, nivel y realidad.
        </div>
      </div>
    </div>
  );
}

// ─── Intro after signup ──────────────────────────────────────
function OnboardingIntro({ onStart, onBack }) {
  const blocks = [
    { icon: 'dumbbell', title: 'Tu cuerpo y actividad', sub: 'Para calcular calorías y esfuerzo diario.' },
    { icon: 'heart',    title: 'Tu salud y restricciones', sub: 'Para evitar recomendaciones que no te convienen.' },
    { icon: 'sparkle',  title: 'Tu objetivo y tu estilo', sub: 'Para crear un plan más personalizado.' },
  ];
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column', paddingBottom: 24 }}>
      <PageHeader
        title={<>Vamos a conocerte<br/>un poco</>}
        sub="Necesitamos algunos datos sobre vos para crear un plan de entrenamiento y alimentación que sí se adapte a tu objetivo, tu rutina y tu realidad."
        back="Volver"
        onBack={onBack}
      />

      <div style={{ padding: '12px 20px', display: 'flex', flexDirection: 'column', gap: 10 }}>
        {blocks.map(b => (
          <Card key={b.title} style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <div style={{
              width: 44, height: 44, borderRadius: 14,
              background: 'var(--c-primary-tint)',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Icon name={b.icon} size={22} color="var(--c-primary-press)" />
            </div>
            <div>
              <div style={{ fontSize: 15, fontWeight: 700 }}>{b.title}</div>
              <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 3 }}>{b.sub}</div>
            </div>
          </Card>
        ))}
      </div>

      <div style={{ padding: '0 20px', marginTop: 'auto', display: 'flex', flexDirection: 'column', gap: 10 }}>
        <div style={{ fontSize: 13, color: 'var(--c-text-sec)', textAlign: 'center' }}>
          Te va a tomar solo un momento. Podrás cambiar esto después.
        </div>
        <button className="btn" onClick={onStart}>Empezar</button>
      </div>
    </div>
  );
}

// ─── Step 1 — Sobre vos ──────────────────────────────────────
function OnboardingStep1({ data, setData, onNext, onBack }) {
  const ActivityCard = ({ value, title, sub }) => {
    const active = data.activity === value;
    return (
      <button
        onClick={() => setData({ ...data, activity: value })}
        className="press"
        style={{
          width: '100%', textAlign: 'left',
          background: active ? 'var(--c-primary-tint)' : 'var(--c-surface)',
          border: `1px solid ${active ? 'var(--c-primary)' : 'var(--c-border)'}`,
          borderRadius: 'var(--r-card)', padding: '14px 16px',
          display: 'flex', alignItems: 'flex-start', gap: 12,
        }}
      >
        <div style={{
          width: 22, height: 22, borderRadius: 999, marginTop: 2,
          border: `2px solid ${active ? 'var(--c-primary)' : 'var(--c-border)'}`,
          background: active ? 'var(--c-primary)' : 'transparent',
          display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0,
        }}>
          {active && <Icon name="check" size={14} color="#fff" strokeWidth={3} />}
        </div>
        <div>
          <div style={{ fontWeight: 700, fontSize: 15 }}>{title}</div>
          <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 3, lineHeight: 1.4 }}>{sub}</div>
        </div>
      </button>
    );
  };

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <Stepper step={1} total={4} />
      <PageHeader title="Sobre vos" sub="Con esto calculamos tus calorías." back="Volver" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '4px 20px 20px', display: 'flex', flexDirection: 'column', gap: 16 }}>
        <div>
          <label className="label">Sexo</label>
          <PillToggle options={['Hombre', 'Mujer']} value={data.sex} onChange={v => setData({ ...data, sex: v })} />
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 10 }}>
          <div>
            <label className="label">Edad</label>
            <NumberField value={data.age} onChange={v => setData({ ...data, age: v })} min={14} max={90} />
          </div>
        </div>

        <div>
          <label className="label">Peso</label>
          <NumberField value={data.weight} onChange={v => setData({ ...data, weight: v })} unit="kg" min={30} max={250} />
        </div>

        <div>
          <label className="label">Altura</label>
          <NumberField value={data.height} onChange={v => setData({ ...data, height: v })} unit="cm" min={120} max={230} />
        </div>

        <div>
          <label className="label">Actividad diaria</label>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
            <ActivityCard value="sedentario" title="Sedentario" sub="Trabajo o estudio sentado casi todo el día." />
            <ActivityCard value="de_pie" title="De pie" sub="Buena parte del día parado o caminando — clases, ventas, mesero." />
            <ActivityCard value="fisico" title="Trabajo físico" sub="Tu día implica esfuerzo físico constante — construcción, campo." />
          </div>
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onNext}>Continuar</button>
      </ActionBar>
    </div>
  );
}

// ─── Step 2 — Salud y alimentación (lesiones + chequeo) ──────
function OnboardingStep2({ data, setData, onNext, onBack }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <Stepper step={2} total={4} />
      <PageHeader title="Salud y alimentación" sub="Esto es solo por tu seguridad." back="Volver" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '4px 20px 20px', display: 'flex', flexDirection: 'column', gap: 22 }}>
        <div>
          <label className="label">¿Alguna lesión o molestia?</label>
          <ChipGroup
            options={['Rodilla', 'Espalda baja', 'Hombro', 'Muñeca', 'Tobillo', 'Ninguna', 'Otros']}
            value={data.injuries}
            onChange={v => setData({ ...data, injuries: v })}
            multi outline
          />
          {data.injuries?.includes('Otros') && (
            <div style={{ marginTop: 10 }}>
              <label className="label">Escribí tu lesión o molestia</label>
              <textarea className="textarea" placeholder="Ej: molestia cervical, dolor en codo, lesión antigua o algo que debamos considerar..." />
            </div>
          )}
        </div>

        <div>
          <label className="label">Chequeo de salud</label>
          <ChipGroup
            options={['Problema cardíaco', 'Hipertensión', 'Diabetes', 'Embarazo', 'Cirugía reciente', 'Otros']}
            value={data.health}
            onChange={v => setData({ ...data, health: v })}
            multi outline
          />
          {data.health?.includes('Otros') && (
            <div style={{ marginTop: 10 }}>
              <label className="label">Escribí otro dato de salud</label>
              <textarea className="textarea" placeholder="Ej: asma, tratamiento actual, condición médica o cualquier dato importante..." />
            </div>
          )}
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onNext}>Continuar</button>
      </ActionBar>
    </div>
  );
}

// ─── Step 3 — Contame más (notas + alergias) ─────────────────
function OnboardingStep3({ data, setData, onNext, onBack }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <Stepper step={3} total={4} />
      <PageHeader title="Contame más" sub="Cualquier cosa relevante — la IA la va a leer." back="Volver" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '4px 20px 20px', display: 'flex', flexDirection: 'column', gap: 22 }}>
        <div>
          <label className="label">Notas para tu coach</label>
          <textarea
            className="textarea"
            value={data.notes || ''}
            onChange={e => setData({ ...data, notes: e.target.value })}
            placeholder="Ej: tuve cirugía de menisco hace un año, ya recuperada..."
          />
        </div>

        <div>
          <label className="label">Alergias o restricciones</label>
          <ChipGroup
            options={['Lactosa', 'Gluten', 'Frutos secos', 'Mariscos', 'Vegetariano', 'Vegano', 'Ninguna', 'Otros']}
            value={data.allergies}
            onChange={v => setData({ ...data, allergies: v })}
            multi outline
          />
          {data.allergies?.includes('Otros') && (
            <div style={{ marginTop: 10 }}>
              <label className="label">Escribí tu restricción</label>
              <textarea className="textarea" placeholder="Ej: alergia a cierto medicamento, restricción alimentaria específica..." />
            </div>
          )}
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onNext}>Continuar</button>
      </ActionBar>
    </div>
  );
}

// ─── Step 4 — Coach + objetivo + lugar + días + tono ─────────
function OnboardingStep4({ data, setData, onNext, onBack }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <Stepper step={4} total={4} />
      <PageHeader title="Tu coach IA" sub="Personalizamos cómo te va a acompañar." back="Volver" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '4px 20px 20px', display: 'flex', flexDirection: 'column', gap: 22 }}>
        <div>
          <label className="label">¿Cómo querés que te llame?</label>
          <input
            className="input"
            placeholder="Ej: Ander, bro, campeón..."
            value={data.nickname || ''}
            onChange={e => setData({ ...data, nickname: e.target.value })}
          />
        </div>

        <div>
          <label className="label">Tu objetivo principal</label>
          <ChipGroup
            options={['Bajar grasa', 'Ganar músculo', 'Mantenerme', 'Mejorar resistencia', 'Volver al ejercicio', 'Otros']}
            value={data.goal}
            onChange={v => setData({ ...data, goal: v })}
            outline
          />
        </div>

        <div>
          <label className="label">¿Dónde vas a entrenar?</label>
          <ChipGroup options={['Casa', 'Gimnasio', 'Ambos']} value={data.place} onChange={v => setData({ ...data, place: v })} outline />
        </div>

        <div>
          <label className="label">Días por semana</label>
          <div style={{ display: 'flex', gap: 8 }}>
            {[2,3,4,5,6].map(d => (
              <button
                key={d}
                className="press"
                onClick={() => setData({ ...data, days: d })}
                style={{
                  flex: 1, height: 48, borderRadius: 14,
                  background: data.days === d ? 'var(--c-primary)' : 'var(--c-surface)',
                  border: `1px solid ${data.days === d ? 'var(--c-primary)' : 'var(--c-border)'}`,
                  color: data.days === d ? '#fff' : 'var(--c-ink)',
                  fontSize: 17, fontWeight: 700,
                }}
              >{d}</button>
            ))}
          </div>
        </div>

        <div>
          <label className="label">¿Cómo querés que te motive?</label>
          <ChipGroup
            options={['Directo y exigente', 'Amigable y tranquilo', 'Con humor', 'Como entrenador serio']}
            value={data.coach}
            onChange={v => setData({ ...data, coach: v })}
            outline
          />
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onNext}>Crear mi plan</button>
      </ActionBar>
    </div>
  );
}

// ─── Loading ─────────────────────────────────────────────────
function PlanLoading({ data, onDone, onError }) {
  const [msg, setMsg] = useState(0);
  const messages = [
    'Negociando con tus excusas',
    `Tomando en cuenta tu ${data.injuries?.[0]?.toLowerCase() || 'historial'}…`,
    'Creando tu plan',
  ];
  useEffect(() => {
    const t = setInterval(() => setMsg(m => Math.min(m + 1, messages.length - 1)), 1100);
    const done = setTimeout(onDone, 3600);
    return () => { clearInterval(t); clearTimeout(done); };
  }, []);

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: 40, textAlign: 'center' }}>
      <div style={{
        width: 84, height: 84, borderRadius: 999,
        border: '4px solid var(--c-inset)',
        borderTopColor: 'var(--c-primary)',
        animation: 'spin 900ms linear infinite',
      }} />
      <h1 style={{ marginTop: 28, fontSize: 24, lineHeight: 1.2, letterSpacing: '-0.02em', maxWidth: 280 }}>
        {messages[msg]}
      </h1>
      <div style={{ marginTop: 16, display: 'flex', gap: 4 }}>
        {messages.map((_, i) => (
          <div key={i} style={{
            width: i === msg ? 24 : 6, height: 6, borderRadius: 999,
            background: i <= msg ? 'var(--c-primary)' : 'var(--c-inset)',
            transition: 'all 240ms ease',
          }} />
        ))}
      </div>
      <button className="btn ghost" style={{ marginTop: 32, color: 'var(--c-text-faint)' }} onClick={onError}>
        Simular error de conexión
      </button>
    </div>
  );
}

// ─── Plan failed ─────────────────────────────────────────────
function PlanError({ onRetry, onBack }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: 40, textAlign: 'center' }}>
      <div style={{
        width: 64, height: 64, borderRadius: 999,
        background: 'rgba(209,64,44,0.12)',
        display: 'flex', alignItems: 'center', justifyContent: 'center',
      }}>
        <Icon name="x" size={32} color="var(--c-danger)" />
      </div>
      <h1 style={{ marginTop: 24, fontSize: 22, lineHeight: 1.2, letterSpacing: '-0.02em', maxWidth: 280 }}>
        No pudimos armar tu plan
      </h1>
      <p style={{ marginTop: 12, fontSize: 14, color: 'var(--c-text-sec)', maxWidth: 280, lineHeight: 1.5 }}>
        Parece un problema de conexión. Tranqui — tus respuestas están guardadas, no las perdiste.
      </p>
      <div style={{ marginTop: 24, width: '100%', display: 'flex', flexDirection: 'column', gap: 10 }}>
        <button className="btn" onClick={onRetry}>Reintentar</button>
        <button className="btn tertiary" onClick={onBack}>Volver a mis datos</button>
      </div>
    </div>
  );
}

// ─── Plan ready ──────────────────────────────────────────────
function PlanReady({ data, onContinue }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div className="scroll-y" style={{ flex: 1, padding: '20px 20px 8px' }}>
        <div className="eyebrow" style={{ color: 'var(--c-primary-press)' }}>Plan listo</div>
        <h1 style={{ fontSize: 28, marginTop: 6, marginBottom: 8, letterSpacing: '-0.02em' }}>
          Tu plan está listo
        </h1>
        <p style={{ fontSize: 14, color: 'var(--c-text-sec)', lineHeight: 1.5, marginBottom: 20 }}>
          Armamos tu primera semana según tu objetivo, tu rutina y lo que nos contaste.
        </p>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10 }}>
          <SummaryCell eyebrow="Objetivo principal" title={data.goal || 'Bajar grasa'} icon="flag" />
          <SummaryCell eyebrow="Entrenamiento" title={`${data.days || 4} días`} sub="por semana" icon="dumbbell" />
          <SummaryCell eyebrow="Lugar" title={data.place || 'Gimnasio'} sub="equipo completo" icon="shield" />
          <SummaryCell eyebrow="Primera rutina" title="Tren superior" icon="sparkle" />
          <SummaryCell eyebrow="Estilo del coach" title={data.coach || 'Amigable y tranquilo'} icon="heart" wide={false} />
          <SummaryCell eyebrow="Calorías sugeridas" title="2,300 kcal" sub="por día" icon="fork" wide={false} />
        </div>

        <CoachQuote tone="ocre" style={{ marginTop: 16 }}>
          Empezamos con una base realista para que puedas sostenerla.
        </CoachQuote>
      </div>

      <ActionBar>
        <button className="btn" onClick={onContinue}>Ver mi plan</button>
        <button className="btn ghost">Ajustar mis datos</button>
      </ActionBar>
    </div>
  );
}

function SummaryCell({ eyebrow, title, sub, icon }) {
  return (
    <div style={{
      background: 'var(--c-surface)',
      border: '1px solid var(--c-border)',
      borderRadius: 18, padding: 14, minHeight: 110,
      display: 'flex', flexDirection: 'column', justifyContent: 'space-between',
    }}>
      <div style={{
        width: 32, height: 32, borderRadius: 10,
        background: 'var(--c-primary-tint)',
        display: 'flex', alignItems: 'center', justifyContent: 'center',
      }}>
        <Icon name={icon} size={16} color="var(--c-primary-press)" />
      </div>
      <div>
        <div style={{ fontSize: 10, fontWeight: 700, letterSpacing: '0.14em', textTransform: 'uppercase', color: 'var(--c-text-sec)' }}>{eyebrow}</div>
        <div style={{ fontSize: 15, fontWeight: 700, marginTop: 3, letterSpacing: '-0.01em', lineHeight: 1.2 }}>{title}</div>
        {sub && <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{sub}</div>}
      </div>
    </div>
  );
}

Object.assign(window, {
  WelcomeScreen, OnboardingIntro,
  OnboardingStep1, OnboardingStep2, OnboardingStep3, OnboardingStep4,
  PlanLoading, PlanError, PlanReady,
});
