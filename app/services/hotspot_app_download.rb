# app/services/hotspot_app_download.rb
require 'cgi'

# Owitech Konnect download card for the hotspot page. Mixed into HotspotPageBuilder.
module HotspotAppDownload
  private

  def app_download_html
    return "" if features["show_app_download"] == false

    url  = CGI.escapeHTML(absolute_url(@design.dig("app", "apk_url").presence || "/downloads/owitech-konnect.apk"))
    name = CGI.escapeHTML((header["network_name"].presence || @settings&.hotspot_name || "this WiFi").to_s)

    <<~HTML
      <div class="panel">
        <section class="section-card ok-app" id="ok-app" data-preview="#{@preview ? 1 : 0}">
          <div class="section-heading">📲 Get the Owitech Konnect app</div>
          <div class="section-sub">For customers of #{name}.</div>

          <div data-os="android">
            <a class="btn ok-btn" href="#{url}" download="owitech-konnect.apk">Download for Android</a>
            <ol class="ok-steps">
              <li>If nothing downloads, open <b>Chrome</b> and go to <span class="ok-link">#{url}</span></li>
              <li>Tap <b>Download anyway</b> if Chrome asks, then <b>Open</b>.</li>
              <li>If blocked, tap <b>Settings</b>, turn on <b>Allow from this source</b>, then go back.</li>
              <li>Tap <b>Install</b>, then <b>Open</b>.</li>
            </ol>
          </div>

          <div data-os="ios" hidden>
            <p>The app is not available for iPhone or iPad yet. You can keep using this page.</p>
          </div>

          <div data-os="other" hidden>
            <p>The app is for Android phones. Open this link on your phone: <span class="ok-link">#{url}</span></p>
          </div>
        </section>
      </div>
    HTML
  end

  def app_download_css
    <<~'CSS'
      .ok-app .ok-btn { display: block; text-align: center; text-decoration: none; }
      .ok-steps { padding-left: 20px; margin-top: 12px; font-size: 14px; }
      .ok-steps li { margin-bottom: 6px; }
      .ok-link { display: block; font-weight: 800; word-break: break-all; user-select: all; }
    CSS
  end

  def app_download_js
    <<~'JS'
      (function () {
        var box = document.getElementById('ok-app');
        if (!box) return;
        var ua = navigator.userAgent;
        var os = /android/i.test(ua) ? 'android'
          : (/iphone|ipad|ipod/i.test(ua) || (/Macintosh/.test(ua) && navigator.maxTouchPoints > 1)) ? 'ios'
          : 'other';
        if (box.dataset.preview === '1') os = 'android';
        box.querySelectorAll('[data-os]').forEach(function (el) { el.hidden = el.dataset.os !== os; });
      })();
    JS
  end
end