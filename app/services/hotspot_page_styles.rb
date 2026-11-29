# Extra CSS + decoration for the ready-made hotspot page designs.
#
# A design opts in with  design["style"]["preset"] = "<id>".
# Colors still come from design["theme"] (so admins can tweak them after
# applying a preset); this class only adds structure: backgrounds, card and
# button shapes, ornaments and a little ambient animation.
#
# Only whitelisted preset ids are ever used. No free-form CSS from the design
# JSON ever reaches the page.
class HotspotPageStyles
  BASE_CSS = <<~'CSS'.freeze
    .card { position: relative; z-index: 2; }
    @media (prefers-reduced-motion: reduce) {
      *, *::before, *::after { animation: none !important; }
    }
  CSS

  META = {
    "christmas"  => { badge: "🎄", heading_fallback: "Georgia, serif",
                      decor: { emoji: ["❄️", "❅", "❆"], mode: "fall", count: 16 } },
    "halloween"  => { badge: "🎃", heading_fallback: "Georgia, serif",
                      decor: { emoji: ["🦇", "👻", "🎃"], mode: "float", count: 9 } },
    "neon"       => { badge: "⚡", heading_fallback: "sans-serif", decor: nil },
    "corporate"  => { badge: "🌐", heading_fallback: "sans-serif", decor: nil },
    "cafe"       => { badge: "☕", heading_fallback: "'Brush Script MT', cursive",
                      decor: { emoji: ["☕", "🍪"], mode: "float", count: 7 } },
    "hotel"      => { badge: "🛎️", heading_fallback: "Georgia, 'Times New Roman', serif", decor: nil },
    "restaurant" => { badge: "🍽️", heading_fallback: "Georgia, serif", decor: nil },
    "government" => { badge: "🏛️", heading_fallback: "Arial, sans-serif", decor: nil },
    "aurora"     => { badge: "✨", heading_fallback: "sans-serif", decor: nil },
    "brutalist"  => { badge: "👋", heading_fallback: "Impact, sans-serif", decor: nil },
    "terminal"   => { badge: "📶", heading_fallback: "ui-monospace, Menlo, Consolas, monospace", decor: nil },
    "safari"     => { badge: "🌅", heading_fallback: "Georgia, serif",
                      decor: { emoji: ["✨"], mode: "float", count: 8 } },
    "bento"      => { badge: "📶", heading_fallback: "sans-serif", decor: nil }
  }.freeze

  PRESET_CSS = {
    # ───────────────────────────── CHRISTMAS ─────────────────────────────
    "christmas" => <<~'CSS',
      body {
        background:
          radial-gradient(ellipse 80% 50% at 50% -10%, color-mix(in srgb, var(--primary) 28%, transparent), transparent 70%),
          radial-gradient(ellipse 60% 40% at 100% 100%, color-mix(in srgb, var(--accent) 14%, transparent), transparent 70%),
          linear-gradient(180deg, var(--background), #06140d);
        background-attachment: fixed;
      }
      body::after {
        content: ""; position: fixed; left: 0; right: 0; bottom: 0; height: 70px; z-index: 1; pointer-events: none;
        background:
          radial-gradient(80px 46px at 8% 100%, #f8fafc 97%, transparent 100%),
          radial-gradient(110px 58px at 30% 100%, #e6edf5 97%, transparent 100%),
          radial-gradient(90px 50px at 56% 100%, #f8fafc 97%, transparent 100%),
          radial-gradient(120px 60px at 82% 100%, #e6edf5 97%, transparent 100%),
          radial-gradient(70px 40px at 100% 100%, #f8fafc 97%, transparent 100%);
      }
      .card {
        border: 2px solid color-mix(in srgb, var(--secondary) 60%, transparent);
        box-shadow: 0 0 0 4px color-mix(in srgb, var(--primary) 30%, transparent), 0 30px 60px -20px rgba(0,0,0,.6);
      }
      .card::before {
        content: ""; display: block; height: 10px;
        background: repeating-linear-gradient(135deg, #d62839 0 14px, #ffffff 14px 28px);
      }
      .header { position: relative; padding-top: 44px; }
      .header::before {
        content: ""; position: absolute; top: 0; left: 0; right: 0; height: 22px;
        background:
          radial-gradient(circle 5px at 12px 11px, #ff5a5a 92%, transparent 100%) 0 0 / 96px 22px repeat-x,
          radial-gradient(circle 5px at 36px 11px, #ffd23f 92%, transparent 100%) 0 0 / 96px 22px repeat-x,
          radial-gradient(circle 5px at 60px 11px, #4ade80 92%, transparent 100%) 0 0 / 96px 22px repeat-x,
          radial-gradient(circle 5px at 84px 11px, #60a5fa 92%, transparent 100%) 0 0 / 96px 22px repeat-x;
        animation: xmasTwinkle 1.8s ease-in-out infinite;
      }
      @keyframes xmasTwinkle { 0%, 100% { opacity: 1; } 50% { opacity: .5; } }
      .header h1 { text-shadow: 0 2px 0 rgba(0,0,0,.35); }
      .header .wifi-badge { background: color-mix(in srgb, var(--primary) 30%, transparent); border-color: var(--secondary); }
      .section-card { background: color-mix(in srgb, var(--surface) 80%, var(--primary) 8%); border-color: color-mix(in srgb, var(--secondary) 45%, transparent); }
      .section-heading::before { content: "🎁 "; }
      .pkg { border-color: color-mix(in srgb, var(--secondary) 40%, transparent); }
    CSS

    # ───────────────────────────── HALLOWEEN ─────────────────────────────
    "halloween" => <<~'CSS',
      body {
        background:
          radial-gradient(circle 46px at 84% 9%, #ffe3a3 0 96%, transparent 100%),
          radial-gradient(circle 160px at 84% 9%, color-mix(in srgb, var(--primary) 24%, transparent), transparent 70%),
          radial-gradient(ellipse 120% 40% at 50% 112%, color-mix(in srgb, var(--secondary) 35%, transparent), transparent 70%),
          var(--background);
        background-attachment: fixed;
      }
      body::after {
        content: ""; position: fixed; left: 0; right: 0; bottom: 0; height: 170px; z-index: 1; pointer-events: none;
        background: linear-gradient(0deg, color-mix(in srgb, var(--secondary) 30%, transparent), transparent);
      }
      .card {
        border: 2px solid var(--primary);
        box-shadow: 0 0 0 1px #000, 0 0 36px color-mix(in srgb, var(--primary) 40%, transparent), 0 30px 60px -20px rgba(0,0,0,.7);
      }
      .header { position: relative; background: linear-gradient(180deg, color-mix(in srgb, var(--secondary) 24%, transparent), transparent); }
      .header::after { content: "🕸️"; position: absolute; top: 4px; right: 8px; font-size: 38px; line-height: 1; opacity: .85; }
      .header h1 { letter-spacing: .04em; text-shadow: 0 0 18px color-mix(in srgb, var(--primary) 60%, transparent); }
      .header h1::after { content: " 🕷️"; font-size: .7em; }
      .header .wifi-badge { background: color-mix(in srgb, var(--primary) 25%, transparent); border-color: var(--primary); }
      .section-card { background: color-mix(in srgb, var(--secondary) 12%, var(--surface)); border-color: color-mix(in srgb, var(--primary) 45%, transparent); }
      .section-heading::before { content: "🎃 "; }
      .pkg { border-style: dashed; border-color: color-mix(in srgb, var(--primary) 55%, transparent); }
    CSS

    # ───────────────────────────── NEON GRID ─────────────────────────────
    "neon" => <<~'CSS',
      body { background: var(--background); }
      body::before {
        content: ""; position: fixed; left: -50%; right: -50%; bottom: 0; height: 55vh; z-index: 0; pointer-events: none;
        background-image:
          linear-gradient(color-mix(in srgb, var(--secondary) 60%, transparent) 1px, transparent 1px),
          linear-gradient(90deg, color-mix(in srgb, var(--secondary) 60%, transparent) 1px, transparent 1px);
        background-size: 46px 46px;
        transform: perspective(380px) rotateX(62deg); transform-origin: 50% 100%;
        -webkit-mask-image: linear-gradient(to top, #000 10%, transparent 90%);
        mask-image: linear-gradient(to top, #000 10%, transparent 90%);
      }
      body::after {
        content: ""; position: fixed; left: 50%; bottom: 20vh; width: 260px; height: 260px; margin-left: -130px;
        border-radius: 50%; z-index: 0; pointer-events: none; opacity: .3;
        background: linear-gradient(180deg, var(--secondary), var(--primary));
        -webkit-mask-image: repeating-linear-gradient(180deg, #000 0 14px, transparent 14px 20px);
        mask-image: repeating-linear-gradient(180deg, #000 0 14px, transparent 14px 20px);
      }
      .card {
        background: color-mix(in srgb, var(--surface) 90%, transparent);
        border: 1px solid var(--primary);
        box-shadow: 0 0 0 1px color-mix(in srgb, var(--primary) 60%, transparent),
                    0 0 30px color-mix(in srgb, var(--primary) 45%, transparent),
                    0 0 90px color-mix(in srgb, var(--secondary) 28%, transparent);
      }
      .header h1 {
        text-transform: uppercase; letter-spacing: .08em;
        text-shadow: 0 0 6px var(--primary), 0 0 22px color-mix(in srgb, var(--primary) 70%, transparent);
      }
      .header .wifi-badge { border-radius: 50%; background: transparent; border: 2px solid var(--secondary); box-shadow: 0 0 16px var(--secondary), inset 0 0 12px color-mix(in srgb, var(--secondary) 60%, transparent); }
      .section-card { background: color-mix(in srgb, var(--surface) 70%, transparent); border: 1px solid color-mix(in srgb, var(--primary) 55%, transparent); border-radius: 12px; }
      .section-heading { text-shadow: 0 0 10px color-mix(in srgb, var(--primary) 70%, transparent); }
      .pkg { border-color: color-mix(in srgb, var(--secondary) 60%, transparent); }
      .pkg:hover { box-shadow: 0 0 16px color-mix(in srgb, var(--secondary) 60%, transparent); }
      .field:focus { box-shadow: 0 0 0 3px color-mix(in srgb, var(--primary) 35%, transparent), 0 0 18px color-mix(in srgb, var(--primary) 50%, transparent); }
      .btn { box-shadow: 0 0 20px color-mix(in srgb, var(--btn-primary) 55%, transparent); text-transform: uppercase; letter-spacing: .06em; }
    CSS

    # ───────────────────────────── CORPORATE ─────────────────────────────
    "corporate" => <<~'CSS',
      body { background: linear-gradient(180deg, #e2e9f4 0, var(--background) 340px); }
      .card {
        background: var(--surface); backdrop-filter: none;
        border: 1px solid #d5deea;
        box-shadow: 0 24px 48px -24px rgba(15,23,42,.28), 0 2px 6px rgba(15,23,42,.06);
      }
      .header { background: linear-gradient(135deg, #0b1f4d, #1e3a8a 70%, #1d4ed8); border-bottom: 0; padding: 30px 24px 24px; }
      .header h1, .header p { color: #ffffff; }
      .header .wifi-badge { background: rgba(255,255,255,.14); border-color: rgba(255,255,255,.35); }
      .header img.logo { background: #ffffff; padding: 6px 12px; border-radius: 10px; }
      .support-top { background: #f1f5fb; }
      .section-card { background: #f8fafc; border: 1px solid #dbe3ee; border-left: 4px solid var(--primary); border-radius: 12px; }
      .pkg { background: #ffffff; border: 1px solid #dbe3ee; border-radius: 10px; box-shadow: 0 1px 2px rgba(15,23,42,.05); }
      .pkg:hover { border-color: var(--primary); }
      .pkg.selected { background: #eff4ff; border-color: var(--primary); }
      .field { background: #ffffff; border: 1px solid #b8c4d6; border-radius: 10px; }
      .field:focus { border-color: var(--primary); box-shadow: 0 0 0 3px rgba(29,78,216,.18); }
      .btn { background: var(--btn-primary); border-radius: 10px; letter-spacing: .01em; }
    CSS

    # ───────────────────────────── CAFE ─────────────────────────────
    "cafe" => <<~'CSS',
      body {
        background:
          radial-gradient(circle at 20% 10%, rgba(139,90,43,.12) 0 2px, transparent 3px) 0 0 / 26px 26px,
          radial-gradient(circle at 70% 60%, rgba(139,90,43,.08) 0 2px, transparent 3px) 0 0 / 34px 34px,
          var(--background);
      }
      .card {
        background: var(--surface); backdrop-filter: none;
        border: 2px solid #2a2420;
        box-shadow: 8px 8px 0 color-mix(in srgb, var(--primary) 35%, transparent);
      }
      .header { position: relative; background: #2a2420; border-bottom: 4px double #d8c3a0; }
      .header::after { content: ""; position: absolute; inset: 10px; border: 1.5px dashed rgba(255,255,255,.35); border-radius: 10px; pointer-events: none; }
      .header h1 { color: #fff7e8; }
      .header p { color: #ecdcc0; }
      .header .wifi-badge { background: #fff7e8; border-color: #fff7e8; }
      .section-card { background: #ffffff; border: 2px solid #2a2420; border-radius: 14px; box-shadow: 4px 4px 0 rgba(42,36,32,.18); }
      .section-heading::before { content: "☕ "; }
      .pkg { background: transparent; border: 0; border-bottom: 2px dotted color-mix(in srgb, var(--text) 45%, transparent); border-radius: 0; padding: 12px 2px; }
      .pkg > div:last-child strong { color: var(--primary); font-size: 18px; }
      .pkg.selected { background: color-mix(in srgb, var(--primary) 10%, transparent); }
      .field { background: #ffffff; border: 2px solid #2a2420; border-radius: 10px; }
      .btn { border-radius: 12px; border: 2px solid #2a2420; background: var(--btn-primary); box-shadow: 3px 3px 0 #2a2420; }
    CSS

    # ───────────────────────────── HOTEL ─────────────────────────────
    "hotel" => <<~'CSS',
      body {
        background:
          radial-gradient(ellipse 90% 60% at 50% 0%, #ffffff 0, transparent 70%),
          repeating-linear-gradient(45deg, rgba(168,132,58,.06) 0 2px, transparent 2px 14px),
          var(--background);
      }
      .card {
        background: var(--surface); backdrop-filter: none; border: 1px solid #d9c9a3;
        box-shadow: 0 0 0 6px var(--surface), 0 0 0 7px #c9a24b, 0 40px 70px -30px rgba(60,40,10,.35);
      }
      .header { padding: 40px 24px 26px; border-bottom: 0; }
      .header h1 { letter-spacing: .14em; text-transform: uppercase; font-size: 22px; }
      .header p { letter-spacing: .22em; text-transform: uppercase; font-size: 11px; }
      .header::after { content: ""; display: block; width: 90px; height: 1px; margin: 18px auto 0; background: linear-gradient(90deg, transparent, #b08d3c, transparent); }
      .header .wifi-badge { border-radius: 50%; background: transparent; border: 1px solid #b08d3c; }
      .support-top { background: #faf3e3; border-color: #e5d7b4; }
      .section-card { background: transparent; border: 1px solid #d9c9a3; border-radius: 2px; }
      .section-heading { letter-spacing: .12em; text-transform: uppercase; font-size: 14px; }
      .pkg { border-radius: 2px; border-color: #d9c9a3; }
      .pkg.selected { background: #faf3e3; border-color: #b08d3c; }
      .field { border-radius: 2px; border-width: 1px; border-color: #b9a67a; background: #ffffff; }
      .btn { border-radius: 2px; text-transform: uppercase; letter-spacing: .14em; font-size: 13px; }
    CSS

    # ───────────────────────────── RESTAURANT ─────────────────────────────
    "restaurant" => <<~'CSS',
      body {
        background:
          repeating-linear-gradient(0deg, color-mix(in srgb, var(--primary) 20%, transparent) 0 28px, transparent 28px 56px),
          repeating-linear-gradient(90deg, color-mix(in srgb, var(--primary) 20%, transparent) 0 28px, transparent 28px 56px),
          var(--background);
      }
      body::before {
        content: ""; position: fixed; inset: 0; z-index: 0; pointer-events: none;
        background: radial-gradient(ellipse at center, transparent 30%, rgba(0,0,0,.55));
      }
      .card {
        background: var(--surface); backdrop-filter: none;
        border: 1px solid color-mix(in srgb, var(--secondary) 50%, transparent);
        outline: 1px solid color-mix(in srgb, var(--secondary) 35%, transparent); outline-offset: -10px;
      }
      .header { border-bottom: 0; padding-top: 38px; }
      .header p { letter-spacing: .2em; text-transform: uppercase; font-size: 12px; color: var(--secondary); }
      .header .wifi-badge { border-radius: 50%; }
      .section-card { background: color-mix(in srgb, var(--primary) 10%, var(--surface)); border: 1px solid color-mix(in srgb, var(--secondary) 35%, transparent); border-radius: 6px; }
      .section-heading { color: var(--secondary); }
      .section-heading::before { content: "🍽️ "; }
      .pkg { background: transparent; border: 0; border-bottom: 2px dotted color-mix(in srgb, var(--secondary) 60%, transparent); border-radius: 0; padding: 14px 2px; }
      .pkg > div:last-child strong { color: var(--secondary); font-size: 18px; }
      .pkg.selected { background: color-mix(in srgb, var(--secondary) 10%, transparent); }
      .btn { border-radius: 6px; letter-spacing: .04em; }
    CSS

    # ───────────────────────────── GOVERNMENT PUBLIC WIFI ─────────────────────────────
    "government" => <<~'CSS',
      body { background: var(--background); }
      body::before {
        content: ""; position: fixed; top: 0; left: 0; right: 0; height: 8px; z-index: 5; pointer-events: none;
        background: linear-gradient(90deg, #000000 0 33.3%, #bb0000 33.3% 66.6%, #006b3f 66.6% 100%);
      }
      .card { background: var(--surface); backdrop-filter: none; border: 2px solid #1f2937; border-radius: 8px; box-shadow: none; margin-top: 36px; }
      .header { background: #ffffff; border-bottom: 4px solid var(--primary); }
      .header h1 { font-size: 26px; font-weight: 800; }
      .header p { font-size: 16px; }
      .header .wifi-badge { background: #eef2f7; border: 2px solid #1f2937; border-radius: 12px; }
      .support-top { background: #eef2f7; }
      .quick-support .qs-phone { font-size: 20px; }
      .section-card { background: #ffffff; border: 2px solid #1f2937; border-radius: 6px; }
      .section-heading { font-size: 20px; }
      .section-sub { font-size: 15px; }
      .pkg { background: #ffffff; border: 2px solid #1f2937; border-radius: 6px; font-size: 17px; }
      .pkg:hover { border-color: var(--primary); background: #f0f7f3; }
      .pkg.selected { border-color: var(--primary); background: #e6f3ec; }
      .field { border: 2px solid #1f2937; border-radius: 6px; font-size: 18px; background: #ffffff; }
      .field:focus, .btn:focus-visible { outline: 3px solid #1d4ed8; outline-offset: 2px; }
      .btn { background: var(--btn-primary); border-radius: 6px; font-size: 18px; padding: 16px; border-bottom: 4px solid rgba(0,0,0,.35); }
    CSS

    # ───────────────────────────── AURORA GLASS ─────────────────────────────
    "aurora" => <<~'CSS',
      body { background: var(--background); }
      body::before {
        content: ""; position: fixed; inset: -25%; z-index: 0; pointer-events: none;
        background:
          radial-gradient(38% 38% at 22% 22%, color-mix(in srgb, var(--primary) 55%, transparent), transparent 70%),
          radial-gradient(34% 34% at 78% 28%, color-mix(in srgb, var(--secondary) 55%, transparent), transparent 70%),
          radial-gradient(40% 40% at 55% 88%, color-mix(in srgb, var(--accent) 45%, transparent), transparent 70%);
        filter: blur(36px);
        animation: auroraDrift 22s ease-in-out infinite alternate;
      }
      @keyframes auroraDrift {
        from { transform: translate3d(-3%, -2%, 0) rotate(0deg) scale(1); }
        to   { transform: translate3d(3%, 3%, 0) rotate(8deg) scale(1.12); }
      }
      .card {
        background: rgba(255,255,255,.07);
        -webkit-backdrop-filter: blur(26px) saturate(170%); backdrop-filter: blur(26px) saturate(170%);
        border: 1px solid rgba(255,255,255,.22);
        box-shadow: inset 0 1px 0 rgba(255,255,255,.25), 0 30px 80px -20px rgba(0,0,0,.6);
      }
      .header { border-bottom: 1px solid rgba(255,255,255,.14); }
      .header .wifi-badge { border-radius: 50%; border: 0; background: linear-gradient(135deg, var(--primary), var(--secondary)); box-shadow: 0 8px 30px -6px var(--primary); }
      .support-top { background: rgba(255,255,255,.06); }
      .section-card { background: rgba(255,255,255,.06); border: 1px solid rgba(255,255,255,.18); border-radius: 20px; }
      .pkg { background: rgba(255,255,255,.05); border: 1px solid rgba(255,255,255,.18); border-radius: 18px; }
      .pkg:hover { background: rgba(255,255,255,.1); }
      .pkg.selected { border-color: var(--primary); background: rgba(255,255,255,.12); }
      .field { background: rgba(255,255,255,.08); border: 1px solid rgba(255,255,255,.3); border-radius: 14px; }
      .btn { border-radius: 999px; box-shadow: 0 10px 30px -10px var(--btn-primary); }
    CSS

    # ───────────────────────────── NEO-BRUTALIST ─────────────────────────────
    "brutalist" => <<~'CSS',
      body { background: radial-gradient(#00000026 1.4px, transparent 1.6px) 0 0 / 18px 18px, var(--background); }
      .card { background: var(--surface); backdrop-filter: none; border: 3px solid #000; box-shadow: 8px 8px 0 #000; }
      .header { background: var(--secondary); border-bottom: 3px solid #000; }
      .header h1 { display: inline-block; background: #000; color: #fff; padding: 4px 14px; transform: rotate(-2deg); text-transform: uppercase; }
      .header p { color: #000; font-weight: 700; margin-top: 12px; }
      .header .wifi-badge { background: var(--primary); border: 3px solid #000; border-radius: 14px; box-shadow: 3px 3px 0 #000; }
      .support-top { background: var(--accent); border-bottom: 3px solid #000; }
      .section-card { border: 3px solid #000; border-radius: 14px; box-shadow: 5px 5px 0 #000; }
      .section-card:nth-of-type(odd)  { background: #ffd6e7; }
      .section-card:nth-of-type(even) { background: #c9f0ff; }
      .section-heading { text-transform: uppercase; }
      .pkg { background: #ffffff; border: 3px solid #000; border-radius: 12px; box-shadow: 4px 4px 0 #000; font-weight: 700; }
      .pkg:hover { transform: translate(-2px, -2px); box-shadow: 6px 6px 0 #000; }
      .pkg.selected { background: var(--accent); }
      .field { border: 3px solid #000; border-radius: 10px; background: #ffffff; color: #000; }
      .btn { background: var(--btn-primary); border: 3px solid #000; border-radius: 12px; box-shadow: 4px 4px 0 #000; text-transform: uppercase; letter-spacing: .04em; }
      .btn:hover { opacity: 1; transform: translate(-2px, -2px); box-shadow: 6px 6px 0 #000; }
      .btn:active { transform: translate(3px, 3px); box-shadow: 1px 1px 0 #000; }
      .pay-modal { border: 3px solid #000; box-shadow: 8px 8px 0 #000; }
      .tv-promo { border: 3px solid #000; background: var(--secondary); }
    CSS

    # ───────────────────────────── TERMINAL ─────────────────────────────
    "terminal" => <<~'CSS',
      :root { --font: 'JetBrains Mono', ui-monospace, Menlo, Consolas, monospace; }
      body { background: radial-gradient(ellipse at 50% 0, color-mix(in srgb, var(--primary) 12%, transparent), transparent 60%), var(--background); }
      body::after {
        content: ""; position: fixed; inset: 0; z-index: 3; pointer-events: none;
        background: repeating-linear-gradient(0deg, rgba(0,0,0,.16) 0 1px, transparent 1px 3px);
      }
      .card {
        background: var(--surface); backdrop-filter: none; border: 1px solid var(--primary); border-radius: 6px;
        box-shadow: 0 0 0 1px #000, 0 0 40px -8px color-mix(in srgb, var(--primary) 55%, transparent);
      }
      .header { position: relative; text-align: left; padding: 52px 20px 18px; border-bottom: 1px solid color-mix(in srgb, var(--primary) 40%, transparent); }
      .header::before {
        content: "● ● ●   connect.sh"; position: absolute; top: 0; left: 0; right: 0; padding: 8px 14px;
        font-size: 12px; letter-spacing: .06em; color: var(--primary);
        background: color-mix(in srgb, var(--primary) 10%, transparent);
        border-bottom: 1px solid color-mix(in srgb, var(--primary) 40%, transparent);
      }
      .header h1::before { content: "> "; color: var(--primary); }
      .header h1::after { content: "_"; color: var(--primary); animation: termBlink 1s steps(2, start) infinite; }
      @keyframes termBlink { to { visibility: hidden; } }
      .header .wifi-badge, .header img.logo { margin: 0 0 12px; }
      .header .wifi-badge { border-radius: 6px; }
      .support-top { background: transparent; }
      .section-card { background: transparent; border: 1px dashed color-mix(in srgb, var(--primary) 55%, transparent); border-radius: 4px; }
      .section-heading::before { content: "# "; color: var(--primary); }
      .pkg { border-radius: 4px; border-width: 1px; }
      .pkg:hover, .pkg.selected { border-color: var(--primary); background: color-mix(in srgb, var(--primary) 10%, transparent); }
      .field { background: #000000; border-width: 1px; border-radius: 4px; }
      .btn { background: transparent; color: var(--primary); border: 1px solid var(--primary); border-radius: 4px; }
      .btn::before { content: "$ "; }
      .btn:hover { background: var(--primary); color: var(--on-btn); opacity: 1; transform: none; }
    CSS

    # ───────────────────────────── SAFARI SUNSET ─────────────────────────────
    "safari" => <<~'CSS',
      body {
        background:
          radial-gradient(circle 54px at 50% 74%, #ffe08a 0 96%, transparent 100%),
          radial-gradient(ellipse 70% 38% at 50% 76%, color-mix(in srgb, var(--primary) 60%, transparent), transparent 70%),
          linear-gradient(180deg, #1b1033 0%, #5b2a63 30%, #c4476b 55%, #ff8c42 74%, #ffc15e 82%, #12091a 82.1%, #12091a 100%);
        background-attachment: fixed;
      }
      body::after {
        content: ""; position: fixed; left: 0; right: 0; bottom: 0; height: 22vh; min-height: 120px; z-index: 1; pointer-events: none;
        background: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 400 120'%3E%3Cpath fill='%2312091a' d='M0 120V104C70 98 130 108 200 103S340 98 400 104V120Z'/%3E%3Cpath fill='%2312091a' d='M296 104C298 86 297 76 293 62C278 61 262 63 254 67C264 55 292 49 320 50C348 49 376 55 386 66C372 62 354 61 340 62C336 76 336 90 338 104Z'/%3E%3Cpath fill='%2312091a' d='M70 104C71 92 70 86 68 78C58 78 48 79 42 82C49 74 66 70 82 71C98 70 112 74 118 81C108 78 96 78 88 79C86 87 86 96 88 104Z'/%3E%3C/svg%3E") center bottom / cover no-repeat;
      }
      .card {
        background: color-mix(in srgb, var(--surface) 86%, transparent);
        -webkit-backdrop-filter: blur(14px); backdrop-filter: blur(14px);
        border: 1px solid color-mix(in srgb, var(--primary) 45%, transparent);
        box-shadow: 0 30px 70px -20px rgba(0,0,0,.65);
      }
      .header .wifi-badge { border: 0; border-radius: 50%; background: linear-gradient(135deg, var(--btn-primary), var(--btn-secondary)); }
      .section-card { background: color-mix(in srgb, var(--primary) 10%, transparent); border-color: color-mix(in srgb, var(--primary) 35%, transparent); }
      .pkg { border-color: color-mix(in srgb, var(--secondary) 40%, transparent); }
      .pkg.selected { border-color: var(--secondary); }
    CSS

    # ───────────────────────────── BENTO LIGHT ─────────────────────────────
    "bento" => <<~'CSS',
      body {
        background:
          radial-gradient(60% 40% at 15% 0%, rgba(99,102,241,.14), transparent 70%),
          radial-gradient(50% 40% at 100% 20%, rgba(16,185,129,.12), transparent 70%),
          var(--background);
      }
      .card { background: transparent; backdrop-filter: none; border: 0; box-shadow: none; overflow: visible; }
      .header { position: relative; overflow: hidden; background: #111827; border: 0; border-radius: 28px; margin-bottom: 12px; padding: 32px 24px; }
      .header::after { content: ""; position: absolute; right: -40px; top: -40px; width: 150px; height: 150px; border-radius: 50%; background: radial-gradient(circle, #6366f1, transparent 70%); opacity: .7; }
      .header h1, .header p { color: #ffffff; position: relative; z-index: 1; }
      .header .wifi-badge { background: rgba(255,255,255,.12); border-color: rgba(255,255,255,.25); position: relative; z-index: 1; }
      .header img.logo { background: #ffffff; padding: 6px 12px; border-radius: 12px; position: relative; z-index: 1; }
      .support-top { background: #ffffff; border: 0; border-radius: 20px; margin-bottom: 12px; box-shadow: 0 1px 0 rgba(17,24,39,.04), 0 12px 28px -18px rgba(17,24,39,.3); }
      .panel { padding: 0; }
      .tabs { padding: 0 0 12px; }
      .packages-block, .section-card {
        background: #ffffff; border: 0; border-radius: 28px; padding: 20px; margin-bottom: 12px;
        box-shadow: 0 1px 0 rgba(17,24,39,.04), 0 18px 40px -22px rgba(17,24,39,.28);
      }
      .section-heading { font-size: 20px; letter-spacing: -.01em; }
      .pkg { background: #f6f5f2; border: 0; border-radius: 18px; padding: 16px; }
      .pkg:hover { background: #eeece7; }
      .pkg.selected { outline: 2px solid #111827; }
      .pkg > div:last-child strong { background: #111827; color: #ffffff; padding: 6px 12px; border-radius: 999px; font-size: 14px; }
      .field { background: #f6f5f2; border: 2px solid transparent; border-radius: 16px; }
      .field:focus { border-color: #111827; background: #ffffff; }
      .btn { background: var(--btn-primary); border-radius: 999px; padding: 16px; }
      .footer { padding-top: 4px; }
    CSS
  }.freeze

  DECOR_JS = <<~'JS'.freeze
    (function () {
      var C = __CFG__;
      try {
        var badge = document.querySelector('.header .wifi-badge');
        if (badge && C.badge) badge.textContent = C.badge;
        var D = C.decor;
        if (!D || !D.emoji || !D.emoji.length) return;
        if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;

        var st = document.createElement('style');
        st.textContent =
          '@keyframes fxd-fall{from{transform:translate3d(0,-10vh,0) rotate(0)}to{transform:translate3d(40px,110vh,0) rotate(360deg)}}' +
          '@keyframes fxd-rise{from{transform:translate3d(0,110vh,0)}to{transform:translate3d(-30px,-10vh,0)}}' +
          '@keyframes fxd-float{0%,100%{transform:translate3d(0,0,0)}50%{transform:translate3d(18px,-22px,0)}}';
        document.head.appendChild(st);

        var layer = document.createElement('div');
        layer.setAttribute('aria-hidden', 'true');
        layer.style.cssText = 'position:fixed;top:0;left:0;right:0;bottom:0;pointer-events:none;overflow:hidden;z-index:1;';
        for (var i = 0; i < D.count; i++) {
          var el = document.createElement('span');
          el.textContent = D.emoji[i % D.emoji.length];
          var css = 'position:absolute;left:' + (Math.random() * 96) + '%;font-size:' + (11 + Math.random() * 15) + 'px;opacity:.85;will-change:transform;';
          if (D.mode === 'float') {
            css += 'top:' + (Math.random() * 90) + '%;animation:fxd-float ' + (5 + Math.random() * 5) + 's ease-in-out ' + (-Math.random() * 5) + 's infinite;';
          } else {
            var dur = 9 + Math.random() * 9;
            css += 'top:0;animation:fxd-' + D.mode + ' ' + dur + 's linear ' + (-Math.random() * dur) + 's infinite;';
          }
          el.style.cssText = css;
          layer.appendChild(el);
        }
        document.body.appendChild(layer);
      } catch (e) { /* decoration must never break the portal */ }
    })();
  JS

  def self.preset_id(design)
    style = design.is_a?(Hash) ? design["style"] : nil
    id = style.is_a?(Hash) ? style["preset"].to_s : ""
    META.key?(id) ? id : nil
  end

  def initialize(design)
    @design = design.is_a?(Hash) ? design : {}
    @id = self.class.preset_id(@design)
  end

  def active?
    !@id.nil?
  end

  def css
    return "" unless active?
    [BASE_CSS, heading_css, PRESET_CSS.fetch(@id)].join("\n")
  end

  def js
    return "" unless active?
    meta = META.fetch(@id)
    cfg = { badge: meta[:badge], decor: meta[:decor] }.to_json
    DECOR_JS.sub("__CFG__") { cfg }
  end

  private

  # Optional display font for headings. Name is stripped to letters, digits,
  # spaces and hyphens so it can never break out of the CSS rule.
  def heading_css
    name = ((@design["typography"] || {})["heading_font"]).to_s.gsub(/[^A-Za-z0-9 \-]/, "").strip
    return "" if name.empty?
    fallback = META.fetch(@id)[:heading_fallback]
    ".header h1, .section-heading, .pay-modal-title, .pay-modal-pkg, .promo .price { font-family: '#{name}', #{fallback}; }"
  end
end