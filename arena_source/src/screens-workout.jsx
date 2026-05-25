// Workout flow: exercise list pre-start, active exercise, rest, session done,
// exercise detail (technique), change exercise modal.

const EXERCISES = [
  { id: 1, name: 'Press de pecho con mancuernas', tags: 'Pecho · tríceps',  sets: 4, reps: 12, weight: 14 },
  { id: 2, name: 'Press inclinado',               tags: 'Pecho superior',   sets: 3, reps: 10, weight: 12 },
  { id: 3, name: 'Aperturas con mancuernas',      tags: 'Pecho',            sets: 3, reps: 12, weight: 10 },
  { id: 4, name: 'Press militar sentado',         tags: 'Hombros',          sets: 4, reps: 10, weight: 10, warn: true },
  { id: 5, name: 'Elevaciones laterales',         tags: 'Hombros',          sets: 3, reps: 15, weight: 6  },
  { id: 6, name: 'Fondos asistidos',              tags: 'Tríceps · pecho',  sets: 3, reps: 10, weight: 0, weightNote: 'sin peso adicional' },
  { id: 7, name: 'Extensión de tríceps en polea', tags: 'Tríceps',          sets: 3, reps: 12, weight: 18 },
  { id: 8, name: 'Plancha',                       tags: 'Core',             sets: 3, reps: '40s', weight: 0, weightNote: 'isométrico' },
];

// Pre-workout: review exercises
function WorkoutPreviewScreen({ onStart, onBack, onChange, onDetail }) {
  const [filter, setFilter] = useState('Todos');
  const tabs = ['Todos', 'Pecho', 'Hombros', 'Tríceps'];

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader title="Tren superior" sub="Revisá o cambiá ejercicios antes de empezar." back="Hoy" onBack={onBack} />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <Card>
          <div className="eyebrow">Rutina de hoy</div>
          <div style={{ fontSize: 18, fontWeight: 700, marginTop: 4, letterSpacing: '-0.01em' }}>
            Pecho · hombros · tríceps
          </div>
          <div style={{ display: 'flex', gap: 6, marginTop: 10, flexWrap: 'wrap' }}>
            <span className="tag">8 ejercicios</span>
            <span className="tag">45 min</span>
            <span className="tag primary">Intensidad media</span>
          </div>
          <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 12, lineHeight: 1.45 }}>
            Si algo no te conviene, podés cambiarlo sin perder el enfoque del día.
          </div>
        </Card>

        <div style={{ display: 'flex', gap: 8, overflowX: 'auto', margin: '18px -20px 14px', padding: '0 20px' }}>
          {tabs.map(t => (
            <button
              key={t}
              className={`chip ${filter === t ? 'active' : 'outline'}`}
              onClick={() => setFilter(t)}
              style={{ flexShrink: 0 }}
            >{t}</button>
          ))}
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {EXERCISES.map(ex => (
            <Card key={ex.id} style={{ padding: 14 }}>
              <div style={{ display: 'flex', alignItems: 'flex-start', gap: 12 }}>
                <div style={{
                  width: 28, height: 28, borderRadius: 8,
                  background: 'var(--c-inset)', color: 'var(--c-text-sec)',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontSize: 13, fontWeight: 700,
                }}>{ex.id}</div>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ fontSize: 15, fontWeight: 700, letterSpacing: '-0.01em' }}>{ex.name}</div>
                  <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{ex.tags}</div>
                  <div style={{ display: 'flex', gap: 12, fontSize: 12, color: 'var(--c-text-sec)', marginTop: 8, flexWrap: 'wrap' }}>
                    <span><strong style={{ color: 'var(--c-ink)' }} className="num">{ex.sets}</strong> series</span>
                    <span>·</span>
                    <span><strong style={{ color: 'var(--c-ink)' }} className="num">{ex.reps}</strong> reps</span>
                    <span>·</span>
                    <span>{ex.weight ? <>Peso sugerido: <strong style={{ color: 'var(--c-ink)' }} className="num">{ex.weight}kg</strong></> : ex.weightNote}</span>
                  </div>
                  {ex.warn && (
                    <div style={{
                      marginTop: 10,
                      background: 'rgba(166,117,58,0.14)',
                      borderRadius: 10, padding: '8px 10px',
                      fontSize: 12, color: 'var(--c-ocre)', fontWeight: 600,
                    }}>
                      ⚠️ Cuidado con el hombro · podés cambiarlo por una variante más cómoda.
                    </div>
                  )}
                  <div style={{ display: 'flex', gap: 6, marginTop: 10 }}>
                    <button className="chip" style={{ background: 'var(--c-inset)', fontSize: 12 }} onClick={() => onDetail(ex)}>
                      Ver técnica
                    </button>
                    <button className="chip" style={{ background: 'transparent', border: '1px solid var(--c-border)', fontSize: 12 }} onClick={() => onChange(ex)}>
                      Cambiar
                    </button>
                  </div>
                </div>
              </div>
            </Card>
          ))}
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onStart}>
          <Icon name="play" size={16} color="#fff" />
          Empezar entrenamiento
        </button>
      </ActionBar>
    </div>
  );
}

// Active workout — one exercise at a time
function WorkoutActiveScreen({ onExit, onChange, onComplete, onSetDone, onDetail }) {
  const [exIndex, setExIndex] = useState(0);
  const [setIndex, setSetIndex] = useState(0);
  const ex = EXERCISES[exIndex];
  const [reps, setReps] = useState(typeof ex.reps === 'number' ? ex.reps : 12);
  const [weight, setWeight] = useState(ex.weight);
  const [resting, setResting] = useState(false);

  // sync ex changes
  useEffect(() => {
    setReps(typeof EXERCISES[exIndex].reps === 'number' ? EXERCISES[exIndex].reps : 12);
    setWeight(EXERCISES[exIndex].weight);
  }, [exIndex]);

  const completeSet = () => {
    if (setIndex + 1 < ex.sets) {
      setResting(true);
    } else {
      // next exercise or done
      if (exIndex + 1 < EXERCISES.length) {
        setExIndex(exIndex + 1);
        setSetIndex(0);
        setResting(true);
      } else {
        onComplete();
      }
    }
  };

  const endRest = () => {
    setResting(false);
    if (setIndex + 1 < ex.sets) {
      setSetIndex(setIndex + 1);
    }
  };

  if (resting) return <RestScreen
    nextEx={EXERCISES[exIndex] || EXERCISES[0]}
    onSkip={endRest}
    setIndex={setIndex + 1 < ex.sets ? setIndex + 1 : 0}
    totalSets={ex.sets}
  />;

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div style={{ padding: '8px 20px 0', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <button onClick={onExit} className="press" style={{
          background: 'transparent', border: 0, color: 'var(--c-text-sec)',
          display: 'inline-flex', alignItems: 'center', gap: 4, fontSize: 14, fontWeight: 500,
        }}>
          <Icon name="chevron-left" size={18} /> Salir
        </button>
        <button onClick={() => {}} className="press" style={{
          background: 'var(--c-surface)', border: '1px solid var(--c-border)',
          padding: '6px 12px', borderRadius: 999, fontSize: 12, fontWeight: 600, color: 'var(--c-text-sec)',
          display: 'inline-flex', alignItems: 'center', gap: 4,
        }}>
          <Icon name="list" size={14} /> Ver lista
        </button>
      </div>

      <div style={{ padding: '20px 20px 8px' }}>
        <div className="eyebrow">Ejercicio {ex.id} de {EXERCISES.length} · Tren superior</div>
        <h1 style={{ fontSize: 26, lineHeight: 1.1, margin: '8px 0', letterSpacing: '-0.02em' }}>{ex.name}</h1>
        <div style={{ fontSize: 13, color: 'var(--c-text-sec)' }}>{ex.tags}</div>

        <button
          onClick={() => onDetail(ex)}
          className="press"
          style={{
            display: 'inline-flex', alignItems: 'center', gap: 6,
            marginTop: 12, padding: 0, background: 'transparent', border: 0,
            fontSize: 13, color: 'var(--c-primary-press)', fontWeight: 600,
          }}
        >
          <Icon name="play" size={14} color="var(--c-primary-press)" />
          Ver cómo se hace
        </button>
      </div>

      <div style={{ padding: '12px 20px', flex: 1 }}>
        <Card>
          <div className="eyebrow">Serie {setIndex + 1} de {ex.sets}</div>
          {/* set progress dots */}
          <div style={{ display: 'flex', gap: 6, marginTop: 10 }}>
            {Array.from({ length: ex.sets }).map((_, i) => (
              <div key={i} style={{
                flex: 1, height: 6, borderRadius: 999,
                background: i < setIndex ? 'var(--c-primary)' : (i === setIndex ? 'var(--c-primary-tint)' : 'var(--c-inset)'),
                border: i === setIndex ? '1px solid var(--c-primary)' : 'none',
              }} />
            ))}
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 14, marginTop: 22 }}>
            <div>
              <label className="label">Repeticiones</label>
              <NumberField value={typeof reps === 'number' ? reps : 12} onChange={setReps} unit="reps" max={50} />
            </div>
            <div>
              <label className="label">Peso</label>
              <NumberField value={weight} onChange={setWeight} unit="kg" max={500} step={1} />
            </div>
          </div>

          <div style={{
            marginTop: 16, fontSize: 12, color: 'var(--c-text-sec)',
            background: 'var(--c-inset)', padding: '10px 12px', borderRadius: 12,
          }}>
            La vez pasada: <span className="num"><strong style={{ color: 'var(--c-ink)' }}>{ex.reps} reps</strong> · <strong style={{ color: 'var(--c-ink)' }}>{ex.weight} kg</strong></span>
          </div>
        </Card>
      </div>

      <ActionBar>
        <button className="btn" onClick={completeSet}>
          <Icon name="check" size={16} color="#fff" strokeWidth={2.5} />
          Completar serie
        </button>
        <button className="btn ghost" onClick={() => onChange(ex)}>Cambiar este ejercicio</button>
      </ActionBar>
    </div>
  );
}

// Rest screen
function RestScreen({ nextEx, onSkip, setIndex, totalSets }) {
  const [t, setT] = useState(75);
  useEffect(() => {
    if (t <= 0) { onSkip(); return; }
    const id = setInterval(() => setT(s => s - 1), 1000);
    return () => clearInterval(id);
  }, [t]);

  const mm = String(Math.floor(t/60)).padStart(2,'0');
  const ss = String(t%60).padStart(2,'0');

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column', background: 'var(--c-carbon)', color: 'var(--c-surface)' }}>
      <div style={{ padding: '8px 20px 0', display: 'flex', justifyContent: 'flex-end' }}>
        <button onClick={onSkip} className="press" style={{
          background: 'rgba(251,249,245,0.08)', border: '1px solid rgba(251,249,245,0.14)',
          padding: '6px 12px', borderRadius: 999, fontSize: 12, fontWeight: 600, color: '#FBF9F5',
        }}>Saltar descanso</button>
      </div>

      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: 20, gap: 4, textAlign: 'center' }}>
        <div style={{ fontSize: 11, fontWeight: 700, letterSpacing: '0.22em', color: '#e0b18d' }}>DESCANSO</div>
        <div style={{ fontSize: 14, color: '#a39b8b', marginTop: 4, marginBottom: 24, maxWidth: 240 }}>
          Aprovecha y revisa el chat, no juzgo.
        </div>

        <ProgressRing value={t} max={90} size={200} stroke={10} color="var(--c-primary)" track="rgba(251,249,245,0.08)">
          <div style={{ textAlign: 'center' }}>
            <div className="num" style={{ fontSize: 56, fontWeight: 700, letterSpacing: '-0.04em', lineHeight: 1, color: '#FBF9F5' }}>{mm}:{ss}</div>
            <div style={{ fontSize: 11, color: '#a39b8b', marginTop: 6 }}>restantes</div>
          </div>
        </ProgressRing>

        <div style={{ display: 'flex', gap: 12, marginTop: 28 }}>
          <button onClick={() => setT(s => Math.max(0, s - 10))} className="press" style={{
            width: 80, height: 80, borderRadius: 999,
            background: 'rgba(251,249,245,0.06)', border: '1px solid rgba(251,249,245,0.12)',
            color: '#FBF9F5', fontSize: 14, fontWeight: 700,
          }}>−10s</button>
          <button onClick={() => setT(s => s + 10)} className="press" style={{
            width: 80, height: 80, borderRadius: 999,
            background: 'rgba(251,249,245,0.06)', border: '1px solid rgba(251,249,245,0.12)',
            color: '#FBF9F5', fontSize: 14, fontWeight: 700,
          }}>+10s</button>
        </div>
      </div>

      <div style={{ padding: '0 20px 24px' }}>
        <div style={{
          background: 'rgba(251,249,245,0.06)',
          border: '1px solid rgba(251,249,245,0.12)',
          borderRadius: 18, padding: 16,
        }}>
          <div style={{ fontSize: 10, fontWeight: 700, letterSpacing: '0.18em', color: '#a39b8b' }}>PRÓXIMO EJERCICIO · SERIE {setIndex} DE {totalSets}</div>
          <div style={{ fontSize: 18, fontWeight: 700, marginTop: 6, letterSpacing: '-0.01em' }}>{nextEx.name}</div>
          <div style={{ display: 'flex', gap: 16, marginTop: 10, fontSize: 12, color: '#a39b8b' }}>
            <span>Reps <strong className="num" style={{ color: '#FBF9F5' }}>{nextEx.reps}</strong></span>
            <span>Peso <strong className="num" style={{ color: '#FBF9F5' }}>{nextEx.weight} kg</strong></span>
            <span>Descanso <strong className="num" style={{ color: '#FBF9F5' }}>1:30</strong></span>
          </div>
        </div>
      </div>
    </div>
  );
}

// Session completed
function WorkoutDoneScreen({ onClose, onShare }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <div style={{
          margin: '20px -20px 0', padding: '40px 20px 32px',
          background: 'linear-gradient(180deg, var(--c-primary-tint), var(--c-bg))',
          textAlign: 'center',
        }}>
          <div style={{
            width: 72, height: 72, borderRadius: 999, margin: '0 auto',
            background: 'var(--c-primary)',
            display: 'flex', alignItems: 'center', justifyContent: 'center',
          }}>
            <Icon name="check" size={42} color="#fff" strokeWidth={2.5} />
          </div>
          <h1 style={{ marginTop: 18, fontSize: 26, letterSpacing: '-0.02em' }}>¡Sesión completada!</h1>
          <div style={{ fontSize: 14, color: 'var(--c-text-sec)', marginTop: 6 }}>Tren superior · martes</div>
        </div>

        <div style={{ marginTop: 18 }}>
          <Card>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 14 }}>
              <Stat label="Racha" value="13" sub="días · +1" color="var(--c-primary-press)" />
              <Stat label="Puntos" value="+10" sub="ganados" />
              <Stat label="Tiempo" value="42" unit="min" />
              <Stat label="Ejercicios" value="8 / 8" />
            </div>
            <div className="divider" />
            <CoachQuote>
              Mantuviste los pesos de la semana pasada. La próxima subimos.
            </CoachQuote>
          </Card>
        </div>

        <SectionTitle>Resumen</SectionTitle>
        <div style={{ padding: 0 }}>
          <Card style={{ padding: '4px 14px' }}>
            <ListRow icon="dumbbell" title="8 ejercicios completados" sub="0 saltados" />
            <ListRow icon="clock"    title="16 series" sub="Ritmo medio · descansos respetados" />
            <ListRow icon="flame"    title="+10 puntos" sub="Racha 13 días · meta semanal 4/5" />
          </Card>
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onClose}>Listo</button>
        <button className="btn tertiary" onClick={onShare}>
          <Icon name="share" size={16} /> Compartir mi sesión
        </button>
      </ActionBar>
    </div>
  );
}

// Exercise technique detail
function ExerciseDetailScreen({ ex, onBack, onChange }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div className="scroll-y" style={{ flex: 1 }}>
        <div style={{ padding: '8px 20px 0' }}>
          <button onClick={onBack} className="press" style={{
            background: 'transparent', border: 0, color: 'var(--c-text-sec)',
            display: 'inline-flex', alignItems: 'center', gap: 4, fontSize: 14, fontWeight: 500, padding: 0,
          }}>
            <Icon name="chevron-left" size={18} /> Volver
          </button>
        </div>

        {/* video placeholder */}
        <div style={{ padding: '12px 20px 0' }}>
          <div className="imgph" style={{ height: 200, fontSize: 12, display: 'flex', alignItems: 'center', justifyContent: 'center', flexDirection: 'column', gap: 8 }}>
            <div style={{
              width: 56, height: 56, borderRadius: 999, background: 'rgba(30,26,22,0.6)',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Icon name="play" size={28} color="#fff" />
            </div>
            <div style={{ color: 'var(--c-text-sec)' }}>demostración · {ex?.name?.toLowerCase()}</div>
          </div>
        </div>

        <PageHeader
          eyebrow="Técnica · mancuernas"
          title={ex?.name || 'Press de pecho'}
          sub={`${ex?.tags || 'Pecho · tríceps'} · Nivel medio · Mancuernas`}
        />

        <div style={{ padding: '0 20px' }}>
          <Card>
            <div className="eyebrow">En tu rutina</div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 12, marginTop: 10 }}>
              <Stat label="Series" value={ex?.sets || 4} />
              <Stat label="Reps" value={ex?.reps || 12} />
              <Stat label="Peso" value={`${ex?.weight || 14}kg`} />
              <Stat label="Descanso" value="1:30" />
            </div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 10 }}>
              Usá un peso que te deje terminar la serie con buena forma.
            </div>
          </Card>
        </div>

        <SectionTitle>Cómo hacerlo</SectionTitle>
        <div style={{ padding: '0 20px' }}>
          <Card>
            {[
              'Acostate con la espalda firme y los pies apoyados.',
              'Subí las mancuernas sobre el pecho, sin bloquear los codos.',
              'Bajá controlado hasta sentir tensión en el pecho.',
              'Empujá hacia arriba sin perder estabilidad.',
            ].map((s, i) => (
              <div key={i} style={{ display: 'flex', gap: 12, padding: '10px 0', borderBottom: i < 3 ? '1px solid var(--c-border)' : 'none' }}>
                <div style={{
                  width: 26, height: 26, borderRadius: 8, flexShrink: 0,
                  background: 'var(--c-primary-tint)', color: 'var(--c-primary-press)',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontSize: 12, fontWeight: 700,
                }}>{i+1}</div>
                <div style={{ fontSize: 14, lineHeight: 1.45 }}>{s}</div>
              </div>
            ))}
          </Card>
        </div>

        <SectionTitle>Cuidá la técnica</SectionTitle>
        <div style={{ padding: '0 20px' }}>
          <Card>
            {[
              'No arqueés demasiado la espalda.',
              'No dejés caer las mancuernas rápido.',
              'Mantené las muñecas firmes.',
              'Si sentís dolor en hombro, bajá peso o cambiá ejercicio.',
            ].map((s, i, arr) => (
              <div key={i} style={{ display: 'flex', gap: 10, padding: '8px 0', borderBottom: i < arr.length - 1 ? '1px solid var(--c-border)' : 'none', fontSize: 13 }}>
                <div style={{ color: 'var(--c-ocre)' }}>•</div>
                <div style={{ lineHeight: 1.45 }}>{s}</div>
              </div>
            ))}
          </Card>
          <CoachQuote style={{ marginTop: 12 }}>
            En este ejercicio ganás más controlando la bajada que levantando con prisa.
          </CoachQuote>
        </div>

        <SectionTitle>Músculos trabajados</SectionTitle>
        <div style={{ padding: '0 20px 20px', display: 'flex', flexWrap: 'wrap', gap: 8 }}>
          <span className="tag primary">Pecho · principal</span>
          <span className="tag">Tríceps</span>
          <span className="tag">Hombros</span>
        </div>
      </div>

      <ActionBar>
        <button className="btn tertiary" onClick={() => onChange(ex)}>Cambiar ejercicio</button>
        <button className="btn ghost" onClick={onBack}>Volver a la rutina</button>
      </ActionBar>
    </div>
  );
}

// Change exercise sheet
function ChangeExerciseSheet({ ex, onClose, onPick }) {
  const [reason, setReason] = useState(null);
  const [picked, setPicked] = useState(null);
  const alternatives = [
    { id: 'a', name: 'Press en máquina',          tags: 'Hombros · tríceps', diff: 'Media', equip: 'Máquina', sub: 'Más estable para controlar el movimiento.', recommended: true },
    { id: 'b', name: 'Elevaciones laterales',     tags: 'Hombros',           diff: 'Fácil', equip: 'Mancuernas', sub: 'Menos carga sobre la articulación.' },
    { id: 'c', name: 'Press con mancuernas livianas', tags: 'Hombros',       diff: 'Media', equip: 'Mancuernas', sub: 'Permite ajustar mejor el rango de movimiento.' },
    { id: 'd', name: 'Face pulls',                tags: 'Hombro post · esp.',diff: 'Media', equip: 'Polea', sub: 'Buena opción si querés algo más controlado.' },
  ];

  return (
    <div style={{ padding: '12px 20px 24px' }}>
      <PageHeader title="Cambiar ejercicio" sub="Elegí una alternativa que mantenga el enfoque de hoy." />

      <Card>
        <div className="eyebrow">Ejercicio actual</div>
        <div style={{ fontSize: 16, fontWeight: 700, marginTop: 4 }}>{ex?.name || 'Press militar sentado'}</div>
        <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>
          {ex?.tags || 'Hombros'} · {ex?.sets || 4} series · {ex?.reps || 10} reps · Peso sugerido: <span className="num">{ex?.weight || 10} kg</span>
        </div>
        {ex?.warn && (
          <div style={{
            marginTop: 10, background: 'rgba(166,117,58,0.14)', borderRadius: 10, padding: '8px 10px',
            fontSize: 12, color: 'var(--c-ocre)', fontWeight: 600,
          }}>
            Cuidado con el hombro · podés usar una variante más cómoda sin perder el trabajo.
          </div>
        )}
      </Card>

      <div style={{ marginTop: 18 }}>
        <label className="label">¿Por qué querés cambiarlo?</label>
        <ChipGroup
          options={['Molestia', 'No tengo equipo', 'Muy difícil', 'No me gusta', 'Quiero otra variante']}
          value={reason}
          onChange={setReason}
          outline
        />
      </div>

      <CoachQuote style={{ marginTop: 16 }}>
        Te recomiendo una alternativa más cómoda para el hombro, sin perder el trabajo de fuerza.
      </CoachQuote>

      <SectionTitle>Alternativas recomendadas</SectionTitle>
      <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
        {alternatives.map(a => (
          <button
            key={a.id}
            className="press"
            onClick={() => setPicked(a.id)}
            style={{
              textAlign: 'left', width: '100%',
              background: picked === a.id ? 'var(--c-primary-tint)' : 'var(--c-surface)',
              border: `1px solid ${picked === a.id ? 'var(--c-primary)' : 'var(--c-border)'}`,
              borderRadius: 16, padding: 14,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, marginBottom: 4 }}>
              <div style={{ fontSize: 15, fontWeight: 700 }}>{a.name}</div>
              {a.recommended && <span className="tag primary" style={{ fontSize: 10 }}>Recomendada</span>}
            </div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginBottom: 6 }}>{a.tags}</div>
            <div style={{ fontSize: 13, marginBottom: 8 }}>{a.sub}</div>
            <div style={{ display: 'flex', gap: 12, fontSize: 11, color: 'var(--c-text-sec)' }}>
              <span>Dificultad: <strong style={{ color: 'var(--c-ink)' }}>{a.diff}</strong></span>
              <span>Equipo: <strong style={{ color: 'var(--c-ink)' }}>{a.equip}</strong></span>
            </div>
          </button>
        ))}
      </div>

      {picked && (
        <div style={{ marginTop: 18 }}>
          <Card style={{ background: 'var(--c-ocre-tint)', border: '1px solid var(--c-ocre)' }}>
            <div className="eyebrow" style={{ color: 'var(--c-ocre)' }}>Vas a cambiar</div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginTop: 8 }}>
              <div style={{ fontSize: 13, fontWeight: 700, flex: 1 }}>{ex?.name || 'Press militar sentado'}</div>
              <Icon name="arrow-right" size={18} color="var(--c-ocre)" />
              <div style={{ fontSize: 13, fontWeight: 700, flex: 1, textAlign: 'right' }}>
                {alternatives.find(a => a.id === picked).name}
              </div>
            </div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 8 }}>
              Mismo enfoque de hombros, con más estabilidad. No perdés el trabajo del día.
            </div>
          </Card>
        </div>
      )}

      <div style={{ marginTop: 18, display: 'flex', flexDirection: 'column', gap: 8 }}>
        <button className="btn" disabled={!picked} onClick={() => onPick(alternatives.find(a => a.id === picked))}
          style={{ opacity: picked ? 1 : 0.6 }}>
          Usar este ejercicio
        </button>
        <button className="btn ghost" onClick={onClose}>Cancelar cambio</button>
      </div>
    </div>
  );
}

Object.assign(window, {
  WorkoutPreviewScreen, WorkoutActiveScreen, RestScreen, WorkoutDoneScreen,
  ExerciseDetailScreen, ChangeExerciseSheet, EXERCISES,
});
