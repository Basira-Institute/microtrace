import React, { useEffect, useRef, useState } from 'react';

const ANIMS = {
  idle: { row: 0, frames: 6 },
  walkRight: { row: 1, frames: 8 },
  walkLeft: { row: 2, frames: 8 },
  wave: { row: 3, frames: 4 },
  jump: { row: 4, frames: 5 },
  jog: { row: 7, frames: 6 },
  inspect: { row: 8, frames: 6 },
};

const SECTION_NOTES = [
  { id: 'top', note: '40× brightfield ready!' },
  { id: 'companion', note: 'GGUF + LiteRT on-device' },
  { id: 'workstation', note: 'Eyepiece to signed-off PDF' },
  { id: 'principles', note: '100% offline & private' },
  { id: 'questions', note: 'Grab v0.4.2 APK!' },
];

const TAP_LINES = [
  'Cooking…',
  'Focusing lens…',
  'Staining slide…',
  'Percolating…',
  'Ready to inspect!',
];

export default function AikoCompanion() {
  const canvasRef = useRef(null);
  const imgRef = useRef(null);
  const [anim, setAnim] = useState('wave');
  const [frame, setFrame] = useState(0);
  const [note, setNote] = useState('Hi! Scroll to explore');
  const [tucked, setTucked] = useState(false);
  const [tapCount, setTapCount] = useState(0);
  const scrollTimerRef = useRef(null);
  const lastYRef = useRef(0);

  // Load 8x9 sprite atlas once
  useEffect(() => {
    const img = new Image();
    img.src = '/aiko-atlas.webp';
    img.onload = () => {
      imgRef.current = img;
    };
  }, []);

  // Advance sprite frame at ~7 fps
  useEffect(() => {
    const spec = ANIMS[anim] || ANIMS.idle;
    const id = setInterval(() => {
      setFrame((prev) => (prev + 1) % spec.frames);
    }, 145);
    return () => clearInterval(id);
  }, [anim]);

  // Draw current sprite frame onto crisp canvas
  useEffect(() => {
    const canvas = canvasRef.current;
    const img = imgRef.current;
    if (!canvas || !img) return;
    const ctx = canvas.getContext('2d');
    const spec = ANIMS[anim] || ANIMS.idle;
    const col = frame % spec.frames;
    const cellW = img.width / 8;
    const cellH = img.height / 9;

    ctx.clearRect(0, 0, canvas.width, canvas.height);
    ctx.drawImage(
      img,
      col * cellW,
      spec.row * cellH,
      cellW,
      cellH,
      0,
      0,
      canvas.width,
      canvas.height
    );
  }, [anim, frame]);

  // Greet briefly on mount then settle to idle
  useEffect(() => {
    const t = setTimeout(() => setAnim('idle'), 2200);
    return () => clearTimeout(t);
  }, []);

  // Follow user scroll: jog/walk while scrolling + update section note
  useEffect(() => {
    const onScroll = () => {
      const y = window.scrollY;
      const goingDown = y >= lastYRef.current;
      lastYRef.current = y;

      setAnim(goingDown ? 'walkRight' : 'walkLeft');

      // Find visible section note
      for (let i = SECTION_NOTES.length - 1; i >= 0; i--) {
        const el = document.getElementById(SECTION_NOTES[i].id);
        if (el) {
          const rect = el.getBoundingClientRect();
          if (rect.top <= window.innerHeight * 0.55) {
            setNote(SECTION_NOTES[i].note);
            break;
          }
        }
      }

      if (scrollTimerRef.current) clearTimeout(scrollTimerRef.current);
      scrollTimerRef.current = setTimeout(() => {
        setAnim('idle');
      }, 420);
    };

    window.addEventListener('scroll', onScroll, { passive: true });
    return () => {
      window.removeEventListener('scroll', onScroll);
      if (scrollTimerRef.current) clearTimeout(scrollTimerRef.current);
    };
  }, []);

  const triggerAction = (nextAnim, customNote) => {
    setAnim(nextAnim);
    setFrame(0);
    if (customNote) setNote(customNote);
  };

  const handleSpriteClick = () => {
    if (tucked) {
      setTucked(false);
      triggerAction('wave', 'Hey there!');
      return;
    }
    const next = tapCount + 1;
    setTapCount(next);
    const cycle = ['jump', 'wave', 'inspect'];
    triggerAction(cycle[next % cycle.length], TAP_LINES[next % TAP_LINES.length]);
  };

  return (
    <aside
      className={tucked ? 'aiko-dock tucked' : 'aiko-dock'}
      aria-label="Interactive Aiko companion"
    >
      {!tucked && (
        <div className="aiko-bubble">
          <span>{note}</span>
          <button
            type="button"
            className="aiko-tuck"
            onClick={() => setTucked(true)}
            aria-label="Minimize Aiko"
            title="Tuck to edge"
          >
            –
          </button>
        </div>
      )}

      <button
        type="button"
        className="aiko-stage"
        onClick={handleSpriteClick}
        aria-label="Interact with Aiko"
      >
        <canvas ref={canvasRef} width={96} height={104} className="aiko-canvas" />
      </button>

      {!tucked && (
        <div className="aiko-controls" role="group" aria-label="Aiko animations">
          <button
            type="button"
            className={anim === 'wave' ? 'active' : ''}
            onClick={() => triggerAction('wave', 'Waving hello!')}
          >
            Wave
          </button>
          <button
            type="button"
            className={anim === 'walkRight' || anim === 'jog' ? 'active' : ''}
            onClick={() => triggerAction('jog', 'Patrolling bench…')}
          >
            Walk
          </button>
          <button
            type="button"
            className={anim === 'jump' ? 'active' : ''}
            onClick={() => triggerAction('jump', 'Woohoo!')}
          >
            Jump
          </button>
          <button
            type="button"
            className={anim === 'inspect' ? 'active' : ''}
            onClick={() => triggerAction('inspect', 'Inspecting slide…')}
          >
            Inspect
          </button>
        </div>
      )}
    </aside>
  );
}
