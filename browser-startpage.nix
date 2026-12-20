{
  config,
  lib,
  pkgs,
  ...
}:
let
  configDir = config.xdg.configHome;
  startpageDir = "${configDir}/browser-startpage";
  port = 8080;

  # Set this to a static 100.x.y.z Tailscale IP if you want it hardcoded,
  # or leave null to resolve `tailscale ip -4` dynamically on service start.
  tailscaleIp = null;

  startpageRunner = pkgs.writeShellScript "startpage-serve" ''
    set -euo pipefail
    ip="${if tailscaleIp != null then tailscaleIp else ""}"
    if [ -z "$ip" ]; then
      ip="$(${pkgs.tailscale}/bin/tailscale ip -4 2>/dev/null | head -n1 || true)"
    fi
    if [ -z "$ip" ]; then
      echo "Tailscale IPv4 unavailable; falling back to 127.0.0.1" >&2
      ip="127.0.0.1"
    fi
    exec ${pkgs.python3}/bin/python3 -m http.server ${toString port} --bind "$ip" --directory "${startpageDir}"
  '';
in
{
  xdg.configFile = {
    "browser-startpage/manifest.json".text = ''
      {
        "manifest_version": 2,
        "name": "Startpage",
        "version": "1.0",
        "browser_specific_settings": {
          "gecko": {
            "id": "startpage@local",
            "strict_min_version": "109.0"
          }
        },
        "chrome_url_overrides": {
          "newtab": "startpage.html"
        }
      }
    '';

    "browser-startpage/script.js".text = ''
      const VERSION = 2;

      const DEFAULT_CATS = [
        {id:'media',name:'media',links:[{name:'youtube',url:'https://youtube.com'},{name:'twitch',url:'https://twitch.tv'},{name:'wallhaven',url:'https://wallhaven.cc'},{name:'nyaa',url:'https://nyaa.si'},{name:'anilist',url:'https://anilist.co'}]},
        {id:'self-hosted',name:'self-hosted',links:[{name:'jellyfin',url:'http://localhost:8096/web/#/home'},{name:'proton mail',url:'https://mail.proton.me'},{name:'proton drive',url:'https://drive.proton.me'},{name:'tailscale',url:'https://login.tailscale.com/admin/machines'},{name:'overframe',url:'https://overframe.gg'}]},
        {id:'dev',name:'dev',links:[{name:'github',url:'https://github.com'},{name:'nixpkgs search',url:'https://search.nixos.org/packages'},{name:'protondb',url:'https://protondb.com'},{name:'grok',url:'https://grok.com'},{name:'claude',url:'https://claude.ai'}]},
        {id:'socials',name:'socials',links:[{name:'reddit',url:'https://reddit.com'},{name:'outlook',url:'https://outlook.com'},{name:'amazon',url:'https://amazon.co.uk'},{name:'ankergames',url:'https://ankergames.com'},{name:'myuwe',url:'https://myuwe.uwe.ac.uk'}]},
        {id:'tools',name:'tools',links:[{name:'removebg',url:'https://remove.bg'},{name:'image resizer',url:'https://imageresizer.com'},{name:'wordle',url:'https://www.nytimes.com/games/wordle/index.html'},{name:'warframe market',url:'https://warframe.market'},{name:'nikke.gg',url:'https://nikke.gg'}]},
      ];

      const DEFAULTS = {
        wallpaperUrl:''', wallpaperOpacity:18, wallpaperFit:'cover',
        accentColor:'#333333', clockColor:'#e8e8e0', linkColor:'#888888', cardBg:'#252525',
        clockSize:54, fontSize:12, titleSize:12, cardWidth:155, cardPadding:10, linkSpacing:2,
        showGreeting:'1', showDate:'1', vOffset:20,
        showWeather:'1', showServer:'1', serverLabel:'Server',
        engine:'https://duckduckgo.com/?q=', customEngine:''', searchTarget:'_blank', linkTarget:'_blank',
        weatherLoc:'Farnham, UK', lat:'51.2146', lng:'-0.7983', units:'celsius',
        categories: DEFAULT_CATS,
        clockFormat:'24', dateFormat:'full', searchBangs:'1', version:VERSION,
      };

      const BANGS = {
        '!g':  'https://google.com/search?q=',
        '!d':  'https://duckduckgo.com/?q=',
        '!y':  'https://youtube.com/results?search_query=',
        '!w':  'https://en.wikipedia.org/wiki/Special:Search?search=',
        '!gh': 'https://github.com/search?q=',
        '!r':  'https://reddit.com/search/?q=',
        '!a':  'https://amazon.co.uk/s?k=',
        '!n':  'https://nyaa.si/?f=0&c=0_0&q=',
        '!m':  'https://search.brave.com/search?q=',
      };

      const ACCENT_PRESETS = ['#333333','#444444','#c8b89a','#7a9e7e','#7e9ec8','#c87e7e','#b07ec8','#c8c87e','#7ec8c8','#c87eb0'];
      const CLOCK_PRESETS  = ['#e8e8e0','#ffffff','#c8b89a','#a8c8a8','#a8b8e8','#e8a8a8','#c8a8e8','#e8e8a8','#a8e8e8','#888888'];
      const LINK_PRESETS   = ['#888888','#aaaaaa','#c8b89a','#7a9e7e','#7e9ec8','#c87e7e','#b07ec8','#c8c87e','#7ec8c8','#666666'];

      const clone = o => JSON.parse(JSON.stringify(o));

      function loadS() {
        try {
          const r = localStorage.getItem('sp4');
          if (!r) return clone(DEFAULTS);
          const parsed = JSON.parse(r);
          if (!parsed.version || parsed.version < VERSION) {
            parsed.version = VERSION;
          }
          return Object.assign(clone(DEFAULTS), parsed);
        } catch {
          return clone(DEFAULTS);
        }
      }

      function saveS() {
        S.version = VERSION;
        localStorage.setItem('sp4', JSON.stringify(S));
      }

      let S = loadS();

      const pad = n => String(n).padStart(2, '0');
      const esc = s => String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;');

      function safeUrl(url) {
        if (!url) return '#';
        const u = url.trim();
        if (/^javascript:/i.test(u)) return '#';
        if (/^https?:\/\/|^file:\/\/|^localhost(\/|$)/i.test(u)) return u;
        return 'https://' + u;
      }

      function hasChanges() {
        return JSON.stringify(snap) !== JSON.stringify(S);
      }

      function tick() {
        const now = new Date();
        const h24 = now.getHours();
        const m = now.getMinutes();
        const s = now.getSeconds();

        const clk = document.getElementById('clock');
        if (S.clockFormat === '12') {
          const h12 = h24 % 12 || 12;
          const ampm = h24 >= 12 ? 'PM' : 'AM';
          clk.textContent = `''${pad(h12)}:''${pad(m)}:''${pad(s)} ''${ampm}`;
        } else {
          clk.textContent = `''${pad(h24)}:''${pad(m)}:''${pad(s)}`;
        }

        const greet = document.getElementById('greeting');
        greet.textContent = h24 < 5 ? 'Good night...' : h24 < 12 ? 'Good morning...' : h24 < 17 ? 'Good afternoon...' : h24 < 21 ? 'Good evening...' : 'Good night...';
        greet.style.display = S.showGreeting === '0' ? 'none' : ''';

        const dl = document.getElementById('dateline');
        const daysFull = ['Sunday','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday'];
        const daysShort = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
        const monthsFull = ['January','February','March','April','May','June','July','August','September','October','November','December'];
        const monthsShort = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

        const fmt = S.dateFormat || 'full';
        if (fmt === 'iso') {
          dl.textContent = `''${now.getFullYear()}-''${pad(now.getMonth()+1)}-''${pad(now.getDate())}`;
        } else if (fmt === 'short') {
          dl.textContent = `''${daysShort[now.getDay()]}, ''${pad(now.getDate())} ''${monthsShort[now.getMonth()]} ''${now.getFullYear()}`;
        } else {
          dl.textContent = `''${daysFull[now.getDay()]}, ''${monthsFull[now.getMonth()]} ''${now.getDate()}, ''${now.getFullYear()}`;
        }
        dl.style.display = S.showDate === '0' ? 'none' : ''';
      }
      tick(); setInterval(tick, 1000);

      const searchEl = document.getElementById('searchbox');
      searchEl.addEventListener('keydown', e => {
        if (e.key === 'Enter' && searchEl.value.trim()) {
          const raw = searchEl.value.trim();
          if (S.searchBangs !== '0') {
            const bangMatch = raw.match(/^(!\w+)(?:\s+|$)/);
            if (bangMatch && BANGS[bangMatch[1]]) {
              const query = raw.slice(bangMatch[0].length);
              window.open(BANGS[bangMatch[1]] + encodeURIComponent(query), S.searchTarget || '_blank');
              searchEl.value = ''';
              return;
            }
          }
          const isUrl = /^(https?:\/\/)/i.test(raw)
            || (/^[a-zA-Z0-9-]+(\.[a-zA-Z]{2,})(\/|$)/.test(raw) && !raw.includes(' '));
          if (isUrl) {
            const url = /^https?:\/\//i.test(raw) ? raw : 'https://' + raw;
            window.open(url, S.searchTarget || '_blank');
          } else {
            const base = S.engine === 'custom' ? S.customEngine : S.engine;
            window.open(base + encodeURIComponent(raw), S.searchTarget || '_blank');
          }
          searchEl.value = ''';
        }
        if (e.key === 'Escape') {
          if (searchEl.value) { searchEl.value = '''; }
          else { closeSettings(true); closeHelp(); }
        }
      });

      document.addEventListener('keydown', e => {
        if (document.getElementById('settings-overlay').classList.contains('open')) {
          if (e.key === 'Escape') { e.preventDefault(); closeSettings(true); }
          return;
        }
        if (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA') return;
        if (e.key === 's') { openSettings(); return; }
        if (e.key === '?') { openHelp(); return; }
        if (e.key === '/') { e.preventDefault(); searchEl.focus(); return; }
        if (!e.metaKey && !e.ctrlKey && !e.altKey && e.key.length === 1) searchEl.focus();
      });

      function openHelp() { document.getElementById('help-overlay').classList.add('open'); }
      function closeHelp() { document.getElementById('help-overlay').classList.remove('open'); }
      document.getElementById('help-overlay').addEventListener('click', closeHelp);

      function renderLinks() {
        const grid = document.getElementById('links-grid');
        grid.innerHTML = ''';
        const w = (S.cardWidth || 155) + 'px';
        const p = (S.cardPadding || 10) + 'px';
        const fs = (S.fontSize || 12) + 'px';
        const ts = (S.titleSize || 12) + 'px';
        const ls = (S.linkSpacing || 2) + 'px';

        S.categories.forEach((cat, ci) => {
          const card = document.createElement('div');
          card.className = 'cat-card';
          card.style.cssText = `width:''${w};padding:''${p};background:''${S.cardBg||'#252525'};animation-delay:''${ci*0.05}s;`;
          let html = `<div class="cat-title" style="font-size:''${ts};">''${esc(cat.name)}</div>`;
          (cat.links || []).forEach(l => {
            html += `<a href="''${esc(safeUrl(l.url))}" target="''${esc(S.linkTarget||'_blank')}" title="''${esc(l.url)}" style="font-size:''${fs};padding-top:''${ls};padding-bottom:''${ls};color:''${S.linkColor||'#888888'};">''${esc(l.name)}</a>`;
          });
          card.innerHTML = html;
          grid.appendChild(card);
        });
      }

      function applyAppearance() {
        const wp = document.getElementById('wallpaper');
        if (S.wallpaperUrl) {
          wp.style.backgroundImage = `url("''${S.wallpaperUrl}")`;
          wp.style.opacity = (S.wallpaperOpacity || 18) / 100;
          const fit = S.wallpaperFit || 'cover';
          wp.style.backgroundSize = fit === 'center' ? 'auto' : fit;
          wp.style.backgroundPosition = 'center';
        } else {
          wp.style.backgroundImage = ''';
          wp.style.opacity = 0;
        }

        document.documentElement.style.setProperty('--accent', S.accentColor || '#333');
        document.documentElement.style.setProperty('--text-bright', S.clockColor || '#e8e8e0');

        const clk = document.getElementById('clock');
        clk.style.fontSize = (S.clockSize || 54) + 'px';
        clk.style.color = S.clockColor || '#e8e8e0';
        document.getElementById('greeting').style.color = S.clockColor || '#e8e8e0';

        updateVOffset();

        document.getElementById('weather-wrap').style.display = S.showWeather === '0' ? 'none' : ''';
        const sw = document.getElementById('server-widget-wrap');
        sw.innerHTML = S.showServer === '0' ? ''' : `<div class="server-widget"><div class="srv-head"><span class="dot"></span>''${esc(S.serverLabel||'Server')}</div><div class="srv-stats">LOAD — · RAM —</div></div>`;
      }

      function updateVOffset() {
        document.getElementById('main-spacer').style.height = ((S.vOffset || 20) / 100 * window.innerHeight) + 'px';
      }
      window.addEventListener('resize', updateVOffset);

      let weatherTimer;
      let lastWeatherTime = null;

      async function fetchWeather(ov = {}) {
        clearTimeout(weatherTimer);
        const lat = parseFloat(ov.lat || S.lat) || 51.2146;
        const lng = parseFloat(ov.lng || S.lng) || -0.7983;
        const unit = (ov.units || S.units) === 'fahrenheit' ? 'fahrenheit' : 'celsius';
        const loc = ov.loc || S.weatherLoc || 'Farnham, UK';

        try {
          const r = await fetch(`https://api.open-meteo.com/v1/forecast?latitude=''${lat}&longitude=''${lng}&current_weather=true&temperature_unit=''${unit}`);
          if (!r.ok) throw new Error('weather fetch failed');
          const d = await r.json();
          const temp = Math.round(d.current_weather.temperature);
          const sym = unit === 'fahrenheit' ? '°F' : '°C';
          const wmap = {0:'Clear Sky',1:'Mainly Clear',2:'Partly Cloudy',3:'Overcast',45:'Foggy',48:'Icy Fog',51:'Light Drizzle',53:'Drizzle',55:'Heavy Drizzle',61:'Light Rain',63:'Rain',65:'Heavy Rain',71:'Light Snow',73:'Snow',75:'Heavy Snow',77:'Snow Grains',80:'Showers',81:'Showers',82:'Heavy Showers',95:'Thunderstorm',96:'Thunderstorm',99:'Thunderstorm'};

          document.getElementById('w-temp').textContent = temp + sym;
          document.getElementById('w-desc').textContent = wmap[d.current_weather.weathercode] || 'Unknown';
          document.getElementById('w-loc').textContent = loc;
          lastWeatherTime = new Date();
          updateWeatherTimestamp();
        } catch {
          const el = document.getElementById('w-desc');
          if (el) el.textContent = 'unavailable';
        }
        weatherTimer = setTimeout(fetchWeather, 10 * 60 * 1000);
      }

      function updateWeatherTimestamp() {
        const el = document.getElementById('w-updated');
        if (!el || !lastWeatherTime) return;
        const mins = Math.floor((Date.now() - lastWeatherTime.getTime()) / 60000);
        el.textContent = mins < 1 ? 'just now' : mins + ' min ago';
      }

      setInterval(updateWeatherTimestamp, 60000);

      function renderWeatherWidget() {
        const wrap = document.getElementById('weather-wrap');
        if (S.showWeather === '0') { wrap.innerHTML = '''; return; }
        wrap.innerHTML = `<div class="weather-widget"><div class="temp" id="w-temp">— °C</div><div class="desc" id="w-desc">loading...</div><div class="loc" id="w-loc">''${esc(S.weatherLoc||'Farnham, UK')}</div><div class="updated" id="w-updated"></div></div>`;
      }

      let snap = null;
      const overlay = document.getElementById('settings-overlay');
      const panel = document.getElementById('settings-panel');

      function openSettings() {
        snap = clone(S);
        populateSettings();
        overlay.classList.add('open');
        setTimeout(() => {
          const first = panel.querySelector('input, select, button');
          if (first) first.focus();
        }, 50);
      }

      function closeSettings(revert) {
        if (revert && snap && hasChanges()) {
          if (!confirm('You have unsaved changes. Discard them?')) return;
          S = snap;
          applyAppearance();
          renderLinks();
          renderWeatherWidget();
        }
        overlay.classList.remove('open');
        searchEl.focus();
      }

      document.getElementById('cfg-btn').onclick = openSettings;
      document.getElementById('sp-close').onclick = () => closeSettings(true);
      document.getElementById('cancel-btn').onclick = () => closeSettings(true);
      overlay.onclick = e => { if (e.target === overlay) closeSettings(true); };

      overlay.addEventListener('keydown', e => {
        if (e.key !== 'Tab') return;
        const focusables = Array.from(panel.querySelectorAll('input, select, textarea, button'));
        if (focusables.length === 0) return;
        const first = focusables[0];
        const last = focusables[focusables.length - 1];
        if (e.shiftKey && document.activeElement === first) {
          e.preventDefault();
          last.focus();
        } else if (!e.shiftKey && document.activeElement === last) {
          e.preventDefault();
          first.focus();
        }
      });

      const set = (id, val) => { const el = document.getElementById(id); if (el) el.value = val; };
      const get = id => { const el = document.getElementById(id); return el ? el.value : '''; };

      function makeSwatches(containerId, presets, colorInputId, cssVarOrFn) {
        const wrap = document.getElementById(containerId);
        if (!wrap) return;
        wrap.innerHTML = ''';
        presets.forEach(color => {
          const s = document.createElement('div');
          s.className = 'swatch';
          s.style.background = color;
          s.title = color;
          s.onclick = () => {
            document.getElementById(colorInputId).value = color;
            wrap.querySelectorAll('.swatch').forEach(x => x.classList.remove('active'));
            s.classList.add('active');
            if (typeof cssVarOrFn === 'function') cssVarOrFn(color);
            else document.documentElement.style.setProperty(cssVarOrFn, color);
          };
          wrap.appendChild(s);
        });
      }

      function updateWpPreview() {
        const url = get('s-wallpaper-url');
        const p = document.getElementById('wp-preview');
        if (url) { p.style.backgroundImage = `url("''${url}")`; p.textContent = '''; }
        else { p.style.backgroundImage = '''; p.textContent = 'no wallpaper set'; }
      }

      function populateSettings() {
        set('s-wallpaper-url', S.wallpaperUrl || ''');
        document.getElementById('s-wp-opacity').value = S.wallpaperOpacity || 18;
        document.getElementById('s-wp-opacity-val').textContent = (S.wallpaperOpacity || 18) + '%';
        set('s-wp-fit', S.wallpaperFit || 'cover');

        document.getElementById('s-accent').value = S.accentColor || '#333333';
        document.getElementById('s-clock-color').value = S.clockColor || '#e8e8e0';
        document.getElementById('s-link-color').value = S.linkColor || '#888888';
        document.getElementById('s-card-bg').value = S.cardBg || '#252525';

        document.getElementById('s-clock-size').value = S.clockSize || 54;
        document.getElementById('s-clock-size-val').textContent = (S.clockSize || 54) + 'px';
        document.getElementById('s-font-size').value = S.fontSize || 12;
        document.getElementById('s-font-size-val').textContent = (S.fontSize || 12) + 'px';
        document.getElementById('s-title-size').value = S.titleSize || 12;
        document.getElementById('s-title-size-val').textContent = (S.titleSize || 12) + 'px';
        document.getElementById('s-card-width').value = S.cardWidth || 155;
        document.getElementById('s-card-width-val').textContent = (S.cardWidth || 155) + 'px';
        document.getElementById('s-card-padding').value = S.cardPadding || 10;
        document.getElementById('s-card-padding-val').textContent = (S.cardPadding || 10) + 'px';
        document.getElementById('s-link-spacing').value = S.linkSpacing || 2;
        document.getElementById('s-link-spacing-val').textContent = (S.linkSpacing || 2) + 'px';

        set('s-show-greeting', S.showGreeting || '1');
        set('s-show-date', S.showDate || '1');
        set('s-clock-format', S.clockFormat || '24');
        set('s-date-format', S.dateFormat || 'full');

        document.getElementById('s-v-offset').value = S.vOffset || 20;
        document.getElementById('s-v-offset-val').textContent = (S.vOffset || 20) + '%';

        set('s-show-weather', S.showWeather || '1');
        set('s-show-server', S.showServer || '1');
        set('s-server-label', S.serverLabel || 'Server');

        const eng = S.engine === 'custom' ? 'custom' : (S.engine || 'https://duckduckgo.com/?q=');
        set('s-engine', eng);
        set('s-custom-engine', S.customEngine || ''');
        document.getElementById('s-custom-engine-row').style.display = eng === 'custom' ? 'flex' : 'none';
        set('s-search-bangs', S.searchBangs || '1');

        set('s-target', S.searchTarget || '_blank');
        set('s-link-target', S.linkTarget || '_blank');

        set('s-weather-loc', S.weatherLoc || 'Farnham, UK');
        set('s-lat', S.lat || '51.2146');
        set('s-lng', S.lng || '-0.7983');
        set('s-units', S.units || 'celsius');

        document.getElementById('export-area').value = JSON.stringify(S, null, 2);

        updateWpPreview();
        makeSwatches('accent-swatches', ACCENT_PRESETS, 's-accent', '--accent');
        makeSwatches('clock-swatches', CLOCK_PRESETS, 's-clock-color', c => {
          document.documentElement.style.setProperty('--text-bright', c);
          document.getElementById('clock').style.color = c;
          document.getElementById('greeting').style.color = c;
        });
        makeSwatches('link-swatches', LINK_PRESETS, 's-link-color', c => {
          document.querySelectorAll('.cat-card a').forEach(a => a.style.color = c);
        });
        renderCatList();
      }

      document.getElementById('s-wp-opacity').oninput = function() {
        document.getElementById('s-wp-opacity-val').textContent = this.value + '%';
      };
      document.getElementById('s-clock-size').oninput = function() {
        document.getElementById('s-clock-size-val').textContent = this.value + 'px';
        document.getElementById('clock').style.fontSize = this.value + 'px';
      };
      document.getElementById('s-font-size').oninput = function() {
        document.getElementById('s-font-size-val').textContent = this.value + 'px';
        document.querySelectorAll('.cat-card a').forEach(a => a.style.fontSize = this.value + 'px');
      };
      document.getElementById('s-title-size').oninput = function() {
        document.getElementById('s-title-size-val').textContent = this.value + 'px';
        document.querySelectorAll('.cat-title').forEach(t => t.style.fontSize = this.value + 'px');
      };
      document.getElementById('s-card-width').oninput = function() {
        document.getElementById('s-card-width-val').textContent = this.value + 'px';
        document.querySelectorAll('.cat-card').forEach(c => c.style.width = this.value + 'px');
      };
      document.getElementById('s-card-padding').oninput = function() {
        document.getElementById('s-card-padding-val').textContent = this.value + 'px';
        document.querySelectorAll('.cat-card').forEach(c => c.style.padding = this.value + 'px');
      };
      document.getElementById('s-link-spacing').oninput = function() {
        document.getElementById('s-link-spacing-val').textContent = this.value + 'px';
        document.querySelectorAll('.cat-card a').forEach(a => { a.style.paddingTop = this.value + 'px'; a.style.paddingBottom = this.value + 'px'; });
      };
      document.getElementById('s-v-offset').oninput = function() {
        document.getElementById('s-v-offset-val').textContent = this.value + '%';
        document.getElementById('main-spacer').style.height = (this.value / 100 * window.innerHeight) + 'px';
      };
      document.getElementById('s-wallpaper-url').oninput = updateWpPreview;
      document.getElementById('s-accent').oninput = function() { document.documentElement.style.setProperty('--accent', this.value); };
      document.getElementById('s-clock-color').oninput = function() {
        document.documentElement.style.setProperty('--text-bright', this.value);
        document.getElementById('clock').style.color = this.value;
        document.getElementById('greeting').style.color = this.value;
      };
      document.getElementById('s-link-color').oninput = function() { document.querySelectorAll('.cat-card a').forEach(a => a.style.color = this.value); };
      document.getElementById('s-card-bg').oninput = function() { document.querySelectorAll('.cat-card').forEach(c => c.style.background = this.value); };
      document.getElementById('s-engine').onchange = function() { document.getElementById('s-custom-engine-row').style.display = this.value === 'custom' ? 'flex' : 'none'; };
      document.getElementById('s-show-greeting').onchange = function() { document.getElementById('greeting').style.display = this.value === '0' ? 'none' : '''; };
      document.getElementById('s-show-date').onchange = function() { document.getElementById('dateline').style.display = this.value === '0' ? 'none' : '''; };
      document.getElementById('s-show-weather').onchange = function() { document.getElementById('weather-wrap').style.display = this.value === '0' ? 'none' : '''; };

      function removeLink(ci, li) { S.categories[ci].links.splice(li, 1); renderCatList(); renderLinks(); }
      function removeCat(ci) { if (confirm('Delete "' + S.categories[ci].name + '"?')) { S.categories.splice(ci, 1); renderCatList(); renderLinks(); } }
      function moveCat(ci, dir) { const ni = ci + dir; if (ni < 0 || ni >= S.categories.length) return; [S.categories[ci], S.categories[ni]] = [S.categories[ni], S.categories[ci]]; renderCatList(); renderLinks(); }

      function moveLink(ci, li, dir) {
        const ni = li + dir;
        const links = S.categories[ci].links;
        if (ni < 0 || ni >= links.length) return;
        [links[li], links[ni]] = [links[ni], links[li]];
        renderCatList();
        renderLinks();
      }

      function startEditLink(ci, li) {
        const cat = S.categories[ci];
        const link = cat.links[li];
        const row = document.getElementById(`link-row-''${ci}-''${li}`);
        if (!row) return;
        row.innerHTML = ''';
        row.className = 'add-link-row';

        const nameIn = document.createElement('input');
        nameIn.className = 'sp-input'; nameIn.value = link.name; nameIn.style.flex = '1';
        const urlIn = document.createElement('input');
        urlIn.className = 'sp-input'; urlIn.value = link.url; urlIn.style.flex = '2';
        const saveBtn = document.createElement('button');
        saveBtn.className = 'sp-btn primary'; saveBtn.textContent = '✓';
        const cancelBtn = document.createElement('button');
        cancelBtn.className = 'sp-btn'; cancelBtn.textContent = '✕';

        const save = () => {
          const n = nameIn.value.trim();
          let u = urlIn.value.trim();
          if (!n || !u) return;
          if (!/^https?:\/\/|^file:\/\/|^localhost/i.test(u)) u = 'https://' + u;
          cat.links[li] = { name: n, url: u };
          renderCatList(); renderLinks();
        };

        saveBtn.onclick = save;
        cancelBtn.onclick = () => renderCatList();
        urlIn.addEventListener('keydown', e => { if (e.key === 'Enter') save(); if (e.key === 'Escape') renderCatList(); });
        nameIn.addEventListener('keydown', e => { if (e.key === 'Enter') urlIn.focus(); });

        row.append(nameIn, urlIn, saveBtn, cancelBtn);
        nameIn.focus();
      }

      function addLink(ci) {
        const name = document.getElementById('ln-' + ci).value.trim();
        let url = document.getElementById('lu-' + ci).value.trim();
        if (!name || !url) return;
        if (!/^https?:\/\/|^file:\/\/|^localhost/i.test(url)) url = 'https://' + url;
        S.categories[ci].links.push({ name, url });
        renderCatList();
        renderLinks();
      }

      function renderCatList() {
        const list = document.getElementById('s-cat-list');
        list.innerHTML = ''';
        S.categories.forEach((cat, ci) => {
          const item = document.createElement('div');
          item.className = 'cat-item';

          const header = document.createElement('div');
          header.className = 'cat-item-header';
          const nameSpan = document.createElement('span');
          nameSpan.className = 'cat-item-name';
          nameSpan.textContent = cat.name;
          const actions = document.createElement('div');
          actions.className = 'cat-item-actions';
          actions.addEventListener('click', e => e.stopPropagation());

          const btnUp = document.createElement('button'); btnUp.className = 'sp-btn'; btnUp.textContent = '↑'; btnUp.style.cssText = 'padding:2px 6px;font-size:11px;';
          btnUp.onclick = () => moveCat(ci, -1);
          const btnDn = document.createElement('button'); btnDn.className = 'sp-btn'; btnDn.textContent = '↓'; btnDn.style.cssText = 'padding:2px 6px;font-size:11px;';
          btnDn.onclick = () => moveCat(ci, 1);
          const btnDel = document.createElement('button'); btnDel.className = 'sp-btn danger'; btnDel.textContent = '✕'; btnDel.style.cssText = 'padding:2px 6px;font-size:11px;';
          btnDel.onclick = () => removeCat(ci);
          actions.append(btnUp, btnDn, btnDel);
          header.append(nameSpan, actions);

          const body = document.createElement('div');
          body.className = 'cat-item-body';
          header.addEventListener('click', () => body.classList.toggle('open'));

          const linkList = document.createElement('div');
          linkList.className = 'link-list';
          if ((cat.links || []).length === 0) {
            const empty = document.createElement('span');
            empty.style.cssText = 'font-size:11px;color:var(--text-faint);';
            empty.textContent = 'no links yet';
            linkList.appendChild(empty);
          } else {
            (cat.links || []).forEach((l, li) => {
              const row = document.createElement('div');
              row.className = 'link-item';
              row.id = `link-row-''${ci}-''${li}`;
              const nm = document.createElement('span');
              nm.className = 'link-item-name'; nm.title = l.url; nm.textContent = l.name;
              const ur = document.createElement('span');
              ur.className = 'link-item-url'; ur.textContent = l.url;

              const act = document.createElement('div');
              act.className = 'link-item-actions';
              const up = document.createElement('button'); up.className = 'sp-btn'; up.textContent = '↑'; up.style.cssText = 'padding:1px 4px;font-size:10px;';
              up.onclick = () => moveLink(ci, li, -1);
              const dn = document.createElement('button'); dn.className = 'sp-btn'; dn.textContent = '↓'; dn.style.cssText = 'padding:1px 4px;font-size:10px;';
              dn.onclick = () => moveLink(ci, li, 1);
              const ed = document.createElement('button'); ed.className = 'sp-btn'; ed.textContent = '✎'; ed.style.cssText = 'padding:1px 4px;font-size:10px;';
              ed.onclick = () => startEditLink(ci, li);
              const rm = document.createElement('button'); rm.className = 'sp-btn danger'; rm.textContent = '✕'; rm.style.cssText = 'padding:1px 4px;font-size:10px;';
              rm.onclick = () => removeLink(ci, li);
              act.append(up, dn, ed, rm);

              row.append(nm, ur, act);
              linkList.appendChild(row);
            });
          }

          const addRow = document.createElement('div');
          addRow.className = 'add-link-row';
          const nameIn = document.createElement('input');
          nameIn.className = 'sp-input'; nameIn.id = 'ln-' + ci; nameIn.placeholder = 'name'; nameIn.style.flex = '1';
          const urlIn = document.createElement('input');
          urlIn.className = 'sp-input'; urlIn.id = 'lu-' + ci; urlIn.placeholder = 'https://...'; urlIn.style.flex = '2';
          urlIn.addEventListener('keydown', e => { if (e.key === 'Enter') addLink(ci); });
          const addBtn = document.createElement('button');
          addBtn.className = 'sp-btn primary'; addBtn.textContent = '+';
          addBtn.onclick = () => addLink(ci);
          addRow.append(nameIn, urlIn, addBtn);

          body.append(linkList, addRow);
          item.append(header, body);
          list.appendChild(item);
        });
      }

      document.getElementById('add-cat-btn').onclick = () => {
        const name = document.getElementById('new-cat-name').value.trim();
        if (!name) return;
        S.categories.push({ id: name.toLowerCase().replace(/\s+/g, '-'), name, links: [] });
        document.getElementById('new-cat-name').value = ''';
        renderCatList();
        renderLinks();
      };
      document.getElementById('new-cat-name').addEventListener('keydown', e => {
        if (e.key === 'Enter') document.getElementById('add-cat-btn').click();
      });

      document.getElementById('save-btn').onclick = () => {
        S.wallpaperUrl = get('s-wallpaper-url');
        S.wallpaperOpacity = parseInt(document.getElementById('s-wp-opacity').value);
        S.wallpaperFit = get('s-wp-fit');

        S.accentColor = document.getElementById('s-accent').value;
        S.clockColor = document.getElementById('s-clock-color').value;
        S.linkColor = document.getElementById('s-link-color').value;
        S.cardBg = document.getElementById('s-card-bg').value;

        S.clockSize = parseInt(document.getElementById('s-clock-size').value);
        S.fontSize = parseInt(document.getElementById('s-font-size').value);
        S.titleSize = parseInt(document.getElementById('s-title-size').value);
        S.cardWidth = parseInt(document.getElementById('s-card-width').value);
        S.cardPadding = parseInt(document.getElementById('s-card-padding').value);
        S.linkSpacing = parseInt(document.getElementById('s-link-spacing').value);

        S.showGreeting = get('s-show-greeting');
        S.showDate = get('s-show-date');
        S.clockFormat = get('s-clock-format');
        S.dateFormat = get('s-date-format');

        S.vOffset = parseInt(document.getElementById('s-v-offset').value);
        S.showWeather = get('s-show-weather');
        S.showServer = get('s-show-server');
        S.serverLabel = get('s-server-label');

        S.engine = get('s-engine');
        S.customEngine = get('s-custom-engine');
        S.searchBangs = get('s-search-bangs');
        S.searchTarget = get('s-target');
        S.linkTarget = get('s-link-target');

        S.weatherLoc = get('s-weather-loc');
        S.lat = get('s-lat');
        S.lng = get('s-lng');
        S.units = get('s-units');

        saveS();
        applyAppearance();
        renderLinks();
        renderWeatherWidget();
        fetchWeather();
        closeSettings(false);
        toast('settings saved');
      };

      document.getElementById('reset-btn').onclick = () => {
        if (confirm('Reset everything to defaults?')) {
          localStorage.removeItem('sp4');
          S = clone(DEFAULTS);
          saveS();
          applyAppearance();
          renderLinks();
          renderWeatherWidget();
          fetchWeather();
          closeSettings(false);
          toast('reset to defaults');
        }
      };

      document.getElementById('refresh-weather-btn').onclick = function() {
        const btn = this;
        btn.textContent = 'refreshing...';
        btn.disabled = true;
        fetchWeather({
          lat: get('s-lat'),
          lng: get('s-lng'),
          units: get('s-units'),
          loc: get('s-weather-loc')
        }).finally(() => {
          btn.textContent = 'refresh weather now';
          btn.disabled = false;
        });
      };

      document.getElementById('export-copy-btn').onclick = () => {
        const area = document.getElementById('export-area');
        area.select();
        navigator.clipboard.writeText(area.value).then(() => toast('copied to clipboard')).catch(() => toast('copy failed'));
      };

      document.getElementById('import-btn').onclick = () => {
        const raw = document.getElementById('export-area').value.trim();
        if (!raw) return;
        try {
          const parsed = JSON.parse(raw);
          if (!parsed.categories || !Array.isArray(parsed.categories)) throw new Error('bad categories');
          S = Object.assign(clone(DEFAULTS), parsed);
          saveS();
          applyAppearance();
          renderLinks();
          renderWeatherWidget();
          fetchWeather();
          populateSettings();
          toast('settings imported');
        } catch (e) {
          toast('invalid JSON: ' + e.message);
        }
      };

      function toast(msg) {
        const t = document.getElementById('save-toast');
        t.textContent = msg;
        t.classList.add('show');
        setTimeout(() => t.classList.remove('show'), 2200);
      }

      renderWeatherWidget();
      applyAppearance();
      renderLinks();
      fetchWeather();
    '';

    "browser-startpage/Startpage.html".text = ''
      <!DOCTYPE html>
      <html lang="en">
      <head>
      <meta charset="UTF-8">
      <meta name="viewport" content="width=device-width, initial-scale=1.0">
      <title>Start Page</title>
      <link rel="icon" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='%23ffffff' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpath d='M3 10.5L12 3l9 7.5V20a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1v-9.5z'/%3E%3C/svg%3E">
      <style>
        *, *::before, *::after { box-sizing: border-box; margin: 0; padding: 0; }
        :root {
          --bg: #1a1a1a; --surface: #252525;
          --border: #333; --accent: #333;
          --text: #c8c8c0; --text-dim: #888; --text-faint: #555; --text-bright: #e8e8e0;
          --font: 'Maple Mono NL', monospace;
        }
        html, body { height: 100%; background: var(--bg); color: var(--text); font-family: var(--font); font-size: 13px; overflow-x: hidden; }
        #wallpaper { position: fixed; inset: 0; background-size: cover; background-position: center; background-repeat: no-repeat; z-index: 0; pointer-events: none; transition: opacity 0.3s; }
        #app { position: relative; z-index: 1; min-height: 100vh; display: grid; grid-template-rows: auto 1fr auto; padding: 16px; }
        .top-bar { display: flex; justify-content: space-between; align-items: flex-start; gap: 12px; flex-wrap: wrap; }
        .weather-widget { background: var(--surface); border: 1px solid var(--accent); padding: 10px 14px; min-width: 140px; transition: border-color 0.2s; }
        .weather-widget .temp { font-size: 15px; font-weight: bold; color: var(--text-bright); }
        .weather-widget .desc { color: var(--text-dim); font-size: 11px; margin-top: 2px; }
        .weather-widget .loc { color: var(--text-faint); font-size: 11px; }
        .weather-widget .updated { color: var(--text-faint); font-size: 10px; margin-top: 4px; font-style: italic; }
        .server-widget { background: var(--surface); border: 1px solid var(--accent); padding: 8px 12px; font-size: 11px; min-width: 190px; text-align: right; }
        .server-widget .srv-head { display: flex; align-items: center; justify-content: flex-end; gap: 6px; color: #aaa; margin-bottom: 4px; }
        .dot { width: 7px; height: 7px; border-radius: 50%; background: #4caf50; display: inline-block; flex-shrink: 0; }
        .server-widget .srv-stats { color: var(--text-faint); font-size: 11px; }
        .main { display: flex; flex-direction: column; align-items: center; justify-content: flex-start; padding: 0 16px; }
        .main-spacer { flex-shrink: 0; transition: height 0.2s; }
        .center { text-align: center; padding-bottom: 16px; width: 100%; }
        .greeting { font-size: 20px; color: #d0d0c8; letter-spacing: 2px; margin-bottom: 10px; transition: opacity 0.3s; }
        .clock { font-weight: bold; color: var(--text-bright); letter-spacing: 4px; line-height: 1; transition: font-size 0.2s, color 0.2s; }
        .dateline { font-size: 14px; color: var(--text-dim); margin-top: 8px; letter-spacing: 1px; transition: opacity 0.3s; }
        .search-wrap { display: flex; justify-content: center; margin-bottom: 22px; width: 100%; padding: 0 16px; }
        .search-wrap input { background: var(--surface); border: 1px solid var(--accent); color: var(--text); font-family: var(--font); font-size: 13px; padding: 8px 14px; width: 100%; max-width: 380px; outline: none; transition: border-color 0.2s, box-shadow 0.2s; }
        .search-wrap input:focus { border-color: var(--text-dim); box-shadow: 0 0 0 1px var(--text-dim); }
        .search-wrap input::placeholder { color: var(--text-faint); }
        .links-grid { display: flex; flex-wrap: wrap; justify-content: center; gap: 10px; width: 100%; max-width: 1200px; margin: 0 auto; }
        .cat-card { background: var(--surface); border: 1px solid var(--accent); padding: 10px 12px; flex-shrink: 0; opacity: 0; transform: translateY(6px); animation: cardIn 0.35s ease forwards; }
        @keyframes cardIn { to { opacity: 1; transform: translateY(0); } }
        .cat-title { color: var(--text-dim); margin-bottom: 8px; letter-spacing: 1px; transition: font-size 0.2s; }
        .cat-card a { display: block; color: var(--text-dim); text-decoration: none; padding: 2px 0; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; transition: color 0.1s; }
        .cat-card a:hover { color: var(--text-bright); }
        .cat-card a::before { content: "└─ "; color: var(--text-faint); }
        .bottom-bar { display: flex; justify-content: flex-end; align-items: flex-end; padding-top: 12px; }
        .cfg-btn { background: var(--surface); border: 1px solid var(--accent); width: 30px; height: 30px; display: flex; align-items: center; justify-content: center; cursor: pointer; color: var(--text-faint); font-size: 15px; user-select: none; transition: color 0.15s, border-color 0.15s; }
        .cfg-btn:hover { color: var(--text); border-color: var(--text-dim); }
        #help-overlay { display: none; position: fixed; inset: 0; background: rgba(0,0,0,0.8); z-index: 150; justify-content: center; align-items: center; }
        #help-overlay.open { display: flex; }
        .help-box { background: #1c1c1c; border: 1px solid #444; padding: 20px 24px; max-width: 340px; width: 90%; }
        .help-box h3 { color: var(--text-bright); font-size: 13px; margin-bottom: 12px; letter-spacing: 1px; }
        .help-row { display: flex; justify-content: space-between; font-size: 12px; margin-bottom: 6px; color: var(--text-dim); }
        .help-row kbd { background: #2a2a2a; border: 1px solid #444; padding: 1px 6px; font-family: var(--font); color: var(--text); font-size: 11px; }
        #settings-overlay { display: none; position: fixed; inset: 0; background: rgba(0,0,0,0.72); z-index: 100; justify-content: flex-end; align-items: stretch; }
        #settings-overlay.open { display: flex; }
        #settings-panel { background: #1c1c1c; border-left: 1px solid #444; width: 430px; max-width: 100vw; height: 100%; overflow-y: auto; display: flex; flex-direction: column; animation: slideIn 0.18s ease; }
        @keyframes slideIn { from { transform: translateX(30px); opacity:0; } to { transform: none; opacity:1; } }
        .sp-header { display: flex; justify-content: space-between; align-items: center; padding: 14px 16px; border-bottom: 1px solid #333; position: sticky; top: 0; background: #1c1c1c; z-index: 1; }
        .sp-header span { font-size: 13px; color: #aaa; letter-spacing: 1px; }
        .sp-close { cursor: pointer; color: var(--text-faint); font-size: 18px; line-height: 1; padding: 2px 6px; }
        .sp-close:hover { color: var(--text); }
        .sp-section { border-bottom: 1px solid #2a2a2a; padding: 14px 16px; }
        .sp-section:last-child { border-bottom: none; }
        .sp-section-title { font-size: 11px; color: var(--text-faint); letter-spacing: 2px; text-transform: uppercase; margin-bottom: 12px; }
        .sp-row { display: flex; gap: 8px; margin-bottom: 8px; align-items: center; }
        .sp-row:last-child { margin-bottom: 0; }
        .sp-row label { font-size: 12px; color: var(--text-dim); min-width: 116px; }
        .sp-hint { font-size: 11px; color: var(--text-faint); margin-top: -4px; margin-bottom: 8px; }
        .sp-input { background: #2a2a2a; border: 1px solid #333; color: var(--text); font-family: var(--font); font-size: 12px; padding: 5px 8px; flex: 1; outline: none; }
        .sp-input:focus { border-color: #666; }
        .sp-input::placeholder { color: var(--text-faint); }
        .sp-select { background: #2a2a2a; border: 1px solid #333; color: var(--text); font-family: var(--font); font-size: 12px; padding: 5px 8px; flex: 1; outline: none; cursor: pointer; }
        .sp-btn { background: #2a2a2a; border: 1px solid #333; color: var(--text-dim); font-family: var(--font); font-size: 12px; padding: 5px 12px; cursor: pointer; white-space: nowrap; transition: color 0.15s, border-color 0.15s, background 0.15s; }
        .sp-btn:hover { color: var(--text); border-color: #666; }
        .sp-btn.primary { border-color: #666; color: var(--text); }
        .sp-btn.danger { border-color: #6b2020; color: #d06060; }
        .sp-btn.danger:hover { background: #2a1a1a; }
        .sp-btn:disabled { opacity: 0.5; cursor: not-allowed; }
        .sp-range { flex: 1; accent-color: #888; cursor: pointer; }
        .sp-range-val { font-size: 11px; color: #888; min-width: 40px; text-align: right; }
        input[type="color"] { width: 34px; height: 28px; border: 1px solid #333; background: #2a2a2a; cursor: pointer; padding: 2px; flex-shrink: 0; }
        .wp-preview { width: 100%; height: 64px; background: #2a2a2a; border: 1px solid #333; background-size: cover; background-position: center; margin-bottom: 10px; display: flex; align-items: center; justify-content: center; color: var(--text-faint); font-size: 11px; }
        .cat-list { display: flex; flex-direction: column; gap: 8px; }
        .cat-item { background: #242424; border: 1px solid #2e2e2e; }
        .cat-item-header { display: flex; justify-content: space-between; align-items: center; padding: 7px 10px; border-bottom: 1px solid #2a2a2a; cursor: pointer; user-select: none; }
        .cat-item-header:hover { background: #2a2a2a; }
        .cat-item-name { font-size: 12px; color: #aaa; letter-spacing: 1px; }
        .cat-item-actions { display: flex; gap: 4px; }
        .cat-item-body { padding: 8px 10px; display: none; }
        .cat-item-body.open { display: block; }
        .link-list { display: flex; flex-direction: column; gap: 4px; margin-bottom: 8px; }
        .link-item { display: flex; gap: 6px; align-items: center; }
        .link-item-name { font-size: 11px; color: var(--text-dim); flex: 1; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
        .link-item-url { font-size: 11px; color: var(--text-faint); flex: 2; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
        .link-item-actions { display: flex; gap: 3px; flex-shrink: 0; }
        .add-link-row { display: flex; gap: 6px; margin-top: 4px; }
        .save-toast { position: fixed; bottom: 24px; left: 50%; transform: translateX(-50%) translateY(20px); background: #2a2a2a; border: 1px solid #555; color: var(--text); font-family: var(--font); font-size: 12px; padding: 7px 18px; opacity: 0; transition: opacity 0.2s, transform 0.2s; z-index: 200; pointer-events: none; }
        .save-toast.show { opacity: 1; transform: translateX(-50%) translateY(0); }
        ::-webkit-scrollbar { width: 5px; } ::-webkit-scrollbar-track { background: transparent; } ::-webkit-scrollbar-thumb { background: #3a3a3a; }
        .swatch-row { display: flex; gap: 6px; flex-wrap: wrap; margin-top: 6px; }
        .swatch { width: 22px; height: 22px; border: 1px solid #444; cursor: pointer; flex-shrink: 0; transition: transform 0.1s; }
        .swatch:hover { transform: scale(1.15); }
        .swatch.active { outline: 2px solid #fff; outline-offset: 1px; }
        .sp-textarea { background: #2a2a2a; border: 1px solid #333; color: var(--text); font-family: var(--font); font-size: 11px; padding: 8px; width: 100%; min-height: 80px; resize: vertical; outline: none; }
        .sp-textarea:focus { border-color: #666; }
      </style>
      </head>
      <body>
      <div id="wallpaper"></div>
      <div id="save-toast" class="save-toast"></div>
      <div id="help-overlay">
        <div class="help-box">
          <h3>// keyboard shortcuts</h3>
          <div class="help-row"><span>Focus search</span> <kbd>any letter</kbd></div>
          <div class="help-row"><span>Focus search</span> <kbd>/</kbd></div>
          <div class="help-row"><span>Open settings</span> <kbd>s</kbd></div>
          <div class="help-row"><span>Close / cancel</span> <kbd>esc</kbd></div>
          <div class="help-row"><span>Show this help</span> <kbd>?</kbd></div>
          <div class="help-row"><span>Search bangs</span> <kbd>!g</kbd> <kbd>!y</kbd> <kbd>!w</kbd> ...</div>
          <div style="margin-top:12px;font-size:11px;color:var(--text-faint);">click anywhere or press esc to close</div>
        </div>
      </div>
      <div id="app">
        <div class="top-bar">
          <div id="weather-wrap"></div>
          <div id="server-widget-wrap"></div>
        </div>
        <div class="main">
          <div class="main-spacer" id="main-spacer"></div>
          <div class="center">
            <div class="greeting" id="greeting"></div>
            <div class="clock" id="clock"></div>
            <div class="dateline" id="dateline"></div>
          </div>
          <div class="search-wrap">
            <input type="text" id="searchbox" placeholder="Search" autocomplete="off" spellcheck="false" autofocus/>
          </div>
          <div class="links-grid" id="links-grid"></div>
        </div>
        <div class="bottom-bar">
          <div class="cfg-btn" id="cfg-btn" title="settings (s)">&#9881;</div>
        </div>
      </div>
      <div id="settings-overlay">
        <div id="settings-panel">
          <div class="sp-header">
            <span>// settings</span>
            <div class="sp-close" id="sp-close">&#10005;</div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">appearance</div>
            <div class="wp-preview" id="wp-preview">no wallpaper set</div>
            <div class="sp-row"><label>wallpaper URL</label><input class="sp-input" id="s-wallpaper-url" placeholder="https://... or file:///..." /></div>
            <div class="sp-hint">local: file:///home/ozgur/Pictures/bg.jpg</div>
            <div class="sp-row"><label>opacity</label><input type="range" class="sp-range" id="s-wp-opacity" min="0" max="60" step="1" /><span class="sp-range-val" id="s-wp-opacity-val"></span></div>
            <div class="sp-row"><label>wallpaper fit</label>
              <select class="sp-select" id="s-wp-fit">
                <option value="cover">cover (fill)</option>
                <option value="contain">contain (fit)</option>
                <option value="center">center (no scale)</option>
              </select>
            </div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">colours</div>
            <div class="sp-row"><label>accent / borders</label><input type="color" id="s-accent" /><span style="font-size:11px;color:var(--text-faint);margin-left:6px;">cards, widgets, search</span></div>
            <div class="swatch-row" id="accent-swatches"></div>
            <div style="height:10px;"></div>
            <div class="sp-row"><label>clock colour</label><input type="color" id="s-clock-color" /><span style="font-size:11px;color:var(--text-faint);margin-left:6px;">greeting &amp; clock</span></div>
            <div class="swatch-row" id="clock-swatches"></div>
            <div style="height:10px;"></div>
            <div class="sp-row"><label>link colour</label><input type="color" id="s-link-color" /><span style="font-size:11px;color:var(--text-faint);margin-left:6px;">link text</span></div>
            <div class="swatch-row" id="link-swatches"></div>
            <div style="height:10px;"></div>
            <div class="sp-row"><label>card background</label><input type="color" id="s-card-bg" /></div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">typography &amp; cards</div>
            <div class="sp-row"><label>clock size</label><input type="range" class="sp-range" id="s-clock-size" min="28" max="96" step="2" /><span class="sp-range-val" id="s-clock-size-val"></span></div>
            <div class="sp-row"><label>link font size</label><input type="range" class="sp-range" id="s-font-size" min="10" max="20" step="1" /><span class="sp-range-val" id="s-font-size-val"></span></div>
            <div class="sp-row"><label>card title size</label><input type="range" class="sp-range" id="s-title-size" min="10" max="18" step="1" /><span class="sp-range-val" id="s-title-size-val"></span></div>
            <div class="sp-row"><label>card width</label><input type="range" class="sp-range" id="s-card-width" min="110" max="300" step="10" /><span class="sp-range-val" id="s-card-width-val"></span></div>
            <div class="sp-row"><label>card padding</label><input type="range" class="sp-range" id="s-card-padding" min="6" max="24" step="2" /><span class="sp-range-val" id="s-card-padding-val"></span></div>
            <div class="sp-row"><label>link spacing</label><input type="range" class="sp-range" id="s-link-spacing" min="0" max="8" step="1" /><span class="sp-range-val" id="s-link-spacing-val"></span></div>
            <div class="sp-row"><label>show greeting</label><select class="sp-select" id="s-show-greeting"><option value="1">yes</option><option value="0">no</option></select></div>
            <div class="sp-row"><label>show date</label><select class="sp-select" id="s-show-date"><option value="1">yes</option><option value="0">no</option></select></div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">time &amp; date format</div>
            <div class="sp-row"><label>clock format</label><select class="sp-select" id="s-clock-format"><option value="24">24-hour</option><option value="12">12-hour</option></select></div>
            <div class="sp-row"><label>date format</label><select class="sp-select" id="s-date-format"><option value="full">full (Monday, 1 January 2026)</option><option value="short">short (Mon, 01 Jan 2026)</option><option value="iso">iso (2026-01-01)</option></select></div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">layout &amp; positioning</div>
            <div class="sp-row"><label>vertical offset</label><input type="range" class="sp-range" id="s-v-offset" min="0" max="60" step="1" /><span class="sp-range-val" id="s-v-offset-val"></span></div>
            <div class="sp-hint">% of viewport height pushed down from top</div>
            <div class="sp-row"><label>show weather</label><select class="sp-select" id="s-show-weather"><option value="1">yes</option><option value="0">no</option></select></div>
            <div class="sp-row"><label>show server</label><select class="sp-select" id="s-show-server"><option value="1">yes</option><option value="0">no</option></select></div>
            <div class="sp-row"><label>server label</label><input class="sp-input" id="s-server-label" placeholder="Server" /></div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">search</div>
            <div class="sp-row"><label>engine</label>
              <select class="sp-select" id="s-engine">
                <option value="https://duckduckgo.com/?q=">DuckDuckGo</option>
                <option value="https://google.com/search?q=">Google</option>
                <option value="https://search.brave.com/search?q=">Brave</option>
                <option value="https://www.bing.com/search?q=">Bing</option>
                <option value="custom">Custom (SearXNG etc.)</option>
              </select>
            </div>
            <div class="sp-row" id="s-custom-engine-row" style="display:none;"><label>custom URL</label><input class="sp-input" id="s-custom-engine" placeholder="https://searxng.local/search?q=" /></div>
            <div class="sp-row"><label>enable bangs</label><select class="sp-select" id="s-search-bangs"><option value="1">yes</option><option value="0">no</option></select></div>
            <div class="sp-hint">!g google, !y youtube, !w wiki, !gh github, !r reddit, !a amazon, !n nyaa, !m brave</div>
            <div class="sp-row"><label>results open in</label><select class="sp-select" id="s-target"><option value="_blank">new tab</option><option value="_self">same tab</option></select></div>
            <div class="sp-row"><label>links open in</label><select class="sp-select" id="s-link-target"><option value="_blank">new tab</option><option value="_self">same tab</option></select></div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">weather</div>
            <div class="sp-row"><label>display name</label><input class="sp-input" id="s-weather-loc" placeholder="Farnham, UK" /></div>
            <div class="sp-row"><label>latitude</label><input class="sp-input" id="s-lat" placeholder="51.2146" /></div>
            <div class="sp-row"><label>longitude</label><input class="sp-input" id="s-lng" placeholder="-0.7983" /></div>
            <div class="sp-row"><label>units</label><select class="sp-select" id="s-units"><option value="celsius">Celsius (°C)</option><option value="fahrenheit">Fahrenheit (°F)</option></select></div>
            <div class="sp-row"><button class="sp-btn primary" id="refresh-weather-btn" style="flex:1;">refresh weather now</button></div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">categories &amp; links</div>
            <div class="cat-list" id="s-cat-list"></div>
            <div style="display:flex;gap:8px;margin-top:10px;">
              <input class="sp-input" id="new-cat-name" placeholder="new category name" />
              <button class="sp-btn primary" id="add-cat-btn">+ add</button>
            </div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">import / export</div>
            <div class="sp-hint">Copy this JSON to back up your settings, or paste one in and click import.</div>
            <textarea class="sp-textarea" id="export-area" spellcheck="false"></textarea>
            <div style="display:flex;gap:8px;margin-top:8px;">
              <button class="sp-btn" id="export-copy-btn" style="flex:1;">copy to clipboard</button>
              <button class="sp-btn primary" id="import-btn" style="flex:1;">import JSON</button>
            </div>
          </div>
          <div class="sp-section">
            <div class="sp-section-title">danger zone</div>
            <div class="sp-row"><button class="sp-btn danger" id="reset-btn" style="flex:1;">reset everything to defaults</button></div>
          </div>
          <div style="padding:14px 16px;display:flex;gap:8px;position:sticky;bottom:0;background:#1c1c1c;border-top:1px solid #2a2a2a;">
            <button class="sp-btn" id="cancel-btn" style="flex:1;">cancel</button>
            <button class="sp-btn primary" id="save-btn" style="flex:2;">save &amp; apply</button>
          </div>
        </div>
      </div>
      <script src="script.js"></script>
      </body>
      </html>
    '';
  };

  systemd.user.services.startpage = {
    Unit = {
      Description = "Startpage Tailscale Web Server";
      After = [ "network-online.target" ];
    };
    Service = {
      Type = "simple";
      ExecStart = "${startpageRunner}";
      Restart = "always";
      RestartSec = 3;
    };
    Install = {
      WantedBy = [ "default.target" ];
    };
  };
}
