(function () {
  if (window.__kleverAutofillInstalled) return;
  window.__kleverAutofillInstalled = true;

  function setValue(el, value) {
    try {
      var proto = Object.getPrototypeOf(el);
      var desc = Object.getOwnPropertyDescriptor(proto, 'value') || Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');
      if (desc && desc.set) desc.set.call(el, value);
      else el.value = value;
    } catch (e) {
      el.value = value;
    }
    el.dispatchEvent(new Event('input', { bubbles: true }));
    el.dispatchEvent(new Event('change', { bubbles: true }));
  }

  window.__kleverFillPassword = function (login, password) {
    var passEl = document.querySelector('input[type="password"]');
    if (!passEl) return;
    var form = passEl.form || passEl.closest('form') || document;
    var userEl = form.querySelector('input[autocomplete="username"], input[type="email"], input[name*="user" i], input[name*="login" i], input[name*="email" i], input[type="text"], input[type="tel"]');
    try {
      if (userEl && login && !userEl.value) setValue(userEl, login);
      if (password && !passEl.value) setValue(passEl, password);
    } catch (e) { /* ignore */ }
  };

  document.addEventListener('focusin', function (e) {
    var el = e.target;
    if (!el || el.tagName !== 'INPUT' || el.type !== 'password' || el.value) return;
    try {
      if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.kleverAutofill) {
        window.webkit.messageHandlers.kleverAutofill.postMessage({ host: location.hostname });
      }
    } catch (err) { /* ignore */ }
  }, true);
})();
