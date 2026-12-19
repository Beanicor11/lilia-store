function ownerLogout() {
  if (window.liliaSupabase) {
    window.liliaSupabase.auth.signOut().then(function () {
      window.location.href = 'login.html';
    });
  } else {
    window.location.href = 'login.html';
  }
}

function setOwnerUserName(name) {
  var el = document.getElementById('axUserName');
  if (el && name) {
    el.textContent = name;
    el.hidden = false;
  }
}

function finishPageLoading() {
  var loading = document.getElementById('loadingScreen');
  if (!loading || loading.hidden) return;
  loading.classList.add('sl-loading-out');
  window.setTimeout(function () { loading.hidden = true; }, 220);
}

function initOwnerShell() {
  var currentPage = window.location.pathname.split('/').pop() || 'dashboard.html';
  document.querySelectorAll('.ax-nav a[href]').forEach(function (link) {
    var targetPage = new URL(link.href, window.location.href).pathname.split('/').pop();
    if (targetPage === currentPage) link.setAttribute('aria-current', 'page');
    else link.removeAttribute('aria-current');
  });

  var toggle = document.getElementById('axMenuToggle');
  var sidebar = document.querySelector('.ax-sidebar');
  if (toggle && sidebar) {
    var backdrop = document.createElement('button');
    backdrop.type = 'button';
    backdrop.className = 'ax-sidebar-backdrop';
    backdrop.setAttribute('aria-label', 'Close navigation');
    document.body.appendChild(backdrop);

    function closeNav() {
      sidebar.classList.remove('ax-open');
      backdrop.classList.remove('is-visible');
    }
    toggle.addEventListener('click', function () {
      sidebar.classList.toggle('ax-open');
      backdrop.classList.toggle('is-visible');
    });
    backdrop.addEventListener('click', closeNav);
  }
}

document.addEventListener('DOMContentLoaded', initOwnerShell);
