// Shared UI for the arena prototype.
// All components are pushed to window at the end of file so other Babel files can use them.

const { useState, useEffect, useRef, useMemo, useCallback } = React;

// ─── App header (large title + subtitle) ─────────────────────
function PageHeader({ title, sub, eyebrow, right, back, onBack }) {
  return (
    <div className="app-header" style={{ paddingTop: back ? 0 : 8 }}>
      {back && (
        <button
          onClick={onBack}
          style={{
            background: 'transparent', border: 0, color: 'var(--c-text-sec)',
            display: 'inline-flex', alignItems: 'center', gap: 6,
            padding: '4px 0 12px', fontSize: 14, fontWeight: 500,
          }}
        >
          <Icon name="chevron-left" size={18} />
          <span>{typeof back === 'string' ? back : 'Atrás'}</span>
        </button>
      )}
      <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', gap: 12 }}>
        <div style={{ flex: 1 }}>
          {eyebrow && <div className="eyebrow" style={{ marginBottom: 6 }}>{eyebrow}</div>}
          <h1>{title}</h1>
          {sub && <p className="sub">{sub}</p>}
        </div>
        {right}
      </div>
    </div>
  );
}

// ─── Generic press button (link-style) ───────────────────────
function GhostBtn({ children, onClick, style = {} }) {
  return (
    <button
      className="press"
      onClick={onClick}
      style={{
        background: 'transparent', border: 0,
        color: 'var(--c-primary-press)', fontWeight: 600, fontSize: 14,
        padding: 0, ...style,
      }}
    >
      {children}
    </button>
  );
}

// ─── Section title ───────────────────────────────────────────
function SectionTitle({ children, right }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'baseline', justifyContent: 'space-between',
      margin: '24px 20px 10px',
    }}>
      <div className="eyebrow">{children}</div>
      {right}
    </div>
  );
}

// ─── Chip group ──────────────────────────────────────────────
function ChipGroup({ options, value, onChange, multi = false, outline = false }) {
  const isActive = (opt) => multi ? (value || []).includes(opt) : value === opt;
  const toggle = (opt) => {
    if (multi) {
      const arr = value || [];
      onChange(arr.includes(opt) ? arr.filter(x => x !== opt) : [...arr, opt]);
    } else {
      onChange(opt);
    }
  };
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 8 }}>
      {options.map(opt => (
        <button
          key={opt}
          className={`chip ${outline ? 'outline' : ''} ${isActive(opt) ? 'active' : ''}`}
          onClick={() => toggle(opt)}
          type="button"
        >
          {opt}
        </button>
      ))}
    </div>
  );
}

// ─── Coach quote ─────────────────────────────────────────────
function CoachQuote({ children, tone = 'tint' }) {
  const bgs = {
    tint: 'var(--c-primary-tint)',
    ocre: 'var(--c-ocre-tint)',
    carbon: 'var(--c-carbon)',
  };
  const fg = tone === 'carbon' ? 'rgba(251,249,245,0.9)' : 'var(--c-ink)';
  const tag = tone === 'carbon' ? '#e0b18d' : 'var(--c-primary-press)';
  return (
    <div className="coach" style={{ background: bgs[tone], color: fg }}>
      <span className="coach-tag" style={{ color: tag }}>Coach</span>
      <div style={{ fontSize: 14, lineHeight: 1.45 }}>{children}</div>
    </div>
  );
}

// ─── Card ────────────────────────────────────────────────────
function Card({ children, style = {}, dark = false, onClick }) {
  return (
    <div
      onClick={onClick}
      className={onClick ? 'press' : ''}
      style={{
        background: dark ? 'var(--c-carbon)' : 'var(--c-surface)',
        color: dark ? 'var(--c-surface)' : 'var(--c-ink)',
        border: dark ? 'none' : '1px solid var(--c-border)',
        borderRadius: 'var(--r-card)',
        padding: 18,
        cursor: onClick ? 'pointer' : undefined,
        ...style,
      }}
    >
      {children}
    </div>
  );
}

// ─── Big stat ────────────────────────────────────────────────
function Stat({ label, value, unit, sub, color = 'var(--c-ink)' }) {
  return (
    <div>
      <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--c-text-sec)', textTransform: 'uppercase', letterSpacing: 0.8 }}>{label}</div>
      <div style={{ fontSize: 24, fontWeight: 700, color, marginTop: 2, letterSpacing: '-0.02em' }} className="num">
        {value}{unit && <span style={{ fontSize: 13, fontWeight: 500, color: 'var(--c-text-sec)', marginLeft: 3 }}>{unit}</span>}
      </div>
      {sub && <div style={{ fontSize: 12, color: 'var(--c-text-sec)', marginTop: 2 }}>{sub}</div>}
    </div>
  );
}

// ─── Progress ring ───────────────────────────────────────────
function ProgressRing({ value, max = 100, size = 96, stroke = 8, color = 'var(--c-primary)', track = 'var(--c-inset)', children }) {
  const r = (size - stroke) / 2;
  const c = 2 * Math.PI * r;
  const pct = Math.min(1, value / max);
  return (
    <div style={{ position: 'relative', width: size, height: size }}>
      <svg width={size} height={size} style={{ transform: 'rotate(-90deg)' }}>
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={track} strokeWidth={stroke} />
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={color} strokeWidth={stroke}
          strokeDasharray={c} strokeDashoffset={c * (1 - pct)} strokeLinecap="round"
          style={{ transition: 'stroke-dashoffset 600ms ease' }} />
      </svg>
      <div style={{ position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center', textAlign: 'center' }}>
        {children}
      </div>
    </div>
  );
}

// ─── Stepper (paso N de M) ───────────────────────────────────
function Stepper({ step, total }) {
  return (
    <div style={{ padding: '0 20px 4px' }}>
      <div className="eyebrow" style={{ marginBottom: 6 }}>Paso {step} de {total}</div>
      <div style={{ display: 'flex', gap: 4 }}>
        {Array.from({ length: total }).map((_, i) => (
          <div key={i} style={{
            flex: 1, height: 3, borderRadius: 999,
            background: i < step ? 'var(--c-primary)' : 'var(--c-inset)',
            transition: 'background 240ms ease',
          }} />
        ))}
      </div>
    </div>
  );
}

// ─── Bottom Tab Bar ──────────────────────────────────────────
function TabBar({ active, onChange }) {
  const tabs = [
    { id: 'inicio',    label: 'Inicio',    icon: 'home' },
    { id: 'rutina',    label: 'Rutina',    icon: 'dumbbell' },
    { id: 'nutricion', label: 'Nutrición', icon: 'fork' },
    { id: 'liga',      label: 'Liga',      icon: 'trophy' },
    { id: 'perfil',    label: 'Perfil',    icon: 'user' },
  ];
  return (
    <div className="tabbar">
      {tabs.map(t => (
        <button
          key={t.id}
          className={`tab ${active === t.id ? 'active' : ''}`}
          onClick={() => onChange(t.id)}
        >
          <Icon name={t.icon} size={22} strokeWidth={active === t.id ? 2 : 1.6}
            color={active === t.id ? '#FBF9F5' : '#a39b8b'} />
          <span>{t.label}</span>
        </button>
      ))}
    </div>
  );
}

// ─── Scroll page with bottom space for tabbar ────────────────
function TabPage({ children, headerExtra }) {
  return (
    <div className="scroll-y" style={{ height: '100%', paddingBottom: 110 }}>
      {children}
    </div>
  );
}

// ─── Number stepper (peso, edad, etc) ────────────────────────
function NumberField({ value, onChange, unit, min = 0, max = 999, step = 1 }) {
  const dec = () => onChange(Math.max(min, value - step));
  const inc = () => onChange(Math.min(max, value + step));
  return (
    <div style={{
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      background: 'var(--c-surface)', border: '1px solid var(--c-border)',
      borderRadius: 'var(--r-input)', padding: '8px 10px',
    }}>
      <button onClick={dec} className="press" style={{
        width: 36, height: 36, borderRadius: 999, border: 0,
        background: 'var(--c-inset)', color: 'var(--c-ink)',
        display: 'flex', alignItems: 'center', justifyContent: 'center',
      }}>
        <Icon name="x" size={16} />
        <span style={{ position: 'absolute', clip: 'rect(0,0,0,0)' }}>-</span>
      </button>
      <div className="num" style={{ fontSize: 22, fontWeight: 700, letterSpacing: '-0.02em' }}>
        {value}{unit && <span style={{ fontSize: 14, fontWeight: 500, color: 'var(--c-text-sec)', marginLeft: 4 }}>{unit}</span>}
      </div>
      <button onClick={inc} className="press" style={{
        width: 36, height: 36, borderRadius: 999, border: 0,
        background: 'var(--c-primary)', color: '#fff',
        display: 'flex', alignItems: 'center', justifyContent: 'center',
      }}>
        <Icon name="plus" size={18} color="#fff" />
      </button>
    </div>
  );
}

// ─── Macro / nutrition bar ───────────────────────────────────
function MacroBar({ label, value, target, unit = 'g', color = 'var(--c-primary)' }) {
  const pct = Math.min(1, value / target);
  return (
    <div>
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', marginBottom: 6 }}>
        <div style={{ fontSize: 11, fontWeight: 600, color: 'var(--c-text-sec)', textTransform: 'uppercase', letterSpacing: 0.8 }}>{label}</div>
        <div className="num" style={{ fontSize: 13, color: 'var(--c-text-sec)' }}>
          <strong style={{ color: 'var(--c-ink)' }}>{value}</strong> /{target}{unit}
        </div>
      </div>
      <div className="bar-track" style={{ height: 6 }}>
        <div className="bar-fill" style={{ width: `${pct * 100}%`, background: color }} />
      </div>
    </div>
  );
}

// ─── List row (settings-style) ────────────────────────────────
function ListRow({ icon, title, sub, right, onClick, danger }) {
  return (
    <button
      onClick={onClick}
      className="press"
      style={{
        display: 'flex', alignItems: 'center', gap: 14,
        width: '100%', textAlign: 'left',
        background: 'transparent', border: 0,
        padding: '14px 0',
        borderBottom: '1px solid var(--c-border)',
        color: danger ? 'var(--c-danger)' : 'var(--c-ink)',
      }}
    >
      {icon && (
        <div style={{
          width: 36, height: 36, borderRadius: 12,
          background: danger ? 'rgba(209,64,44,0.08)' : 'var(--c-inset)',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
        }}>
          <Icon name={icon} size={18} color={danger ? 'var(--c-danger)' : 'var(--c-ink)'} />
        </div>
      )}
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 15, fontWeight: 600 }}>{title}</div>
        {sub && <div style={{ fontSize: 13, color: 'var(--c-text-sec)', marginTop: 2 }}>{sub}</div>}
      </div>
      {right || <Icon name="chevron-right" size={18} color="var(--c-text-faint)" />}
    </button>
  );
}

// ─── Toggle pill / segmented (two-state e.g. Hombre/Mujer) ───
function PillToggle({ options, value, onChange }) {
  return (
    <div className="segmented">
      {options.map(o => (
        <button
          key={o.value || o}
          className={value === (o.value || o) ? 'active' : ''}
          onClick={() => onChange(o.value || o)}
        >
          {o.label || o}
        </button>
      ))}
    </div>
  );
}

// ─── Modal sheet (bottom sheet) ──────────────────────────────
function Sheet({ open, onClose, children, height = '80%' }) {
  if (!open) return null;
  return (
    <div
      style={{
        position: 'absolute', inset: 0, zIndex: 200,
        background: 'rgba(30,26,22,0.45)',
        display: 'flex', alignItems: 'flex-end',
      }}
      onClick={onClose}
    >
      <div
        onClick={e => e.stopPropagation()}
        className="anim-slide"
        style={{
          width: '100%', height,
          background: 'var(--c-bg)',
          borderTopLeftRadius: 28, borderTopRightRadius: 28,
          padding: '8px 0 0',
          display: 'flex', flexDirection: 'column',
          boxShadow: '0 -10px 40px rgba(0,0,0,0.18)',
        }}
      >
        <div style={{ display: 'flex', justifyContent: 'center', padding: '8px 0 4px' }}>
          <div style={{ width: 40, height: 4, borderRadius: 999, background: 'var(--c-border)' }} />
        </div>
        <div style={{ flex: 1, overflowY: 'auto' }}>
          {children}
        </div>
      </div>
    </div>
  );
}

// ─── Full screen overlay ─────────────────────────────────────
function FullScreen({ open, children }) {
  if (!open) return null;
  return (
    <div className="anim-slide" style={{
      position: 'absolute', inset: 0, zIndex: 150,
      background: 'var(--c-bg)',
      display: 'flex', flexDirection: 'column',
    }}>
      {children}
    </div>
  );
}

// ─── Footer action bar (sticky bottom) ───────────────────────
function ActionBar({ children, dark = false }) {
  return (
    <div style={{
      padding: '12px 20px 16px',
      background: dark ? 'var(--c-carbon)' : 'rgba(241,236,227,0.92)',
      borderTop: dark ? '1px solid #2a2520' : '1px solid var(--c-border)',
      backdropFilter: 'blur(8px)',
      display: 'flex', flexDirection: 'column', gap: 8,
    }}>
      {children}
    </div>
  );
}

// ─── Avatar ──────────────────────────────────────────────────
function Avatar({ letter, color = 'var(--c-primary)', size = 36, dark = false }) {
  return (
    <div style={{
      width: size, height: size, borderRadius: 999,
      background: color, color: dark ? 'var(--c-ink)' : '#fff',
      display: 'flex', alignItems: 'center', justifyContent: 'center',
      fontWeight: 700, fontSize: size * 0.45, letterSpacing: '-0.02em',
      flexShrink: 0,
    }}>{letter}</div>
  );
}

// Expose
Object.assign(window, {
  PageHeader, GhostBtn, SectionTitle, ChipGroup, CoachQuote, Card, Stat,
  ProgressRing, Stepper, TabBar, TabPage, NumberField, MacroBar, ListRow,
  PillToggle, Sheet, FullScreen, ActionBar, Avatar,
});
