/* Klever email domain suggestions (ported from desktop preload-tab.js) */
var isLocal = false;
/* ---------------------------------- email domain suggestions (type @) */

if (!isLocal && typeof location !== 'undefined' && /^https?:$/.test(location.protocol)) {
  (() => {
    const DOMAINS = [
      'gmail.com', 'yandex.ru', 'mail.ru', 'list.ru', 'bk.ru', 'inbox.ru',
      'outlook.com', 'icloud.com', 'rambler.ru', 'ya.ru', 'proton.me'
    ];
    const ALLOWED_TYPES = new Set(['text', 'email', 'search', 'tel', '']);
    const ROW_BASE = {
      display: 'flex', alignItems: 'center', gap: '0', padding: '8px 10px',
      borderRadius: '7px', cursor: 'pointer', fontSize: '13px', lineHeight: '1.2'
    };

    let host = null;
    let listBox = null;
    let activeInput = null;
    let items = [];
    let activeIndex = -1;
    let token = null;
    let suppressUntil = 0;

    const ensureHost = () => {
      if (host && host.isConnected) return;
      host = document.createElement('div');
      host.id = 'klever-email-suggest-host';
      host.style.position = 'fixed';
      host.style.top = '0';
      host.style.left = '0';
      host.style.width = '0';
      host.style.height = '0';
      host.style.zIndex = '2147483647';
      host.style.overflow = 'visible';
      host.style.pointerEvents = 'none';
      const shadow = host.attachShadow({ mode: 'open' });
      listBox = document.createElement('div');
      listBox.setAttribute('role', 'listbox');
      listBox.setAttribute('aria-label', 'Подсказки доменов email');
      Object.assign(listBox.style, {
        position: 'fixed', display: 'none', boxSizing: 'border-box',
        padding: '5px', borderRadius: '10px', pointerEvents: 'auto',
        background: '#1b1e24', border: '1px solid rgba(255, 255, 255, .16)',
        boxShadow: '0 18px 44px -18px rgba(0, 0, 0, .85)',
        fontFamily: '"Segoe UI Variable Text", "Segoe UI", system-ui, -apple-system, sans-serif',
        color: '#eceef1', fontSize: '13px', lineHeight: '1.2',
        userSelect: 'none', maxHeight: '380px', overflowY: 'auto'
      });
      shadow.appendChild(listBox);
      (document.body || document.documentElement).appendChild(host);
    };

    const eligible = (el) => {
      if (!el || el.tagName !== 'INPUT') return false;
      if (el.disabled || el.readOnly) return false;
      const type = String(el.getAttribute('type') || 'text').toLowerCase();
      return ALLOWED_TYPES.has(type);
    };

    const analyze = (el) => {
      const value = el.value || '';
      const caret = typeof el.selectionStart === 'number' ? el.selectionStart : value.length;
      const before = value.slice(0, caret);
      const m = /(^|[\s(<\[,;:"'])([^\s@]{1,64})@([A-Za-z0-9._-]*)$/.exec(before);
      if (!m) return null;
      const local = m[2];
      if (/^https?$/i.test(local)) return null;
      const rest = value.slice(caret);
      const tailMatch = /^[A-Za-z0-9._-]*/.exec(rest);
      const tail = tailMatch ? tailMatch[0] : '';
      const query = m[3] + tail;
      return {
        local,
        query,
        start: caret - m[3].length,
        end: caret + tail.length
      };
    };

    const filterDomains = (query) => {
      const q = String(query || '').toLowerCase();
      if (!q) return DOMAINS.slice();
      const starts = DOMAINS.filter((d) => d.startsWith(q));
      const incl = DOMAINS.filter((d) => !d.startsWith(q) && d.includes(q));
      return starts.concat(incl);
    };

    const setActive = (idx) => {
      if (!listBox || !items.length) { activeIndex = -1; return; }
      activeIndex = ((idx % items.length) + items.length) % items.length;
      const rows = listBox.children;
      for (let i = 0; i < rows.length; i++) {
        const on = i === activeIndex;
        rows[i].style.background = on ? 'rgba(169, 158, 240, .18)' : 'transparent';
        rows[i].setAttribute('aria-selected', on ? 'true' : 'false');
      }
      const cur = rows[activeIndex];
      if (cur && typeof cur.scrollIntoView === 'function') {
        try { cur.scrollIntoView({ block: 'nearest' }); } catch { /* ignore */ }
      }
    };

    const position = () => {
      if (!activeInput || !listBox) return;
      const r = activeInput.getBoundingClientRect();
      const width = Math.min(Math.max(r.width, 190), 360);
      listBox.style.width = Math.round(width) + 'px';
      const h = Math.min(listBox.scrollHeight || 240, 380);
      let top = r.bottom + 4;
      if (top + h > innerHeight - 6 && r.top - 4 - h > 6) top = r.top - 4 - h;
      let left = r.left;
      if (left + width > innerWidth - 6) left = Math.max(6, innerWidth - width - 6);
      listBox.style.left = Math.round(Math.max(6, left)) + 'px';
      listBox.style.top = Math.round(Math.max(6, top)) + 'px';
    };

    const hide = () => {
      if (listBox) listBox.style.display = 'none';
      items = [];
      activeIndex = -1;
      token = null;
    };

    const setValue = (el, value, caret) => {
      try {
        const proto = Object.getPrototypeOf(el);
        const desc = Object.getOwnPropertyDescriptor(proto, 'value') || Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');
        if (desc && desc.set) desc.set.call(el, value);
        else el.value = value;
      } catch { el.value = value; }
      try { el.setSelectionRange(caret, caret); } catch { /* ignore */ }
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    };

    const accept = (domain) => {
      const el = activeInput;
      const tok = token;
      if (!el || !tok) return;
      const value = el.value || '';
      const next = value.slice(0, tok.start) + domain + value.slice(tok.end);
      const caret = tok.start + domain.length;
      suppressUntil = Date.now() + 280;
      activeInput = null;
      hide();
      setValue(el, next, caret);
    };

    const render = () => {
      if (!activeInput || !activeInput.isConnected) { hide(); return; }
      const el = activeInput;
      const tok = analyze(el);
      if (!tok) { hide(); return; }
      const next = filterDomains(tok.query);
      if (!next.length) { hide(); return; }
      ensureHost();
      token = tok;
      items = next;
      listBox.textContent = '';
      items.forEach((domain, i) => {
        const row = document.createElement('div');
        row.setAttribute('role', 'option');
        row.dataset.domain = domain;
        Object.assign(row.style, ROW_BASE, { background: 'transparent', color: '#eceef1' });
        const at = document.createElement('span');
        at.textContent = '@';
        Object.assign(at.style, { color: '#8b93a1', marginRight: '1px' });
        const dm = document.createElement('span');
        const qlen = tok.query.length;
        if (qlen > 0 && domain.toLowerCase().startsWith(tok.query.toLowerCase())) {
          const b = document.createElement('b');
          b.textContent = domain.slice(0, qlen);
          Object.assign(b.style, { fontWeight: '600', color: '#ffffff' });
          dm.append(b, document.createTextNode(domain.slice(qlen)));
        } else {
          dm.textContent = domain;
        }
        row.append(at, dm);
        row.addEventListener('mousedown', (e) => { e.preventDefault(); accept(domain); });
        row.addEventListener('mouseenter', () => setActive(i));
        listBox.appendChild(row);
      });
      listBox.style.display = 'block';
      setActive(0);
      position();
    };

    document.addEventListener('input', (e) => {
      if (Date.now() < suppressUntil) return;
      const el = e.target;
      if (!eligible(el)) {
        if (activeInput === el) { activeInput = null; hide(); }
        return;
      }
      activeInput = el;
      render();
    }, true);

    document.addEventListener('focusin', (e) => {
      const el = e.target;
      if (!eligible(el)) return;
      activeInput = el;
      render();
    }, true);

    document.addEventListener('focusout', (e) => {
      if (e.target !== activeInput) return;
      setTimeout(() => {
        if (!activeInput || document.activeElement !== activeInput) hide();
      }, 0);
    }, true);

    document.addEventListener('keydown', (e) => {
      if (!activeInput || !listBox || listBox.style.display === 'none') return;
      if (e.target !== activeInput) return;
      if (e.key === 'ArrowDown') {
        e.preventDefault(); e.stopPropagation();
        setActive(activeIndex + 1);
      } else if (e.key === 'ArrowUp') {
        e.preventDefault(); e.stopPropagation();
        setActive(activeIndex - 1);
      } else if ((e.key === 'Enter' || e.key === 'Tab') && items.length) {
        e.preventDefault(); e.stopPropagation();
        accept(items[Math.max(0, activeIndex)]);
      } else if (e.key === 'Escape') {
        e.preventDefault(); e.stopPropagation();
        activeInput = null;
        hide();
      }
    }, true);

    document.addEventListener('keyup', (e) => {
      if (Date.now() < suppressUntil) return;
      if (e.target === activeInput && activeInput) render();
    }, true);

    document.addEventListener('click', (e) => {
      if (e.target === activeInput) render();
    }, true);

    document.addEventListener('mousedown', (e) => {
      if (!activeInput) return;
      if (e.target === activeInput) return;
      if (host && (e.target === host || host.contains(e.target))) return;
      if (!e.target.closest || !e.target.closest('#klever-email-suggest-host')) hide();
    }, true);

    window.addEventListener('scroll', () => {
      if (listBox && listBox.style.display !== 'none') position();
    }, true);
    window.addEventListener('resize', () => {
      if (listBox && listBox.style.display !== 'none') position();
    });
  })();
}

