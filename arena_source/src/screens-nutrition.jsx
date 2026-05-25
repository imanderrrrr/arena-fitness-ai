// Nutrition flow: register entry, photo result, edit, manual add, food search,
// suggestions list, saved recipes, recipe detail, food registered confirmation.

// ─── Register food — entry point ─────────────────────────────
function RegisterFoodScreen({ onPhoto, onSearch, onManual, onRecipes, onBack }) {
  const [meal, setMeal] = useState('Almuerzo');
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader
        eyebrow="Nueva entrada"
        title="Registrar comida"
        sub="Agregá lo que comiste y ajustamos tu día."
        back="Nutrición"
        onBack={onBack}
      />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px' }}>
        {/* Photo — recommended */}
        <Card dark style={{ padding: 18 }}>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div className="eyebrow" style={{ color: '#e0b18d' }}>Recomendado</div>
            <Icon name="sparkle" size={16} color="#E0561F" />
          </div>
          <div style={{ display: 'flex', alignItems: 'flex-start', gap: 12, marginTop: 12 }}>
            <div style={{
              width: 46, height: 46, borderRadius: 14,
              background: 'rgba(224,86,31,0.18)',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Icon name="camera" size={24} color="#F4B292" />
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 16, fontWeight: 700, letterSpacing: '-0.01em' }}>
                Tomar foto de mi comida
              </div>
              <div style={{ fontSize: 12, color: '#a39b8b', marginTop: 4, lineHeight: 1.45 }}>
                Sacá una foto y estimamos calorías y macros para que solo confirmés.
              </div>
            </div>
          </div>
          <button className="btn" style={{ marginTop: 14 }} onClick={onPhoto}>
            <Icon name="camera" size={18} color="#fff" /> Usar cámara
          </button>
          <div style={{ fontSize: 11, color: '#a39b8b', marginTop: 8, textAlign: 'center' }}>
            Podés editar el resultado antes de guardarlo.
          </div>
        </Card>

        <SectionTitle right={<span style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>3 opciones</span>}>
          Otras formas
        </SectionTitle>

        <div style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
          {[
            { i: 'search', t: 'Buscar alimento', s: 'Encontrá un alimento y elegí la porción.', go: onSearch },
            { i: 'book',   t: 'Desde recetas guardadas', s: 'Agregá rápido una receta que ya guardaste.', go: onRecipes },
            { i: 'edit',   t: 'Agregar manualmente', s: 'Escribí nombre, calorías y porción.', go: onManual },
          ].map(opt => (
            <Card key={opt.t} onClick={opt.go} style={{ padding: 14, display: 'flex', alignItems: 'center', gap: 12 }}>
              <div style={{
                width: 38, height: 38, borderRadius: 12,
                background: 'var(--c-inset)',
                display: 'flex', alignItems: 'center', justifyContent: 'center',
              }}>
                <Icon name={opt.i} size={18} color="var(--c-ink)" />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontWeight: 700, fontSize: 14 }}>{opt.t}</div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{opt.s}</div>
              </div>
              <Icon name="chevron-right" size={18} color="var(--c-text-faint)" />
            </Card>
          ))}
        </div>

        <SectionTitle right={<span style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>según la hora</span>}>
          ¿Dónde lo registramos?
        </SectionTitle>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 8 }}>
          {[
            { k: 'Desayuno', h: '08:00' },
            { k: 'Almuerzo', h: '13:00' },
            { k: 'Cena',     h: '20:30' },
            { k: 'Snack',    h: '17:00' },
          ].map(m => (
            <button
              key={m.k}
              onClick={() => setMeal(m.k)}
              className="press"
              style={{
                background: meal === m.k ? 'var(--c-primary-tint)' : 'var(--c-surface)',
                border: `1px solid ${meal === m.k ? 'var(--c-primary)' : 'var(--c-border)'}`,
                borderRadius: 14, padding: 14, textAlign: 'left',
              }}
            >
              <div style={{ fontWeight: 700, fontSize: 14 }}>{m.k}</div>
              <div className="num" style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{m.h}</div>
            </button>
          ))}
        </div>
      </div>

      <ActionBar>
        <button className="btn tertiary" onClick={onManual}>Continuar manualmente</button>
      </ActionBar>
    </div>
  );
}

// ─── Photo result ────────────────────────────────────────────
function PhotoResultScreen({ onSave, onEdit, onRetake, onBack }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div className="scroll-y" style={{ flex: 1 }}>
        <div style={{ padding: '8px 20px 0', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <button onClick={onBack} className="press" style={{
            background: 'transparent', border: 0, color: 'var(--c-text-sec)',
            display: 'inline-flex', alignItems: 'center', gap: 4, fontSize: 14, fontWeight: 500,
          }}>
            <Icon name="chevron-left" size={18} /> Volver
          </button>
          <GhostBtn onClick={onRetake}>Tomar otra</GhostBtn>
        </div>

        {/* Photo placeholder */}
        <div style={{ padding: '12px 20px 0' }}>
          <div className="imgph" style={{
            height: 220, fontSize: 12, position: 'relative',
            background: 'linear-gradient(135deg, #c9b89a, #a89a82)',
          }}>
            <div style={{ position: 'absolute', top: 10, left: 10 }}>
              <span className="tag" style={{ background: 'rgba(30,26,22,0.6)', color: '#FBF9F5', backdropFilter: 'blur(8px)' }}>
                <Icon name="camera" size={12} color="#fff" /> foto
              </span>
            </div>
            <div style={{ position: 'absolute', bottom: 10, right: 10 }}>
              <span className="tag ok">Coincidencia alta</span>
            </div>
          </div>
        </div>

        <PageHeader
          eyebrow="Revisión"
          title="Esto es lo que encontramos"
          sub="Revisá los datos antes de registrarlo."
        />

        <div style={{ padding: '0 20px' }}>
          <Card>
            <div className="eyebrow">Almuerzo · coincidencia alta</div>
            <div style={{ fontSize: 18, fontWeight: 700, marginTop: 6, letterSpacing: '-0.01em' }}>
              Pollo con arroz y vegetales
            </div>
            <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 4 }}>
              Ajustamos estos datos según lo que se ve en la imagen.
            </div>

            <div style={{
              display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 8,
              marginTop: 14,
            }}>
              {[
                { l: 'KCAL', v: '620' },
                { l: 'PROT.', v: '42g' },
                { l: 'CARBS', v: '68g' },
                { l: 'GRASAS', v: '18g' },
              ].map(s => (
                <div key={s.l} style={{
                  background: 'var(--c-inset)', borderRadius: 12, padding: 10,
                  textAlign: 'center',
                }}>
                  <div style={{ fontSize: 9, fontWeight: 700, letterSpacing: '0.14em', color: 'var(--c-text-sec)' }}>{s.l}</div>
                  <div className="num" style={{ fontSize: 16, fontWeight: 700, marginTop: 4, letterSpacing: '-0.01em' }}>{s.v}</div>
                </div>
              ))}
            </div>

            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: 14, padding: '12px 0 0', borderTop: '1px solid var(--c-border)' }}>
              <div>
                <div className="eyebrow">Porción</div>
                <div style={{ fontSize: 14, fontWeight: 700, marginTop: 2 }}>1 plato</div>
              </div>
              <GhostBtn onClick={onEdit}>Editar</GhostBtn>
            </div>

            <div style={{ marginTop: 14, padding: '12px 0 0', borderTop: '1px solid var(--c-border)' }}>
              <div className="eyebrow">Componentes</div>
              <div style={{ fontSize: 14, marginTop: 4 }}>Pollo, arroz, vegetales salteados</div>
            </div>
          </Card>
        </div>

        <SectionTitle>Tipo de comida</SectionTitle>
        <div style={{ padding: '0 20px' }}>
          <ChipGroup options={['Desayuno', 'Almuerzo', 'Cena', 'Snack']} value="Almuerzo" onChange={() => {}} outline />
          <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 8 }}>
            Detectado por la hora. Si algo no coincide, podés editarlo antes de guardar.
          </div>
        </div>

        <div style={{ padding: '20px 20px 8px' }}>
          <CoachQuote>
            Mantené la calma con el arroz — está dentro de tu objetivo.
          </CoachQuote>
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onSave}>Registrar comida</button>
        <button className="btn ghost" onClick={onEdit}>Editar datos</button>
      </ActionBar>
    </div>
  );
}

// ─── Edit data ───────────────────────────────────────────────
function EditFoodScreen({ onSave, onBack }) {
  const [type, setType] = useState('Almuerzo');
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader
        eyebrow="Corrección"
        title="Editar datos"
        sub="Ajustá lo necesario antes de registrarlo."
        back="Volver"
        onBack={onBack}
      />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px', display: 'flex', flexDirection: 'column', gap: 18 }}>
        <div>
          <label className="label">Nombre de la comida</label>
          <input className="input" defaultValue="Pollo con arroz y vegetales" />
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '2fr 1fr', gap: 10 }}>
          <div>
            <label className="label">Porción</label>
            <input className="input" defaultValue="1 plato" />
          </div>
          <div>
            <label className="label">Gramos</label>
            <input className="input" defaultValue="320" />
          </div>
        </div>

        <div>
          <label className="label">Tipo de comida</label>
          <ChipGroup options={['Desayuno', 'Almuerzo', 'Cena', 'Snack']} value={type} onChange={setType} outline />
        </div>

        <div>
          <label className="label">Datos nutricionales · tocá una tarjeta para editar</label>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 8 }}>
            {[
              { l: 'CALORÍAS', v: '620 kcal' },
              { l: 'PROTEÍNA', v: '42 g' },
              { l: 'CARBOS',   v: '68 g' },
              { l: 'GRASAS',   v: '18 g' },
            ].map(s => (
              <button key={s.l} className="press" style={{
                background: 'var(--c-surface)', border: '1px solid var(--c-border)',
                borderRadius: 14, padding: 12, textAlign: 'left',
              }}>
                <div style={{ fontSize: 9, fontWeight: 700, letterSpacing: '0.14em', color: 'var(--c-text-sec)' }}>{s.l}</div>
                <div className="num" style={{ fontSize: 18, fontWeight: 700, marginTop: 2, letterSpacing: '-0.01em' }}>{s.v}</div>
              </button>
            ))}
          </div>
        </div>

        <div>
          <label className="label">Componentes</label>
          <input className="input" defaultValue="Pollo, arroz, vegetales salteados" />
          <div style={{ fontSize: 11, color: 'var(--c-text-faint)', marginTop: 4 }}>
            Separá los ingredientes principales con coma.
          </div>
        </div>

        <Card>
          <div className="eyebrow">Ayúdanos a mejorar</div>
          <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 6, lineHeight: 1.45 }}>
            Si el resultado no era correcto, contanos qué era realmente.
          </div>
          <textarea className="textarea" style={{ marginTop: 10 }} placeholder="Ej: pollo a la plancha con arroz blanco y vegetales…" />
          <label style={{ display: 'flex', alignItems: 'center', gap: 8, marginTop: 10, fontSize: 13 }}>
            <div style={{
              width: 36, height: 20, borderRadius: 999, background: 'var(--c-primary)',
              padding: 2, display: 'flex', justifyContent: 'flex-end',
            }}>
              <div style={{ width: 16, height: 16, borderRadius: 999, background: '#fff' }} />
            </div>
            Compartir esta corrección para mejorar futuras estimaciones
          </label>
        </Card>
      </div>

      <ActionBar>
        <button className="btn" onClick={onSave}>Guardar y registrar</button>
        <button className="btn ghost" onClick={onBack}>Cancelar cambios</button>
      </ActionBar>
    </div>
  );
}

// ─── Manual add ──────────────────────────────────────────────
function ManualAddScreen({ onSave, onBack }) {
  const [type, setType] = useState('Almuerzo');
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader
        eyebrow="Entrada manual"
        title="Agregar manualmente"
        sub="Completá los datos de tu comida y la sumamos a tu día."
        back="Volver"
        onBack={onBack}
      />

      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 20px', display: 'flex', flexDirection: 'column', gap: 18 }}>
        <div>
          <label className="label">Nombre de la comida</label>
          <input className="input" placeholder="Ej: pollo con arroz y vegetales" />
        </div>

        <div>
          <label className="label">Tipo de comida</label>
          <ChipGroup options={['Desayuno', 'Almuerzo', 'Cena', 'Snack']} value={type} onChange={setType} outline />
        </div>

        <div>
          <label className="label">Porción</label>
          <input className="input" placeholder="Ej: 1 taza, 2 unidades, 1 plato" />
        </div>

        <div>
          <label className="label">Datos nutricionales · estimación opcional</label>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 8 }}>
            <input className="input num" placeholder="Calorías" />
            <input className="input num" placeholder="Proteína (g)" />
            <input className="input num" placeholder="Carbos (g)" />
            <input className="input num" placeholder="Grasas (g)" />
          </div>
        </div>

        <div>
          <label className="label">Componentes <span style={{ color: 'var(--c-text-faint)', fontWeight: 400 }}>· opcional</span></label>
          <input className="input" placeholder="Ej: pollo, arroz integral, vegetales salteados" />
        </div>

        <div style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>
          No hace falta que todo sea exacto. Una estimación también ayuda.
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onSave}>Guardar y registrar</button>
        <button className="btn ghost" onClick={onBack}>Cancelar</button>
      </ActionBar>
    </div>
  );
}

// ─── Search food ─────────────────────────────────────────────
function SearchFoodScreen({ onSave, onBack }) {
  const [q, setQ] = useState('arroz');
  const [picked, setPicked] = useState('Arroz blanco cocido');
  const [meal, setMeal] = useState('Almuerzo');

  const items = [
    { name: 'Arroz blanco cocido',   por: '1 taza · 100 g', kcal: 130 },
    { name: 'Arroz integral cocido', por: '1 taza · 100 g', kcal: 123 },
    { name: 'Arroz con vegetales',   por: '1 plato · 180 g', kcal: 210 },
  ];

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader
        eyebrow="Búsqueda"
        title="Buscar alimento"
        sub="Elegí un alimento y ajustá la porción."
        back="Volver"
        onBack={onBack}
      />

      <div style={{ padding: '0 20px' }}>
        <div style={{ position: 'relative' }}>
          <div style={{ position: 'absolute', left: 14, top: '50%', transform: 'translateY(-50%)' }}>
            <Icon name="search" size={18} color="var(--c-text-faint)" />
          </div>
          <input
            className="input"
            value={q}
            onChange={e => setQ(e.target.value)}
            placeholder="Buscar alimento, comida o marca…"
            style={{ paddingLeft: 40, paddingRight: 56 }}
          />
          {q && (
            <button onClick={() => setQ('')} className="press" style={{
              position: 'absolute', right: 8, top: '50%', transform: 'translateY(-50%)',
              background: 'var(--c-inset)', border: 0, borderRadius: 999,
              width: 28, height: 28, display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <Icon name="x" size={14} />
            </button>
          )}
        </div>
      </div>

      <div className="scroll-y" style={{ flex: 1, padding: '14px 20px 24px' }}>
        <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginBottom: 6 }}>Búsquedas frecuentes</div>
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', marginBottom: 14 }}>
          {['Arroz','Pollo','Huevo','Banano','Yogur'].map(t => (
            <button key={t} className="chip" style={{ fontSize: 12 }} onClick={() => setQ(t.toLowerCase())}>{t}</button>
          ))}
        </div>

        <div className="eyebrow" style={{ marginBottom: 8 }}>Resultados · 3 alimentos</div>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
          {items.map(it => (
            <button
              key={it.name}
              onClick={() => setPicked(it.name)}
              className="press"
              style={{
                textAlign: 'left', width: '100%',
                background: picked === it.name ? 'var(--c-primary-tint)' : 'var(--c-surface)',
                border: `1px solid ${picked === it.name ? 'var(--c-primary)' : 'var(--c-border)'}`,
                borderRadius: 14, padding: 12,
                display: 'flex', alignItems: 'center', gap: 12,
              }}
            >
              <div style={{ flex: 1 }}>
                <div style={{ fontWeight: 700, fontSize: 14 }}>{it.name}</div>
                <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{it.por}</div>
              </div>
              <div className="num" style={{ fontSize: 14, fontWeight: 700 }}>{it.kcal}<span style={{ fontSize: 10, color: 'var(--c-text-sec)', marginLeft: 2 }}>kcal</span></div>
            </button>
          ))}
        </div>

        <SectionTitle>Porción</SectionTitle>
        <Card>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginBottom: 12 }}>
            {['½ taza','1 taza','2 tazas','1 plato'].map((p, i) => (
              <button key={p} className={`chip ${i === 1 ? 'active' : 'outline'}`} style={{ fontSize: 13 }}>{p}</button>
            ))}
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 8 }}>
            {[
              { l: 'KCAL', v: '205' },
              { l: 'PROT.', v: '4g' },
              { l: 'CARB.', v: '45g' },
              { l: 'GRAS.', v: '0.4g' },
            ].map(s => (
              <div key={s.l} style={{
                background: 'var(--c-inset)', borderRadius: 12, padding: 10, textAlign: 'center',
              }}>
                <div style={{ fontSize: 9, fontWeight: 700, letterSpacing: '0.14em', color: 'var(--c-text-sec)' }}>{s.l}</div>
                <div className="num" style={{ fontSize: 15, fontWeight: 700, marginTop: 2 }}>{s.v}</div>
              </div>
            ))}
          </div>
        </Card>

        <SectionTitle>¿Dónde lo registramos?</SectionTitle>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(2, 1fr)', gap: 8 }}>
          {[
            { k: 'Desayuno', h: '08:00' },
            { k: 'Almuerzo', h: '13:00' },
            { k: 'Cena',     h: '20:30' },
            { k: 'Snack',    h: '17:00' },
          ].map(m => (
            <button
              key={m.k}
              onClick={() => setMeal(m.k)}
              className="press"
              style={{
                background: meal === m.k ? 'var(--c-primary-tint)' : 'var(--c-surface)',
                border: `1px solid ${meal === m.k ? 'var(--c-primary)' : 'var(--c-border)'}`,
                borderRadius: 14, padding: 14, textAlign: 'left',
              }}
            >
              <div style={{ fontWeight: 700, fontSize: 14 }}>{m.k}</div>
              <div className="num" style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>{m.h}</div>
            </button>
          ))}
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onSave}>Guardar y registrar</button>
      </ActionBar>
    </div>
  );
}

// ─── Suggestions ─────────────────────────────────────────────
function SuggestionsScreen({ onPick, onBack }) {
  const [filter, setFilter] = useState('Todas');
  const tabs = ['Todas', 'Desayuno', 'Almuerzo', 'Cena', 'Snack'];
  const recipes = [
    { type: 'DESAYUNO',  t: 'Avena con banano y yogur',   sub: 'Buena para arrancar con energía y proteína.', min: 8,  kcal: 420 },
    { type: 'ALMUERZO',  t: 'Pollo, arroz y vegetales',   sub: 'Simple, completo y fácil de ajustar.',        min: 25, kcal: 620 },
    { type: 'CENA',      t: 'Tortilla con huevo y ensalada', sub: 'Liviana, rápida y suficiente para cerrar el día.', min: 15, kcal: 480 },
    { type: 'SNACK',     t: 'Fruta con nueces',           sub: 'Para evitar el bajón de media tarde.',         min: 3,  kcal: 180 },
  ];
  const filtered = filter === 'Todas' ? recipes : recipes.filter(r => r.type === filter.toUpperCase());

  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader
        eyebrow="Guardadas · 6"
        title="Sugerencias del coach"
        sub="Ideas para comer mejor sin complicarte."
        back="Nutrición"
        onBack={onBack}
      />

      <div style={{ padding: '0 20px' }}>
        <CoachQuote tone="ocre">
          Para tu objetivo de hoy. Elegí una opción para ver ingredientes y preparación.
        </CoachQuote>
      </div>

      <div style={{ display: 'flex', gap: 8, overflowX: 'auto', margin: '16px -20px 4px', padding: '0 20px' }}>
        {tabs.map(t => (
          <button
            key={t}
            className={`chip ${filter === t ? 'active' : 'outline'}`}
            onClick={() => setFilter(t)}
            style={{ flexShrink: 0 }}
          >{t}</button>
        ))}
      </div>

      <div className="scroll-y" style={{ flex: 1, padding: '12px 20px 24px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {filtered.map(r => (
          <Card key={r.t} onClick={() => onPick(r)} style={{ padding: 14, display: 'flex', alignItems: 'center', gap: 12 }}>
            <div className="imgph" style={{ width: 64, height: 64, fontSize: 9, textAlign: 'center', padding: 4 }}>
              {r.type.toLowerCase()}
            </div>
            <div style={{ flex: 1, minWidth: 0 }}>
              <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
                <div className="eyebrow">{r.type}</div>
                <div style={{ fontSize: 11, fontWeight: 700, color: 'var(--c-primary-press)' }}>{r.kcal} kcal</div>
              </div>
              <div style={{ fontWeight: 700, fontSize: 14, marginTop: 2, letterSpacing: '-0.01em' }}>{r.t}</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{r.sub}</div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginTop: 6, fontSize: 11, color: 'var(--c-text-sec)' }}>
                <Icon name="clock" size={11} /> {r.min} min
              </div>
            </div>
          </Card>
        ))}
      </div>
    </div>
  );
}

// ─── Recipe detail ───────────────────────────────────────────
function RecipeDetailScreen({ recipe, onSave, onBack }) {
  const r = recipe || { type: 'DESAYUNO', t: 'Avena con banano y yogur', kcal: 420, min: 8 };
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div className="scroll-y" style={{ flex: 1 }}>
        <div style={{ padding: '8px 20px 0' }}>
          <button onClick={onBack} className="press" style={{
            background: 'transparent', border: 0, color: 'var(--c-text-sec)',
            display: 'inline-flex', alignItems: 'center', gap: 4, fontSize: 14, fontWeight: 500,
          }}>
            <Icon name="chevron-left" size={18} /> Sugerencias
          </button>
        </div>

        <div style={{ padding: '12px 20px 0' }}>
          <div className="imgph" style={{ height: 180, fontSize: 12 }}>{r.type.toLowerCase()} · foto</div>
        </div>

        <PageHeader
          eyebrow={`Sugerencia del coach · ${r.type.toLowerCase()} · ${r.kcal} kcal · ${r.min} min`}
          title={r.t}
          sub="Una opción rápida para empezar el día con energía y buena base de proteína."
        />

        <div style={{ padding: '0 20px' }}>
          <Card>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 8 }}>
              {[
                { l: 'KCAL',   v: r.kcal },
                { l: 'PROT.',  v: '24g' },
                { l: 'CARB.',  v: '58g' },
                { l: 'GRAS.',  v: '11g' },
              ].map(s => (
                <div key={s.l} style={{
                  background: 'var(--c-inset)', borderRadius: 12, padding: 10, textAlign: 'center',
                }}>
                  <div style={{ fontSize: 9, fontWeight: 700, letterSpacing: '0.14em', color: 'var(--c-text-sec)' }}>{s.l}</div>
                  <div className="num" style={{ fontSize: 15, fontWeight: 700, marginTop: 2 }}>{s.v}</div>
                </div>
              ))}
            </div>
          </Card>
        </div>

        <SectionTitle right={<span style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>5 elementos</span>}>
          Ingredientes
        </SectionTitle>
        <div style={{ padding: '0 20px' }}>
          <Card style={{ padding: '4px 16px' }}>
            {[
              ['Avena', '40 g'],
              ['Banano', '1 unidad'],
              ['Yogur natural', '150 g'],
              ['Canela', 'a gusto'],
              ['Miel', 'opcional'],
            ].map(([n, q], i, arr) => (
              <div key={n} style={{
                display: 'flex', justifyContent: 'space-between',
                padding: '10px 0',
                borderBottom: i < arr.length - 1 ? '1px solid var(--c-border)' : 'none',
                fontSize: 14,
              }}>
                <span>{n}</span>
                <span style={{ color: 'var(--c-text-sec)' }} className="num">{q}</span>
              </div>
            ))}
          </Card>
        </div>

        <SectionTitle right={<span style={{ fontSize: 12, color: 'var(--c-text-sec)' }}>4 pasos · 8 min</span>}>
          Preparación
        </SectionTitle>
        <div style={{ padding: '0 20px' }}>
          <Card>
            {[
              'Mezclá la avena con el yogur en un bowl.',
              'Agregá el banano en rodajas finas por arriba.',
              'Sumá canela y un poco de miel si querés un toque dulce.',
              'Dejá reposar unos minutos o comelo al momento.',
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

          <CoachQuote style={{ marginTop: 12 }}>
            Si entrenás temprano, esta opción te da energía sin caer pesada.
          </CoachQuote>
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onSave}>Registrar esta comida</button>
        <button className="btn ghost">Guardar receta</button>
      </ActionBar>
    </div>
  );
}

// ─── Saved recipes ───────────────────────────────────────────
function SavedRecipesScreen({ onPick, onBack, onMore }) {
  const recipes = [
    { type: 'DESAYUNO', t: 'Avena con banano y yogur',   sub: 'Rápida, práctica y buena para empezar el día.', min: 8,  kcal: 420 },
    { type: 'ALMUERZO', t: 'Pollo, arroz y vegetales',   sub: 'Una base completa para días de entrenamiento.', min: 25, kcal: 620 },
    { type: 'CENA',     t: 'Tortilla con huevo y ensalada', sub: 'Liviana y fácil para cerrar el día.',         min: 15, kcal: 480 },
    { type: 'SNACK',    t: 'Fruta con nueces',           sub: 'Simple para mantener energía entre comidas.',    min: 3,  kcal: 180 },
  ];
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <PageHeader
        eyebrow="Guardadas"
        title="Recetas guardadas"
        sub="Tus opciones favoritas para repetir cuando querás."
        back="Nutrición"
        onBack={onBack}
      />

      <div style={{ padding: '0 20px' }}>
        <Card>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
            <div style={{
              width: 44, height: 44, borderRadius: 14, background: 'var(--c-primary-tint)',
              display: 'flex', alignItems: 'center', justifyContent: 'center',
            }}>
              <span className="num" style={{ fontSize: 18, fontWeight: 800, color: 'var(--c-primary-press)' }}>6</span>
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ fontWeight: 700, fontSize: 14 }}>Tenés 6 recetas guardadas</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>
                Registralas rápido o abrilas para ver el detalle.
              </div>
            </div>
          </div>
        </Card>
      </div>

      <div className="scroll-y" style={{ flex: 1, padding: '16px 20px 24px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {recipes.map(r => (
          <Card key={r.t} style={{ padding: 14, display: 'flex', alignItems: 'center', gap: 12 }}>
            <div className="imgph" style={{ width: 64, height: 64, fontSize: 9, textAlign: 'center', padding: 4 }} onClick={() => onPick(r)}>
              {r.type.toLowerCase()}
            </div>
            <div style={{ flex: 1, minWidth: 0 }} onClick={() => onPick(r)}>
              <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
                <div className="eyebrow">{r.type}</div>
                <div style={{ fontSize: 11, fontWeight: 700, color: 'var(--c-primary-press)' }}>{r.kcal} kcal</div>
              </div>
              <div style={{ fontWeight: 700, fontSize: 14, marginTop: 2, letterSpacing: '-0.01em' }}>{r.t}</div>
              <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{r.sub}</div>
            </div>
            <button className="btn sm" style={{ width: 'auto', padding: '0 12px', height: 36 }} onClick={() => onMore?.()}>
              <Icon name="plus" size={14} color="#fff" /> Registrar
            </button>
          </Card>
        ))}

        <button className="btn ghost" style={{ marginTop: 12 }}>Ver más sugerencias</button>
      </div>
    </div>
  );
}

// ─── Food registered confirmation ────────────────────────────
function FoodRegisteredScreen({ onClose, onAnother }) {
  return (
    <div className="arena-app" style={{ minHeight: '100%', display: 'flex', flexDirection: 'column' }}>
      <div className="scroll-y" style={{ flex: 1, padding: '0 20px 24px' }}>
        <div style={{
          margin: '20px -20px 0', padding: '36px 20px 28px',
          background: 'linear-gradient(180deg, rgba(60,140,90,0.18), var(--c-bg))',
          textAlign: 'center',
        }}>
          <div style={{
            width: 64, height: 64, borderRadius: 999, margin: '0 auto',
            background: 'var(--c-success)',
            display: 'flex', alignItems: 'center', justifyContent: 'center',
          }}>
            <Icon name="check" size={36} color="#fff" strokeWidth={2.5} />
          </div>
          <h1 style={{ marginTop: 16, fontSize: 24, letterSpacing: '-0.02em' }}>Comida registrada</h1>
          <div style={{ fontSize: 14, color: 'var(--c-text-sec)', marginTop: 6, maxWidth: 280, marginInline: 'auto' }}>
            Agregamos <strong style={{ color: 'var(--c-ink)' }}>Pollo con arroz y vegetales</strong> a tu almuerzo.
          </div>
        </div>

        <div style={{ marginTop: 18 }}>
          <Card>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 8 }}>
              {[
                { l: 'KCAL',   v: '620' },
                { l: 'PROT.',  v: '42g' },
                { l: 'CARB.',  v: '68g' },
                { l: 'GRAS.',  v: '18g' },
              ].map(s => (
                <div key={s.l} style={{
                  background: 'var(--c-inset)', borderRadius: 12, padding: 10, textAlign: 'center',
                }}>
                  <div style={{ fontSize: 9, fontWeight: 700, letterSpacing: '0.14em', color: 'var(--c-text-sec)' }}>{s.l}</div>
                  <div className="num" style={{ fontSize: 16, fontWeight: 700, marginTop: 2 }}>{s.v}</div>
                </div>
              ))}
            </div>
          </Card>
        </div>
      </div>

      <ActionBar>
        <button className="btn" onClick={onClose}>Volver a Nutrición</button>
        <button className="btn ghost" onClick={onAnother}>Registrar otra comida</button>
      </ActionBar>
    </div>
  );
}

Object.assign(window, {
  RegisterFoodScreen, PhotoResultScreen, EditFoodScreen, ManualAddScreen,
  SearchFoodScreen, SuggestionsScreen, RecipeDetailScreen, SavedRecipesScreen,
  FoodRegisteredScreen,
});
