import React, { useEffect, useState } from 'react';
import {
  ArrowDown,
  ArrowUpRight,
  Aperture,
  ScanLine,
  Microscope,
  ShieldCheck,
  Database,
  FileText,
  WifiOff,
  ChevronDown,
  Menu,
  X,
  Github,
  Cpu,
  Bot,
} from 'lucide-react';

const RELEASE = 'https://github.com/Basira-Institute/microtrace/releases/latest';
const REPO = 'https://github.com/Basira-Institute/microtrace';
const ML_REPO = 'https://github.com/Basira-Institute/microtrace-ml';
const biasLogo =
  'https://raw.githubusercontent.com/Basira-Institute/microtrace/main/docs/branding/BIAS-logo-white.png';

const themes = [
  { id: 'light', label: 'LIGHT', color: '#F5F7FB' },
  { id: 'amoled', label: 'AMOLED', color: '#000000' },
];

const steps = [
  {
    id: 'capture',
    number: '01',
    title: 'Capture with intention',
    eyebrow: 'OPTICAL INGESTION',
    body: 'Bring the microscope field into focus with a CameraX live viewfinder, concentric micron reticle, zoom presets (1x / 2x / 4x) and exposure lock.',
    details: [
      'CameraX live optical stream',
      'Focus, flash and exposure lock',
      'Concentric reticle alignment',
    ],
    icon: Aperture,
  },
  {
    id: 'assess',
    number: '02',
    title: 'Know when the image is ready',
    eyebrow: 'IMAGE QUALITY',
    body: 'Each captured field is checked for sharpness, luminance, contrast and optical alignment before it moves into analysis.',
    details: [
      'Variance of Laplacian focus score',
      'Luminance and contrast gates',
      'Filmstrip review & recapture flags',
    ],
    icon: ScanLine,
  },
  {
    id: 'review',
    number: '03',
    title: 'Keep the scientist in control',
    eyebrow: 'ON-DEVICE AI & REVIEW',
    body: 'Run the bundled DeFungi MobileNetV3-Small LiteRT model and built-in GGUF AI copilot offline, while keeping final sign-off with the microscopist.',
    details: [
      'Local LiteRT & llamadart GGUF inference',
      'Confidence and annotation review',
      'Explicit Confirm / Correct / Reject sign-off',
    ],
    icon: Microscope,
  },
  {
    id: 'document',
    number: '04',
    title: 'Leave a traceable record',
    eyebrow: 'LABORATORY RECORD',
    body: 'Sessions, swipeable specimen folders, model metadata and reviewer decisions stay connected in Drift SQLite, ready for vector PDF export.',
    details: [
      'Drift SQLite persistence',
      'Vector PDF laboratory reports',
      'Structured audit JSON',
    ],
    icon: FileText,
  },
];

const faqs = [
  [
    'Does MICROTRACE need an internet connection?',
    'No. Sessions, images, LiteRT morphology inference and built-in GGUF AI chat all run locally on your Android device. Internet access is only needed once if you choose to download a curated GGUF model from Settings.',
  ],
  [
    'How does the built-in AI copilot work without Termux?',
    'MICROTRACE embeds llama.cpp via llamadart. It scans your phone for existing .gguf files, lets you pick any .gguf model via the file picker, or downloads quantized Q4_K_M models (SmolLM2 360M, Qwen2.5 0.5B, Qwen2.5 1.5B) directly inside Settings.',
  ],
  [
    'Does MICROTRACE make medical diagnoses?',
    'No. MICROTRACE is a research-use-only scientific decision-support tool. Automated outputs are proposals, not diagnoses, and must be verified by a qualified microscopist or pathologist before any clinical action.',
  ],
  [
    'Where can I get the Android app?',
    'The latest v0.4.1 Android APK (130 MB with bundled LiteRT & llama.cpp runtimes) is published on GitHub Releases.',
  ],
];

function FieldArtwork() {
  return (
    <div
      className="field-art"
      aria-label="Illustrative microscope field showing fungal structures"
    >
      <div className="field-top">
        <span>MICROSCOPY / FIELD 014</span>
        <span>40× OBJECTIVE</span>
      </div>
      <svg
        className="field-svg"
        viewBox="0 0 620 620"
        role="img"
        aria-label="Illustrative microscopy field with branching hyphae and spores"
      >
        <defs>
          <clipPath id="lensClip">
            <circle cx="310" cy="310" r="268" />
          </clipPath>
          <radialGradient id="lensBg">
            <stop offset="0" stopColor="#263829" />
            <stop offset=".72" stopColor="#162119" />
            <stop offset="1" stopColor="#0a100c" />
          </radialGradient>
          <filter id="soft">
            <feGaussianBlur stdDeviation="3" />
          </filter>
        </defs>
        <circle cx="310" cy="310" r="278" fill="#06080d" />
        <circle cx="310" cy="310" r="268" fill="url(#lensBg)" />
        <g clipPath="url(#lensClip)" fill="none" strokeLinecap="round">
          <g stroke="#9ed62b" strokeWidth="8" opacity=".82">
            <path d="M60 500 C155 420 178 360 242 312 S350 238 410 160 S515 90 575 35" />
            <path d="M160 404 C115 365 95 315 55 285 M235 320 C220 258 182 216 151 166" />
            <path d="M340 254 C350 320 405 357 465 380 S540 430 582 505" />
            <path d="M406 164 C380 115 389 72 415 35 M470 105 C500 145 535 155 590 160" />
            <path d="M250 310 C280 360 277 422 250 480" />
          </g>
          <g stroke="#dcff8a" strokeWidth="2.2" opacity=".85">
            <path d="M60 500 C155 420 178 360 242 312 S350 238 410 160 S515 90 575 35" />
            <path d="M160 404 C115 365 95 315 55 285 M235 320 C220 258 182 216 151 166" />
            <path d="M340 254 C350 320 405 357 465 380 S540 430 582 505" />
          </g>
          <g fill="#495b46" stroke="#c8f751" strokeWidth="2">
            <ellipse
              cx="110"
              cy="449"
              rx="14"
              ry="21"
              transform="rotate(42 110 449)"
            />
            <ellipse
              cx="179"
              cy="369"
              rx="12"
              ry="18"
              transform="rotate(28 179 369)"
            />
            <ellipse
              cx="292"
              cy="278"
              rx="15"
              ry="20"
              transform="rotate(53 292 278)"
            />
            <ellipse
              cx="375"
              cy="208"
              rx="13"
              ry="18"
              transform="rotate(28 375 208)"
            />
            <ellipse
              cx="485"
              cy="112"
              rx="16"
              ry="21"
              transform="rotate(40 485 112)"
            />
            <ellipse
              cx="452"
              cy="373"
              rx="15"
              ry="20"
              transform="rotate(-38 452 373)"
            />
            <ellipse
              cx="260"
              cy="437"
              rx="14"
              ry="19"
              transform="rotate(12 260 437)"
            />
          </g>
          <g fill="#c8f751" opacity=".25" filter="url(#soft)">
            {Array.from({ length: 28 }, (_, i) => (
              <circle
                key={i}
                cx={((i * 83 + 47) % 590) + 15}
                cy={((i * 137 + 61) % 590) + 15}
                r={(i % 4) + 4}
              />
            ))}
          </g>
        </g>
        <circle
          cx="310"
          cy="310"
          r="268"
          fill="none"
          stroke="#c8f751"
          strokeWidth="2"
          opacity=".75"
        />
        <path
          d="M310 34v18 M310 568v18 M34 310h18 M568 310h18"
          stroke="#c8f751"
          strokeWidth="2"
          opacity=".85"
        />
        <circle cx="310" cy="310" r="5" fill="#c8f751" />
      </svg>
      <div className="field-bottom">
        <span>CALIBRATED OPTICAL FIELD</span>
        <span>MICROTRACE / v0.4.1</span>
      </div>
      <div className="field-note">
        <span className="live-dot"></span> ON-DEVICE READY
      </div>
      <img
        src="/aiko.png"
        alt="Aiko AI companion"
        className="aiko-peek"
      />
    </div>
  );
}

function App() {
  const [theme, setTheme] = useState('light');
  const [active, setActive] = useState('capture');
  const [openFaq, setOpenFaq] = useState(0);
  const [menuOpen, setMenuOpen] = useState(false);

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', theme);
    const meta = document.querySelector('meta[name="theme-color"]');
    const current = themes.find((t) => t.id === theme);
    if (meta && current) meta.setAttribute('content', current.color);
  }, [theme]);

  const activeStep = steps.find((s) => s.id === active) || steps[0];
  const Icon = activeStep.icon;

  return (
    <main>
      <header className="nav wrap">
        <a className="brand" href="#top" aria-label="Microtrace home">
          <span className="brand-mark">
            <Aperture size={21} />
          </span>
          <span>MICROTRACE</span>
        </a>
        <nav className={menuOpen ? 'nav-links open' : 'nav-links'}>
          <a href="#companion" onClick={() => setMenuOpen(false)}>
            Capabilities
          </a>
          <a href="#workstation" onClick={() => setMenuOpen(false)}>
            Workflow
          </a>
          <a href="#principles" onClick={() => setMenuOpen(false)}>
            Principles
          </a>
          <a href="#questions" onClick={() => setMenuOpen(false)}>
            Questions
          </a>
        </nav>
        <div className="nav-actions">
          <div className="theme-pill" role="group" aria-label="Color theme">
            {themes.map((t) => (
              <button
                key={t.id}
                type="button"
                className={theme === t.id ? 'active' : ''}
                onClick={() => setTheme(t.id)}
              >
                {t.label}
              </button>
            ))}
          </div>
          <a
            className="nav-github"
            href={REPO}
            target="_blank"
            rel="noreferrer"
          >
            <Github size={16} /> Repository
          </a>
          <a
            className="button button-dark nav-download"
            href={RELEASE}
            target="_blank"
            rel="noreferrer"
          >
            Download app <ArrowUpRight size={16} />
          </a>
        </div>
        <button
          className="menu-toggle"
          onClick={() => setMenuOpen(!menuOpen)}
          aria-label="Toggle navigation"
        >
          {menuOpen ? <X /> : <Menu />}
        </button>
      </header>

      <section className="hero wrap" id="top">
        <div className="hero-copy">
          <div className="eyebrow">
            <span className="eyebrow-line"></span> A DIGITAL WORKSPACE FOR
            SCIENTIFIC WORK
          </div>
          <h1>
            See the
            <br />
            <em>smaller</em>
            <br />
            picture.
          </h1>
          <p className="hero-lede">
            An offline-first Android microscopy workstation: CameraX reticle
            capture, built-in on-device GGUF AI copilot, LiteRT fungal
            morphology, and traceable vector PDF reports.
          </p>
          <div className="hero-buttons">
            <a
              className="button button-dark"
              href={RELEASE}
              target="_blank"
              rel="noreferrer"
            >
              Get MICROTRACE v0.4.1 <ArrowUpRight size={17} />
            </a>
            <a className="text-link" href="#workstation">
              Explore the workstation <ArrowDown size={15} />
            </a>
          </div>
          <div className="hero-meta">
            <span>ANDROID</span>
            <i></i>
            <span>WORKS OFFLINE</span>
            <i></i>
            <span>ON-DEVICE GGUF + LITERT</span>
          </div>
          <div
            className="hero-rotator"
            aria-label="A workspace for observations, experiments and records"
          >
            <span className="rotator-label">FOR THE WORK OF</span>
            <span className="rotator-window">
              <span className="rotator-track">
                <span>observation</span>
                <span>experiments</span>
                <span>discovery</span>
                <span>documentation</span>
                <span>observation</span>
              </span>
            </span>
          </div>
        </div>
        <div className="hero-visual">
          <FieldArtwork />
          <div className="visual-caption">
            <span>01 / THE OPTICAL FIELD</span>
            <span>40× Brightfield Reticle</span>
          </div>
        </div>
        <div className="hero-index">
          <span>MT—041</span>
          <span>AN INSTRUMENT FOR CLOSER LOOKS</span>
        </div>
      </section>

      <section className="statement">
        <div className="wrap statement-inner">
          <span className="section-index">01 — THE IDEA</span>
          <div>
            <h2>
              The microscope is one part of the work.{' '}
              <em>Keep the rest close.</em>
            </h2>
            <p>
              An image rarely tells the whole story. There are samples to label,
              focus gates to verify, local models to consult and results to
              export. MICROTRACE keeps every step connected on the phone itself.
            </p>
          </div>
        </div>
      </section>

      <section className="companion wrap section-pad" id="companion">
        <div className="section-heading">
          <div>
            <span className="section-index">02 — BUILT-IN CAPABILITIES</span>
            <h2>
              More than a view
              <br />
              through the lens.
            </h2>
          </div>
          <p>
            Capture, quality checks, on-device AI, and structured records—all
            running locally with zero cloud dependency.
          </p>
        </div>
        <div className="companion-intro">
          <span className="dot-label">SHIPPED IN v0.4.1</span>
          <p>
            Everything below runs natively on Android in Daylight or AMOLED
            mode.
          </p>
        </div>
        <div className="companion-grid">
          <article className="companion-card">
            <span className="companion-icon">
              <Cpu size={21} />
            </span>
            <span className="companion-no">01 / LLM</span>
            <h3>Built-in GGUF AI Copilot</h3>
            <p>
              Auto-detects local .gguf files, imports via file picker, or
              downloads SmolLM2 360M and Qwen2.5 (0.5B / 1.5B) inside Settings
              via llamadart.
            </p>
            <span className="companion-tag">LLAMA.CPP · Q4_K_M · OFFLINE</span>
          </article>
          <article className="companion-card">
            <span className="companion-icon">
              <Microscope size={21} />
            </span>
            <span className="companion-no">02 / VISION</span>
            <h3>DeFungi Morphology Model</h3>
            <p>
              Bundled MobileNetV3-Small Float16 LiteRT classifier (3.09 MB)
              trained on 5 fungal hyphae morphology classes with GPU/CPU
              delegates.
            </p>
            <span className="companion-tag">LITERT 1.0 · MICROTRACE-ML</span>
          </article>
          <article className="companion-card">
            <span className="companion-icon">
              <Bot size={21} />
            </span>
            <span className="companion-no">03 / COMPANION</span>
            <h3>Interactive Lab Mascot</h3>
            <p>
              Led by Aiko (plus 21 selectable anime companions in Settings)
              animating on chat bubbles with Claude-style activity states.
            </p>
            <span className="companion-tag">22 CHARACTERS · AIKO DEFAULT</span>
          </article>
          <article className="companion-card">
            <span className="companion-icon">
              <Aperture size={21} />
            </span>
            <span className="companion-no">04 / OPTICS</span>
            <h3>CameraX Reticle Bench</h3>
            <p>
              Calibrated crosshair viewfinder with 1x / 2x / 4x zoom presets,
              flash toggle, focus &amp; exposure lock, and filmstrip capture.
            </p>
            <span className="companion-tag">CAMERAX · LAPLACIAN FOCUS</span>
          </article>
          <article className="companion-card">
            <span className="companion-icon">
              <Database size={21} />
            </span>
            <span className="companion-no">05 / RECORDS</span>
            <h3>Swipeable Session Folders</h3>
            <p>
              Tactile folder cards backed by Drift SQLite. Swipe left or right
              to edit specimen metadata or safely delete with confirmation.
            </p>
            <span className="companion-tag">DRIFT SQLITE · PROTECTED CACHE</span>
          </article>
          <article className="companion-card">
            <span className="companion-icon">
              <FileText size={21} />
            </span>
            <span className="companion-no">06 / EXPORT</span>
            <h3>Vector PDF &amp; JSON Reports</h3>
            <p>
              Compile captured fields, quality metrics, AI proposals, and
              microscopist sign-off into structured multi-page PDF reports.
            </p>
            <span className="companion-tag">PDF EXPORT · AUDIT TRAIL</span>
          </article>
        </div>
        <p className="companion-footnote">
          <span className="live-dot"></span> RESEARCH USE ONLY — ALL AUTOMATED
          PREDICTIONS REQUIRE QUALIFIED MICROSCOPIST VERIFICATION.
        </p>
      </section>

      <section className="workstation wrap section-pad" id="workstation">
        <div className="section-heading">
          <div>
            <span className="section-index">03 — THE WORKFLOW</span>
            <h2>
              From eyepiece
              <br />
              to evidence.
            </h2>
          </div>
          <p>
            Capture a field, check the image, review the result and keep the
            record.
          </p>
        </div>
        <div className="workflow-layout">
          <div
            className="workflow-list"
            role="tablist"
            aria-label="Workstation stages"
          >
            {steps.map((s) => (
              <button
                key={s.id}
                role="tab"
                aria-selected={active === s.id}
                className={
                  active === s.id ? 'workflow-tab selected' : 'workflow-tab'
                }
                onClick={() => setActive(s.id)}
              >
                <span className="workflow-number">{s.number}</span>
                <span className="workflow-title">{s.title}</span>
                <ArrowUpRight className="workflow-arrow" size={17} />
              </button>
            ))}
          </div>
          <div className="workflow-detail" role="tabpanel">
            <div className="detail-top">
              <span>{activeStep.eyebrow}</span>
              <span>STAGE {activeStep.number} / 04</span>
            </div>
            <div className="detail-icon">
              <Icon size={26} />
            </div>
            <h3>{activeStep.title}</h3>
            <p>{activeStep.body}</p>
            <ul>
              {activeStep.details.map((d) => (
                <li key={d}>
                  <span className="check">+</span>
                  {d}
                </li>
              ))}
            </ul>
            <div className="detail-foot">
              <span>MICROTRACE WORKFLOW</span>
              <span>{activeStep.number} — 04</span>
            </div>
          </div>
        </div>
      </section>

      <section className="principles" id="principles">
        <div className="wrap section-pad">
          <div className="section-heading light-heading">
            <div>
              <span className="section-index">04 — IN PRACTICE</span>
              <h2>
                Designed for the
                <br />
                <em>real laboratory.</em>
              </h2>
            </div>
            <p>
              Made for real benches, real samples and days when the internet
              isn&apos;t available.
            </p>
          </div>
          <div className="principle-grid">
            <article>
              <WifiOff />
              <span className="principle-num">01</span>
              <h3>Works without the cloud</h3>
              <p>
                Core workflows, LiteRT vision, and GGUF chat run on the device.
                No account or external server required.
              </p>
            </article>
            <article>
              <ScanLine />
              <span className="principle-num">02</span>
              <h3>Quality before inference</h3>
              <p>
                Image-quality heuristics identify blur, exposure issues and
                optical misalignment before analysis begins.
              </p>
            </article>
            <article>
              <ShieldCheck />
              <span className="principle-num">03</span>
              <h3>Human review is explicit</h3>
              <p>
                Model outputs remain assistive proposals. Confirmation,
                correction and rejection belong to the qualified reviewer.
              </p>
            </article>
            <article>
              <Database />
              <span className="principle-num">04</span>
              <h3>Records stay connected</h3>
              <p>
                Images, sessions, model metadata and review decisions are linked
                in SQLite and protected by confirmation guards.
              </p>
            </article>
          </div>
        </div>
      </section>

      <section className="record-section wrap section-pad">
        <div className="record-copy">
          <span className="section-index">05 — KEEP THE CONTEXT</span>
          <h2>
            A result is more
            <br />
            than an image.
          </h2>
          <p>
            Where it came from matters. So do the conditions, the method and the
            notes made along the way. MICROTRACE keeps that context close to the
            observation.
          </p>
          <span className="record-caption">
            <span className="live-dot"></span> A CONNECTED RECORD, FROM FIRST
            LOOK TO REVIEW
          </span>
        </div>
        <div
          className="record-illustration"
          aria-label="Illustration of a scientific field record"
        >
          <div className="record-sheet">
            <div className="record-sheet-head">
              <span>FIELD RECORD / 014</span>
              <span>SIGNED OFF</span>
            </div>
            <svg
              viewBox="0 0 440 210"
              role="img"
              aria-label="Abstract microscope field drawing"
            >
              <defs>
                <clipPath id="recordClip">
                  <rect x="8" y="8" width="424" height="194" />
                </clipPath>
              </defs>
              <rect x="8" y="8" width="424" height="194" fill="#131a25" />
              <g
                clipPath="url(#recordClip)"
                fill="none"
                stroke="#9ed62b"
                strokeWidth="5"
                strokeLinecap="round"
              >
                <path d="M-10 170 C55 120 88 144 142 90 S232 102 278 52 S368 35 455 -5" />
                <path d="M142 90 C130 45 95 28 68 -10 M278 52 C300 94 344 116 400 120" />
                <path d="M216 108 C200 142 215 170 248 220" />
              </g>
              <g fill="#c8f751" stroke="#06080d" strokeWidth="2">
                <ellipse
                  cx="104"
                  cy="129"
                  rx="9"
                  ry="14"
                  transform="rotate(42 104 129)"
                />
                <ellipse
                  cx="236"
                  cy="89"
                  rx="10"
                  ry="14"
                  transform="rotate(32 236 89)"
                />
                <ellipse
                  cx="355"
                  cy="75"
                  rx="10"
                  ry="14"
                  transform="rotate(42 355 75)"
                />
              </g>
              <path
                d="M220 8v194M8 105h424"
                stroke="#c8f751"
                strokeWidth="1"
                opacity=".4"
                strokeDasharray="4 5"
              />
            </svg>
            <div className="record-sheet-meta">
              <span>OBSERVATION</span>
              <strong>Hyphal morphology · Class H2</strong>
              <span>NOTES / SAMPLE / METHOD</span>
            </div>
            <div className="record-sheet-foot">
              <span>IMAGE + NOTES + CONDITIONS</span>
              <span>014 ↗</span>
            </div>
          </div>
          <span className="record-stamp">
            FIELD
            <br />
            NOTES
          </span>
        </div>
      </section>

      <section className="download-band">
        <div className="wrap download-inner">
          <div>
            <span className="section-index">06 — GET THE APP</span>
            <h2>
              Make more of
              <br />
              <em>what you can see.</em>
            </h2>
            <p>
              Download the v0.4.1 Android release (130 MB) and pair your phone
              with a compatible optical microscope.
            </p>
            <a
              className="button button-cream"
              href={RELEASE}
              target="_blank"
              rel="noreferrer"
            >
              Download for Android <ArrowUpRight size={17} />
            </a>
          </div>
          <div className="download-aside">
            <span className="download-mark">
              <Aperture size={48} />
            </span>
            <span>MICROTRACE / ANDROID v0.4.1</span>
            <span>Latest release on GitHub</span>
            <a href={ML_REPO} target="_blank" rel="noreferrer">
              View ML repository <ArrowUpRight size={14} />
            </a>
          </div>
        </div>
      </section>

      <section className="faq wrap section-pad" id="questions">
        <div className="section-heading">
          <div>
            <span className="section-index">07 — GOOD TO KNOW</span>
            <h2>
              Before you
              <br />
              look closer.
            </h2>
          </div>
          <p>
            A few practical details about the workstation, its use and its
            limits.
          </p>
        </div>
        <div className="faq-list">
          {faqs.map(([q, a], i) => (
            <div
              className={openFaq === i ? 'faq-item active' : 'faq-item'}
              key={q}
            >
              <button
                onClick={() => setOpenFaq(openFaq === i ? -1 : i)}
                aria-expanded={openFaq === i}
              >
                <span>{q}</span>
                <ChevronDown size={18} />
              </button>
              {openFaq === i && <p>{a}</p>}
            </div>
          ))}
        </div>
      </section>

      <footer className="footer">
        <div className="wrap footer-top">
          <div className="footer-brand">
            <a className="brand" href="#top">
              <span className="brand-mark">
                <Aperture size={21} />
              </span>
              <span>MICROTRACE</span>
            </a>
            <p>A digital workspace for scientific work.</p>
          </div>
          <div className="footer-links">
            <a href="#companion">Capabilities</a>
            <a href="#principles">Principles</a>
            <a href={REPO} target="_blank" rel="noreferrer">
              GitHub <ArrowUpRight size={13} />
            </a>
            <a href={ML_REPO} target="_blank" rel="noreferrer">
              microtrace-ml <ArrowUpRight size={13} />
            </a>
            <a href={RELEASE} target="_blank" rel="noreferrer">
              Downloads <ArrowUpRight size={13} />
            </a>
          </div>
          <div className="footer-parent">
            <span>A PRODUCT OF</span>
            <a href="https://bias.science" target="_blank" rel="noreferrer">
              <img
                src={BIAS_LOGO}
                alt="BIAS — Basira Institute for Advanced Science"
              />
            </a>
            <small>Basira Institute for Advanced Science</small>
          </div>
        </div>
        <div className="wrap footer-bottom">
          <span>© {new Date().getFullYear()} MICROTRACE · BIAS</span>
          <span>MADE FOR THE WORK.</span>
          <span>RESEARCH USE ONLY</span>
        </div>
      </footer>
    </main>
  );
}

export default App;
