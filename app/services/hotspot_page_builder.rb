class HotspotPageBuilder
    include HotspotAppDownload   

   def initialize(account, design_override: nil, platform_domain: nil, router_name: nil, broadcast_override: nil)
    @account = account
    @settings = account.hotspot_setting
    @design = design_override || @settings&.page_design || {}
    @subdomain = account.subdomain
    @platform_domain = platform_domain || PlatformDomainResolvable::DEFAULT_PLATFORM_DOMAIN
    @router_name = router_name
    @broadcast_override = broadcast_override
  end


    def compile(preview: false)
    @preview = preview
    styles = HotspotPageStyles.new(@design)
    <<~HTML
      <!DOCTYPE html>
      <html lang="en">
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>#{header["title"] || @settings&.hotspot_name}</title>
        #{google_font_link}
        <style>#{compiled_css}
        #{styles.css}
        #{app_download_css}</style>
      </head>
      <body>
        <div id="app">#{skeleton_html}</div>
        <script>
          window.__HOTSPOT_CONFIG__ = #{config_json};
        </script>
        <script>#{compiled_js}</script>
        <script>#{styles.js}</script>
        <script>#{app_download_js}</script>
      </body>
      </html>
    HTML
  end

  private

  def theme = @design["theme"] || {}
  def typography = @design["typography"] || {}
  def layout = @design["layout"] || {}
  def header = @design["header"] || {}
  def footer_cfg = @design["footer"] || {}
  def features = @design["features"] || {}


    DEFAULT_SECTION_ORDER = %w[packages recover voucher mpesa loyalty].freeze

# Saved order first; anything missing is appended so no section can vanish.
def section_order
  saved = Array(layout["section_order"]).map(&:to_s).uniq & DEFAULT_SECTION_ORDER
  saved + (DEFAULT_SECTION_ORDER - saved)
end

  # ── Contrast guarantees ───────────────────────────────────────────────
  # Customers may have poor eyesight or be outdoors in sunlight, so text
  # contrast is enforced here instead of trusting every theme color to be
  # readable. Rules:
  #   * body text is always >= 7:1 against the background AND the surface
  #     (WCAG AAA). If a theme's text color fails, it falls back to
  #     black/white, whichever is readable on that background.
  #   * "muted" text is no longer a separate grey — it is derived from the
  #     text color in CSS, so it can never be faint.
  #   * text sitting on a primary/button color is picked automatically
  #     (black or white) based on that color's brightness.
  def hex_to_rgb(hex)
    h = hex.to_s.delete("#")
    h = h.chars.map { |c| c * 2 }.join if h.length == 3
    return nil unless h.match?(/\A[0-9a-fA-F]{6}\z/)
    [h[0, 2], h[2, 2], h[4, 2]].map { |x| x.to_i(16) }
  end

  def luminance(hex)
    rgb = hex_to_rgb(hex)
    return nil unless rgb
    r, g, b = rgb.map do |v|
      c = v / 255.0
      c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4
    end
    0.2126 * r + 0.7152 * g + 0.0722 * b
  end

  def contrast_ratio(a, b)
    la = luminance(a)
    lb = luminance(b)
    return nil unless la && lb
    hi, lo = [la, lb].max, [la, lb].min
    (hi + 0.05) / (lo + 0.05)
  end

  # Black or white, whichever reads better on the given background color.
  def readable_text_color(bg_hex)
    l = luminance(bg_hex)
    return "#ffffff" if l.nil?
    l > 0.179 ? "#000000" : "#ffffff"
  end

  def safe_text_color
    bg = theme["background"] || "#020617"
    surface = theme["surface"] || "#0f172a"
    txt = theme["text"] || "#e2e8f0"
    ratios = [contrast_ratio(txt, bg), contrast_ratio(txt, surface)].compact
    return txt if ratios.any? && ratios.min >= 7
    readable_text_color(bg)
  end

  def button_text_color
    lums = [
      theme["button_primary"] || theme["primary"] || "#38bdf8",
      theme["button_secondary"] || theme["secondary"] || "#a78bfa"
    ].map { |c| luminance(c) }.compact
    return "#ffffff" if lums.empty?
    (lums.sum / lums.size) > 0.179 ? "#000000" : "#ffffff"
  end

  def google_font_link
    url = typography["google_font_url"]
    url.present? ? %(<link rel="stylesheet" href="#{url}">) : ""
  end

  def api_base_url
    short_subdomain = @account.subdomain.to_s.split(".").first
    base = short_subdomain.present? ? "#{short_subdomain}.#{@platform_domain}" : @platform_domain
    "https://#{base}"
  end

  # Cloudinary (or any) URLs are already absolute (https://...) and are
  # returned untouched. Only bare relative paths get the platform domain
  # prefixed on. NOTE: if a logo still fails to load on the router itself,
  # the most likely cause is MikroTik's walled garden blocking the asset
  # host (e.g. res.cloudinary.com) before the client has authenticated —
  # that has to be whitelisted on the router
  # (/ip hotspot walled-garden add dst-host=*.cloudinary.com action=allow),
  # this helper can't fix that part.
  def absolute_url(path)
    return nil if path.blank?
    path.start_with?("http://", "https://") ? path : "#{api_base_url}#{path.start_with?('/') ? '' : '/'}#{path}"
  end

  def config_json
    {
      subdomain: @subdomain,
      router_name: @router_name,
      api_base: api_base_url,
      hotspot_name: @settings&.hotspot_name,
      hotspot_phone: @settings&.phone_number,
      hotspot_email: @settings&.email,
      features: features,
      section_order: section_order,
      header: header,
      footer: footer_cfg,
      preview: !!@preview,
      broadcast_override: @broadcast_override,
      mikrotik_mac: "$(mac)",
      mikrotik_ip: "$(ip)",
      mikrotik_link_orig: "$(link-orig)",
      
    }.to_json
  end

  def compiled_css
    base_size = [typography["base_size"].to_i, 15].max
    <<~CSS
      :root {
        --primary:         #{theme["primary"]         || "#38bdf8"};
        --secondary:       #{theme["secondary"]       || "#a78bfa"};
        --accent:          #{theme["accent"]          || "#34d399"};
        --btn-primary:     #{theme["button_primary"]  || theme["primary"] || "#38bdf8"};
        --btn-secondary:   #{theme["button_secondary"]|| theme["secondary"] || "#a78bfa"};
        --background:      #{theme["background"]      || "#020617"};
        --surface:         #{theme["surface"]         || "#0f172a"};
        --text:            #{safe_text_color};
        /* No separate grey anymore: "muted" is the text color, just very slightly softened. */
        --muted:           color-mix(in srgb, var(--text) 88%, var(--background));
        --on-btn:          #{button_text_color};
        --on-primary:      #{readable_text_color(theme["primary"] || "#38bdf8")};
        --radius:          #{layout["corner_radius"]   || 24}px;
        --font:            '#{typography["font_family"] || "Plus Jakarta Sans"}', sans-serif;
        --font-size:       #{base_size}px;
      }
      * { box-sizing: border-box; margin: 0; padding: 0; font-family: var(--font); }
      body {
        background: radial-gradient(circle at 20% -10%, color-mix(in srgb, var(--primary) 12%, transparent), transparent 60%),
                    radial-gradient(circle at 90% 110%, color-mix(in srgb, var(--secondary) 10%, transparent), transparent 60%),
                    var(--background);
        color: var(--text); font-size: var(--font-size); min-height: 100vh; line-height: 1.5;
      }
      .card {
        max-width: #{layout["card_width"] || 420}px;
        margin: 48px auto;
        background: color-mix(in srgb, var(--surface) 92%, transparent);
        backdrop-filter: blur(20px);
        border: 1px solid color-mix(in srgb, var(--text) 18%, transparent);
        border-radius: var(--radius);
        overflow: hidden;
        box-shadow: 0 30px 60px -20px rgba(0,0,0,.5);
      }
      .header { text-align: center; padding: 32px 24px 20px; border-bottom: 1px solid color-mix(in srgb, var(--text) 14%, transparent); }
      .header .wifi-badge {
        width: 56px; height: 56px; margin: 0 auto 12px; border-radius: 18px;
        display: flex; align-items: center; justify-content: center; font-size: 24px;
        background: color-mix(in srgb, var(--primary) 18%, transparent);
        border: 1px solid color-mix(in srgb, var(--primary) 35%, transparent);
      }
      .header img.logo { max-height: 56px; margin: 0 auto 12px; display: block; }
      .header h1 { font-size: #{typography["heading_size"] || 24}px; font-weight: #{typography["weight_heading"] || 700}; color: var(--text); }
      .header p { color: var(--text); margin-top: 4px; font-size: 15px; }
      .tabs { display: flex; gap: 6px; padding: 16px; }
      .tab { flex: 1; text-align: center; padding: 12px 6px; border-radius: 12px; cursor: pointer; color: var(--text); font-size: 14px; font-weight: 700;
             border: 1px solid color-mix(in srgb, var(--text) 18%, transparent); transition: background .15s, color .15s; }
      .tab.active { background: color-mix(in srgb, var(--primary) 28%, transparent); color: var(--text);
                    border-color: var(--primary); box-shadow: inset 0 -3px 0 var(--primary); }
      .panel { padding: 0 20px 24px; }
      .field { width: 100%; padding: 14px; font-size: 16px; border-radius: 12px; border: 2px solid color-mix(in srgb, var(--text) 35%, transparent);
               background: color-mix(in srgb, var(--surface) 90%, var(--text) 4%); color: var(--text); margin-bottom: 12px; }
      .field:focus { outline: none; border-color: var(--primary); }
      /* Placeholder: clearly softer than typed text so it doesn't look filled in,
         but still readable (about 62% of the text color, normal weight). */
      .field::placeholder { color: color-mix(in srgb, var(--text) 62%, var(--surface)); opacity: 1; font-weight: 400; }
      .field { font-weight: 600; }
      select.field option { background: var(--surface); color: var(--text); }
      .btn { width: 100%; padding: 15px; font-size: 16px; border-radius: 12px; border: none; font-weight: 800; color: var(--on-btn); cursor: pointer;
             background: linear-gradient(135deg, var(--btn-primary), var(--btn-secondary)); transition: transform .1s, opacity .15s; }
      .btn:hover { opacity: .92; transform: translateY(-1px); }
      .pkg { display: flex; justify-content: space-between; align-items: center; padding: 14px; border-radius: 14px; font-size: 15px; color: var(--text);
             border: 1px solid color-mix(in srgb, var(--text) 25%, transparent); margin-bottom: 10px; cursor: pointer; transition: border-color .15s; }
      .pkg small { font-size: 13px; color: var(--muted); }

      .section-heading { font-size: 18px; font-weight: 800; color: var(--text); margin-bottom: 2px; }
      .section-sub { font-size: 14px; color: var(--text); margin-bottom: 14px; }

      /* Always-visible boxes (Recover Session / Have a Voucher / M-Pesa code).
         These replace the old tabs so non-technical customers never have to
         hunt for the right place to type. */
      .section-card { padding: 16px; border-radius: 16px; margin-bottom: 16px;
        border: 1px solid color-mix(in srgb, var(--text) 25%, transparent);
        background: color-mix(in srgb, var(--primary) 8%, transparent); }
      .section-card .section-sub { margin-bottom: 12px; }
      .section-card .status { margin-bottom: 12px; }
      .section-card .btn { margin-top: 2px; }
      .section-divider { height: 1px; margin: 4px 0 18px; background: color-mix(in srgb, var(--text) 18%, transparent); }
      .packages-block { margin-bottom: 16px; }
      .pkg-freetrial { display: flex; align-items: flex-start; gap: 10px; padding: 14px;
        border-radius: 14px; margin-bottom: 12px;
        background: color-mix(in srgb, #facc15 14%, var(--surface));
        border: 1px solid color-mix(in srgb, #facc15 45%, transparent); }
      .pkg-freetrial .icon { flex-shrink:0; font-size:16px; margin-top:1px; }
      .pkg-freetrial-title { font-weight:800; font-size:15px; color:var(--text); }
      .pkg-freetrial-sub { font-size:13px; color:var(--text); margin-top:2px; line-height:1.5; }
      .pkg-freetrial-btn { width:100%; margin-top:10px; padding:12px; border-radius:12px; border:none;
        font-weight:800; font-size:15px; color:#1a1206; cursor:pointer;
        background: linear-gradient(135deg,#facc15,#f59e0b); }
      .pkg-freetrial-btn:disabled { opacity:.75; cursor:not-allowed; }

      .pkg.selected { border-color: var(--primary); background: color-mix(in srgb, var(--primary) 12%, transparent); }
      .pkg-skeleton { height: 62px; border-radius: 14px; margin-bottom: 10px; background: color-mix(in srgb, var(--text) 10%, transparent); animation: pulse 1.4s ease-in-out infinite; }
      @keyframes pulse { 0%,100% { opacity: .5; } 50% { opacity: 1; } }
      .status { padding: 12px 14px; border-radius: 12px; margin-bottom: 12px; font-size: 15px; font-weight: 600; color: var(--text); border: 1px solid transparent; }
      .status.error { background: color-mix(in srgb, #ef4444 20%, var(--surface)); border-color: #ef4444; }
      .status.success { background: color-mix(in srgb, #22c55e 20%, var(--surface)); border-color: #22c55e; }
      .status.processing { background: color-mix(in srgb, #f59e0b 20%, var(--surface)); border-color: #f59e0b; }
      .footer { text-align: center; padding: 16px; color: var(--text); font-size: 14px; }
      .support-line { text-align: center; font-size: 15px; color: var(--text); }
      .support-line .footer-support { color: var(--text); font-weight: 700; }
      .support-line .footer-phone { color: var(--text); font-weight: 800; text-decoration: underline; }

      .support-top {
        padding: 10px 20px;
        border-bottom: 1px solid color-mix(in srgb, var(--text) 14%, transparent);
        background: color-mix(in srgb, var(--primary) 10%, transparent);
      }
      .quick-support { display: flex; align-items: center; justify-content: center; gap: 10px; color: var(--text); }
      .quick-support .qs-icon {
        flex-shrink: 0; width: 32px; height: 32px; border-radius: 50%;
        display: flex; align-items: center; justify-content: center; font-size: 15px;
        background: color-mix(in srgb, var(--primary) 25%, transparent);
        border: 1px solid color-mix(in srgb, var(--primary) 45%, transparent);
      }
      .quick-support .qs-label { display: block; font-size: 12px; font-weight: 800; color: var(--text); text-transform: uppercase; letter-spacing: .04em; }
      .quick-support .qs-phone { display: block; font-size: 17px; font-weight: 800; color: var(--text); text-decoration: underline; }
      /* Bottom placement: sits inside the existing footer element */
      .support-bottom { padding: 0; }
      .promo { position: relative; overflow: hidden; border-radius: 16px; margin-bottom: 10px; padding: 14px; color: var(--text);
               border: 1px solid color-mix(in srgb, var(--accent) 55%, transparent);
               background: linear-gradient(135deg, color-mix(in srgb, var(--accent) 16%, var(--surface)), color-mix(in srgb, var(--surface) 90%, transparent)); }
      .promo .badge { display: inline-flex; gap: 4px; align-items:center; padding: 4px 10px; border-radius: 999px; font-size: 12px; font-weight: 800;
                      background: color-mix(in srgb, var(--accent) 30%, transparent); color: var(--text);
                      border: 1px solid color-mix(in srgb, var(--accent) 60%, transparent); }
      .promo .price { font-weight: 800; font-size: 20px; }
      .promo .price-old { text-decoration: line-through; color: var(--muted); font-size: 14px; margin-left: 6px; }
      .promo-timer { font-family: 'Space Mono', monospace; font-size: 13px; font-weight: 700; color: var(--text); white-space: nowrap; }
      .promo-stock { margin-top: 10px; }
      .promo-stock-label { font-size: 12px; color: var(--text); margin-bottom: 4px; font-weight: 600; }
      .promo-stock-bar { height: 6px; border-radius: 4px; background: color-mix(in srgb, var(--text) 20%, transparent); overflow: hidden; }
      .promo-stock-fill { height: 100%; border-radius: 4px; transition: width .3s ease; }

      /* TV / Console connect promo — deliberately loud so it doesn't get
         missed the way the buried tab did. Sits above the tabs, under any
         active discount promos, and hides itself once the visitor is
         already on the TV tab. */
      .tv-promo {
        display: flex; align-items: center; gap: 12px; padding: 14px 16px; border-radius: 16px; margin-bottom: 12px; cursor: pointer; color: var(--text);
        background: linear-gradient(135deg, color-mix(in srgb, var(--secondary) 22%, var(--surface)), color-mix(in srgb, var(--primary) 16%, var(--surface)));
        border: 1px solid color-mix(in srgb, var(--secondary) 50%, transparent);
        transition: transform .12s ease, border-color .12s ease;
      }
      .tv-promo:hover { transform: translateY(-1px); border-color: var(--secondary); }
      .tv-promo-icon {
        flex-shrink: 0; width: 44px; height: 44px; border-radius: 14px; display: flex; align-items: center; justify-content: center; font-size: 20px;
        background: color-mix(in srgb, var(--secondary) 28%, transparent);
        border: 1px solid color-mix(in srgb, var(--secondary) 50%, transparent);
      }
      .tv-promo-body { flex: 1; min-width: 0; }
      .tv-promo-title { font-size: 15px; font-weight: 800; color: var(--text); display: flex; align-items: center; gap: 6px; flex-wrap: wrap; }
      .tv-promo-badge {
        font-size: 12px; font-weight: 800; text-transform: uppercase; letter-spacing: .03em; padding: 2px 8px; border-radius: 999px;
        background: color-mix(in srgb, var(--accent) 30%, transparent); color: var(--text);
        border: 1px solid color-mix(in srgb, var(--accent) 60%, transparent);
      }
      .tv-promo-sub { font-size: 13px; color: var(--text); margin-top: 2px; }
      .tv-promo-cta {
        flex-shrink: 0; font-size: 14px; font-weight: 800; padding: 10px 14px; border-radius: 10px; border: none; color: var(--on-btn);
        background: linear-gradient(135deg, var(--btn-primary), var(--btn-secondary)); cursor: pointer; white-space: nowrap;
      }

      .mock-tag { display: inline-block; font-size: 12px; font-weight: 800; letter-spacing: .04em; text-transform: uppercase;
                  padding: 2px 6px; border-radius: 6px; background: color-mix(in srgb, var(--text) 18%, transparent); color: var(--text); margin-left: 6px; }
      .fx-card { border-radius: 16px; overflow: hidden; background: color-mix(in srgb, var(--surface) 96%, transparent); color: var(--text);
                 border: 1px solid color-mix(in srgb, var(--text) 20%, transparent); box-shadow: 0 20px 40px rgba(0,0,0,.35); }

      .fx-card.fullscreen { display: flex; flex-direction: column; height: 100%; border-radius: 0; border: none; box-shadow: none; }

      /* ── Guided pay-step UI ──────────────────────────────────────── */
      .tap-hint { font-size: 14px; color: var(--text); margin-bottom: 10px; }
      .step-back { display: flex; align-items: center; gap: 6px; font-size: 15px; font-weight: 700; color: var(--text); text-decoration: underline;
                   margin-bottom: 14px; cursor: pointer; user-select: none; }
      .tabs .step-back { margin-bottom: 0; }
      .pkg-recap { display: flex; justify-content: space-between; align-items: center; padding: 16px; color: var(--text);
                   border-radius: 16px; background: color-mix(in srgb, var(--primary) 14%, transparent);
                   border: 1px solid color-mix(in srgb, var(--primary) 45%, transparent); margin-bottom: 16px; }
      .pkg-recap-name { font-weight: 800; font-size: 16px; }
      .pkg-recap-sub { color: var(--text); font-size: 14px; margin-top: 2px; }
      .pkg-recap-price { font-weight: 800; font-size: 20px; white-space: nowrap; margin-left: 12px; }
      .pay-instructions { display: flex; gap: 10px; align-items: flex-start; font-size: 15px; color: var(--text);
                           background: color-mix(in srgb, var(--primary) 12%, transparent);
                           border: 1px solid color-mix(in srgb, var(--primary) 35%, transparent);
                           border-radius: 14px; padding: 12px 14px; margin-bottom: 16px; line-height: 1.5; }
      .pay-instructions .num {
        flex-shrink: 0; width: 24px; height: 24px; border-radius: 50%; display: flex; align-items: center;
        justify-content: center; font-size: 13px; font-weight: 800; background: var(--primary); color: var(--on-primary);
      }
      .field-label { display: block; font-size: 14px; font-weight: 800; color: var(--text);
                      margin-bottom: 6px; }

      /* ── Payment modal (opens when a package is tapped) ───────────── */
      .pay-modal-backdrop { position: fixed; inset: 0; z-index: 19000; display: flex; align-items: center; justify-content: center;
                            padding: 16px; background: rgba(0,0,0,.82); backdrop-filter: blur(6px); overflow-y: auto; }
      .pay-modal { position: relative; width: 100%; max-width: 400px; background: var(--surface); color: var(--text);
                   border: 2px solid color-mix(in srgb, var(--text) 30%, transparent); border-radius: min(var(--radius), 28px);
                   padding: 28px 22px 22px; box-shadow: 0 30px 60px rgba(0,0,0,.6); }
      .pay-modal-close { position: absolute; top: 10px; right: 10px; width: 40px; height: 40px; border-radius: 12px; cursor: pointer;
                         font-size: 18px; font-weight: 800; color: var(--text);
                         background: color-mix(in srgb, var(--text) 14%, transparent);
                         border: 1px solid color-mix(in srgb, var(--text) 40%, transparent); }
      .pay-modal-title { font-size: 24px; font-weight: 800; text-align: center; color: var(--text); margin: 0 36px 14px; }
      .pay-modal-pkg { text-align: center; font-size: 20px; font-weight: 800; color: var(--text); padding: 10px 12px; border-radius: 14px;
                       background: color-mix(in srgb, var(--primary) 16%, transparent);
                       border: 1px solid color-mix(in srgb, var(--primary) 50%, transparent); margin-bottom: 18px; }
      .pay-modal-valid { font-size: 14px; font-weight: 600; margin-top: 2px; }
      .pay-modal-hint { font-size: 17px; font-weight: 900; color: var(--text); margin: -2px 0 16px; line-height: 1.4;
                        -webkit-text-stroke: 0.4px currentColor; letter-spacing: .01em; }
      .pay-modal-hint strong { font-weight: 900; }
      .pay-modal-amount { display: flex; justify-content: space-between; align-items: center; padding: 14px 16px; border-radius: 14px;
                          font-size: 16px; font-weight: 700; color: var(--text); margin-bottom: 16px;
                          border: 2px solid var(--primary); background: color-mix(in srgb, var(--primary) 10%, transparent); }
      .pay-modal-amount strong { font-size: 24px; font-weight: 800; }

      /* ── Broadcast banner (admin notice, e.g. "internet is slow") ── */
      .broadcast { display: flex; gap: 10px; align-items: flex-start; margin: 12px 16px 0; padding: 12px 14px;
                   border-radius: 14px; color: var(--text); font-size: 15px; font-weight: 700; line-height: 1.45;
                   border: 2px solid transparent; }
      .broadcast-icon { flex-shrink: 0; font-size: 18px; line-height: 1.3; }
      .broadcast-text { min-width: 0; white-space: pre-line; overflow-wrap: anywhere; }
      .broadcast.info     { background: color-mix(in srgb, #0ea5e9 20%, var(--surface)); border-color: #0ea5e9; }
      .broadcast.warning  { background: color-mix(in srgb, #f59e0b 22%, var(--surface)); border-color: #f59e0b; }
      .broadcast.critical { background: color-mix(in srgb, #ef4444 22%, var(--surface)); border-color: #ef4444; }
      .loy-balance { display:flex; align-items:baseline; gap:6px; margin-bottom:12px; font-size:15px; }
.loy-balance strong { font-size:32px; font-weight:800; color:var(--text); }
.loy-row { display:flex; justify-content:space-between; align-items:center; gap:10px; padding:12px 14px;
           border-radius:14px; margin-bottom:8px; color:var(--text);
           border:1px solid color-mix(in srgb, var(--text) 25%, transparent); }
.loy-row small { font-size:13px; }
.loy-btn { padding:10px 14px; border-radius:10px; border:none; font-weight:800; font-size:14px; cursor:pointer;
           color:var(--on-btn); background:linear-gradient(135deg, var(--btn-primary), var(--btn-secondary)); }
.loy-lock { font-size:13px; font-weight:700; opacity:.85; }

       .pkg-securenet { display: block; border-width: 2px; border-color: var(--primary); padding: 16px;
        background: color-mix(in srgb, var(--primary) 12%, transparent); }
      .sn-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 6px; }
      .sn-badge { font-size: 13px; font-weight: 800; padding: 3px 10px; border-radius: 999px;
        background: color-mix(in srgb, var(--accent) 30%, transparent); border: 1px solid color-mix(in srgb, var(--accent) 60%, transparent); }
      .sn-price { font-size: 20px; font-weight: 800; }
      .sn-list { list-style: none; margin: 10px 0; display: grid; gap: 4px; font-size: 14px; font-weight: 600; }
      .sn-foot { font-size: 13px; }



    CSS
  end

    def skeleton_html
    logo_src = absolute_url(header["logo_url"])
    logo = (header["show_logo"] != false && logo_src.present?) ? %(<img class="logo" src="#{logo_src}" alt="" onerror="this.style.display='none'">) : ""
    wifi_icon = header["show_wifi_icon"] != false ? %(<div class="wifi-badge">📶</div>) : ""
    title = header["network_name"].presence || @settings&.hotspot_name || "Free WiFi"
    preview_badge = @preview ? %(<div style="position:fixed;top:8px;left:50%;transform:translateX(-50%);z-index:10000;background:rgba(0,0,0,.9);color:#ffffff;font:700 12px/1 sans-serif;padding:6px 12px;border-radius:20px;white-space:nowrap;">Preview — ad views aren't counted</div>) : ""
    <<~HTML
      #{preview_badge}
      <div class="card">
        <div class="header">
          #{wifi_icon}
          #{logo}
          <h1>#{title}</h1>
          <p>#{header["tagline"] || "Connect to the internet"}</p>
        </div>
        <div id="support-top"></div>
        <div id="broadcast-root"></div>
        <div id="promo-root" class="panel"></div>
        <div id="tv-promo-root" class="panel"></div>
        <div class="tabs" id="tabs"></div>
        <div class="panel" id="panel"></div>
        #{app_download_html}
        <div class="footer" id="footer"></div>
      </div>
      <div id="fx-root"></div>
    HTML
  end

  # Vanilla JS port of the packages/voucher/mpesa/promotions/ads/autologin flow.
  # Talks to the same /api endpoints your React HotspotPage.jsx,
  # HotspotAdOverlay.jsx and HotspotPromotionCard.jsx already use — this is
  # what actually ships to the router via publish_hotspot_page, so behavior
  # must not diverge from the live React version.
  #
  # There are NO TABS any more. Customers are not tech-savvy and never found
  # the Voucher / M-Pesa Code tabs, so the main view now shows everything at
  # once, top to bottom:
  #   1. Recover Session (reconnect with the phone number used to purchase)
  #   2. Have a Voucher? (enter a voucher code)
  #   3. Buy a Package
  #   4. Paid with M-Pesa but not connected? (enter M-Pesa transaction code)
  # state.tab is now only 'main' or 'tv' (the TV setup screen has its own
  # "Back" button).
  #
  # cfg.preview (only ever true from preview_page_design):
  #   - suppresses tracking calls and reward-granting side effects
  #   - shows SAMPLE/MOCK content (clearly tagged "Sample") whenever the
  #     real API returns an empty list, so the designer can see the layout
  #     before any packages/ads/promos are configured. This mock content
  #     there, so real customers only ever see real data (or nothing).
  #   - also skips the autologin/session-check flow entirely, since there's
  #     nothing to reconnect to inside the designer's iframe.
  #
  # AD-BLOCKER NOTE: every DOM class/id/data-attribute for the offer card uses
  # the neutral "fx" prefix (fx-card, fx-root, data-fx-*) because generic filter
  # lists hide anything named ad-*. The offer endpoints try neutral paths first
  # (/api/allow_get_highlights, /api/track_event) and fall back to the legacy
  # ad paths if the neutral routes aren't defined yet. If something is still
  # hidden/removed by an extension, the page shows a notice to the customer.
  def compiled_js
    <<~JS
      (function () {
        const cfg = window.__HOTSPOT_CONFIG__;
      const qs = new URLSearchParams(window.location.search);

const rawMac = cfg.mikrotik_mac;
const rawIp  = cfg.mikrotik_ip;
const macSubstituted = rawMac && !rawMac.includes('$(');
const ipSubstituted  = rawIp  && !rawIp.includes('$(');
const rawLinkOrig = cfg.mikrotik_link_orig;
const linkOrigSubstituted = rawLinkOrig && !rawLinkOrig.includes('$(');
const mac = macSubstituted ? rawMac : (qs.get('mac') || localStorage.getItem('hotspot_mac'));
const ip  = ipSubstituted  ? rawIp  : (qs.get('ip')  || localStorage.getItem('hotspot_ip'));

if (mac) localStorage.setItem('hotspot_mac', mac);
if (ip)  localStorage.setItem('hotspot_ip', ip);

// Username isn't router-substituted like mac/ip — it only ever arrives via
// a query param (e.g. after a redirect from a previous session) or from
// whatever we stored locally last time. Mirrors the mac/ip pattern above.
const username = qs.get('username') || localStorage.getItem('hotspot_username');
if (username) localStorage.setItem('hotspot_username', username);

        const headers = { 'X-Subdomain': cfg.subdomain, 'Content-Type': 'application/json' };
        const api = (path) => cfg.api_base + path;

        // Where "Start Browsing" (and the auto-redirect) sends the customer.
        // We don't use $(link-orig) here: on laptops it is usually the OS
        // captive-portal check URL, which loads a blank page or nothing,
        // so the customer can't tell they are online. Google proves it.
        const BROWSE_URL = 'https://www.google.com';
        function goBrowsing() {
          window.location.replace(BROWSE_URL);
        }

        // Tries the neutral endpoint first; if the route doesn't exist (404) or
        // the request is blocked, falls back to the legacy path.
        async function fetchWithFallback(primary, fallback, options) {
          try {
            const r = await fetch(api(primary), options);
            if (r.status !== 404) return r;
          } catch (e) { /* blocked or failed, try the fallback path */ }
          return fetch(api(fallback), options);
        }

        const MOCK_PACKAGES = [
          { id: 'mock-1', name: 'Quick Browse', valid: '1 Hour', price: 20 },
          { id: 'mock-2', name: 'Daily Unlimited', valid: '24 Hours', price: 100 },
          { id: 'mock-3', name: 'Weekly Saver', valid: '7 Days', price: 500 },
        ];
        const MOCK_PROMO = {
          id: 'mock-promo', name: 'Weekend Special', description: '20% off the Daily Unlimited package',
          badge_text: '20% OFF', promotional_price: 80, original_price: 100,
          package_name: 'Daily Unlimited',
          show_countdown_timer: true, seconds_remaining: 5 * 3600,
          show_stock_indicator: true, max_redemptions: 50, remaining_stock: 12,
        };
        const MOCK_AD = {
          id: 'mock-ad', media_type: 'image', ad_title: 'Your Ad Here',
          media_url: 'data:image/svg+xml;utf8,' + encodeURIComponent(
            '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="140"><rect width="100%" height="100%" fill="#1e293b"/><text x="50%" y="50%" fill="#ffffff" font-family="sans-serif" font-size="16" text-anchor="middle">Sample ad image</text></svg>'
          ),
          position: 'bottom-right', reward_type: 'none', ad_link: null,
        };



        const MOCK_LOYALTY = {
  enabled: true,
  balance: 120,
  rewards: [
    { id: 'mock-r1', name: 'Quick Browse',    valid: '1 Hour',   cost: 50,  can_claim: true,  short_by: 0 },
    { id: 'mock-r2', name: 'Daily Unlimited', valid: '24 Hours', cost: 200, can_claim: false, short_by: 80 },
  ],
};

        // payStep controls the guided packages flow: 'list' shows all
        // packages; 'pay' opens the payment modal for the one the customer
        // tapped, so there's no scrolling required and no ambiguity about
        // what to do next.
        //
        // statusFor says WHICH box on the page the current status message
        // belongs to ('recover' | 'voucher' | 'mpesa' | 'packages'), so an
        // error from the voucher box shows under the voucher box and not
        // somewhere the customer can't see it.
        // voucherInput / recoverPhone / txCode remember what the customer
        // typed, because render() rebuilds the panel and would otherwise
        // wipe the other boxes.


          let state = { tab: 'main', packages: [], packagesLoaded: false, promos: [], selected: null, payStep: 'list', status: null, statusFor: null, message: '', tvPlans: [], tvPlansLoaded: false, tvSelected: null, tvMac: '', tvPhone: '', voucherInput: '', recoverPhone: '', txCode: '', loyalty: null, loyaltyChecked: false, loyaltyPhone: localStorage.getItem('hotspot_phone') || '', loyaltyConfirm: null };

let queryModal = { status: null, message: '' };
let connectedInfo = null;
let stkQueryInterval = null;
let tvStkQueryInterval = null;
const activePoll = { interval: null };
let promoState = {};
let promoTimerInterval = null;
let expandedAdId = null;
let expandedAdRenderedFor = null;
let freeTrialState = {};
let broadcast = null;

        // Admin broadcast notice. Fetched live (not baked into the router's
        // HTML) so setting/removing it takes effect without republishing.
        function renderBroadcast() {
          const root = document.getElementById('broadcast-root');
          if (!root) return;
          const b = broadcast;
          if (!b || !b.enabled || !String(b.message || '').trim()) {
            root.innerHTML = '';
            root.className = '';
            return;
          }
          const level = ['info', 'warning', 'critical'].indexOf(b.level) >= 0 ? b.level : 'warning';
          const icons = { info: 'ℹ️', warning: '⚠️', critical: '🚨' };
          root.className = 'broadcast ' + level;
          root.setAttribute('role', 'status');
          root.innerHTML = '<span class="broadcast-icon">' + icons[level] + '</span><div class="broadcast-text">' + esc(b.message) + '</div>';
        }

        async function loadBroadcast() {
          if (cfg.broadcast_override) {
            broadcast = cfg.broadcast_override;
            renderBroadcast();
            return;
          }
          try {
            const res = await fetch(api('/api/allow_get_hotspot_broadcast'), { headers, cache: 'no-store' });
            broadcast = res.ok ? await res.json() : null;
          } catch (e) {
            broadcast = null;
          }
          renderBroadcast();
        }




async function loadLoyalty(phone) {
  if (cfg.features.show_loyalty === false) return;
  if (cfg.preview) {
    // Designer preview: show sample data so the section's position is visible.
    state.loyalty = MOCK_LOYALTY;
    state.loyaltyChecked = true;
    render();
    return;
  }
  try {
  const routerQs = cfg.router_name ? '&router=' + encodeURIComponent(cfg.router_name) : '';
const res = await fetch(api('/api/allow_get_loyalty_rewards?phone=' + encodeURIComponent(phone || '') + routerQs), { headers });

    state.loyalty = res.ok ? await res.json() : null;
    state.loyaltyChecked = !!(phone && String(phone).replace(/\D/g, '').length >= 9);
  } catch (e) { state.loyalty = null; }
  render();
}

function loyaltySectionHtml() {
  const l = state.loyalty;
  if (cfg.features.show_loyalty === false || !l || !l.enabled) return '';
  let body;
  if (!state.loyaltyChecked) {
    body =
      '<label class="field-label" for="loy-phone">Phone Number</label>' +
      '<input class="field" id="loy-phone" type="tel" inputmode="tel" placeholder="07XXXXXXXX" value="' + esc(state.loyaltyPhone) + '">' +
      '<button class="btn" id="loy-check-btn">Check my points</button>';
  } else {
    body = '<div class="loy-balance"><strong>' + l.balance + '</strong> points</div>' +
      l.rewards.map(function (r) {
        const confirming = String(state.loyaltyConfirm) === String(r.id);
        const action = r.can_claim
          ? '<button class="loy-btn" data-loy-claim="' + r.id + '">' + (confirming ? 'Tap to confirm' : 'Claim') + '</button>'
          : '<span class="loy-lock">Need ' + r.short_by + ' more</span>';
        return '<div class="loy-row"><div><strong>' + esc(r.name) + '</strong><br><small>' + esc(r.valid) +
               ' · ' + r.cost + ' pts</small></div>' + action + '</div>';
      }).join('') +
      '<div class="section-sub" style="margin:8px 0 0;">Not your number? <a href="#" id="loy-change" style="color:var(--text);font-weight:800;">Change</a></div>';
  }
  const canClaim = state.loyaltyChecked && l.rewards.some(function (r) { return r.can_claim; });
  return '<div class="section-card">' +
    '<div class="section-heading">🎁 ' + (canClaim ? 'You have free internet waiting!' : 'Your loyalty points') + '</div>' +
    '<div class="section-sub">Earn points on every purchase, then spend them on free internet.</div>' +
    statusHtml('loyalty') + body + '</div>';
}

async function claimReward(id) {
if (cfg.preview) { state.loyaltyConfirm = null; render(); return; }
  state.loyaltyConfirm = null;
  setStatus('processing', 'Claiming your reward…', 'loyalty');
  try {
    const routerQs = cfg.router_name ? '?router=' + encodeURIComponent(cfg.router_name) : '';
    const res = await fetch(api('/api/claim_loyalty_reward' + routerQs), {
      method: 'POST', headers,
      body: JSON.stringify({ phone_number: state.loyaltyPhone, package_id: id, mac, ip })
    });
    const data = await res.json().catch(() => ({}));
    if (res.ok && data.connected) {
      onConnected({ username: data.username, package: data.package, expiration: data.expiration });
    } else if (res.ok) {
      setStatus('success', data.message, 'loyalty');
    } else {
      setStatus('error', data.error || 'Could not claim. Please try again.', 'loyalty');
    }
    loadLoyalty(state.loyaltyPhone);
  } catch (e) { setStatus('error', 'Network error. Check your connection and try again.', 'loyalty'); }
}





        function supportHtml() {
          const label = (cfg.footer && cfg.footer.support_label) || 'Need help?';
          const phone = (cfg.footer && cfg.footer.support_phone) || cfg.hotspot_phone || '';
          const phoneHtml = phone ? ' · <a class="footer-phone" href="tel:' + phone.replace(/\\s+/g, '') + '">' + phone + '</a>' : '';
          return '<span class="footer-support">' + label + '</span>' + phoneHtml +
            (cfg.hotspot_email ? ' · ' + cfg.hotspot_email : '');
        }









        function quickSupportHtml() {
          const phone = (cfg.footer && cfg.footer.support_phone) || cfg.hotspot_phone || '';
          if (!phone) return '<div class="support-line">' + supportHtml() + '</div>';
          const tel = phone.replace(/\\s+/g, '');
          return \`
            <a class="quick-support" href="tel:\${tel}" style="text-decoration:none;">
              <span class="qs-icon">📞</span>
              <span>
                <span class="qs-label">Customer Support</span>
                <span class="qs-phone">\${phone}</span>
              </span>
            </a>\`;
        }

        function renderFooter() {
          // footer.show_support (default true) lets the admin hide the
          // support contact line entirely. footer.support_position
          // ('top' | 'bottom', default 'top') decides whether it renders
          // as a prominent strip right under the header, or tucked into
          // the page footer at the very bottom.
          const showSupport = !(cfg.footer && cfg.footer.show_support === false);
          const position = (cfg.footer && cfg.footer.support_position) || 'top';

          const topEl = document.getElementById('support-top');
          const footerEl = document.getElementById('footer');

          if (!showSupport) {
            if (topEl) topEl.innerHTML = '';
            footerEl.innerHTML = '';
            return;
          }

          if (position === 'top') {
            if (topEl) topEl.innerHTML = quickSupportHtml();
            if (topEl) topEl.className = 'support-top';
            footerEl.innerHTML = '';
          } else {
            if (topEl) { topEl.innerHTML = ''; topEl.className = ''; }
            footerEl.innerHTML = '<div class="support-line">' + supportHtml() + '</div>';
          }
        }

        // Loud, always-visible teaser for TV/console connect. Shows above
        // the main sections whenever the feature is on, and steps out of
        // the way once the visitor is already on the TV screen itself.
        function tvPromoHtml() {
          if (cfg.features.show_tv_plans !== true) return '';
          if (state.tab === 'tv') return '';
          return \`
            <div class="tv-promo" data-tv-promo-cta>
              <div class="tv-promo-icon">📺</div>
              <div class="tv-promo-body">
                <div class="tv-promo-title">Connect a TV or Console <span class="tv-promo-badge">No login needed</span></div>
                <div class="tv-promo-sub">Pay once and we connect it automatically — nothing to type on the TV.</div>
              </div>
              <button class="tv-promo-cta" data-tv-promo-cta>Set Up →</button>
            </div>\`;
        }

        function render() {
          const tabsEl = document.getElementById('tabs');
          const tabsMarkup = tabsHtml();
          tabsEl.innerHTML = tabsMarkup;
          tabsEl.style.display = tabsMarkup ? '' : 'none';
          document.getElementById('panel').innerHTML = panelHtml();
          const tvPromoRoot = document.getElementById('tv-promo-root');
          if (tvPromoRoot) tvPromoRoot.innerHTML = tvPromoHtml();
          renderFooter();
          renderPayModal();
          bindEvents();
        }


        // No more tabs. The only navigation left is a Back button shown
        // while the customer is on the TV setup screen.
        function tabsHtml() {
          if (state.tab === 'tv') return '<div class="step-back" data-back-main>← Back to main page</div>';
          return '';
        }

        function statusHtml(section) {
          if (!state.status) return '';
          if ((state.statusFor || 'packages') !== section) return '';
          return \`<div class="status \${state.status}">\${state.message}</div>\`;
        }

        function formatCountdown(seconds) {
          if (seconds == null) return '';
          if (seconds <= 0) return 'Ending now';
          const d = Math.floor(seconds / 86400);
          const h = Math.floor((seconds % 86400) / 3600);
          const m = Math.floor((seconds % 3600) / 60);
          const s = Math.floor(seconds % 60);
          if (d > 0) return d + 'd ' + h + 'h ' + m + 'm';
          if (h > 0) return h + 'h ' + m + 'm ' + s + 's';
          return m + 'm ' + s + 's';
        }





        function formatMacInput(raw) {
  const hex = raw.toUpperCase().replace(/[^0-9A-F]/g, '').slice(0, 12);
  return hex.match(/.{1,2}/g)?.join(':') || '';
}
function isValidMac(mac) {
  return /^([0-9A-F]{2}:){5}[0-9A-F]{2}$/i.test(mac);
}

        function promoHtml() {
          if (!state.promos.length) return '';
          return state.promos.map(p => {
            const stockRatio = (p.max_redemptions && p.remaining_stock != null)
              ? Math.max(p.remaining_stock / p.max_redemptions, 0)
              : null;
            const secondsLeft = promoState[p.id] != null ? promoState[p.id] : p.seconds_remaining;
            const showTimer = p.show_countdown_timer && secondsLeft != null;
            const showStock = p.show_stock_indicator && stockRatio != null;
            return \`
            <div class="promo" data-promo="\${p.id}">
              <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;">
                <span class="badge">🔥 \${p.badge_text || (p.savings_percent + '% OFF')}</span>
                \${showTimer ? '<span class="promo-timer" data-promo-timer="' + p.id + '">' + formatCountdown(secondsLeft) + '</span>' : ''}
                \${cfg.preview && String(p.id).startsWith('mock-') ? '<span class="mock-tag">Sample</span>' : ''}
              </div>
              <p style="font-weight:800;font-size:15px;">\${p.name}</p>
              \${p.description ? \`<p style="color:var(--text);font-size:14px;margin:4px 0 8px;">\${p.description}</p>\` : ''}
              <div style="display:flex;justify-content:space-between;align-items:flex-end;">
                <div>
                  <span class="price">Ksh \${Number(p.promotional_price).toFixed(2)}</span>
                  <span class="price-old">Ksh \${Number(p.original_price).toFixed(2)}</span>
                </div>
                <button class="btn" style="width:auto;padding:10px 16px;font-size:14px;" data-promo-claim="\${p.id}">Claim Offer</button>
              </div>
              \${showStock ? \`
                <div class="promo-stock">
                  <div class="promo-stock-label">👥 \${p.remaining_stock} left</div>
                  <div class="promo-stock-bar"><div class="promo-stock-fill" style="width:\${Math.round(stockRatio * 100)}%;background:\${stockRatio < 0.2 ? '#f87171' : '#fbbf24'}"></div></div>
                </div>
              \` : ''}
            </div>
          \`;
          }).join('');
        }

        function startPromoTimers() {
          if (promoTimerInterval) clearInterval(promoTimerInterval);
          state.promos.forEach(p => {
            if (promoState[p.id] == null && p.seconds_remaining != null) promoState[p.id] = p.seconds_remaining;
          });
          promoTimerInterval = setInterval(() => {
            Object.keys(promoState).forEach(id => {
              if (promoState[id] > 0) promoState[id] -= 1;
              const el = document.querySelector('[data-promo-timer="' + id + '"]');
              if (el) el.textContent = formatCountdown(promoState[id]);
            });
          }, 1000);
        }

        // ── Always-visible sections (replace the old tabs) ─────────────

        // Reconnect using the phone number that was used to purchase.
        // Shown first because it is what a returning customer needs after
        // their phone switched off / the session dropped.
        function recoverSectionHtml() {
          if (cfg.features.show_recover_session === false) return '';
          return '<div class="section-card">' +
            '<div class="section-heading">Recover Session</div>' +
            '<div class="section-sub">Was your session interrupted? Enter the phone number you used to purchase to reconnect.</div>' +
            statusHtml('recover') +
            '<label class="field-label" for="recover-phone">Phone Number</label>' +
            '<input class="field" id="recover-phone" type="tel" inputmode="tel" autocomplete="tel" placeholder="07XXXXXXXX" value="' + esc(state.recoverPhone) + '">' +
            '<button class="btn" id="recover-btn">Reconnect</button>' +
          '</div>';
        }

        function voucherSectionHtml() {
          if (!cfg.features.show_voucher) return '';
          return '<div class="section-card">' +
            '<div class="section-heading">Have a Voucher?</div>' +
            '<div class="section-sub">Enter your voucher code to login.</div>' +
            statusHtml('voucher') +
            '<input class="field" id="voucher-code" autocomplete="off" autocapitalize="characters" placeholder="Enter voucher code" value="' + esc(state.voucherInput) + '">' +
            '<button class="btn" id="voucher-btn">Connect with Voucher</button>' +
          '</div>';
        }

        function mpesaSectionHtml() {
          if (!cfg.features.show_mpesa_code) return '';
          return '<div class="section-card">' +

            '<div class="section-heading">Paid with M-Pesa but not connected?</div>' +
            '<div class="section-sub">Enter the M-Pesa transaction code from your payment message (for example QHJ1234ABC).</div>' +
            statusHtml('mpesa') +
            '<input class="field" id="tx-code" autocomplete="off" autocapitalize="characters" placeholder="e.g. QHJ1234ABC" value="' + esc(state.txCode) + '">' +
            '<button class="btn" id="mpesa-btn">Verify & Connect</button>' +
          '</div>';
        }



        function securenetCardHtml(p) {
          return '<div class="pkg pkg-securenet" data-pkg="' + p.id + '">' +
            '<div class="sn-head"><span class="sn-badge">🛡️ SecureNet · Protected internet</span><span class="sn-price">Ksh ' + esc(p.price) + '</span></div>' +
            '<div><strong>' + esc(p.name) + '</strong> · <small>' + esc(p.valid || '') + '</small></div>' +
            '<ul class="sn-list">' +
              '<li>✅ Blocks adult and harmful websites</li>' +
              '<li>✅ Safe Search on Google, Bing and YouTube</li>' +
              '<li>✅ Protects you from malware, phishing and scams</li>' +
              '<li>✅ Blocks intrusive ads and trackers</li>' +
            '</ul>' +
            '<div class="sn-foot">Slightly higher price for a safer, cleaner, ad-light internet.</div>' +
          '</div>';
        }



        function packagesSectionHtml() {
          if (!cfg.features.show_packages) return '';
          if (!state.packagesLoaded) {
            return statusHtml('packages') + '<div class="pkg-skeleton"></div><div class="pkg-skeleton"></div><div class="pkg-skeleton"></div>';
          }
          const isMock = cfg.preview && state.packages.length && String(state.packages[0].id).startsWith('mock-');

          // The pay step is no longer inline — tapping a package opens the
          // payment modal (see renderPayModal), which overlays this list.

          const freeTrialPkgs = state.packages.filter(p => p.enable_free_trial);
          const paidPkgs = state.packages.filter(p => !p.enable_free_trial);

          const heading = state.packages.length
            ? '<div class="section-heading">Buy a Package</div><div class="section-sub">Choose a package, pay with M-Pesa and get connected instantly</div>'
            : '';

          
                      const snPkgs = paidPkgs.filter(p => p.securenet);
          const normalPkgs = paidPkgs.filter(p => !p.securenet);
          const list = snPkgs.map(securenetCardHtml).join('') + normalPkgs.map(p => `
            <div class="pkg" data-pkg="${p.id}">
              <div><strong>${p.name}</strong>${isMock ? '<span class="mock-tag">Sample</span>' : ''}<br><small>${p.valid || ''}</small></div>
              <div><strong>Ksh ${p.price}</strong></div>
            </div>`).join('');
            

          const empty = !state.packages.length
            ? '<p style="color:var(--text);font-size:14px;padding:8px 0;">No packages configured yet.</p>'
            : '';
          return statusHtml('packages') + heading + freeTrialHtml(freeTrialPkgs) + list + empty;
        }

        function tvPanelHtml() {
          if (!state.tvPlansLoaded) {
            return statusHtml('packages') + '<div class="pkg-skeleton"></div><div class="pkg-skeleton"></div>';
          }
          const options = state.tvPlans.map(p => {
            const validityLabel = (p.validity && p.validity_period_units) ? \` · \${p.validity} \${p.validity_period_units}\` : '';
            const isSelected = state.tvSelected && String(state.tvSelected.id) === String(p.id) ? ' selected' : '';
            return \`<option value="\${p.id}"\${isSelected}>\${p.name} — Ksh \${p.price}\${validityLabel}</option>\`;
          }).join('');
          const amount = state.tvSelected ? state.tvSelected.price : '--';
          const validityText = (state.tvSelected && state.tvSelected.validity)
            ? \`\${state.tvSelected.validity} \${state.tvSelected.validity_period_units || ''}\`.trim()
            : null;
          return statusHtml('packages') + \`
            <p style="font-size:14px;color:var(--text);line-height:1.6;margin-bottom:16px;">
              Enter your TV or device's MAC address and your M-Pesa number, choose a plan, and pay.
              The device connects automatically, no login needed on the TV. To find the MAC address,
              open the TV's Settings, go to Network, then Status or About, and look for "MAC address"
              (sometimes shown as "Physical address" or "Wi-Fi MAC").
            </p>
            <label class="field-label">TV / Device MAC Address</label>
            <input class="field" id="tv-mac" placeholder="AA:BB:CC:DD:EE:FF" maxlength="17" value="\${state.tvMac || ''}">
            <label class="field-label">Your Phone Number (M-Pesa)</label>
            <input class="field" id="tv-phone" inputmode="tel" placeholder="07XX XXX XXX" value="\${state.tvPhone || ''}">
            <label class="field-label">Choose a Plan</label>
            <select class="field" id="tv-plan">
              <option value="">\${state.tvPlans.length ? 'Select a plan' : 'No TV plans available'}</option>
              \${options}
            </select>

            \${validityText ? \`
            <div style="display:flex;justify-content:space-between;align-items:center;margin:4px 0 10px;font-size:15px;">
              <span style="color:var(--text);">Plan Validity:</span>
              <span style="font-weight:800;">\${validityText}</span>
            </div>\` : ''}

            <div style="display:flex;justify-content:space-between;align-items:center;margin:4px 0 14px;font-size:15px;">
              <span style="color:var(--text);">Amount to Pay:</span>
              <span style="font-weight:800;">KES \${amount}</span>
            </div>
            <div class="pay-instructions">
              <span class="num">1</span>
              <span>We'll send a payment prompt to your phone. Enter your M-Pesa PIN, then wait a few seconds — we connect your TV automatically, no need to touch it.</span>
            </div>
            <button class="btn" id="tv-pay-btn">Pay & Connect TV</button>
          \`;
        }

        function panelHtml() {
  if (state.tab === 'tv') return tvPanelHtml();

  const sections = {
    loyalty: loyaltySectionHtml,
    packages: function () {
      const html = packagesSectionHtml();
      return html ? '<div class="packages-block">' + html + '</div>' : '';
    },
    recover: recoverSectionHtml,
    voucher: voucherSectionHtml,
    mpesa:   mpesaSectionHtml
  };
  
  const known = ['packages', 'recover', 'voucher', 'mpesa', 'loyalty'];
const given = (Array.isArray(cfg.section_order) ? cfg.section_order : []).filter(function (id) { return known.indexOf(id) >= 0; });
const order = given.concat(known.filter(function (id) { return given.indexOf(id) < 0; }));
return order.map(function (id) { return sections[id] ? sections[id]() : ''; }).join('');
}







        function bindEnter(inputId, buttonId) {
          const input = document.getElementById(inputId);
          if (!input) return;
          input.onkeydown = (e) => {
            if (e.key === 'Enter') { e.preventDefault(); const b = document.getElementById(buttonId); if (b) b.click(); }
          };
        }

        function bindEvents() {
          document.querySelectorAll('[data-back-main]').forEach(el =>
            el.onclick = () => { state.tab = 'main'; state.status = null; state.statusFor = null; render(); });

          document.querySelectorAll('[data-tv-promo-cta]').forEach(el =>
            el.onclick = () => { state.tab = 'tv'; state.status = null; state.statusFor = null; render(); });

          document.querySelectorAll('[data-pkg]').forEach(el =>
            el.onclick = () => {
              state.selected = state.packages.find(p => String(p.id) === el.dataset.pkg);
              state.payStep = 'pay';
              render();
              focusPhoneField();
            });


          document.querySelectorAll('[data-freetrial]').forEach(el =>
            el.onclick = () => {
              const pkg = state.packages.find(p => String(p.id) === el.dataset.freetrial);
              if (pkg) startFreeTrial(pkg);
            });

          document.querySelectorAll('[data-back-to-list]').forEach(el =>
            el.onclick = () => { state.payStep = 'list'; state.selected = null; state.status = null; render(); });

          const payBtn = document.getElementById('pay-btn');
          if (payBtn) payBtn.onclick = () => {
            state.phone = document.getElementById('phone').value.trim();

            if (!state.phone) {
              queryModal = { status: 'error', message: 'Enter your M-Pesa phone number before paying.' };
              renderQueryModal();
              return;
            }
            payPackage();
          };


          const payBackdrop = document.getElementById('pay-modal-backdrop');
          if (payBackdrop) payBackdrop.onclick = (e) => { if (e.target === payBackdrop) closePayModal(); };
          const payClose = document.getElementById('pay-modal-close');
          if (payClose) payClose.onclick = closePayModal;
          const phoneInput = document.getElementById('phone');
          if (phoneInput) {
            phoneInput.oninput = () => { state.phone = phoneInput.value; };
            phoneInput.onkeydown = (e) => {
              if (e.key === 'Enter') { e.preventDefault(); const b = document.getElementById('pay-btn'); if (b) b.click(); }
            };
          }

          const tvMacInput = document.getElementById('tv-mac');
          if (tvMacInput) tvMacInput.oninput = (e) => {
            const formatted = formatMacInput(e.target.value);
            e.target.value = formatted;
            state.tvMac = formatted;
          };


          const tvPlanSel = document.getElementById('tv-plan');
          if (tvPlanSel) tvPlanSel.onchange = () => {
            // capture whatever the user already typed before the re-render wipes the inputs
            const macEl = document.getElementById('tv-mac');
            const phoneEl = document.getElementById('tv-phone');
            if (macEl) state.tvMac = macEl.value;
            if (phoneEl) state.tvPhone = phoneEl.value;
            state.tvSelected = state.tvPlans.find(p => String(p.id) === tvPlanSel.value) || null;
            render();
          };


          const tvPayBtn = document.getElementById('tv-pay-btn');
          if (tvPayBtn) tvPayBtn.onclick = () => {
            state.tvMac = document.getElementById('tv-mac').value.trim();
            state.tvPhone = document.getElementById('tv-phone').value.trim();
            if (!state.tvMac)       { queryModal = { status: 'error', message: 'Enter the TV/device MAC address.' }; renderQueryModal(); return; }
            if (!isValidMac(state.tvMac)) { queryModal = { status: 'error', message: 'That doesn\\'t look like a valid MAC address. Format: AA:BB:CC:DD:EE:FF' }; renderQueryModal(); return; }
            if (!state.tvPhone)     { queryModal = { status: 'error', message: 'Enter your M-Pesa phone number.' }; renderQueryModal(); return; }
            if (!state.tvSelected)  { queryModal = { status: 'error', message: 'Choose a TV plan first.' }; renderQueryModal(); return; }
            payTvPlan();
          };


          // ── Recover Session (phone number) ───────────────────────────
          const recoverInput = document.getElementById('recover-phone');
          if (recoverInput) recoverInput.oninput = () => { state.recoverPhone = recoverInput.value; };
          bindEnter('recover-phone', 'recover-btn');
          const recoverBtn = document.getElementById('recover-btn');
          if (recoverBtn) recoverBtn.onclick = () => {
            const el = document.getElementById('recover-phone');
            if (el) state.recoverPhone = el.value;
            recoverSession((state.recoverPhone || '').trim());
          };



          const loyPhone = document.getElementById('loy-phone');
if (loyPhone) loyPhone.oninput = () => { state.loyaltyPhone = loyPhone.value; };
bindEnter('loy-phone', 'loy-check-btn');
const loyCheck = document.getElementById('loy-check-btn');
if (loyCheck) loyCheck.onclick = () => {
  state.loyaltyPhone = (document.getElementById('loy-phone').value || '').trim();
  if (!state.loyaltyPhone) { setStatus('error', 'Enter your phone number first.', 'loyalty'); return; }
  localStorage.setItem('hotspot_phone', state.loyaltyPhone);
  loadLoyalty(state.loyaltyPhone);
};
const loyChange = document.getElementById('loy-change');
if (loyChange) loyChange.onclick = (e) => {
  e.preventDefault(); state.loyaltyChecked = false; state.loyaltyPhone = '';
  localStorage.removeItem('hotspot_phone'); render();
};
document.querySelectorAll('[data-loy-claim]').forEach(el => el.onclick = () => {
  if (String(state.loyaltyConfirm) === el.dataset.loyClaim) claimReward(el.dataset.loyClaim);
  else { state.loyaltyConfirm = el.dataset.loyClaim; render(); }
});

          // ── Voucher ──────────────────────────────────────────────────
          const voucherInput = document.getElementById('voucher-code');
          if (voucherInput) voucherInput.oninput = () => { state.voucherInput = voucherInput.value; };
          bindEnter('voucher-code', 'voucher-btn');
          const voucherBtn = document.getElementById('voucher-btn');
          if (voucherBtn) voucherBtn.onclick = () => {
            const el = document.getElementById('voucher-code');
            if (el) state.voucherInput = el.value;
            const code = (state.voucherInput || '').trim();
            if (!code) { setStatus('error', 'Enter your voucher code first.', 'voucher'); return; }
            connectVoucher(code);
          };

          // ── M-Pesa transaction code ──────────────────────────────────
          const txInput = document.getElementById('tx-code');
          if (txInput) txInput.oninput = () => { state.txCode = txInput.value; };
          bindEnter('tx-code', 'mpesa-btn');
          const mpesaBtn = document.getElementById('mpesa-btn');
          if (mpesaBtn) mpesaBtn.onclick = () => {
            const el = document.getElementById('tx-code');
            if (el) state.txCode = el.value;
            const code = (state.txCode || '').trim();
            if (!code) { setStatus('error', 'Enter the M-Pesa transaction code first.', 'mpesa'); return; }
            connectReceipt(code);
          };

          document.querySelectorAll('[data-promo-claim]').forEach(el =>
            el.onclick = () => {
              const promo = state.promos.find(p => String(p.id) === el.dataset.promoClaim);
              if (!promo) return;
              if (cfg.preview && String(promo.id).startsWith('mock-')) {
                // Sample promo — just go to the main page and preview the pricing, no real package to select.
                state.tab = 'main';
                state.payStep = 'list';
                render();
                return;
              }
              const pkg = state.packages.find(p => String(p.id) === String(promo.package_id));
              state.selected = pkg ? { ...pkg, price: promo.promotional_price } : { id: promo.package_id, name: promo.package_name, price: promo.promotional_price };
              state.tab = 'main';
              state.payStep = 'pay';
              render();
              focusPhoneField();
            });
        }

        function esc(v) {
          return String(v == null ? '' : v).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
        }

        // Puts the cursor in the M-Pesa phone field so the keyboard opens as
        // soon as the payment modal appears.
        function focusPhoneField() {
          requestAnimationFrame(() => {
            const phoneEl = document.getElementById('phone');
            if (phoneEl) phoneEl.focus();
          });
        }

        let payModalKey = null;

        function closePayModal() {
          state.payStep = 'list';
          state.selected = null;
          state.status = null;
          render();
        }

        // "Complete Payment" modal — opens whenever a package (or promo) is
        // tapped. It sits under the payment-status modal (z-index 19000 vs
        // 20000), so if a payment fails and that modal is closed, the
        // customer lands back here and can retry without re-selecting.
        // It is only rebuilt when the selected package changes, so a re-render
        // never wipes what the customer is typing.
        function renderPayModal() {
          let root = document.getElementById('pay-modal-root');
          if (!root) {
            root = document.createElement('div');
            root.id = 'pay-modal-root';
            document.body.appendChild(root);
          }
          const open = state.tab === 'main' && state.payStep === 'pay' && state.selected;
          if (!open) {
            root.innerHTML = '';
            payModalKey = null;
            document.body.style.overflow = '';
            return;
          }
          document.body.style.overflow = 'hidden';
          const key = String(state.selected.id) + '|' + state.selected.price;
          if (payModalKey === key && root.firstChild) return;
          payModalKey = key;
          const p = state.selected;
          root.innerHTML =
            '<div class="pay-modal-backdrop" id="pay-modal-backdrop">' +
              '<div class="pay-modal" role="dialog" aria-modal="true" aria-labelledby="pay-modal-title">' +
                '<button class="pay-modal-close" id="pay-modal-close" aria-label="Close">✕</button>' +
                '<h2 class="pay-modal-title" id="pay-modal-title">Complete Payment</h2>' +
                '<div class="pay-modal-pkg">' + esc(p.name) +
                  (p.valid ? '<div class="pay-modal-valid">' + esc(p.valid) + '</div>' : '') +
                '</div>' +
                '<label class="field-label" for="phone">M-PESA Phone Number</label>' +
                '<input class="field" id="phone" type="tel" inputmode="tel" autocomplete="tel" placeholder="07XXXXXXXX" value="' + esc(state.phone || '') + '">' +
                '<p class="pay-modal-hint"><strong>Enter your Safaricom number (07XXXXXXXX)</strong></p>' +
                '<div class="pay-modal-amount"><span>Amount to Pay:</span><strong>KES ' + esc(p.price) + '</strong></div>' +
                '<button class="btn" id="pay-btn">Pay with M-PESA</button>' +
              '</div>' +
            '</div>';
        }

        // section = which box on the page the message belongs to
        // ('recover' | 'voucher' | 'mpesa' | 'packages'). Defaults to 'packages'.
        function setStatus(status, message, section) {
          state.status = status;
          state.message = message;
          state.statusFor = section || 'packages';
          render();
        }


function renderQueryModal() {
  let root = document.getElementById('query-modal-root');
  if (!root) {
    root = document.createElement('div');
    root.id = 'query-modal-root';
    document.body.appendChild(root);
  }
  if (!queryModal.status) { root.innerHTML = ''; return; }

  const titles = {
    processing: 'Payment Processing', success: 'Payment Successful',
    cancelled: 'Payment Cancelled', no_response: 'No Response',
    invalid_initiator: 'Invalid Information', error: 'Payment Error',
  };
  const icons = {
    processing: '⏳', success: '✅', cancelled: '❌',
    no_response: 'ℹ️', invalid_initiator: '⚠️', error: '⚠️',
  };

  root.innerHTML = `
    <div style="position:fixed;inset:0;z-index:20000;display:flex;align-items:center;justify-content:center;background:rgba(0,0,0,.8);backdrop-filter:blur(6px);">
      <div style="background:var(--surface);color:var(--text);border:1px solid color-mix(in srgb, var(--text) 25%, transparent);border-radius:20px;max-width:380px;width:90%;padding:24px;text-align:center;box-shadow:0 30px 60px rgba(0,0,0,.5);">
        <div style="font-size:32px;margin-bottom:10px;">${icons[queryModal.status] || 'ℹ️'}</div>
        <h3 style="font-size:20px;font-weight:800;margin-bottom:10px;color:var(--text);">${titles[queryModal.status] || 'Status'}</h3>
        <p style="font-size:16px;color:var(--text);margin-bottom:20px;line-height:1.5;">${queryModal.message}</p>
        ${queryModal.status === 'processing' ? `
          <div style="margin:0 auto 16px;width:36px;height:36px;border:3px solid color-mix(in srgb, var(--text) 25%, transparent);border-top-color:var(--primary);border-radius:50%;animation:spin 0.8s linear infinite;"></div>
          <div style="display:flex;gap:8px;">
            <button id="qm-stop" class="btn" style="background:color-mix(in srgb, var(--text) 18%, transparent);color:var(--text);border:1px solid color-mix(in srgb, var(--text) 40%, transparent);">Stop Checking</button>
            <button id="qm-check" class="btn">Check Now</button>
          </div>
        ` : `
          <button id="qm-close" class="btn">Close</button>
        `}
      </div>
    </div>
    <style>@keyframes spin { to { transform: rotate(360deg); } }</style>
  `;

  const stopBtn = document.getElementById('qm-stop');
  if (stopBtn) stopBtn.onclick = () => {
    if (stkQueryInterval) { clearInterval(stkQueryInterval); stkQueryInterval = null; }
    queryModal = { status: null, message: '' };
    renderQueryModal();
  };
  const checkBtn = document.getElementById('qm-check');
  if (checkBtn) checkBtn.onclick = () => {
    if (stkQueryInterval) { clearInterval(stkQueryInterval); stkQueryInterval = null; }
    startQueryStatus();
  };
  const closeBtn = document.getElementById('qm-close');
  if (closeBtn) closeBtn.onclick = () => {
    queryModal = { status: null, message: '' };
    renderQueryModal();
  };
}

// Full-screen "Connected!" overlay, matching React's <ConnectedScreen/> — shown
// after voucher / receipt / M-Pesa / autologin success, with a manual
// "Start Browsing" escape hatch in addition to the automatic redirect below.
function renderConnectedScreen() {
  let root = document.getElementById('connected-root');
  if (!root) {
    root = document.createElement('div');
    root.id = 'connected-root';
    document.body.appendChild(root);
  }
  if (!connectedInfo) { root.innerHTML = ''; return; }

  const rows = [
    ['Username', connectedInfo.username],
    ['Package', connectedInfo.package],
    ['Expires', connectedInfo.expiration],
  ].filter(([, v]) => v);

  const isTv = connectedInfo.type === 'tv';
  const heading  = isTv ? 'TV Connected! 📺' : 'Connected!';
  const subtitle = isTv
    ? 'Your TV is now online — enjoy streaming.'
    : "You're online — enjoy browsing.";
  const icon = isTv ? '📺' : '✅';
  const btnLabel = isTv ? 'Done →' : 'Start Browsing →';
  root.innerHTML = `
    <div style="position:fixed;inset:0;z-index:21000;display:flex;align-items:center;justify-content:center;background:rgba(0,0,0,.92);backdrop-filter:blur(20px);">
      <div style="background:var(--surface);color:var(--text);border:1px solid color-mix(in srgb, var(--accent) 50%, transparent);border-radius:24px;max-width:360px;width:90%;padding:32px 28px;text-align:center;box-shadow:0 0 60px rgba(52,211,153,.15);">
        <div style="width:64px;height:64px;margin:0 auto 20px;border-radius:20px;background:color-mix(in srgb, var(--accent) 22%, transparent);border:1px solid color-mix(in srgb, var(--accent) 50%, transparent);display:flex;align-items:center;justify-content:center;font-size:28px;">${icon}</div>
        <h2 style="font-size:24px;font-weight:800;color:var(--text);margin-bottom:4px;">${heading}</h2>
        <p style="font-size:15px;color:var(--text);margin-bottom:22px;">${subtitle}</p>
        ${rows.length ? `
          <div style="display:flex;flex-direction:column;gap:8px;margin-bottom:22px;text-align:left;">
            ${rows.map(([l, v]) => `
              <div style="display:flex;justify-content:space-between;align-items:center;padding:10px 14px;border-radius:12px;background:color-mix(in srgb, var(--text) 10%, transparent);">
                <span style="font-size:14px;color:var(--text);">${l}</span>
                <span style="font-size:15px;font-weight:800;color:var(--text);">${v}</span>
              </div>
            `).join('')}
          </div>
        ` : ''}
        <button id="connected-start-btn" class="btn">${btnLabel}</button>
      </div>
    </div>
  `;

  const startBtn = document.getElementById('connected-start-btn');
  if (startBtn) startBtn.onclick = goBrowsing;
}





function renderExpandedAd() {
  let root = document.getElementById('fx-expanded-root');
  if (!root) {
    root = document.createElement('div');
    root.id = 'fx-expanded-root';
    document.body.appendChild(root);
  }
  if (!expandedAdId) { root.innerHTML = ''; expandedAdRenderedFor = null; return; }

  const s = adState[expandedAdId];
  if (!s || s.completed) { expandedAdId = null; root.innerHTML = ''; expandedAdRenderedFor = null; return; }

  // Modal already built for this exact ad — don't touch the DOM. Rebuilding
  // innerHTML recreates the <video> element and restarts it from 0 every
  // time, which is why it was never reaching "ended". Just refresh numbers.
  if (expandedAdRenderedFor === expandedAdId) {
    updateExpandedAdProgress();
    return;
  }
  expandedAdRenderedFor = expandedAdId;

  const ad = s.ad;
  const isVideo = ad.media_type === 'video';
  const isImage = ad.media_type === 'image';

  const rewardLabel = rewardLabelFor(ad);
  const skipCountdown = Math.max(0, (ad.skip_after || 5) - ((ad.ad_duration || 15) - s.secondsLeft));

  const media = isImage
    ? \`<img src="\${ad.media_url}" alt="\${ad.ad_title || 'Ad'}" style="width:100%;max-height:65vh;object-fit:contain;display:block;">\`
    : isVideo
      ? \`<video id="fx-expanded-video" src="\${ad.media_url}" autoplay controls playsinline style="width:100%;max-height:65vh;object-fit:contain;display:block;"></video>\`
      : '';

  const rewardBanner = isVideo ? \`
    <div style="display:flex;align-items:center;gap:10px;padding:12px 16px;background:linear-gradient(90deg,color-mix(in srgb, var(--accent) 22%, var(--surface)),color-mix(in srgb, var(--secondary) 18%, var(--surface)));border-bottom:1px solid color-mix(in srgb, var(--accent) 40%, transparent);">
      <div style="width:28px;height:28px;border-radius:50%;background:color-mix(in srgb, var(--accent) 30%, transparent);display:flex;align-items:center;justify-content:center;flex-shrink:0;">🎁</div>
      <div style="flex:1;min-width:0;">
        <p style="margin:0;font-size:15px;font-weight:700;color:var(--text);">Watch this ad to unlock free internet!</p>
        <p style="margin:2px 0 0;font-size:14px;color:var(--text);">Reward: <strong>\${rewardLabel}</strong></p>
      </div>
    </div>\` : '';

  root.innerHTML = \`
    <div id="fx-expanded-backdrop" style="position:fixed;inset:0;z-index:99999;display:flex;align-items:center;justify-content:center;background:rgba(0,0,0,.93);backdrop-filter:blur(16px);padding:16px;">
      <p style="position:absolute;top:16px;right:20px;font-size:14px;color:rgba(255,255,255,.95);">Press ESC or click outside to close</p>
      <div id="fx-expanded-panel" style="position:relative;width:100%;max-width:720px;border-radius:20px;overflow:hidden;box-shadow:0 30px 60px rgba(0,0,0,.5);background:var(--surface);color:var(--text);border:1px solid color-mix(in srgb, var(--text) 25%, transparent);">
        \${rewardBanner}
        \${media}
        <div style="padding:14px 16px;display:flex;align-items:center;justify-content:space-between;gap:12px;">
          <div style="display:flex;align-items:center;gap:8px;min-width:0;flex:1;">
            <span style="font-size:13px;font-weight:800;padding:2px 8px;border-radius:6px;background:color-mix(in srgb, var(--primary) 25%, transparent);border:1px solid var(--primary);color:var(--text);">Ad</span>
            \${ad.ad_title ? \`<span style="font-size:15px;font-weight:700;color:var(--text);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">\${ad.ad_title}</span>\` : ''}
          </div>
          <div style="display:flex;align-items:center;gap:8px;flex-shrink:0;">
            \${isVideo && ad.can_skip ? \`
              <button id="fx-expanded-skip" style="display:\${s.skipReady ? 'flex' : 'none'};align-items:center;gap:5px;font-size:15px;padding:8px 12px;border-radius:10px;font-weight:800;border:1px solid var(--accent);background:color-mix(in srgb, var(--accent) 28%, transparent);color:var(--text);cursor:pointer;">Skip Ad ⏭</button>
              <span id="fx-expanded-skip-wait" style="display:\${s.skipReady ? 'none' : 'inline'};font-size:14px;padding:8px 12px;border-radius:10px;background:color-mix(in srgb, var(--text) 14%, transparent);color:var(--text);"><span id="fx-expanded-skip-countdown">\${skipCountdown}</span>s remaining</span>
            \` : ''}
            \${ad.ad_link ? \`<button id="fx-expanded-visit" style="display:flex;align-items:center;gap:5px;font-size:15px;padding:8px 12px;border-radius:10px;font-weight:800;border:1px solid var(--primary);background:color-mix(in srgb, var(--primary) 25%, transparent);color:var(--text);cursor:pointer;">Visit ↗</button>\` : ''}
            \${isImage ? \`<button id="fx-expanded-dismiss" style="display:flex;align-items:center;gap:5px;font-size:15px;padding:8px 12px;border-radius:10px;font-weight:700;border:1px solid color-mix(in srgb, var(--text) 40%, transparent);background:color-mix(in srgb, var(--text) 14%, transparent);color:var(--text);cursor:pointer;">✕ Close Ad</button>\` : ''}
            <button id="fx-expanded-collapse" style="display:flex;align-items:center;justify-content:center;width:36px;height:36px;border-radius:10px;border:1px solid color-mix(in srgb, var(--text) 40%, transparent);background:color-mix(in srgb, var(--text) 14%, transparent);color:var(--text);cursor:pointer;font-size:16px;">⤡</button>
          </div>
        </div>
        \${isVideo ? \`<div style="height:4px;background:color-mix(in srgb, var(--text) 20%, transparent);"><div id="fx-expanded-progress-bar" style="height:100%;width:\${((ad.ad_duration || 15) - s.secondsLeft) / (ad.ad_duration || 15) * 100}%;background:linear-gradient(90deg,var(--accent),var(--secondary));transition:width 1s linear;"></div></div>\` : ''}
      </div>
    </div>\`;

  const backdrop = document.getElementById('fx-expanded-backdrop');
  const panel = document.getElementById('fx-expanded-panel');
  if (backdrop) backdrop.onclick = () => collapseExpandedAd();
  if (panel) panel.onclick = (e) => e.stopPropagation();

  const collapseBtn = document.getElementById('fx-expanded-collapse');
  if (collapseBtn) collapseBtn.onclick = () => collapseExpandedAd();

  const dismissBtn = document.getElementById('fx-expanded-dismiss');
  if (dismissBtn) dismissBtn.onclick = () => completeAd(ad.id, 'dismissed');

  const skipBtn = document.getElementById('fx-expanded-skip');
  if (skipBtn) skipBtn.onclick = () => completeAd(ad.id, 'skipped');

  const visitBtn = document.getElementById('fx-expanded-visit');
  if (visitBtn) visitBtn.onclick = () => {
    trackAdEvent(ad.id, 'click');
    if (ad.ad_link && !cfg.preview) window.open(ad.ad_link, '_blank');
  };

  if (isVideo) {
    const inlineVideo = document.getElementById('fx-video-' + ad.id);
    const expandedVideo = document.getElementById('fx-expanded-video');
    if (inlineVideo && expandedVideo) {
      expandedVideo.currentTime = inlineVideo.currentTime || 0;
      inlineVideo.pause();
    }
    if (expandedVideo) {
      // completeAd() already closes the modal (clears expandedAdId + hides
      // the card) — no need to also call collapseExpandedAd() here, which
      // would otherwise try to resume/replay the inline video pointlessly
      // right as the ad is finishing.
      expandedVideo.onended = () => completeAd(ad.id, 'completed');
    }
  }
}

// Updates only the countdown text and progress bar width, without ever
// touching the <video> element — this is what runs on every 1s tick while
// the modal is open, so the video plays through uninterrupted.
function updateExpandedAdProgress() {
  if (!expandedAdId) return;
  const s = adState[expandedAdId];
  if (!s || s.completed) return;
  const ad = s.ad;
  if (ad.media_type !== 'video') return;

  const skipCountdown = Math.max(0, (ad.skip_after || 5) - ((ad.ad_duration || 15) - s.secondsLeft));
  const countdownEl = document.getElementById('fx-expanded-skip-countdown');
  if (countdownEl) countdownEl.textContent = skipCountdown;

  if (s.skipReady) {
    const skipBtn = document.getElementById('fx-expanded-skip');
    const waitLabel = document.getElementById('fx-expanded-skip-wait');
    if (skipBtn) skipBtn.style.display = 'flex';
    if (waitLabel) waitLabel.style.display = 'none';
  }

  const bar = document.getElementById('fx-expanded-progress-bar');
  if (bar) bar.style.width = (((ad.ad_duration || 15) - s.secondsLeft) / (ad.ad_duration || 15) * 100) + '%';
}










function collapseExpandedAd() {
  const s = expandedAdId && adState[expandedAdId];
  if (s && s.ad.media_type === 'video' && !s.completed) {
    // Stop the real countdown the moment they're not actually watching —
    // it resumes from where it left off next time they expand, rather
    // than silently ticking to completion (and granting reward) offscreen.
    if (adTimers[expandedAdId]) { clearInterval(adTimers[expandedAdId]); delete adTimers[expandedAdId]; }
    if (adSkipTimers[expandedAdId] && !s.skipReady) { clearTimeout(adSkipTimers[expandedAdId]); delete adSkipTimers[expandedAdId]; }

    const inlineVideo = document.getElementById('fx-video-' + expandedAdId);
    const expandedVideo = document.getElementById('fx-expanded-video');
    if (inlineVideo && expandedVideo) {
      inlineVideo.currentTime = expandedVideo.currentTime || 0;
      inlineVideo.play().catch(() => {});
    }
  }
  expandedAdId = null;
  renderExpandedAd();
  renderAds();
}




function startQueryStatus() {
  if (stkQueryInterval) clearInterval(stkQueryInterval);
  let elapsed = 0;

  stkQueryInterval = setInterval(async () => {
    elapsed += 5000;
    const checkout_request_id = localStorage.getItem('checkout_request_id');
    const gateway = localStorage.getItem('payment_gateway') || 'mpesa';
    if (!checkout_request_id) { clearInterval(stkQueryInterval); stkQueryInterval = null; return; }

    try {
      let res, data;

      if (gateway === 'mpesa') {
        res = await fetch(api('/api/query_status'), {
          method: 'POST', headers,
          body: JSON.stringify({ checkout_request_id })
        });
        data = await res.json();
        if (!res.ok) return;

        const code = data.response && data.response.ResultCode;
        switch (code) {
          case '0':
            clearInterval(stkQueryInterval); stkQueryInterval = null;
            queryModal = { status: null, message: '' };
            renderQueryModal();
            localStorage.removeItem('checkout_request_id');
            onConnected({ package: state.selected && state.selected.name });
            break;
          case '4999':
            queryModal = { status: 'processing', message: 'The transaction is still under processing. Please wait…' };
            renderQueryModal();
            break;
          case '1037':
            clearInterval(stkQueryInterval); stkQueryInterval = null;
            queryModal = { status: 'no_response', message: 'No response received from user. Please complete the M-Pesa prompt.' };
            renderQueryModal();
            localStorage.removeItem('checkout_request_id');
            break;
          case '1032':
            clearInterval(stkQueryInterval); stkQueryInterval = null;
            queryModal = { status: 'cancelled', message: 'Payment was cancelled. Please try again.' };
            renderQueryModal();
            localStorage.removeItem('checkout_request_id');
            break;
          case '2001':
            clearInterval(stkQueryInterval); stkQueryInterval = null;
            queryModal = { status: 'invalid_initiator', message: 'The initiator information is invalid.' };
            renderQueryModal();
            localStorage.removeItem('checkout_request_id');
            break;
          default:
            clearInterval(stkQueryInterval); stkQueryInterval = null;
            queryModal = { status: 'error', message: (data.response && data.response.ResultDesc) || 'Payment failed. Please try again.' };
            renderQueryModal();
            localStorage.removeItem('checkout_request_id');
        }
        return;
      }

      // Non-mpesa gateways (Paystack, Tuma, ...) — driven by
      // HotspotMpesaRevenue#status, which PaystackCallbacksController's
      // webhook updates to 'Completed' / 'Cancelled'.
      res = await fetch(api('/api/payment_reference_status?reference=' + encodeURIComponent(checkout_request_id)), { headers });
      data = await res.json();
      if (!res.ok) return;

      switch (data.status) {
        case 'Completed':
          clearInterval(stkQueryInterval); stkQueryInterval = null;
          queryModal = { status: null, message: '' };
          renderQueryModal();
          localStorage.removeItem('checkout_request_id');
          onConnected({ package: data.package || (state.selected && state.selected.name) });
          break;
        case 'Cancelled':
          clearInterval(stkQueryInterval); stkQueryInterval = null;
          queryModal = { status: 'cancelled', message: 'Payment was cancelled or failed. Please try again.' };
          renderQueryModal();
          localStorage.removeItem('checkout_request_id');
          break;
        default: // 'Pending'
          queryModal = { status: 'processing', message: 'Check your phone and enter your M-Pesa PIN to complete the payment.' };
          renderQueryModal();
      }
    } catch (e) {
      /* keep polling on transient errors */
    }

    if (elapsed >= 120000 && queryModal.status === 'processing') {
      clearInterval(stkQueryInterval); stkQueryInterval = null;
      queryModal = {
        status: 'error',
        message: "We haven't heard back yet. If you completed the payment, wait a moment and refresh — otherwise try again."
      };
      renderQueryModal();
      localStorage.removeItem('checkout_request_id');
    }
  }, 5000);
}


async function loadTvPlans() {
  try {
    const routerQs = cfg.router_name ? '?router=' + encodeURIComponent(cfg.router_name) : '';
    const res = await fetch(api('/api/allow_get_tv_plans' + routerQs), { headers });
    state.tvPlans = res.ok ? (await res.json() || []) : [];
  } catch (e) {
    console.error('Failed to load TV plans:', e);
    state.tvPlans = [];
  } finally {
    state.tvPlansLoaded = true;
    render();
  }
}



async function payTvPlan() {
  queryModal = { status: 'processing', message: 'Sending payment request to your phone…' };
  renderQueryModal();
  try {
    const res = await fetch(api('/api/make_device_package_payment'), {
      method: 'POST', headers,
      body: JSON.stringify({
        phone_number: state.tvPhone,
        tv_plan_id: state.tvSelected.id,
        amount: state.tvSelected.price,
        device_mac: state.tvMac,
        device_name: 'TV',
        device_type: 'tv',
        mac, ip
      })
    });
    const data = await res.json();
    if (res.ok && data.checkout_request_id) {
      localStorage.setItem('tv_checkout_request_id', data.checkout_request_id);
      queryModal = { status: 'processing', message: 'Check your phone now and enter your M-Pesa PIN to confirm.' };
      renderQueryModal();
      startTvQueryStatus();
    } else {
      queryModal = { status: 'error', message: data.message || data.error || 'Could not start the payment. Please try again — you have not been charged.' };
      renderQueryModal();
    }
  } catch (e) {
    queryModal = { status: 'error', message: 'Network error — check your connection and try again. You have not been charged.' };
    renderQueryModal();
  }
}






function startTvQueryStatus() {
  if (tvStkQueryInterval) clearInterval(tvStkQueryInterval);

  tvStkQueryInterval = setInterval(async () => {
    const checkout_request_id = localStorage.getItem('tv_checkout_request_id');
    if (!checkout_request_id) { clearInterval(tvStkQueryInterval); tvStkQueryInterval = null; return; }

    try {
      const res = await fetch(api('/api/query_status'), {
        method: 'POST', headers,
        body: JSON.stringify({ checkout_request_id })
      });
      const data = await res.json();
      if (!res.ok) return;

      const code = data.response && data.response.ResultCode;
      switch (code) {
        case '0':
          clearInterval(tvStkQueryInterval); tvStkQueryInterval = null;
          localStorage.removeItem('tv_checkout_request_id');
          queryModal = { status: 'processing', message: "Payment confirmed ✅ — connecting your TV now. This usually takes under a minute, please don't close this page." };
          renderQueryModal();
          pollDeviceBindingStatus();
          break;
        case '4999':
          queryModal = { status: 'processing', message: "Payment is still processing on M-Pesa's side. Please wait…" };
          renderQueryModal();
          break;
        case '1037':
          clearInterval(tvStkQueryInterval); tvStkQueryInterval = null;
          localStorage.removeItem('tv_checkout_request_id');
          queryModal = { status: 'no_response', message: "We didn't get a response from your phone. You were not charged — please try again." };
          renderQueryModal();
          break;
        case '1032':
          clearInterval(tvStkQueryInterval); tvStkQueryInterval = null;
          localStorage.removeItem('tv_checkout_request_id');
          queryModal = { status: 'cancelled', message: "Payment was cancelled. You were not charged — try again when ready." };
          renderQueryModal();
          break;
        case '2001':
          clearInterval(tvStkQueryInterval); tvStkQueryInterval = null;
          localStorage.removeItem('tv_checkout_request_id');
          queryModal = { status: 'invalid_initiator', message: "That PIN entry was invalid. Please try again." };
          renderQueryModal();
          break;
        default:
          clearInterval(tvStkQueryInterval); tvStkQueryInterval = null;
          localStorage.removeItem('tv_checkout_request_id');
          queryModal = { status: 'error', message: (data.response && data.response.ResultDesc) || 'Payment failed. You were not charged — please try again.' };
          renderQueryModal();
      }
    } catch (e) { /* keep polling on transient errors */ }
  }, 5000);
}






function pollDeviceBindingStatus() {
  let elapsed = 0;
  activePoll.interval = setInterval(async () => {
    elapsed += 5000;

    if (elapsed === 20000) {
      queryModal = { status: 'processing', message: 'Still connecting your TV… your payment was received, this can take a little longer on some networks.' };
      renderQueryModal();
    }
    if (elapsed === 60000) {
      queryModal = { status: 'processing', message: 'Almost there — finishing up your TV connection. Your payment is safe.' };
      renderQueryModal();
    }

    try {
      const res = await fetch(api('/api/payment_and_conected_status'), {
        method: 'POST', headers, body: JSON.stringify({ ip, mac })
      });
      const data = await res.json();
      if (data.connected) {
        clearInterval(activePoll.interval); activePoll.interval = null;
        queryModal = { status: null, message: '' };
        renderQueryModal();
        onConnected({ package: state.tvSelected && state.tvSelected.name, type: 'tv' });
        return;
      }
    } catch (e) { /* keep polling on transient errors */ }

    if (elapsed >= 120000) {
      clearInterval(activePoll.interval); activePoll.interval = null;
      const supportPhone = (cfg.footer && cfg.footer.support_phone) || cfg.hotspot_phone;
      queryModal = {
        status: 'error',
        message: 'Your payment was received, but connecting your TV is taking longer than expected. Check that your TV is powered on and nearby' +
          (supportPhone ? ', or contact support at ' + supportPhone : '') + '. Your payment has not been lost.'
      };
      renderQueryModal();
    }
  }, 5000);
}







        async function loadPackages() {
          try {
          const routerQs = cfg.router_name ? '?router=' + encodeURIComponent(cfg.router_name) : '';
const res = await fetch(api('/api/allow_get_hotspot_packages' + routerQs), { headers });
            const data = res.ok ? await res.json() : [];
            state.packages = (cfg.preview && (!data || !data.length)) ? MOCK_PACKAGES : (data || []);
          } catch (e) {
            console.error('Failed to load packages (check CORS / walled-garden):', e);
            document.getElementById('panel').innerHTML = '<div class="status error">DEBUG: ' + e.message + '</div>';
            state.packages = cfg.preview ? MOCK_PACKAGES : [];
          } finally {
            state.packagesLoaded = true;
            render();
          }
        }

        async function loadPromotions() {
          try {
            const res = await fetch(api('/api/hotspot_active_promotions'), { headers });
            const data = res.ok ? await res.json() : [];
            state.promos = (cfg.preview && (!data || !data.length)) ? [MOCK_PROMO] : (data || []);
          } catch (e) {
            console.error('Failed to load promotions:', e);
            state.promos = cfg.preview ? [MOCK_PROMO] : [];
          }
          const root = document.getElementById('promo-root');
          if (root) root.innerHTML = promoHtml();
          bindEvents();
          startPromoTimers();
        }



async function startFreeTrial(pkg) {
  freeTrialState[pkg.id] = { loading: true, success: false, error: null };
  render();
  try {
    const res = await fetch(api('/api/grant_free_trial'), {
      method: 'POST', headers,
      body: JSON.stringify({ mac, ip, package: pkg.name })
    });
    const data = await res.json();
    if (res.ok) {
      freeTrialState[pkg.id] = { loading: false, success: true, error: null };
      onConnected({ package: pkg.name });
    } else {
      freeTrialState[pkg.id] = { loading: false, success: false, error: data.error || 'Could not start free trial.' };
      render();
    }
  } catch (e) {
    freeTrialState[pkg.id] = { loading: false, success: false, error: 'Network error. Check your connection and try again.' };
    render();
  }
}



function freeTrialHtml(trialPkgs) {
          if (cfg.features.show_free_trial === false) return '';
          if (!trialPkgs || !trialPkgs.length) return '';
          return trialPkgs.map(p => {
            const s = freeTrialState[p.id] || {};
            const mins = p.free_trial_duration_minutes;
            return \`
              <div class="pkg-freetrial">
                <span class="icon">⚡</span>
                <div style="flex:1;">
                  <div class="pkg-freetrial-title">Free Trial — \${mins} min</div>
                  <div class="pkg-freetrial-sub">Get \${mins} minute\${mins !== 1 ? 's' : ''} of free internet access.</div>
                  \${s.error ? '<div class="status error" style="margin-top:8px;margin-bottom:0;">' + s.error + '</div>' : ''}
                  \${!s.success ? '<button class="pkg-freetrial-btn" data-freetrial="' + p.id + '" ' + (s.loading ? 'disabled' : '') + '>' + (s.loading ? 'Starting trial…' : 'Start Free Trial') + '</button>' : ''}
                </div>
              </div>\`;
          }).join('');
        }







async function payPackage() {
  queryModal = { status: 'processing', message: 'Sending payment request…' };
  renderQueryModal();
  try {
    const res = await fetch(api('/api/make_payment'), {
      method: 'POST', headers,
      body: JSON.stringify({ phone_number: state.phone, amount: state.selected.price, package: state.selected.name, mac, ip })
    });
    const data = await res.json();
    if (res.ok) {
      queryModal = { status: 'processing', message: data.message || 'Check your phone to complete payment.' };
      renderQueryModal();
      localStorage.setItem('hotspot_phone', state.phone);
      localStorage.setItem('checkout_request_id', data.checkout_request_id);
      localStorage.setItem('payment_gateway', data.gateway || 'mpesa');
      startQueryStatus();
    } else {
      queryModal = { status: 'error', message: data.error || 'Payment failed' };
      renderQueryModal();
    }
  } catch (e) {
    queryModal = { status: 'error', message: 'Network error — check your connection' };
    renderQueryModal();
  }
}




        function pollPaymentStatus() {
          let elapsed = 0;
          const iv = setInterval(async () => {
            elapsed += 5000;
            try {
              const res = await fetch(api('/api/receipt_number_status'), {
                method: 'POST', headers, body: JSON.stringify({ mac, ip })
              });
              const data = await res.json();
              if (data.connected) {
                clearInterval(iv);
                onConnected({ username: data.username, package: data.package, expiration: data.expiration });
                return;
              }
            } catch (e) { console.error(e); }
            if (elapsed >= 120000) {
              clearInterval(iv);
              setStatus('error', 'Timed out. Please check your M-Pesa SMS and enter the code in the M-Pesa code box.', 'mpesa');
            }
          }, 5000);
        }

        async function connectVoucher(code) {
          setStatus('processing', 'Connecting…', 'voucher');
          try {
                    const routerQs = cfg.router_name ? '?router=' + encodeURIComponent(cfg.router_name) : '';

            const res = await fetch(api('/api/login_with_hotspot_voucher' + routerQs), {
              method: 'POST', headers, body: JSON.stringify({ voucher: code, mac, ip })
            });
            const data = await res.json();
            if (res.ok) {
              onConnected({ username: data.username, package: data.package, expiration: data.expiration });
            } else {
              setStatus('error', data.error || 'Invalid voucher code. Please check and try again.', 'voucher');
            }
          } catch (e) { console.error(e); setStatus('error', 'Network error. Check your connection and try again.', 'voucher'); }
        }

        // Reconnect with the phone number used at purchase time. The server
        // finds that number's latest still-valid package and logs this device
        // in with it (POST /api/recover_session).
        async function recoverSession(phone) {
          if (!phone) {
            setStatus('error', 'Enter the phone number you used to purchase.', 'recover');
            return;
          }
          setStatus('processing', 'Looking for your session…', 'recover');
          try {
            const routerQs = cfg.router_name ? '?router=' + encodeURIComponent(cfg.router_name) : '';
            const res = await fetch(api('/api/recover_session' + routerQs), {
              method: 'POST', headers, body: JSON.stringify({ phone_number: phone, mac, ip })
            });
            const data = await res.json().catch(() => ({}));
            if (res.ok) {
              onConnected({ username: data.username, package: data.package, expiration: data.expiration });
            } else {
              setStatus('error', data.error || 'We could not find an active package for that number. Check the number and try again.', 'recover');
            }
          } catch (e) { console.error(e); setStatus('error', 'Network error. Check your connection and try again.', 'recover'); }
        }

        async function connectReceipt(code) {
          setStatus('processing', 'Verifying your M-Pesa transaction…', 'mpesa');
          try {
            const routerQs = cfg.router_name ? '?router=' + encodeURIComponent(cfg.router_name) : '';
            const res = await fetch(api('/api/login_with_receipt_number' +  routerQs), {
              method: 'POST', headers, body: JSON.stringify({ receipt_number: code, mac, ip })
            });
            const data = await res.json().catch(() => ({}));
            if (res.ok) {
              // login_with_receipt_number already logs the device into the
              // router synchronously and returns the connection details in
              // this same response — show the same "Connected!" overlay used
              // for voucher/M-Pesa-package success instead of a plain status
              // line and a separate polling round-trip.
              onConnected({ username: data.username, package: data.package, expiration: data.expiration });
            } else {
              setStatus('error', data.error || 'Transaction not found. Check the code and try again.', 'mpesa');
            }
          } catch (e) { console.error(e); setStatus('error', 'Network error. Check your connection and try again.', 'mpesa'); }
        }

        function onConnected(details) {
          details = details || {};
          connectedInfo = {
            username: details.username || username || '',
            package: details.package || (state.selected && state.selected.name) || '',
            expiration: details.expiration || '',
            type: details.type || 'default',
          };
          if (connectedInfo.username) localStorage.setItem('hotspot_username', connectedInfo.username);
          state.payStep = 'list';
          renderConnectedScreen();
          setStatus('success', 'Connected! Redirecting…', 'packages');
          setTimeout(goBrowsing, 4000);
        }

        // ── Autologin / autoreconnect ───────────────────────────────────
        // Mirrors React's voucherAutoLogin(): if the account has
        // enable_autologin on, and this mac/ip is recognized from a prior
        // session, silently re-establish the connection instead of making
        // the customer buy/enter anything again. No-op only in preview —
        // mac/ip are always available (router-substituted), so this always
        // attempts the check; `username` (if we happen to have one stored)
        // is passed as an extra hint but is never required.










// ── Default system ad ─────────────────────────────────────────────────
async function loadSystemAd() {
  if (cfg.preview) return;   // never show in designer preview
  try {
    const res = await fetch(api('/api/active_system_ad'), { headers });
    const data = await res.json();
    if (!data.ad_id) return;

    // fetch brand
    const brandRes = await fetch(api('/api/allow_get_company_settings'), { headers });
    const brand = brandRes.ok ? await brandRes.json() : {};

    renderSystemAd(data.ad_id, brand);
  } catch (e) { console.error('[system ad]', e); }
}

function renderSystemAd(adId, brand) {
  const root = document.createElement('div');
  root.id = 'fx-system-root';
  document.body.appendChild(root);

  let elapsed = 0;
  const scenes = {
    advertise_with_us: [
      { until: 4,  html: () => systemAdScene0(brand) },
      { until: 9,  html: () => systemAdScene1(brand) },
      { until: 14, html: () => systemAdScene2(brand) },
      { until: 18, html: () => systemAdScene3(brand) },
    ],
  };
  const scenePlan = scenes[adId] || scenes['advertise_with_us'];
  const duration = scenePlan[scenePlan.length - 1].until;

  function currentScene() {
    return scenePlan.find(s => elapsed < s.until) || scenePlan[scenePlan.length - 1];
  }

  function draw() {
    const canSkip = elapsed >= 5;
    const progress = Math.min(100, (elapsed / duration) * 100);
    root.innerHTML = \`
      <div style="position:fixed;inset:0;z-index:99999;background:#020617;display:flex;flex-direction:column;font-family:'Plus Jakarta Sans',sans-serif;">
        <div style="display:flex;align-items:center;justify-content:space-between;padding:10px 16px;background:rgba(0,0,0,.4);border-bottom:1px solid rgba(255,255,255,.2);">
          <span style="font-size:13px;font-weight:700;color:rgba(255,255,255,.95);text-transform:uppercase;letter-spacing:.08em;">
            ✨ Sponsored · \${brand.company_name || 'Your ISP'}
          </span>
          \${canSkip
            ? '<button id="fx-system-skip" style="padding:6px 12px;border-radius:8px;border:1px solid rgba(255,255,255,.5);background:rgba(255,255,255,.15);color:#ffffff;font-size:14px;font-weight:700;cursor:pointer;">Skip ✕</button>'
            : '<span style="font-size:13px;color:rgba(255,255,255,.95);padding:6px 12px;">Skip in ' + (5 - elapsed) + 's</span>'
          }
        </div>
        <div style="flex:1;overflow:hidden;">\${currentScene().html()}</div>
        <div style="height:4px;background:rgba(255,255,255,.25);">
          <div style="height:100%;width:\${progress}%;background:linear-gradient(90deg,#38bdf8,#a78bfa);transition:width .9s linear;"></div>
        </div>
        <div style="padding:8px 16px;background:rgba(0,0,0,.4);display:flex;justify-content:space-between;border-top:1px solid rgba(255,255,255,.2);">
          <span style="font-size:13px;color:rgba(255,255,255,.95);">Ad ends in \${Math.max(0, duration - elapsed)}s</span>
          \${brand.contact_info ? '<a href="tel:' + brand.contact_info + '" style="font-size:14px;font-weight:800;color:#ffffff;text-decoration:underline;">📞 ' + brand.contact_info + '</a>' : ''}
        </div>
      </div>\`;
    const skipBtn = document.getElementById('fx-system-skip');
    if (skipBtn) skipBtn.onclick = dismiss;
  }

  function dismiss() {
    clearInterval(iv);
    root.remove();
  }

  draw();
  const iv = setInterval(() => {
    elapsed += 1;
    if (elapsed >= duration) { dismiss(); return; }
    draw();
  }, 1000);
}

function systemAdScene0(b) {
  const c = b.primary_color || '#facc15';
  return \`<div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:28px;background:linear-gradient(160deg,#030712,#1a0f00);gap:16px;">
    <div style="width:72px;height:72px;border-radius:50%;background:\${c}33;border:2px solid \${c};display:flex;align-items:center;justify-content:center;font-size:32px;">📢</div>
    <p style="font-size:28px;font-weight:900;color:#fff;text-align:center;line-height:1.2;">Je, una biashara?</p>
    <p style="font-size:17px;color:rgba(255,255,255,.95);text-align:center;">Do you own a business?</p>
    <div style="padding:8px 20px;border-radius:999px;background:\${c}33;border:1px solid \${c};">
      <p style="font-size:15px;font-weight:800;color:#ffffff;">Tangaza kwenye WiFi hii 📶</p>
    </div>
  </div>\`;
}

function systemAdScene1(b) {
  const c = b.primary_color || '#34d399';
  return \`<div style="flex:1;display:flex;flex-direction:column;padding:20px 24px;background:linear-gradient(160deg,#030712,#001a0f);gap:14px;">
    <p style="font-size:19px;font-weight:800;color:#fff;">Wafikie wateja wako 🎯</p>
    <p style="font-size:14px;color:rgba(255,255,255,.95);">Reach your customers through this hotspot</p>
    \${[['1,000+','Wateja kila siku','#34d399'],['100%','Ad visibility','#38bdf8'],['3×','vs print ads','#a78bfa']].map(([num,label,col]) =>
      '<div style="display:flex;align-items:center;gap:14px;padding:12px 16px;border-radius:14px;background:' + col + '26;border:1px solid ' + col + '66;">' +
        '<p style="font-size:22px;font-weight:900;color:' + col + ';min-width:70px;">' + num + '</p>' +
        '<p style="font-size:14px;color:rgba(255,255,255,.95);">' + label + '</p>' +
      '</div>'
    ).join('')}
  </div>\`;
}

function systemAdScene2(b) {
  return \`<div style="flex:1;display:flex;flex-direction:column;padding:20px 24px;background:linear-gradient(160deg,#030712,#0a0018);gap:10px;">
    <p style="font-size:18px;font-weight:800;color:#fff;">Inafaa kwa biashara yoyote 🏪</p>
    <p style="font-size:14px;color:rgba(255,255,255,.95);">Works for any type of business</p>
    <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;">
      \${[['🍽️','Mkahawa','Restaurant'],['💇','Salon','Barber'],['🏥','Duka la dawa','Pharmacy'],['🛒','Duka','Shop'],['🏫','Shule','School'],['🎉','Tukio','Event']].map(([e,sw,en]) =>
        '<div style="padding:10px 12px;border-radius:12px;background:rgba(255,255,255,.1);border:1px solid rgba(255,255,255,.25);display:flex;align-items:center;gap:8px;">' +
          '<span style="font-size:20px;">' + e + '</span>' +
          '<div><p style="font-size:14px;font-weight:700;color:#fff;">' + sw + '</p><p style="font-size:12px;color:rgba(255,255,255,.95);">' + en + '</p></div>' +
        '</div>'
      ).join('')}
    </div>
  </div>\`;
}

function systemAdScene3(b) {
  const c = b.primary_color || '#38bdf8';
  const logo = b.logo_url || b.logo_preview;
  return \`<div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;padding:28px;background:linear-gradient(160deg,#030712,\${c}33);gap:16px;">
    \${logo ? '<img src="' + logo + '" style="width:72px;height:72px;border-radius:18px;object-fit:contain;border:2px solid ' + c + '66;padding:6px;background:rgba(255,255,255,.1);">' :
      '<div style="width:72px;height:72px;border-radius:18px;background:linear-gradient(135deg,' + c + ',' + c + '88);display:flex;align-items:center;justify-content:center;font-size:28px;font-weight:900;color:#fff;">' + (b.company_name||'I')[0] + '</div>'}
    <p style="font-size:24px;font-weight:900;color:#fff;text-align:center;">\${b.company_name || 'Your ISP'}</p>
    <p style="font-size:15px;color:#ffffff;font-weight:700;">WiFi Advertising Platform</p>
    \${b.contact_info ? '<div style="display:flex;align-items:center;gap:8px;padding:10px 20px;border-radius:999px;background:' + c + '33;border:1px solid ' + c + ';"><span style="font-size:16px;font-weight:800;color:#fff;">📞 ' + b.contact_info + '</span></div>' : ''}
    <p style="font-size:13px;color:rgba(255,255,255,.95);text-align:center;">Powered by \${b.company_name || 'your ISP'} · WiFi Marketing</p>
  </div>\`;
}

loadSystemAd();



function tryQrVoucherLogin() {
  if (cfg.preview) return;
  if (!linkOrigSubstituted) {
    console.info('[qr-login] link-orig not substituted — page not served via router redirect, skipping');
    return;
  }

  let voucherFromQr = null;
  try {
    const decoded = decodeURIComponent(rawLinkOrig);
    const match = decoded.match(/[?&]voucher=([^&]+)/i);
    if (match) voucherFromQr = decodeURIComponent(match[1]);
  } catch (e) {
    console.error('[qr-login] failed to parse original destination:', e);
  }

  if (!voucherFromQr) return;

  console.info('[qr-login] voucher found in QR redirect, auto-connecting:', voucherFromQr);
  state.voucherInput = voucherFromQr;
  render();
  connectVoucher(voucherFromQr);
}



                async function tryAutoLogin() {
          try {
            const custRes = await fetch(api('/api/allow_get_hotspot_customization'), { headers });
            if (!custRes.ok) { console.info('[autologin] skipped: could not load customization settings'); return; }
            const custRaw = await custRes.json();
            const cust = Array.isArray(custRaw) ? custRaw[0] : custRaw;
            if (!cust || !cust.enable_autologin) { console.info('[autologin] skipped: enable_autologin is off'); return; }

            const sessionRes = await fetch(
              api('/api/check_session?username=' + encodeURIComponent(username || '') +
                  '&mac=' + encodeURIComponent(mac || '') +
                  '&ip=' + encodeURIComponent(ip || '')),
              { headers }
            );
            const sessionData = await sessionRes.json();
            if (!sessionRes.ok || !sessionData.session_active) {
              console.info('[autologin] skipped: no active session for mac', mac);
              return;
            }

            // Always use the CURRENT router-provided ip. sessionData.ip is the ip
            // from the customer's previous session and is often no longer in the
            // router's host table ("unknown host or ip").



            const routerQs = cfg.router_name ? '?router=' + encodeURIComponent(cfg.router_name) : '';
            const loginRes = await fetch(api('/api/login_with_hotspot_voucher' + routerQs), {
              method: 'POST', headers,
              body: JSON.stringify({
                voucher: sessionData.username,
                stored_mac: localStorage.getItem('hotspot_mac'),
                stored_ip: localStorage.getItem('hotspot_ip'),
                mac, ip,
              }),
            });
            const loginData = await loginRes.json();
            if (loginRes.ok) {
              console.info('[autologin] reconnected as', loginData.username || sessionData.username);
              onConnected({
                username: loginData.username || sessionData.username,
                package: loginData.package || sessionData.package,
                expiration: loginData.expiration || sessionData.expiration,
              });
            } else {
              console.info('[autologin] session was active but re-login was rejected:', loginData.error || loginRes.status);
            }
          } catch (e) {
            console.error('[autologin] failed:', e);
          }
        }

        // ── Offer cards (ads) ────────────────────────────────────────────
        const AD_POSITIONS = {
  'top-banner':    'position:fixed;top:0;left:0;right:0;z-index:9999;',
  'bottom-banner': 'position:fixed;bottom:0;left:0;right:0;z-index:9999;',
  'bottom-right':  'position:fixed;bottom:16px;right:16px;z-index:9999;width:320px;max-width:calc(100vw - 32px);',
  'bottom-left':   'position:fixed;bottom:16px;left:16px;z-index:9999;width:320px;max-width:calc(100vw - 32px);',
  'top-left':      'position:fixed;top:16px;left:16px;z-index:9999;width:320px;max-width:calc(100vw - 32px);',
  'top-right':     'position:fixed;top:16px;right:16px;z-index:9999;width:320px;max-width:calc(100vw - 32px);',
  'center-modal':  'position:fixed;inset:0;z-index:9999;display:flex;align-items:center;justify-content:center;background:rgba(2,6,23,.8);backdrop-filter:blur(12px);',
  'fullscreen':    'position:fixed;inset:0;z-index:9999;display:flex;flex-direction:column;background:rgba(2,6,23,.96);',
};

        const adState = {};
        const adTimers = {};
        const adSkipTimers = {};

        function rewardLabelFor(ad) {
          if (ad.reward_type === 'specific')    return ad.package_name || 'Internet Package';
          if (ad.reward_type === 'free_browse') return ad.free_minutes >= 60 ? (ad.free_minutes / 60) + 'hr Free Internet' : ad.free_minutes + 'min Free Internet';
          if (ad.reward_type === 'choice')      return 'Choose Your Package';
          return 'Free Internet Access';
        }

function trackAdEvent(adId, eventType) {
  if (!adId || cfg.preview) return;
  fetchWithFallback('/api/track_event', '/api/track_ad_event', {
    method: 'POST', headers,
    body: JSON.stringify({ event_type: eventType, ad_id: adId, mac })
  }).catch(() => {});
}

        function grantAdReward(ad) {
          if (cfg.preview) return;
          if (ad.reward_type === 'free_browse') {
            fetch(api('/api/grant_free_browsing'), {
              method: 'POST', headers,
              body: JSON.stringify({ mac, ip, minutes: ad.free_minutes })
            }).catch(() => {});
          }
          if (ad.reward_type === 'specific' && ad.selected_package) {
            const pkg = state.packages.find(p => String(p.id) === String(ad.selected_package));
            if (pkg) { state.selected = pkg; state.tab = 'main'; state.payStep = 'pay'; render(); }
          }
        }

        function customDesignHtml(ad) {
          let elements = [];
          try { elements = JSON.parse(ad.design_config || '[]'); } catch (_) {}
          const bg = ad.design_background || '#0ea5e9';
          const w = parseInt(ad.design_canvas_w) || 320;
          const h = parseInt(ad.design_canvas_h) || 280;

          const parts = elements.map(el => {
            if (el.type === 'text') {
              return \`<div style="position:absolute;left:\${el.x}px;top:\${el.y}px;width:\${el.width}px;font-family:'\${el.fontFamily}';font-size:\${el.fontSize}px;color:\${el.color};font-weight:\${el.fontWeight};font-style:\${el.fontStyle};text-decoration:\${el.textDecoration};text-align:\${el.align};line-height:1.3;">\${el.content}</div>\`;
            }
            if (el.type === 'button' || el.type === 'badge') {
              return \`<div style="position:absolute;left:\${el.x}px;top:\${el.y}px;width:\${el.width}px;height:\${el.height}px;background:\${el.bg};border-radius:\${el.radius}px;display:flex;align-items:center;justify-content:center;font-family:'\${el.fontFamily}';font-size:\${el.fontSize}px;color:\${el.color};font-weight:600;">\${el.content}</div>\`;
            }
            if (el.type === 'shape') {
              const isCircle = el.shape === 'circle';
              return \`<div style="position:absolute;left:\${el.x}px;top:\${el.y}px;width:\${el.size}px;height:\${isCircle ? el.size : el.size * 0.6}px;background:\${el.bg};border-radius:\${isCircle ? '50%' : (el.shape === 'badge' ? '50px' : '6px')};opacity:\${el.opacity};"></div>\`;
            }
            if (el.type === 'image' && el.src) {
              return \`<div style="position:absolute;left:\${el.x}px;top:\${el.y}px;width:\${el.width}px;height:\${el.height}px;overflow:hidden;border-radius:8px;"><img src="\${el.src}" style="width:100%;height:100%;object-fit:cover;"></div>\`;
            }
            return '';
          }).join('');

          const visitBtn = ad.ad_link
            ? \`<button data-fx-visit="\${ad.id}" style="position:absolute;bottom:8px;left:8px;display:flex;align-items:center;gap:4px;padding:6px 12px;border-radius:20px;border:none;background:rgba(0,0,0,.8);color:#fff;font-size:13px;font-weight:700;cursor:pointer;">Visit ↗</button>\`
            : '';
          const closeBtn = \`<button data-fx-dismiss="\${ad.id}" style="position:absolute;top:8px;right:8px;width:28px;height:28px;border-radius:50%;background:rgba(0,0,0,.8);border:none;color:#fff;cursor:pointer;font-size:14px;">✕</button>\`;

          return \`<div data-fx-track="\${ad.id}" style="position:relative;width:\${w}px;max-width:320px;height:\${h}px;background:\${bg};border-radius:10px;overflow:hidden;cursor:pointer;">\${parts}\${visitBtn}\${closeBtn}</div>\`;
        }

        function adCardHtml(ad) {
  const s = adState[ad.id];
  if (!s || s.completed) return '';
  const isVideo = ad.media_type === 'video';
  const isImage = ad.media_type === 'image';
  const isCustom = ad.media_type === 'custom_design';
  const isMock = cfg.preview && String(ad.id) === 'mock-ad';
  const isFullscreen = ad.position === 'fullscreen';
  let media = '';
  if (isImage) {
    media = isFullscreen
      ? \`<img src="\${ad.media_url}" style="width:100%;flex:1;object-fit:contain;display:block;">\`
      : \`<img src="\${ad.media_url}" style="width:100%;max-height:220px;object-fit:cover;display:block;">\`;
  } else if (isVideo) {
    // muted is required here — browsers block autoplay of unmuted video
    // without a real user gesture, so without this the inline preview
    // never actually plays, never fires "ended", and never disappears.
    // Sound isn't lost for the viewer: they still get full sound once
    // they tap expand, which opens the real (unmuted) modal video.
    media = isFullscreen
      ? \`<video id="fx-video-\${ad.id}" src="\${ad.media_url}" autoplay muted playsinline style="width:100%;flex:1;object-fit:contain;display:block;"></video>\`
      : \`<video id="fx-video-\${ad.id}" src="\${ad.media_url}" autoplay muted playsinline style="width:100%;max-height:220px;object-fit:cover;display:block;"></video>\`;
  } else if (isCustom) {
    media = customDesignHtml(ad);
  }

  let footer = '';
  if (!isCustom) {
    const skipCountdown = Math.max(0, (ad.skip_after || 5) - ((ad.ad_duration || 15) - s.secondsLeft));
    footer = \`
      <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;padding:10px 14px;">
        <div style="display:flex;align-items:center;gap:6px;min-width:0;flex:1;">
          <span style="font-weight:800;font-size:13px;padding:2px 6px;border-radius:4px;background:color-mix(in srgb, var(--primary) 25%, transparent);border:1px solid var(--primary);color:var(--text);">Ad</span>
          \${isMock ? '<span class="mock-tag">Sample</span>' : ''}
          \${ad.ad_title ? \`<span style="font-size:14px;font-weight:600;color:var(--text);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">\${ad.ad_title}</span>\` : ''}
        </div>
        <div style="display:flex;align-items:center;gap:6px;flex-shrink:0;">
          \${(isImage || isVideo) ? \`<button data-fx-expand="\${ad.id}" style="display:flex;align-items:center;justify-content:center;width:32px;height:32px;border-radius:8px;border:1px solid color-mix(in srgb, var(--text) 40%, transparent);background:color-mix(in srgb, var(--text) 14%, transparent);color:var(--text);cursor:pointer;font-size:15px;">⤢</button>\` : ''}
          \${ad.ad_link ? \`<button data-fx-visit="\${ad.id}" style="display:flex;align-items:center;gap:4px;font-size:13px;padding:6px 10px;border-radius:8px;font-weight:800;border:1px solid var(--primary);background:color-mix(in srgb, var(--primary) 25%, transparent);color:var(--text);cursor:pointer;">Visit ↗</button>\` : ''}
          \${isVideo && ad.can_skip && s.skipReady ? \`<button data-fx-skip="\${ad.id}" style="display:flex;align-items:center;gap:4px;font-size:13px;padding:6px 10px;border-radius:8px;font-weight:800;border:1px solid var(--accent);background:color-mix(in srgb, var(--accent) 28%, transparent);color:var(--text);cursor:pointer;">Skip ⏭</button>\` : ''}
          \${isVideo && ad.can_skip && !s.skipReady ? \`<span style="font-size:13px;padding:6px 10px;border-radius:8px;background:color-mix(in srgb, var(--text) 14%, transparent);color:var(--text);">Skip in \${skipCountdown}s</span>\` : ''}
          \${isImage ? \`<button data-fx-dismiss="\${ad.id}" style="width:32px;height:32px;border-radius:50%;border:1px solid color-mix(in srgb, var(--text) 40%, transparent);background:color-mix(in srgb, var(--text) 14%, transparent);color:var(--text);cursor:pointer;font-size:14px;">✕</button>\` : ''}
        </div>
      </div>\`;
  }

  const banner = isVideo ? \`
    <div style="display:flex;align-items:center;gap:10px;padding:10px 14px;background:linear-gradient(90deg,color-mix(in srgb, var(--accent) 22%, var(--surface)),color-mix(in srgb, var(--secondary) 18%, var(--surface)));border-bottom:1px solid color-mix(in srgb, var(--accent) 40%, transparent);">
      <div style="width:28px;height:28px;border-radius:50%;background:color-mix(in srgb, var(--accent) 30%, transparent);display:flex;align-items:center;justify-content:center;flex-shrink:0;">🎁</div>
      <div style="flex:1;min-width:0;">
        <p style="margin:0;font-size:14px;font-weight:700;color:var(--text);">Watch this ad to unlock free internet!</p>
        <p style="margin:2px 0 0;font-size:13px;color:var(--text);">Reward: <strong>\${rewardLabelFor(ad)}</strong></p>
      </div>
      <div style="flex-shrink:0;display:flex;align-items:center;gap:4px;padding:4px 10px;border-radius:20px;background:rgba(0,0,0,.85);">
        <span style="font-size:14px;font-weight:800;color:#ffffff;">\${s.secondsLeft}s</span>
      </div>
    </div>\` : '';

  const progress = isVideo
    ? \`<div style="height:3px;background:color-mix(in srgb, var(--text) 20%, transparent);"><div style="height:100%;background:linear-gradient(90deg,var(--accent),var(--secondary));width:\${((ad.ad_duration || 15) - s.secondsLeft) / (ad.ad_duration || 15) * 100}%;transition:width 1s linear;"></div></div>\`
    : '';

  const isFull = ad.position === 'fullscreen';
  return \`
    <div class="fx-card\${isFull ? ' fullscreen' : ''}" style="position:relative;\${isFull ? 'height:100%;' : ''}">
      \${banner}
      \${media}
      \${footer}
      \${progress}
    </div>\`;
}



function renderAds() {
  const root = document.getElementById('fx-root');
  if (!root) return;
  root.innerHTML = Object.values(adState)
    .filter(s => !s.completed)
    .map(s => {
      const isFullscreen = s.ad.position === 'fullscreen';
      const wrapperStyle = isFullscreen ? 'width:100%;height:100%;' : 'width:100%;max-width:340px;margin:0 auto;';
      return `<div style="${AD_POSITIONS[s.ad.position] || AD_POSITIONS['bottom-right']}"><div style="${wrapperStyle}">${adCardHtml(s.ad)}</div></div>`;
    })
    .join('');
  bindAdEvents();
}

        function bindAdEvents() {
  document.querySelectorAll('[data-fx-visit]').forEach(el => {
    el.onclick = (e) => {
      e.stopPropagation();
      const id = el.dataset.fxVisit;
      const ad = adState[id]?.ad;
      trackAdEvent(id, 'click');
      if (ad?.ad_link && !cfg.preview) window.open(ad.ad_link, '_blank');
    };
  });


  document.querySelectorAll('[data-fx-skip]').forEach(el => {
    el.onclick = (e) => { e.stopPropagation(); completeAd(el.dataset.fxSkip, 'skipped'); };
  });
  document.querySelectorAll('[data-fx-dismiss]').forEach(el => {
    el.onclick = (e) => { e.stopPropagation(); completeAd(el.dataset.fxDismiss, 'dismissed'); };
  });
  document.querySelectorAll('[data-fx-track]').forEach(el => {
    el.onclick = () => trackAdEvent(el.dataset.fxTrack, 'click');
  });



  Object.values(adState).forEach(s => {
    if (s.completed || s.ad.media_type !== 'video') return;
    const el = document.getElementById('fx-video-' + s.ad.id);
    if (el) {
      el.onended = () => {
        if (expandedAdId === s.ad.id) return; // modal owns completion in that case
        completeAd(s.ad.id, 'dismissed');
      };
    }
  });


  document.querySelectorAll('[data-fx-expand]').forEach(el => {
    el.onclick = (e) => {
      e.stopPropagation();
      const id = el.dataset.fxExpand;
      const s = adState[id];
      if (!s || s.completed) return;
      trackAdEvent(id, 'engaged_view');   // deliberate action — counts as engagement
      expandedAdId = id;
      renderExpandedAd();
      // Real watch-timer starts here — the first time they actually open
      // the video, not when the ad merely appeared on the page.
      if (s.ad.media_type === 'video') startAdTimers(s.ad);
    };
  });





      }

        function completeAd(adId, reason) {
  const s = adState[adId];
  if (!s || s.completed) return;
  clearInterval(adTimers[adId]);
  clearTimeout(adSkipTimers[adId]);
  s.completed = true;

  const isVideo = s.ad.media_type === 'video';
  if (isVideo) trackAdEvent(adId, reason === 'skipped' ? 'video_skipped' : 'video_completed');
  else if (s.ad.media_type === 'image') trackAdEvent(adId, 'dismissed');

  if (isVideo && s.started) grantAdReward(s.ad);


  if (expandedAdId === adId) {
    expandedAdId = null;
    renderExpandedAd();
  }

  renderAds();
}


function startAdTimers(ad) {
  const s = adState[ad.id];
  if (!s || s.completed) return;
  if (ad.media_type !== 'video') return;
  if (adTimers[ad.id]) return; // already running — expand was clicked again, don't restart it

  s.started = true; // used by the footer to only show skip UI once the timer is real

  if (ad.can_skip && !s.skipReady) {
    adSkipTimers[ad.id] = setTimeout(() => {
      s.skipReady = true;
      trackAdEvent(ad.id, 'engaged_view');
      renderAds();
      renderExpandedAd();
    }, (ad.skip_after || 5) * 1000);
  }

  adTimers[ad.id] = setInterval(() => {
    if (s.secondsLeft <= 1) {
      clearInterval(adTimers[ad.id]);
      delete adTimers[ad.id];
      s.secondsLeft = 0;
      completeAd(ad.id, 'completed');
      return;
    }
    s.secondsLeft -= 1;
    renderAds();
    renderExpandedAd(); // keeps the modal's countdown/skip button live too
  }, 1000);
}

        // Shown when an extension hides or removes the offer card. Uses inline
        // styles and a neutral id so filter lists can't target it.
        function showBlockedNotice() {
          if (document.getElementById('fx-notice')) return;
          const n = document.createElement('div');
          n.id = 'fx-notice';
          n.setAttribute('style',
            'position:fixed;left:12px;right:12px;bottom:12px;z-index:99998;padding:12px 14px;border-radius:14px;' +
            'background:#111827;color:#ffffff;border:1px solid #f59e0b;font:600 14px/1.4 sans-serif;' +
            'display:flex;gap:10px;align-items:flex-start;box-shadow:0 10px 30px rgba(0,0,0,.5);');
          n.innerHTML =
            '<span style="font-size:18px;">⚠️</span>' +
            '<span style="flex:1;">An extension or ad blocker on this device is hiding part of this page. ' +
            'Please turn it off for this site to see all content.</span>' +
            '<button id="fx-notice-close" style="background:transparent;border:none;color:#ffffff;font-size:18px;cursor:pointer;">✕</button>';
          document.body.appendChild(n);
          const c = document.getElementById('fx-notice-close');
          if (c) c.onclick = () => n.remove();
        }

        // After the card renders, check it is actually visible. Blockers either
        // inject display:none or remove the node entirely.
        function checkHidden() {
          setTimeout(() => {
            const expected = Object.values(adState).some(s => !s.completed);
            if (!expected) return;
            const el = document.querySelector('.fx-card');
            const hidden = !el ||
              getComputedStyle(el).display === 'none' ||
              el.getBoundingClientRect().height === 0;
            if (hidden) {
              console.warn('[content] offer card hidden or removed, likely blocked by an extension');
              showBlockedNotice();
            }
          }, 1500);
        }

        async function loadAds() {
          try {
            const res = await fetchWithFallback('/api/allow_get_highlights', '/api/allow_get_ads', { headers });
            let list = [];
            if (res.ok) {
              const raw = await res.json();
              list = Array.isArray(raw) ? raw : [raw];
            }
            let eligible = list.filter(ad => ad.ad_enabled && (ad.ad_link || ad.media_url || ad.media_type === 'custom_design'));

            if (!eligible.length && cfg.preview) eligible = [MOCK_AD];
            if (!eligible.length) return;

            const byPosition = {};
            eligible.forEach(ad => {
              const pos = ad.position || 'bottom-right';
              (byPosition[pos] = byPosition[pos] || []).push(ad);
            });
            const chosen = Object.values(byPosition).map(group => {
              if (group.length === 1) return group[0];
              const key = 'ad_rotation_' + (group[0].position || 'bottom-right');
              const last = parseInt(localStorage.getItem(key) || '0', 10);
              const next = (last + 1) % group.length;
              if (!cfg.preview) localStorage.setItem(key, String(next));
              return group[next];
            });

            chosen.forEach(ad => {
              adState[ad.id] = {
                ad,
                secondsLeft: ad.media_type === 'video' ? (ad.ad_duration || 15) : 0,
                skipReady: false,
                completed: false,
                viewTracked: false,
              };
            });

            renderAds();
            checkHidden();

            Object.values(adState).forEach(s => {
              if (!s.viewTracked) { trackAdEvent(s.ad.id, 'Ad View'); s.viewTracked = true; }
              // Video ads: the timer only starts once the viewer taps expand.
              if (s.ad.media_type !== 'video') startAdTimers(s.ad);
            });
          } catch (e) {
            console.error('[ads] loadAds failed:', e);
            // A thrown TypeError here while packages loaded fine usually means
            // the request itself was blocked by an extension.
            if (e instanceof TypeError && state.packagesLoaded && state.packages.length && !cfg.preview) {
              showBlockedNotice();
            }
            if (cfg.preview) {
              try {
                adState[MOCK_AD.id] = { ad: MOCK_AD, secondsLeft: 0, skipReady: false, completed: false, viewTracked: true };
                renderAds();
                checkHidden();
              } catch (e2) { console.error('[ads] mock render failed:', e2); }
            }
          }
        }

        document.addEventListener('keydown', (e) => {
          if (e.key !== 'Escape') return;
          if (expandedAdId) { collapseExpandedAd(); return; }
          if (state.payStep === 'pay' && !queryModal.status) closePayModal();
        });

        if (cfg.features.show_ads !== false) loadAds();
                loadBroadcast();
        if (!cfg.broadcast_override) setInterval(loadBroadcast, 60000);
        loadPromotions();
        loadPackages();
        if (cfg.features.show_tv_plans === true) loadTvPlans();
        loadLoyalty(state.loyaltyPhone)

        render();
        tryAutoLogin();
        tryQrVoucherLogin();
      })();
    JS
  end
end