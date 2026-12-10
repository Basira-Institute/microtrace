import React, { useEffect, useState } from 'react';
import {
  Aperture,
  ArrowUpRight,
  Bot,
  Check,
  ChevronDown,
  Cpu,
  Database,
  Download,
  FileText,
  Github,
  Menu,
  Microscope,
  ScanLine,
  ShieldCheck,
  Sparkles,
  WifiOff,
  X,
} from 'lucide-react';

const REPO = 'https://github.com/Basira-Institute/microtrace';
const ML_REPO = 'https://github.com/Basira-Institute/microtrace-ml';
const RELEASE = 'https://github.com/Basira-Institute/microtrace/releases/latest';
const BIAS_LOGO =
  'https://raw.githubusercontent.com/Basira-Institute/microtrace/main/docs/branding/BIAS-logo-white.png';

const THEMES = [
  { id: 'light', label: 'Daylight', metaColor: '#F5F7FB' },
  { id: 'dark', label: 'Darkroom', metaColor: '#06080D' },
  { id: 'amoled', label: 'AMOLED', metaColor: '#000000' },
];

const WORKFLOW_STEPS = [
  {
    id: 'capture',
    number: '01',
    title: 'Capture with optical reticle',
    eyebrow: 'OPTICAL INGESTION',
    body: 'Align the smartphone camera with your microscope eyepiece using the CameraX viewfinder, concentric calibration reticle, zoom presets (1x / 2x / 4x), and exposure lock.',
    details: [
      'CameraX live optical stream',
      'Focus, flash, and exposure lock controls',
      'Concentric micron calibration reticle',
    ],
    icon: Aperture,
  },
  {
    id: 'assess',
    number: '02',
    title: 'Gate image quality first',
    eyebrow: 'QUALITY HEURISTICS',
    body: 'Every captured field is scored for sharpness, luminance, and contrast before entering analysis so blurry or underexposed frames are flagged immediately.',
    details: [
      'Variance of Laplacian focus scoring',
      'Luminance and contrast pass/fail gates',
      'Filmstrip review with instant recapture',
    ],
    icon: ScanLine,
  },
  {
    id: 'analyze',
    number: '03',
    title: 'On-device AI & human review',
    eyebrow: 'ASSISTED ANALYSIS',
    body: 'Run the bundled DeFungi MobileNetV3-Small LiteRT classifier and chat with the built-in GGUF AI copilot completely offline—while keeping final sign-off with the microscopist.',
    details: [
      'DeFungi 5-class morphology (MobileNetV3-Small FP16)',
      'Built-in GGUF LLM (SmolLM2 / Qwen2.5 via llamadart)',
      'Explicit Confirm / Correct / Reject human sign-off',
    ],
    icon: Microscope,
  },
  {
    id: 'export',
    number: '04',
    title: 'Traceable SQLite & PDF export',
    eyebrow: 'LABORATORY RECORD',
    body: 'Sessions, slide metadata, captured fields, model predictions, and reviewer notes stay linked in a local Drift SQLite database ready for vector PDF export.',
    details: [
      'Offline Drift SQLite relational persistence',
      'Swipe-to-edit & delete session folders',
      'Multi-page vector PDF laboratory reports',
    ],
    icon: FileText,
  },
];

const FAQS = [
  [
    'Does MICROTRACE require an internet connection or external server?',
    'No. Sessions, images, LiteRT morphology inference, and GGUF LLM chat all run directly on your Android device. Internet is only needed once if you choose to download a curated GGUF model from Settings.',
  ],
  [
    'How does the built-in on-device AI copilot work?',
    'MICROTRACE embeds llama.cpp via llamadart. It automatically scans your phone for existing .gguf models, lets you pick any .gguf file via the system file picker, or downloads quantized Q4_K_M models (SmolLM2 360M, Qwen2.5 0.5B, Qwen2.5 1.5B) directly in Settings.',
  ],
  [
    'Does MICROTRACE make medical diagnoses?',
    'No. MICROTRACE is a research-use-only scientific decision-support workstation. Automated predictions and AI summaries are assistive proposals that must be verified by a qualified microscopist or pathologist.',
  ],
  [
    'Where can I download the latest Android APK?',
    'Grab the latest v0.4.1 release APK directly from GitHub Releases using the Download button on this page.',
  ],
];

function PhoneInstrumentPreview() {
  return (
    <div className="phone-frame" aria-label="MICROTRACE mobile workstation preview">
      <div className="phone-topbar">
        <span className="mono" style={{ fontSize: 11, fontWeight: 700 }}>
          MICROTRACE
        </span>
        <span className="phone-badge">● ADAPTER READY</span>
      </div>

      <div className="folder-card" style={{ padding: '16px 16px 18px' }}>
        <div
          style={{
            display: 'flex',
            alignItems: 'flex-start',
            justifyContent: 'space-between',
            gap: 10,
          }}
        >
          <div>
            <span
              className="mono"
              style={{
                fontSize: 10,
                color: 'var(--text-muted)',
                letterSpacing: '0.08em',
              }}
            >
              40× ACHROMAT · BRIGHTFIELD
            </span>
            <h3 style={{ margin: '6px 0 6px', fontSize: 17, fontWeight: 800 }}>
              Start a microscopy session
            </h3>
            <p
              style={{
                margin: 0,
                fontSize: 12,
                color: 'var(--text-secondary)',
                lineHeight: 1.5,
              }}
            >
              Acquire calibrated fields, run LiteRT &amp; GGUF AI offline.
            </p>
          </div>
          <img
            src="/aiko.png"
            alt="Aiko AI companion"
            width={44}
            height={48}
            style={{ flexShrink: 0, imageRendering: 'auto' }}
          />
        </div>
        <a
          href={RELEASE}
          target="_blank"
          rel="noreferrer"
          className="btn btn-signal"
          style={{ width: '100%', marginTop: 14, padding: '10px 14px' }}
        >
          <Aperture size={15} /> New session
        </a>
      </div>

      <div className="phone-bento">
        <div className="bento-tile">
          <small>SESSIONS</small>
          <strong>14</strong>
          <span>Logged offline</span>
        </div>
        <div className="bento-tile">
          <small>FIELDS</small>
          <strong>86</strong>
          <span>Captured</span>
        </div>
      </div>
      <div className="phone-bento-row2">
        <div className="bento-tile">
          <small>AI ENGINE</small>
          <strong style={{ fontSize: 14 }}>GGUF</strong>
          <span>On-device</span>
        </div>
        <div className="bento-tile">
          <small>MYCOLOGY MODEL</small>
          <strong style={{ fontSize: 14 }}>DeFungi FP16</strong>
          <span>3.09 MB · Ready</span>
        </div>
      </div>

      <div className="reticle-box">
        <div className="reticle-head">
          <span>OPTICAL CAM · 40×</span>
          <span>FOCUS: 91.4 (PASS)</span>
        </div>
        <svg
          className="reticle-svg"
          viewBox="0 0 340 150"
          role="img"
          aria-label="Optical microscope reticle preview"
        >
          <defs>
            <radialGradient id="fieldGrad">
              <stop offset="0%" stopColor="#263829" />
              <stop offset="75%" stopColor="#141e16" />
              <stop offset="100%" stopColor="#0b110d" />
            </radialGradient>
          </defs>
          <rect width="340" height="150" rx="10" fill="url(#fieldGrad)" />
          <g
            stroke="#c8f751"
            strokeOpacity="0.48"
            strokeWidth="1"
            fill="none"
          >
            <circle cx="170" cy="75" r="56" />
            <circle cx="170" cy="75" r="28" strokeDasharray="3 4" />
            <line x1="100" y1="75" x2="240" y2="75" />
            <line x1="170" y1="10" x2="170" y2="140" />
          </g>
          <path
            d="M115 110 C140 85 162 82 184 62 S212 45 232 34"
            stroke="#9ed62b"
            strokeWidth="3.5"
            strokeLinecap="round"
            fill="none"
            opacity="0.85"
          />
          <circle cx="170" cy="75" r="3" fill="#c8f751" />
        </svg>
      </div>
    </div>
  );
}

export default function App() {
  const [theme, setTheme] = useState('dark');
  const [activeStepId, setActiveStepId] = useState('capture');
  const [openFaq, setOpenFaq] = useState(0);
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', theme);
    const meta = document.querySelector('meta[name="theme-color"]');
    const current = THEMES.find((item) => item.id === theme);
    if (meta && current) {
      meta.setAttribute('content', current.metaColor);
    }
  }, [theme]);

  const activeStep =
    WORKFLOW_STEPS.find((s) => s.id === activeStepId) || WORKFLOW_STEPS[0];
  const StepIcon = activeStep.icon;

  return (
    <main id="top">
      <header className="nav">
        <div className="wrap nav-inner">
          <a className="brand" href="#top" aria-label="MICROTRACE home">
            <span className="brand-mark">
              <Aperture size={18} />
            </span>
            <span>MICROTRACE</span>
          </a>

          <nav className={menuOpen ? 'nav-links open' : 'nav-links'}>
            <a href="#capabilities" onClick={() => setMenuOpen(false)}>
              Capabilities
            </a>
            <a href="#workflow" onClick={() => setMenuOpen(false)}>
              Workflow
            </a>
            <a href="#principles" onClick={() => setMenuOpen(false)}>
              Principles
            </a>
            <a href="#questions" onClick={() => setMenuOpen(false)}>
              FAQ
            </a>
          </nav>

          <div className="nav-actions">
            <div className="theme-switch" role="group" aria-label="Theme">
              {THEMES.map((item) => (
                <button
                  key={item.id}
                  type="button"
                  className={
                    theme === item.id ? 'theme-btn active' : 'theme-btn'
                  }
                  onClick={() => setTheme(item.id)}
                >
                  {item.label}
                </button>
              ))}
            </div>
            <a
              className="btn btn-ghost"
              href={REPO}
              target="_blank"
              rel="noreferrer"
            >
              <Github size={15} /> GitHub
            </a>
            <a
              className="btn btn-signal"
              href={RELEASE}
              target="_blank"
              rel="noreferrer"
            >
              Download APK <ArrowUpRight size={15} />
            </a>
            <button
              type="button"
              className="menu-toggle"
              onClick={() => setMenuOpen(!menuOpen)}
              aria-label="Toggle navigation"
            >
              {menuOpen ? <X size={18} /> : <Menu size={18} />}
            </button>
          </div>
        </div>
      </header>

      <section className="wrap hero">
        <div>
          <span className="status-pill">
            <span className="live-dot" />
            v0.4.1 · OFFLINE ANDROID WORKSTATION
          </span>
          <h1>
            Precision field microscopy, <span>100% offline.</span>
          </h1>
          <p className="hero-lede">
            Turn any smartphone and optical microscope into a traceable lab
            bench: CameraX reticle capture, built-in on-device GGUF AI copilot,
            LiteRT fungal morphology, Drift SQLite records, and vector PDF
            reports.
          </p>
          <div className="hero-cta">
            <a
              className="btn btn-signal"
              href={RELEASE}
              target="_blank"
              rel="noreferrer"
            >
              <Download size={16} /> Download v0.4.1 APK
            </a>
            <a
              className="btn btn-ghost"
              href={REPO}
              target="_blank"
              rel="noreferrer"
            >
              <Github size={16} /> View Source
            </a>
          </div>
          <div className="hero-specs">
            <div className="spec-chip">
              <small>ON-DEVICE LLM</small>
              <strong>llamadart GGUF</strong>
            </div>
            <div className="spec-chip">
              <small>VISION MODEL</small>
              <strong>DeFungi FP16</strong>
            </div>
            <div className="spec-chip">
              <small>STORAGE</small>
              <strong>Drift SQLite + PDF</strong>
            </div>
          </div>
        </div>

        <PhoneInstrumentPreview />
      </section>

      <section className="section" id="capabilities">
        <div className="wrap">
          <div className="section-head">
            <div>
              <span className="section-kicker">01 — ON-DEVICE INTELLIGENCE</span>
              <h2>Built-in AI that never leaves your phone.</h2>
            </div>
            <p>
              No Termux setup, no cloud API keys, and no external inference
              server required. Everything runs natively on Android.
            </p>
          </div>

          <div className="grid-3">
            <article className="folder-card">
              <div className="card-icon">
                <Cpu size={20} />
              </div>
              <h3>Built-in GGUF Model Manager</h3>
              <p>
                Automatically detects existing <code>.gguf</code> models on your
                phone, lets you import via file picker, or downloads SmolLM2 360M
                and Qwen2.5 (0.5B / 1.5B) directly in Settings.
              </p>
              <div className="tag-row">
                <span className="tag">llama.cpp</span>
                <span className="tag">Q4_K_M</span>
                <span className="tag">OFFLINE STREAMING</span>
              </div>
            </article>

            <article className="folder-card">
              <div className="card-icon">
                <Microscope size={20} />
              </div>
              <h3>DeFungi Morphology TFLite</h3>
              <p>
                Bundled MobileNetV3-Small Float16 model (3.09 MB) trained on 5
                microscopic fungal classes (H1, H2, H3, H5, H6) via LiteRT GPU /
                CPU delegates.
              </p>
              <div className="tag-row">
                <span className="tag">LiteRT 1.0</span>
                <span className="tag">3.09 MB</span>
                <a
                  className="tag"
                  href={ML_REPO}
                  target="_blank"
                  rel="noreferrer"
                >
                  microtrace-ml ↗
                </a>
              </div>
            </article>

            <article className="folder-card">
              <div className="card-icon">
                <Bot size={20} />
              </div>
              <h3>Interactive Lab Companion</h3>
              <p>
                Featuring Aiko (plus 21 selectable anime companions in Settings)
                animating across chat bubbles, walking, waving, and sharing
                grounded session context.
              </p>
              <div className="tag-row">
                <span className="tag">22 CHARACTERS</span>
                <span className="tag">AIKO DEFAULT</span>
                <span className="tag">SESSION-GROUNDED</span>
              </div>
            </article>
          </div>
        </div>
      </section>

      <section className="section" id="workflow">
        <div className="wrap">
          <div className="section-head">
            <div>
              <span className="section-kicker">02 — BENCH WORKFLOW</span>
              <h2>From eyepiece to signed-off report.</h2>
            </div>
            <p>
              Four disciplined stages keep raw slide images, quality gates, AI
              proposals, and human decisions linked together.
            </p>
          </div>

          <div className="workflow-grid">
            <div className="workflow-list" role="tablist">
              {WORKFLOW_STEPS.map((step) => (
                <button
                  key={step.id}
                  type="button"
                  role="tab"
                  aria-selected={activeStepId === step.id}
                  className={
                    activeStepId === step.id
                      ? 'workflow-tab selected'
                      : 'workflow-tab'
                  }
                  onClick={() => setActiveStepId(step.id)}
                >
                  <span className="workflow-num">{step.number}</span>
                  <span className="workflow-title">{step.title}</span>
                  <ArrowUpRight size={16} />
                </button>
              ))}
            </div>

            <div className="folder-card" role="tabpanel">
              <div
                style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                }}
              >
                <span className="section-kicker" style={{ margin: 0 }}>
                  {activeStep.eyebrow}
                </span>
                <span className="mono" style={{ fontSize: 11, color: 'var(--text-muted)' }}>
                  STAGE {activeStep.number} / 04
                </span>
              </div>
              <div className="card-icon" style={{ marginTop: 20 }}>
                <StepIcon size={20} />
              </div>
              <h3 style={{ margin: '0 0 10px', fontSize: 22 }}>
                {activeStep.title}
              </h3>
              <p
                style={{
                  margin: 0,
                  color: 'var(--text-secondary)',
                  fontSize: 14,
                  lineHeight: 1.7,
                }}
              >
                {activeStep.body}
              </p>
              <ul className="detail-list">
                {activeStep.details.map((item) => (
                  <li key={item}>
                    <Check size={15} color="var(--pass)" />
                    <span>{item}</span>
                  </li>
                ))}
              </ul>
            </div>
          </div>
        </div>
      </section>

      <section className="section" id="principles">
        <div className="wrap">
          <div className="section-head">
            <div>
              <span className="section-kicker">03 — ENGINEERING PRINCIPLES</span>
              <h2>Built for field labs without reliable Wi-Fi.</h2>
            </div>
            <p>
              Every record, model weight, and theme preference stays under your
              control on local storage.
            </p>
          </div>

          <div className="grid-2">
            <article className="card">
              <div className="card-icon">
                <WifiOff size={20} />
              </div>
              <h3>Zero-cloud architecture</h3>
              <p>
                No accounts, no telemetry, and no network dependency during
                capture, inference, or PDF generation.
              </p>
            </article>
            <article className="card">
              <div className="card-icon">
                <ShieldCheck size={20} />
              </div>
              <h3>Protected local records</h3>
              <p>
                Swipeable session folders support quick metadata edits, while
                cache purges and model deletions require explicit confirmation.
              </p>
            </article>
            <article className="card">
              <div className="card-icon">
                <Database size={20} />
              </div>
              <h3>Relational Drift SQLite</h3>
              <p>
                Sessions, slide codes, captured fields, and analysis runs live
                in a single queryable SQLite database.
              </p>
            </article>
            <article className="card">
              <div className="card-icon">
                <Sparkles size={20} />
              </div>
              <h3>Daylight, Darkroom &amp; AMOLED</h3>
              <p>
                Switch between bright bench Daylight, Darkroom, and true-black
                AMOLED—try the theme toggle in the top bar right now.
              </p>
            </article>
          </div>
        </div>
      </section>

      <section className="section">
        <div className="wrap">
          <div className="download-box">
            <div>
              <span className="section-kicker">04 — GET MICROTRACE v0.4.1</span>
              <h2>Ready for your microscope bench.</h2>
              <p>
                Download the latest signed Android APK (130 MB with bundled
                LiteRT and llama.cpp runtimes) or inspect the full Flutter &amp;
                ML training repositories on GitHub.
              </p>
            </div>
            <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap' }}>
              <a
                className="btn btn-signal"
                href={RELEASE}
                target="_blank"
                rel="noreferrer"
              >
                <Download size={16} /> Download APK
              </a>
              <a
                className="btn btn-ghost"
                href={ML_REPO}
                target="_blank"
                rel="noreferrer"
              >
                ML Repository <ArrowUpRight size={15} />
              </a>
            </div>
          </div>
        </div>
      </section>

      <section className="section" id="questions">
        <div className="wrap">
          <div className="section-head">
            <div>
              <span className="section-kicker">05 — FREQUENT QUESTIONS</span>
              <h2>Before you install.</h2>
            </div>
          </div>
          <div className="faq-list">
            {FAQS.map(([q, a], index) => (
              <div
                key={q}
                className={openFaq === index ? 'faq-item active' : 'faq-item'}
              >
                <button
                  type="button"
                  aria-expanded={openFaq === index}
                  onClick={() => setOpenFaq(openFaq === index ? -1 : index)}
                >
                  <span>{q}</span>
                  <ChevronDown size={18} />
                </button>
                {openFaq === index && <p>{a}</p>}
              </div>
            ))}
          </div>
        </div>
      </section>

      <footer className="footer">
        <div className="wrap">
          <div className="footer-top">
            <div>
              <a className="brand" href="#top">
                <span className="brand-mark">
                  <Aperture size={18} />
                </span>
                <span>MICROTRACE</span>
              </a>
              <p
                style={{
                  margin: '10px 0 0',
                  fontSize: 13,
                  color: 'var(--text-secondary)',
                }}
              >
                Offline digital microscopy workstation · Basira Institute for
                Advanced Science.
              </p>
            </div>

            <div className="footer-links">
              <a href="#capabilities">Capabilities</a>
              <a href="#workflow">Workflow</a>
              <a href={REPO} target="_blank" rel="noreferrer">
                GitHub <ArrowUpRight size={13} />
              </a>
              <a href={ML_REPO} target="_blank" rel="noreferrer">
                microtrace-ml <ArrowUpRight size={13} />
              </a>
              <a href={RELEASE} target="_blank" rel="noreferrer">
                Releases <ArrowUpRight size={13} />
              </a>
            </div>

            <a
              href="https://bias.science"
              target="_blank"
              rel="noreferrer"
              style={{ display: 'inline-flex', alignItems: 'center', gap: 10 }}
            >
              <img
                src={BIAS_LOGO}
                alt="BIAS — Basira Institute for Advanced Science"
                style={{
                  height: 26,
                  filter: theme === 'light' ? 'invert(1)' : 'none',
                }}
              />
            </a>
          </div>
          <div className="footer-bottom">
            <span>© {new Date().getFullYear()} MICROTRACE · BIAS</span>
            <span>RESEARCH USE ONLY · OFFLINE-FIRST</span>
          </div>
        </div>
      </footer>
    </main>
  );
}
