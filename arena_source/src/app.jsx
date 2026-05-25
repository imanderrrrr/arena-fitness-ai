// Root app — owns state machine, screen routing, modal stack.

const { useState: useS, useEffect: useE } = React;

// User profile defaults
const DEFAULT_USER = {
  nickname: 'Ander',
  sex: 'Hombre',
  age: 24,
  weight: 78,
  height: 175,
  activity: 'de_pie',
  injuries: ['Hombro'],
  health: [],
  notes: '',
  allergies: ['Ninguna'],
  goal: 'Bajar grasa',
  place: 'Gimnasio',
  days: 4,
  coach: 'Amigable y tranquilo',
};

function App() {
  // top-level flow: welcome → onboarding → main
  const [flow, setFlow] = useS('welcome'); // welcome | intro | s1 s2 s3 s4 | loading | ready | error | main
  const [data, setData] = useS(DEFAULT_USER);

  // main app state
  const [tab, setTab] = useS('inicio');
  const [stack, setStack] = useS([]); // sub-screens on top of tabs
  const [sheet, setSheet] = useS(null);
  const [fullScreen, setFullScreen] = useS(null);
  const [hasRivals, setHasRivals] = useS(false);

  // tweaks
  const t = useTweaks(/*EDITMODE-BEGIN*/{
    "showOnboarding": false,
    "darkStatus": false,
    "showCheats": true
  }/*EDITMODE-END*/);

  // Skip-onboarding handler
  const startOnboarding = () => setFlow('intro');
  const finishOnboarding = () => setFlow('main');

  const push = (screen) => setStack(s => [...s, screen]);
  const pop  = () => setStack(s => s.slice(0, -1));
  const reset = () => setStack([]);

  // Onboarding flow
  if (flow !== 'main') {
    return (
      <>
        {flow === 'welcome' && <WelcomeScreen onContinue={startOnboarding} />}
        {flow === 'intro'   && <OnboardingIntro onStart={() => setFlow('s1')} onBack={() => setFlow('welcome')} />}
        {flow === 's1' && <OnboardingStep1 data={data} setData={setData} onNext={() => setFlow('s2')} onBack={() => setFlow('intro')} />}
        {flow === 's2' && <OnboardingStep2 data={data} setData={setData} onNext={() => setFlow('s3')} onBack={() => setFlow('s1')} />}
        {flow === 's3' && <OnboardingStep3 data={data} setData={setData} onNext={() => setFlow('s4')} onBack={() => setFlow('s2')} />}
        {flow === 's4' && <OnboardingStep4 data={data} setData={setData} onNext={() => setFlow('loading')} onBack={() => setFlow('s3')} />}
        {flow === 'loading' && <PlanLoading data={data} onDone={() => setFlow('ready')} onError={() => setFlow('error')} />}
        {flow === 'error' && <PlanError onRetry={() => setFlow('loading')} onBack={() => setFlow('s1')} />}
        {flow === 'ready' && <PlanReady data={data} onContinue={() => setFlow('main')} />}
      </>
    );
  }

  // Sub-screen rendering on top of tab
  const current = stack[stack.length - 1];

  return (
    <div style={{ position: 'relative', height: '100%' }}>
      {/* Tab content (always rendered underneath) */}
      {!current && (
        <>
          {tab === 'inicio' && <InicioScreen
            data={data}
            hasRivals={hasRivals}
            onStartWorkout={() => push({ name: 'workout-active' })}
            onTab={setTab}
            onInvite={() => setSheet('invite')}
          />}
          {tab === 'rutina' && <RutinaScreen
            onStartWorkout={() => push({ name: 'workout-active' })}
            onViewExercises={() => push({ name: 'workout-preview' })}
            onCalendar={() => push({ name: 'calendar' })}
            onLibrary={() => push({ name: 'library' })}
            onHistory={() => push({ name: 'history' })}
            onAdjust={() => push({ name: 'adjust' })}
          />}
          {tab === 'nutricion' && <NutricionScreen
            onRegister={() => push({ name: 'register-food' })}
            onSuggestions={() => push({ name: 'suggestions' })}
            onSaved={() => push({ name: 'saved-recipes' })}
          />}
          {tab === 'liga' && <LigaScreen
            hasRivals={hasRivals}
            onInvite={() => setSheet('invite')}
            toggleRivals={() => setHasRivals(v => !v)}
          />}
          {tab === 'perfil' && <PerfilScreen
            data={data}
            onSub={(kind) => push({ name: 'profile-sub', kind })}
            onAdjust={() => push({ name: 'adjust' })}
            onLogout={() => setFlow('welcome')}
          />}
        </>
      )}

      {/* Sub-screens */}
      {current?.name === 'workout-preview' && (
        <FullScreen open>
          <WorkoutPreviewScreen
            onStart={() => { pop(); push({ name: 'workout-active' }); }}
            onBack={pop}
            onChange={(ex) => setSheet({ kind: 'change-ex', ex })}
            onDetail={(ex) => push({ name: 'exercise-detail', ex })}
          />
        </FullScreen>
      )}
      {current?.name === 'workout-active' && (
        <FullScreen open>
          <WorkoutActiveScreen
            onExit={pop}
            onChange={(ex) => setSheet({ kind: 'change-ex', ex })}
            onComplete={() => { reset(); push({ name: 'workout-done' }); }}
            onDetail={(ex) => push({ name: 'exercise-detail', ex })}
          />
        </FullScreen>
      )}
      {current?.name === 'workout-done' && (
        <FullScreen open>
          <WorkoutDoneScreen onClose={reset} onShare={() => {}} />
        </FullScreen>
      )}
      {current?.name === 'exercise-detail' && (
        <FullScreen open>
          <ExerciseDetailScreen ex={current.ex} onBack={pop} onChange={(ex) => setSheet({ kind: 'change-ex', ex })} />
        </FullScreen>
      )}

      {/* Nutrition stack */}
      {current?.name === 'register-food' && (
        <FullScreen open>
          <RegisterFoodScreen
            onPhoto={() => push({ name: 'photo-result' })}
            onSearch={() => push({ name: 'food-search' })}
            onManual={() => push({ name: 'food-manual' })}
            onRecipes={() => push({ name: 'saved-recipes' })}
            onBack={pop}
          />
        </FullScreen>
      )}
      {current?.name === 'photo-result' && (
        <FullScreen open>
          <PhotoResultScreen
            onSave={() => { reset(); push({ name: 'food-registered' }); }}
            onEdit={() => push({ name: 'food-edit' })}
            onRetake={pop}
            onBack={pop}
          />
        </FullScreen>
      )}
      {current?.name === 'food-edit' && (
        <FullScreen open>
          <EditFoodScreen onSave={() => { reset(); push({ name: 'food-registered' }); }} onBack={pop} />
        </FullScreen>
      )}
      {current?.name === 'food-manual' && (
        <FullScreen open>
          <ManualAddScreen onSave={() => { reset(); push({ name: 'food-registered' }); }} onBack={pop} />
        </FullScreen>
      )}
      {current?.name === 'food-search' && (
        <FullScreen open>
          <SearchFoodScreen onSave={() => { reset(); push({ name: 'food-registered' }); }} onBack={pop} />
        </FullScreen>
      )}
      {current?.name === 'food-registered' && (
        <FullScreen open>
          <FoodRegisteredScreen onClose={reset} onAnother={() => { reset(); push({ name: 'register-food' }); }} />
        </FullScreen>
      )}
      {current?.name === 'suggestions' && (
        <FullScreen open>
          <SuggestionsScreen
            onPick={(r) => push({ name: 'recipe-detail', recipe: r })}
            onBack={pop}
          />
        </FullScreen>
      )}
      {current?.name === 'recipe-detail' && (
        <FullScreen open>
          <RecipeDetailScreen recipe={current.recipe} onSave={() => { reset(); push({ name: 'food-registered' }); }} onBack={pop} />
        </FullScreen>
      )}
      {current?.name === 'saved-recipes' && (
        <FullScreen open>
          <SavedRecipesScreen
            onPick={(r) => push({ name: 'recipe-detail', recipe: r })}
            onMore={() => { reset(); push({ name: 'food-registered' }); }}
            onBack={pop}
          />
        </FullScreen>
      )}

      {/* Extras */}
      {current?.name === 'calendar'  && <FullScreen open><CalendarScreen onBack={pop} /></FullScreen>}
      {current?.name === 'history'   && <FullScreen open><HistoryScreen onBack={pop} /></FullScreen>}
      {current?.name === 'library'   && <FullScreen open><LibraryScreen onBack={pop} onDetail={(ex) => push({ name: 'exercise-detail', ex })} /></FullScreen>}
      {current?.name === 'adjust'    && <FullScreen open><AdjustRoutineScreen onSave={pop} onBack={pop} /></FullScreen>}
      {current?.name === 'upcoming'  && <FullScreen open><UpcomingScreen onBack={pop} onPick={() => push({ name: 'workout-preview' })} /></FullScreen>}
      {current?.name === 'progress'  && <FullScreen open><ProgressScreen onBack={pop} /></FullScreen>}
      {current?.name === 'invite-accepted' && <FullScreen open><InvitationAcceptedScreen onClose={reset} /></FullScreen>}

      {current?.name === 'profile-sub' && (
        <FullScreen open>
          <ProfileSubScreen
            kind={current.kind}
            data={data}
            setData={setData}
            onSave={pop}
            onBack={pop}
          />
        </FullScreen>
      )}

      {/* Bottom tab bar — only when no full-screen stack */}
      {!current && <TabBar active={tab} onChange={setTab} />}

      {/* Sheets */}
      <Sheet open={sheet === 'invite'} onClose={() => setSheet(null)} height="78%">
        <InviteSheet onClose={() => setSheet(null)} />
      </Sheet>
      <Sheet open={sheet?.kind === 'change-ex'} onClose={() => setSheet(null)} height="88%">
        <ChangeExerciseSheet ex={sheet?.ex} onClose={() => setSheet(null)} onPick={() => setSheet(null)} />
      </Sheet>

      {/* Tweaks panel */}
      <TweaksPanel>
        <TweakSection label="Demo · navegación">
          <TweakSelect label="Saltar a pantalla" value="" onChange={(v) => {
            if (!v) return;
            if (v === 'welcome') { setFlow('welcome'); return; }
            if (v === 'intro')   { setFlow('intro'); return; }
            if (v === 's1') { setFlow('s1'); return; }
            if (v === 's2') { setFlow('s2'); return; }
            if (v === 's3') { setFlow('s3'); return; }
            if (v === 's4') { setFlow('s4'); return; }
            if (v === 'loading') { setFlow('loading'); return; }
            if (v === 'ready') { setFlow('ready'); return; }
            if (v === 'error') { setFlow('error'); return; }
            // main app
            setFlow('main');
            if (['inicio','rutina','nutricion','liga','perfil'].includes(v)) {
              reset();
              setTab(v);
              return;
            }
            if (v === 'workout-preview') { reset(); push({ name: 'workout-preview' }); }
            else if (v === 'workout-active') { reset(); push({ name: 'workout-active' }); }
            else if (v === 'workout-done') { reset(); push({ name: 'workout-done' }); }
            else if (v === 'progress') { reset(); push({ name: 'progress' }); }
            else if (v === 'calendar') { reset(); push({ name: 'calendar' }); }
            else if (v === 'history') { reset(); push({ name: 'history' }); }
            else if (v === 'library') { reset(); push({ name: 'library' }); }
            else if (v === 'adjust') { reset(); push({ name: 'adjust' }); }
            else if (v === 'upcoming') { reset(); push({ name: 'upcoming' }); }
            else if (v === 'register-food') { reset(); push({ name: 'register-food' }); }
            else if (v === 'photo-result') { reset(); push({ name: 'photo-result' }); }
            else if (v === 'food-edit') { reset(); push({ name: 'food-edit' }); }
            else if (v === 'food-manual') { reset(); push({ name: 'food-manual' }); }
            else if (v === 'food-search') { reset(); push({ name: 'food-search' }); }
            else if (v === 'food-registered') { reset(); push({ name: 'food-registered' }); }
            else if (v === 'suggestions') { reset(); push({ name: 'suggestions' }); }
            else if (v === 'saved-recipes') { reset(); push({ name: 'saved-recipes' }); }
            else if (v === 'recipe-detail') { reset(); push({ name: 'recipe-detail', recipe: { type: 'DESAYUNO', t: 'Avena con banano y yogur', kcal: 420, min: 8 } }); }
            else if (v === 'invite-accepted') { reset(); push({ name: 'invite-accepted' }); }
            else if (v === 'invite') { setSheet('invite'); }
            else if (v === 'change-ex') { setSheet({ kind: 'change-ex', ex: { name: 'Press militar sentado', tags: 'Hombros', sets: 4, reps: 10, weight: 10, warn: true } }); }
            else if (v === 'sobre_vos') { reset(); push({ name: 'profile-sub', kind: 'sobre_vos' }); }
            else if (v === 'cuidado') { reset(); push({ name: 'profile-sub', kind: 'cuidado' }); }
            else if (v === 'alimentacion') { reset(); push({ name: 'profile-sub', kind: 'alimentacion' }); }
            else if (v === 'entrenamiento') { reset(); push({ name: 'profile-sub', kind: 'entrenamiento' }); }
          }} options={[
            { value: '', label: '— elegir —' },
            { value: 'welcome', label: 'Welcome' },
            { value: 'intro', label: 'Onboarding · intro' },
            { value: 's1', label: 'Onboarding · paso 1' },
            { value: 's2', label: 'Onboarding · paso 2' },
            { value: 's3', label: 'Onboarding · paso 3' },
            { value: 's4', label: 'Onboarding · paso 4' },
            { value: 'loading', label: 'Plan loading' },
            { value: 'ready', label: 'Plan ready' },
            { value: 'error', label: 'Plan error' },
            { value: 'inicio', label: 'Tab · Inicio' },
            { value: 'rutina', label: 'Tab · Rutina' },
            { value: 'nutricion', label: 'Tab · Nutrición' },
            { value: 'liga', label: 'Tab · Liga' },
            { value: 'perfil', label: 'Tab · Perfil' },
            { value: 'workout-preview', label: 'Rutina preview' },
            { value: 'workout-active', label: 'Workout · activo' },
            { value: 'workout-done', label: 'Workout · completado' },
            { value: 'change-ex', label: 'Cambiar ejercicio' },
            { value: 'register-food', label: 'Registrar comida' },
            { value: 'photo-result', label: 'Foto · resultado' },
            { value: 'food-edit', label: 'Editar datos' },
            { value: 'food-manual', label: 'Agregar manualmente' },
            { value: 'food-search', label: 'Buscar alimento' },
            { value: 'food-registered', label: 'Comida registrada' },
            { value: 'suggestions', label: 'Sugerencias' },
            { value: 'recipe-detail', label: 'Receta · detalle' },
            { value: 'saved-recipes', label: 'Recetas guardadas' },
            { value: 'progress', label: 'Progreso' },
            { value: 'calendar', label: 'Calendario' },
            { value: 'history', label: 'Historial' },
            { value: 'library', label: 'Biblioteca' },
            { value: 'adjust', label: 'Ajustar rutina' },
            { value: 'upcoming', label: 'Próximos entrenos' },
            { value: 'invite', label: 'Invitar · sheet' },
            { value: 'invite-accepted', label: 'Invitación aceptada' },
            { value: 'sobre_vos', label: 'Perfil · Sobre vos' },
            { value: 'cuidado', label: 'Perfil · Cuidado' },
            { value: 'alimentacion', label: 'Perfil · Alimentación' },
            { value: 'entrenamiento', label: 'Perfil · Entrenamiento' },
          ]} />
        </TweakSection>

        <TweakSection label="Estado">
          <TweakToggle label="Tengo rivales en la liga" value={hasRivals} onChange={setHasRivals} />
          <TweakButton label="Reiniciar (volver a welcome)" onClick={() => setFlow('welcome')} />
        </TweakSection>

        <TweakSection label="Identidad">
          <TweakText label="Nombre" value={data.nickname || ''} onChange={(v) => setData({ ...data, nickname: v })} />
        </TweakSection>
      </TweaksPanel>
    </div>
  );
}

window.App = App;
