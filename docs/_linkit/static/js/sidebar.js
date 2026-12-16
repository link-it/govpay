/* GovPay docs, tema Link.it — sidebar enhancements (da govcat-doc, adattato da govdesk-docs):
   1) collapsible category captions (p.caption + following <ul>)
   2) preserve sidebar scroll position across navigations
   3) disable sphinx_rtd_theme's scrollToActive on init
   4) "Informazioni" footer button with a version/branding modal

   Note: govdesk-docs also injects two hardcoded top-level section headers
   ("BANCHE DATI PDND" / "GESTIONE E SUPPORTO") specific to its own toctree
   structure. GovCat's sidebar has no equivalent grouping, so that part was
   dropped rather than ported with dead/inapplicable logic.
*/
(function () {
  'use strict';

  var STORAGE_COLLAPSED = 'lnk-sidebar-collapsed-groups';

  function getCollapsedGroups() {
    try {
      return JSON.parse(sessionStorage.getItem(STORAGE_COLLAPSED) || '[]');
    } catch (e) {
      return [];
    }
  }

  function setCollapsedGroups(arr) {
    try {
      sessionStorage.setItem(STORAGE_COLLAPSED, JSON.stringify(arr));
    } catch (e) {}
  }

  function captionKey(p) {
    var span = p.querySelector('.caption-text');
    return (span ? span.textContent : p.textContent || '').trim();
  }

  function isCurrentInGroup(ul) {
    return !!ul.querySelector('li.current, li.on, a.current');
  }

  function applyCollapseState(p, ul, collapsed) {
    if (collapsed) {
      ul.style.display = 'none';
      p.classList.add('lnk-collapsed');
    } else {
      ul.style.display = '';
      p.classList.remove('lnk-collapsed');
    }
  }

  /* Compute the URL of the _static/ folder relative to the current page.
     We can't rely on DOCUMENTATION_OPTIONS.URL_ROOT — removed in Sphinx 7+.
     Instead, find an existing <script> or <link> in the page whose src/href
     points into _static/ and strip everything after the "_static/" segment. */
  function getStaticPath() {
    var nodes = document.querySelectorAll('script[src], link[href]');
    for (var i = 0; i < nodes.length; i++) {
      var url = nodes[i].getAttribute('src') || nodes[i].getAttribute('href') || '';
      var idx = url.indexOf('_static/');
      if (idx !== -1) return url.substring(0, idx + '_static/'.length);
    }
    return '_static/';
  }

  /* Inject a fixed "Informazioni" button at the bottom of the sidebar.
     On click, opens a modal with project version + Link.it branding. */
  function injectInfoFooter() {
    var side = document.querySelector('.wy-side-scroll');
    if (!side) return;
    if (side.querySelector('.lnk-info-footer')) return;

    var staticDir = getStaticPath();

    /* Sphinx 7+ exposes DOCUMENTATION_OPTIONS as a global `const`, which is NOT
       attached to window. Read it via typeof to avoid ReferenceError. */
    var version = '';
    try {
      if (typeof DOCUMENTATION_OPTIONS !== 'undefined' && DOCUMENTATION_OPTIONS.VERSION) {
        version = DOCUMENTATION_OPTIONS.VERSION;
      }
    } catch (e) {}

    var footer = document.createElement('div');
    footer.className = 'lnk-info-footer';
    footer.innerHTML =
      '<button type="button" class="lnk-info-btn" aria-label="Informazioni">' +
        '<span class="lnk-info-icon" aria-hidden="true">' +
          '<svg viewBox="0 0 24 24" width="20" height="20" fill="none" ' +
            'stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' +
            '<circle cx="12" cy="12" r="10"></circle>' +
            '<line x1="12" y1="16" x2="12" y2="12"></line>' +
            '<line x1="12" y1="8" x2="12.01" y2="8"></line>' +
          '</svg>' +
        '</span>' +
        '<span class="lnk-info-label">Informazioni</span>' +
      '</button>';
    side.appendChild(footer);

    footer.querySelector('.lnk-info-btn').addEventListener('click', function () {
      openInfoModal(staticDir, version);
    });
  }

  function openInfoModal(staticDir, version) {
    if (document.querySelector('.lnk-modal-backdrop')) return;

    var backdrop = document.createElement('div');
    backdrop.className = 'lnk-modal-backdrop';
    backdrop.innerHTML =
      '<div class="lnk-modal" role="dialog" aria-modal="true" aria-labelledby="lnk-modal-title">' +
        '<div class="lnk-modal-header">' +
          '<h2 id="lnk-modal-title" class="lnk-modal-title">Informazioni</h2>' +
          '<button type="button" class="lnk-modal-close" aria-label="Chiudi">&times;</button>' +
        '</div>' +
        '<div class="lnk-modal-body">' +
          '<img src="' + staticDir + 'GovPay-logo.svg" alt="GovPay" class="lnk-modal-logo">' +
          '<p class="lnk-modal-product">GovPay Documentazione</p>' +
          (version ? '<p class="lnk-modal-version">Versione ' + version + '</p>' : '') +
          '<p class="lnk-modal-subtext">' +
            'Documentazione di GovPay, il gateway per l\'integrazione con pagoPA.' +
          '</p>' +
          '<img src="' + staticDir + 'Link.it_Logo_vett_coral.svg" alt="Link.it" class="lnk-modal-brand">' +
        '</div>' +
        '<div class="lnk-modal-footer">' +
          '<button type="button" class="lnk-modal-btn-close">Chiudi</button>' +
        '</div>' +
      '</div>';
    document.body.appendChild(backdrop);

    function close() {
      backdrop.remove();
      document.removeEventListener('keydown', onKeydown);
    }
    function onKeydown(e) {
      if (e.key === 'Escape') close();
    }
    backdrop.addEventListener('click', function (e) {
      if (e.target === backdrop) close();
    });
    backdrop.querySelector('.lnk-modal-close').addEventListener('click', close);
    backdrop.querySelector('.lnk-modal-btn-close').addEventListener('click', close);
    document.addEventListener('keydown', onKeydown);
  }

  function initCollapsibleCaptions() {
    var menu = document.querySelector('.wy-menu-vertical');
    if (!menu) return;
    var captions = menu.querySelectorAll('p.caption');
    var collapsed = getCollapsedGroups();

    captions.forEach(function (p) {
      var ul = p.nextElementSibling;
      while (ul && ul.tagName !== 'UL') ul = ul.nextElementSibling;
      if (!ul) return;

      p.classList.add('lnk-caption-toggle');
      p.setAttribute('role', 'button');
      p.setAttribute('tabindex', '0');

      var key = captionKey(p);
      /* Captions are CLOSED by default. Only the group containing the current
         page stays open. The user can toggle others manually; their state is
         saved in sessionStorage for the session. */
      var stored = collapsed.indexOf(key);
      var startCollapsed;
      if (stored !== -1) {
        startCollapsed = true;
      } else if (collapsed.indexOf('!' + key) !== -1) {
        startCollapsed = false;
      } else {
        startCollapsed = !isCurrentInGroup(ul);
      }
      applyCollapseState(p, ul, startCollapsed);

      function toggle() {
        var nowCollapsed = !p.classList.contains('lnk-collapsed');
        applyCollapseState(p, ul, nowCollapsed);
        var list = getCollapsedGroups();
        var iC = list.indexOf(key);
        var iO = list.indexOf('!' + key);
        if (nowCollapsed) {
          if (iC === -1) list.push(key);
          if (iO !== -1) list.splice(iO, 1);
        } else {
          if (iC !== -1) list.splice(iC, 1);
          if (iO === -1) list.push('!' + key);
        }
        setCollapsedGroups(list);
      }

      p.addEventListener('click', function (e) {
        if (e.target.closest('a')) return;
        toggle();
      });
      p.addEventListener('keydown', function (e) {
        if (e.key === 'Enter' || e.key === ' ') {
          e.preventDefault();
          toggle();
        }
      });
    });
  }

  function getScrollContainer() {
    return document.querySelector('.wy-menu-vertical') ||
           document.querySelector('.wy-side-scroll') ||
           document.querySelector('.wy-nav-side');
  }

  /* Scroll the menu (.wy-menu) so the currently-active item is visible.
     The theme's native scrollToActive targets .wy-side-scroll, but with our
     sticky-logo layout that element no longer scrolls — so we re-implement
     scroll-to-active on the inner .wy-menu container. */
  function scrollMenuToActive() {
    var menu = getScrollContainer();
    if (!menu) return;
    var active =
      menu.querySelector('a.current') ||
      menu.querySelector('li.toctree-l1.current > a') ||
      menu.querySelector('li.on > a');
    if (!active) {
      menu.scrollTop = 0;
      return;
    }
    var menuRect = menu.getBoundingClientRect();
    var activeRect = active.getBoundingClientRect();
    var offsetInside = (activeRect.top - menuRect.top) + menu.scrollTop;
    /* Position the active item ~80px from the top of the visible menu area */
    var target = offsetInside - 80;
    if (target < 0) target = 0;
    if (target > menu.scrollHeight - menu.clientHeight) {
      target = menu.scrollHeight - menu.clientHeight;
    }
    menu.scrollTop = target;
  }

  function disableThemeAutoScroll() {
    /* Patch immediately if available */
    function patchOnce() {
      if (window.SphinxRtdTheme && window.SphinxRtdTheme.Navigation) {
        try {
          window.SphinxRtdTheme.Navigation.scrollToActive = function () {};
        } catch (e) {}
        return true;
      }
      return false;
    }
    if (patchOnce()) return;
    /* Otherwise retry while the theme module loads */
    var attempts = 0;
    var iv = setInterval(function () {
      attempts++;
      if (patchOnce() || attempts > 40) clearInterval(iv);
    }, 25);
  }

  function init() {
    disableThemeAutoScroll();
    injectInfoFooter();
    initCollapsibleCaptions();
    scrollMenuToActive();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
