/* RobinRunner Web Portal — Main Application Controller */
(function () {
  'use strict';

  const REPO_SLUG = 'emrullah-enis-ctnky/RobinRunnerGame-Godot';
  const LATEST_RELEASE_API = 'https://api.github.com/repos/' + REPO_SLUG + '/releases/latest';
  const RELEASES_URL = 'https://github.com/' + REPO_SLUG + '/releases';

  const I18n = window.RobinI18n;
  const Storage = window.RobinStorage;

  let activeTab = 'top';
  let latestReleaseData = null;
  let lastRunSignature = '';
  let lastRunTime = 0;

  const els = {};

  function cacheElements() {
    els.navUsername = document.getElementById('nav-username');
    els.navRank = document.getElementById('nav-rank');
    els.archerProfileBtn = document.getElementById('archer-profile-btn');
    els.navPlayBtn = document.getElementById('nav-play-btn');
    els.heroUsername = document.getElementById('hero-username');
    els.heroRankName = document.getElementById('hero-rank-name');
    els.heroRankNext = document.getElementById('hero-rank-next');
    els.heroRankFill = document.getElementById('hero-rank-fill');
    els.heroPlayBtn = document.getElementById('hero-play-btn');
    els.previewPlayBtn = document.getElementById('preview-play-btn');
    els.heroVersionChip = document.getElementById('hero-version-chip');

    els.statBestScore = document.getElementById('stat-best-score');
    els.statBestDistance = document.getElementById('stat-best-distance');
    els.statTotalCoins = document.getElementById('stat-total-coins');
    els.statTotalRuns = document.getElementById('stat-total-runs');

    els.topTbody = document.getElementById('top-scores-tbody');
    els.topEmpty = document.getElementById('top-empty-state');
    els.recentTbody = document.getElementById('recent-runs-tbody');
    els.recentEmpty = document.getElementById('recent-empty-state');
    els.resetStatsBtn = document.getElementById('reset-stats-btn');

    els.releaseVersionBadge = document.getElementById('release-version-badge');
    els.releaseDateText = document.getElementById('release-date-text');
    els.releaseNotesLink = document.getElementById('release-notes-link');
    els.downloadsGrid = document.getElementById('downloads-grid');

    els.modal = document.getElementById('username-modal');
    els.modalTitle = document.getElementById('modal-title');
    els.modalCloseBtn = document.getElementById('modal-close-btn');
    els.usernameForm = document.getElementById('username-form');
    els.usernameInput = document.getElementById('username-input');
    els.usernameError = document.getElementById('username-error');
    els.randomNameBtn = document.getElementById('random-name-btn');
    els.savedProfilesWrap = document.getElementById('saved-profiles-wrap');
    els.savedProfilesList = document.getElementById('saved-profiles-list');

    els.gameStage = document.getElementById('game-stage');
    els.gameFrameWrap = document.getElementById('game-frame-wrap');
    els.gameLoading = document.getElementById('game-loading');
    els.stageUsername = document.getElementById('stage-username');
    els.stageBestScore = document.getElementById('stage-best-score');
    els.stageFullscreenBtn = document.getElementById('stage-fullscreen-btn');
    els.stageExitBtn = document.getElementById('stage-exit-btn');

    els.toastContainer = document.getElementById('toast-container');
  }

  /* ---- Formatting Helpers ---- */
  function formatNumber(n) {
    return (Number(n) || 0).toLocaleString();
  }

  function formatDate(ts) {
    try {
      return new Intl.DateTimeFormat(I18n.getLang(), {
        month: 'short',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit'
      }).format(new Date(ts));
    } catch (_) {
      return new Date(ts).toLocaleDateString();
    }
  }

  function formatBytes(bytes) {
    if (!bytes || bytes <= 0) return '';
    const mb = bytes / (1024 * 1024);
    return mb >= 1 ? mb.toFixed(1) + ' MB' : Math.round(bytes / 1024) + ' KB';
  }

  /* ---- Localization ---- */
  function applyTranslations() {
    document.querySelectorAll('[data-i18n]').forEach((node) => {
      const key = node.getAttribute('data-i18n');
      node.textContent = I18n.t(key);
    });
    if (els.usernameInput) {
      els.usernameInput.placeholder = I18n.t('modal_input_placeholder');
    }
    document.querySelectorAll('.lang-btn').forEach((btn) => {
      btn.classList.toggle('active', btn.getAttribute('data-lang') === I18n.getLang());
    });
    renderDashboard();
    renderDownloads(latestReleaseData);
  }

  /* ---- Dashboard Rendering ---- */
  function renderDashboard() {
    const activeUser = Storage.getActiveUser() || 'Archer';
    const stats = Storage.getProfileStats(activeUser);
    const rank = Storage.getRankInfo(stats.bestScore);
    const rankTitle = I18n.t(rank.current.key);

    els.navUsername.textContent = activeUser;
    els.navRank.textContent = rankTitle;
    els.heroUsername.textContent = activeUser;
    els.heroRankName.textContent = rankTitle;
    els.stageUsername.textContent = activeUser;
    els.stageBestScore.textContent = formatNumber(stats.bestScore);

    if (rank.next) {
      els.heroRankNext.textContent = I18n.t('rank_next', {
        rank: I18n.t(rank.next.key),
        pts: formatNumber(rank.next.minScore)
      });
    } else {
      els.heroRankNext.textContent = I18n.t('rank_max');
    }
    els.heroRankFill.style.width = rank.progressPct + '%';

    els.statBestScore.textContent = formatNumber(stats.bestScore);
    els.statBestDistance.textContent = Math.floor(stats.bestDistance) + 'm';
    els.statTotalCoins.textContent = formatNumber(stats.totalCoins);
    els.statTotalRuns.textContent = formatNumber(stats.totalRuns);

    renderTopScores(activeUser);
    renderRecentRuns(activeUser);
  }

  function renderTopScores(activeUser) {
    const runs = Storage.getTopRuns(15);
    els.topTbody.textContent = '';
    els.topEmpty.hidden = runs.length > 0;

    runs.forEach((run, idx) => {
      const tr = document.createElement('tr');
      if (run.username === activeUser) tr.className = 'active-user-row';

      const medalClass = idx === 0 ? 'gold' : (idx === 1 ? 'silver' : (idx === 2 ? 'bronze' : ''));
      const rankTd = document.createElement('td');
      const badge = document.createElement('span');
      badge.className = 'rank-medal ' + medalClass;
      badge.textContent = '#' + (idx + 1);
      rankTd.appendChild(badge);
      tr.appendChild(rankTd);

      const userTd = document.createElement('td');
      userTd.textContent = run.username;
      tr.appendChild(userTd);

      const scoreTd = document.createElement('td');
      scoreTd.className = 'score-cell';
      scoreTd.textContent = formatNumber(run.score);
      tr.appendChild(scoreTd);

      const distTd = document.createElement('td');
      distTd.textContent = Math.floor(run.distance) + 'm';
      tr.appendChild(distTd);

      const coinsTd = document.createElement('td');
      coinsTd.textContent = '⭐ ' + formatNumber(run.coins);
      tr.appendChild(coinsTd);

      const dateTd = document.createElement('td');
      dateTd.textContent = formatDate(run.timestamp);
      tr.appendChild(dateTd);

      els.topTbody.appendChild(tr);
    });
  }

  function renderRecentRuns(activeUser) {
    const runs = Storage.getRecentRuns(15);
    els.recentTbody.textContent = '';
    els.recentEmpty.hidden = runs.length > 0;

    runs.forEach((run) => {
      const tr = document.createElement('tr');
      if (run.username === activeUser) tr.className = 'active-user-row';

      const userTd = document.createElement('td');
      userTd.textContent = run.username;
      tr.appendChild(userTd);

      const scoreTd = document.createElement('td');
      scoreTd.className = 'score-cell';
      scoreTd.textContent = formatNumber(run.score);
      tr.appendChild(scoreTd);

      const distTd = document.createElement('td');
      distTd.textContent = Math.floor(run.distance) + 'm';
      tr.appendChild(distTd);

      const coinsTd = document.createElement('td');
      coinsTd.textContent = '⭐ ' + formatNumber(run.coins);
      tr.appendChild(coinsTd);

      const dateTd = document.createElement('td');
      dateTd.textContent = formatDate(run.timestamp);
      tr.appendChild(dateTd);

      els.recentTbody.appendChild(tr);
    });
  }

  /* ---- Username Modal ---- */
  function openUsernameModal(allowClose) {
    els.modalCloseBtn.hidden = !allowClose;
    els.modalTitle.textContent = I18n.t(allowClose ? 'modal_switch_title' : 'modal_welcome_title');
    els.usernameError.hidden = true;
    els.usernameInput.value = Storage.getActiveUser() || '';

    const saved = Storage.getSavedUsernames();
    els.savedProfilesList.textContent = '';
    if (saved.length > 0) {
      els.savedProfilesWrap.hidden = false;
      saved.slice(0, 6).forEach((name) => {
        const chip = document.createElement('button');
        chip.type = 'button';
        chip.className = 'profile-chip';
        chip.textContent = '🏹 ' + name;
        chip.addEventListener('click', () => {
          els.usernameInput.value = name;
          els.usernameInput.focus();
        });
        els.savedProfilesList.appendChild(chip);
      });
    } else {
      els.savedProfilesWrap.hidden = true;
    }

    els.modal.hidden = false;
    setTimeout(() => els.usernameInput.focus(), 40);
  }

  function closeUsernameModal() {
    els.modal.hidden = true;
  }

  /* ---- Embedded Game Stage ---- */
  function openGameStage() {
    if (!Storage.getActiveUser()) {
      openUsernameModal(false);
      return;
    }
    els.gameStage.hidden = false;
    document.body.style.overflow = 'hidden';
    els.gameLoading.hidden = false;

    const existing = els.gameFrameWrap.querySelector('iframe');
    if (existing) existing.remove();

    const iframe = document.createElement('iframe');
    iframe.src = 'play/index.html';
    iframe.title = 'RobinRunner 3D Web Game';
    iframe.setAttribute('allow', 'autoplay; fullscreen; gamepad');
    iframe.setAttribute('allowfullscreen', 'true');
    iframe.addEventListener('load', () => {
      els.gameLoading.hidden = true;
      try {
        iframe.contentWindow.focus();
      } catch (_) {}
    });
    els.gameFrameWrap.appendChild(iframe);
  }

  function closeGameStage() {
    if (document.fullscreenElement) {
      document.exitFullscreen().catch(() => {});
    }
    const existing = els.gameFrameWrap.querySelector('iframe');
    if (existing) existing.remove();
    els.gameStage.hidden = true;
    document.body.style.overflow = '';
    renderDashboard();
  }

  function toggleStageFullscreen() {
    if (!document.fullscreenElement) {
      els.gameStage.requestFullscreen().catch(() => {});
    } else {
      document.exitFullscreen().catch(() => {});
    }
  }

  /* ---- Godot <-> Web postMessage Bridge ---- */
  function handleGameMessage(event) {
    if (event.origin !== window.location.origin) return;
    const data = event.data;
    if (!data || typeof data !== 'object') return;
    if (data.type !== 'robinrunner:run_complete') return;

    const sig = [data.score, data.distance, data.coins].join(':');
    const now = Date.now();
    if (sig === lastRunSignature && now - lastRunTime < 1500) return;
    lastRunSignature = sig;
    lastRunTime = now;

    const result = Storage.recordRun(data);
    renderDashboard();

    if (result.isNewBest) {
      showToast(I18n.t('toast_new_best', {
        score: formatNumber(result.entry.score),
        dist: Math.floor(result.entry.distance)
      }));
    } else {
      showToast(I18n.t('toast_run_saved', {
        score: formatNumber(result.entry.score),
        dist: Math.floor(result.entry.distance),
        coins: formatNumber(result.entry.coins)
      }));
    }
  }

  /* ---- GitHub Releases Live Downloads ---- */
  async function fetchLatestRelease() {
    try {
      const resp = await fetch(LATEST_RELEASE_API, {
        headers: { Accept: 'application/vnd.github+json' }
      });
      if (!resp.ok) throw new Error('HTTP ' + resp.status);
      latestReleaseData = await resp.json();
    } catch (_) {
      latestReleaseData = null;
    }
    renderDownloads(latestReleaseData);
  }

  function renderDownloads(release) {
    const tag = (release && release.tag_name) || 'v0.2.0';
    els.heroVersionChip.textContent = tag;
    els.releaseVersionBadge.textContent = tag;
    els.releaseNotesLink.href = (release && release.html_url) || RELEASES_URL;

    if (release && release.published_at) {
      try {
        els.releaseDateText.textContent = new Intl.DateTimeFormat(I18n.getLang(), {
          year: 'numeric',
          month: 'short',
          day: 'numeric'
        }).format(new Date(release.published_at));
      } catch (_) {
        els.releaseDateText.textContent = '';
      }
    } else {
      els.releaseDateText.textContent = '';
    }

    const assets = (release && Array.isArray(release.assets)) ? release.assets : [];
    const findAsset = (re) => assets.find((a) => re.test(a.name));

    const platforms = [
      { key: 'dl_linux', icon: '🐧', asset: findAsset(/linux.*\.zip$/i) },
      { key: 'dl_windows', icon: '🪟', asset: findAsset(/windows.*\.zip$/i) },
      { key: 'dl_android', icon: '🤖', asset: findAsset(/\.apk$/i) }
    ];

    els.downloadsGrid.textContent = '';
    platforms.forEach((p) => {
      const tile = document.createElement('div');
      tile.className = 'download-tile';

      const head = document.createElement('div');
      head.className = 'download-tile-head';

      const icon = document.createElement('div');
      icon.className = 'download-platform-icon';
      icon.setAttribute('aria-hidden', 'true');
      icon.textContent = p.icon;

      const title = document.createElement('h3');
      title.textContent = I18n.t(p.key);

      head.appendChild(icon);
      head.appendChild(title);
      tile.appendChild(head);

      const meta = document.createElement('div');
      meta.className = 'download-file-meta';
      if (p.asset) {
        const sizeStr = formatBytes(p.asset.size);
        meta.textContent = p.asset.name + (sizeStr ? ' • ' + sizeStr : '');
      } else {
        meta.textContent = I18n.t('dl_fallback_note');
      }
      tile.appendChild(meta);

      const link = document.createElement('a');
      link.className = 'btn btn-primary btn-sm';
      link.href = p.asset ? p.asset.browser_download_url : RELEASES_URL;
      link.target = '_blank';
      link.rel = 'noopener noreferrer';
      link.textContent = '⬇ ' + I18n.t('dl_download');
      tile.appendChild(link);

      els.downloadsGrid.appendChild(tile);
    });
  }

  /* ---- Toast Notifications ---- */
  function showToast(message) {
    const toast = document.createElement('div');
    toast.className = 'toast';
    toast.textContent = message;
    els.toastContainer.appendChild(toast);
    setTimeout(() => {
      toast.style.opacity = '0';
      toast.style.transition = 'opacity 0.3s ease';
      setTimeout(() => toast.remove(), 320);
    }, 4200);
  }

  /* ---- Tab Switching ---- */
  function switchTab(tabName) {
    activeTab = tabName;
    document.querySelectorAll('.tab-btn').forEach((btn) => {
      const isCurrent = btn.getAttribute('data-tab') === tabName;
      btn.classList.toggle('active', isCurrent);
      btn.setAttribute('aria-selected', String(isCurrent));
    });
    ['top', 'recent', 'global'].forEach((id) => {
      const panel = document.getElementById('tab-panel-' + id);
      if (panel) panel.hidden = id !== activeTab;
    });
  }

  /* ---- Event Wiring ---- */
  function bindEvents() {
    document.querySelectorAll('.lang-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        I18n.setLang(btn.getAttribute('data-lang'));
        applyTranslations();
      });
    });

    document.querySelectorAll('.tab-btn').forEach((btn) => {
      btn.addEventListener('click', () => switchTab(btn.getAttribute('data-tab')));
    });

    els.archerProfileBtn.addEventListener('click', () => openUsernameModal(true));
    els.modalCloseBtn.addEventListener('click', closeUsernameModal);
    els.randomNameBtn.addEventListener('click', () => {
      els.usernameInput.value = Storage.pickRandomName();
      els.usernameError.hidden = true;
      els.usernameInput.focus();
    });

    els.usernameForm.addEventListener('submit', (e) => {
      e.preventDefault();
      const res = Storage.setActiveUser(els.usernameInput.value);
      if (!res.ok) {
        els.usernameError.textContent = I18n.t(res.errorKey);
        els.usernameError.hidden = false;
        return;
      }
      els.usernameError.hidden = true;
      closeUsernameModal();
      renderDashboard();
      showToast(I18n.t('toast_profile_saved', { name: res.value }));
    });

    els.navPlayBtn.addEventListener('click', openGameStage);
    els.heroPlayBtn.addEventListener('click', openGameStage);
    els.previewPlayBtn.addEventListener('click', openGameStage);
    els.stageExitBtn.addEventListener('click', closeGameStage);
    els.stageFullscreenBtn.addEventListener('click', toggleStageFullscreen);

    els.resetStatsBtn.addEventListener('click', () => {
      if (window.confirm(I18n.t('confirm_reset'))) {
        Storage.clearScores();
        renderDashboard();
      }
    });

    window.addEventListener('message', handleGameMessage);
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && !els.modal.hidden && !els.modalCloseBtn.hidden) {
        closeUsernameModal();
      }
    });
  }

  /* ---- Bootstrap ---- */
  function init() {
    cacheElements();
    bindEvents();
    document.documentElement.lang = I18n.getLang();
    applyTranslations();
    fetchLatestRelease();

    if (!Storage.getActiveUser()) {
      openUsernameModal(false);
    }
  }

  document.addEventListener('DOMContentLoaded', init);
})();
