/* RobinRunner Web Portal — Clean Minimal Application Controller */
(function () {
  'use strict';

  const REPO_SLUG = 'emrullah-enis-ctnky/RobinRunnerGame-Godot';
  const LATEST_RELEASE_API = 'https://api.github.com/repos/' + REPO_SLUG + '/releases/latest';
  const RELEASES_URL = 'https://github.com/' + REPO_SLUG + '/releases';

  const I18n = window.RobinI18n;
  const Storage = window.RobinStorage;

  let latestReleaseData = null;
  let lastRunSignature = '';
  let lastRunTime = 0;

  const els = {};

  function cacheElements() {
    els.navUsername = document.getElementById('nav-username');
    els.archerProfileBtn = document.getElementById('archer-profile-btn');
    els.heroUsername = document.getElementById('hero-username');
    els.heroRankName = document.getElementById('hero-rank-name');
    els.heroPlayBtn = document.getElementById('hero-play-btn');
    els.previewPlayBtn = document.getElementById('preview-play-btn');
    els.controlsOpenBtn = document.getElementById('controls-open-btn');

    els.statBestScore = document.getElementById('stat-best-score');
    els.statBestDistance = document.getElementById('stat-best-distance');
    els.statTotalCoins = document.getElementById('stat-total-coins');
    els.statTotalRuns = document.getElementById('stat-total-runs');

    els.scoresTableWrap = document.getElementById('scores-table-wrap');
    els.topTbody = document.getElementById('top-scores-tbody');
    els.scoresEmpty = document.getElementById('scores-empty');
    els.resetStatsBtn = document.getElementById('reset-stats-btn');

    els.releaseVersionBadge = document.getElementById('release-version-badge');
    els.downloadLinks = document.getElementById('download-links');

    els.modal = document.getElementById('username-modal');
    els.modalTitle = document.getElementById('modal-title');
    els.modalCloseBtn = document.getElementById('modal-close-btn');
    els.usernameForm = document.getElementById('username-form');
    els.usernameInput = document.getElementById('username-input');
    els.usernameError = document.getElementById('username-error');
    els.randomNameBtn = document.getElementById('random-name-btn');
    els.savedProfilesWrap = document.getElementById('saved-profiles-wrap');
    els.savedProfilesList = document.getElementById('saved-profiles-list');

    els.controlsModal = document.getElementById('controls-modal');
    els.controlsCloseBtn = document.getElementById('controls-close-btn');

    els.gameStage = document.getElementById('game-stage');
    els.gameFrameWrap = document.getElementById('game-frame-wrap');
    els.gameLoading = document.getElementById('game-loading');
    els.stageUsername = document.getElementById('stage-username');
    els.stageBestScore = document.getElementById('stage-best-score');
    els.stageFullscreenBtn = document.getElementById('stage-fullscreen-btn');
    els.stageExitBtn = document.getElementById('stage-exit-btn');

    els.toastContainer = document.getElementById('toast-container');
  }

  function formatNumber(n) {
    return (Number(n) || 0).toLocaleString();
  }

  function applyTranslations() {
    document.querySelectorAll('[data-i18n]').forEach((node) => {
      node.textContent = I18n.t(node.getAttribute('data-i18n'));
    });
    if (els.usernameInput) {
      els.usernameInput.placeholder = I18n.t('modal_placeholder');
    }
    document.querySelectorAll('.lang-btn').forEach((btn) => {
      btn.classList.toggle('active', btn.getAttribute('data-lang') === I18n.getLang());
    });
    renderDashboard();
    renderDownloads(latestReleaseData);
  }

  function renderDashboard() {
    const activeUser = Storage.getActiveUser() || 'Archer';
    const stats = Storage.getProfileStats(activeUser);
    const rank = Storage.getRankInfo(stats.bestScore);

    els.navUsername.textContent = activeUser;
    els.heroUsername.textContent = activeUser;
    els.heroRankName.textContent = I18n.t(rank.current.key);
    els.stageUsername.textContent = activeUser;
    els.stageBestScore.textContent = formatNumber(stats.bestScore);

    els.statBestScore.textContent = formatNumber(stats.bestScore);
    els.statBestDistance.textContent = Math.floor(stats.bestDistance) + 'm';
    els.statTotalCoins.textContent = formatNumber(stats.totalCoins);
    els.statTotalRuns.textContent = formatNumber(stats.totalRuns);

    renderScores(activeUser);
  }

  function renderScores(activeUser) {
    const runs = Storage.getTopRuns(8);
    els.topTbody.textContent = '';

    const hasRuns = runs.length > 0;
    els.scoresTableWrap.hidden = !hasRuns;
    els.scoresEmpty.hidden = hasRuns;
    els.resetStatsBtn.hidden = !hasRuns;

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

      els.topTbody.appendChild(tr);
    });
  }

  /* ---- Modals ---- */
  function openUsernameModal(allowClose) {
    els.modalCloseBtn.hidden = !allowClose;
    els.modalTitle.textContent = I18n.t(allowClose ? 'modal_switch_title' : 'modal_welcome_title');
    els.usernameError.hidden = true;
    els.usernameInput.value = Storage.getActiveUser() || '';

    const saved = Storage.getSavedUsernames();
    els.savedProfilesList.textContent = '';
    if (saved.length > 0) {
      els.savedProfilesWrap.hidden = false;
      saved.slice(0, 5).forEach((name) => {
        const chip = document.createElement('button');
        chip.type = 'button';
        chip.className = 'profile-chip';
        chip.textContent = name;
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
    document.body.classList.add('in-game');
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
      try { iframe.contentWindow.focus(); } catch (_) {}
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
    document.body.classList.remove('in-game');
    renderDashboard();
  }

  function handleGameMessage(event) {
    if (event.origin !== window.location.origin) return;
    const data = event.data;
    if (!data || data.type !== 'robinrunner:run_complete') return;

    const sig = [data.score, data.distance, data.coins].join(':');
    const now = Date.now();
    if (sig === lastRunSignature && now - lastRunTime < 1500) return;
    lastRunSignature = sig;
    lastRunTime = now;

    const result = Storage.recordRun(data);
    renderDashboard();

    showToast(I18n.t(result.isNewBest ? 'toast_new_best' : 'toast_run_saved', {
      score: formatNumber(result.entry.score),
      dist: Math.floor(result.entry.distance)
    }));
  }

  /* ---- Compact Downloads Bar ---- */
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
    els.releaseVersionBadge.textContent = (release && release.tag_name) || 'v0.2.0';
    const assets = (release && Array.isArray(release.assets)) ? release.assets : [];
    const findAsset = (re) => assets.find((a) => re.test(a.name));

    const items = [
      { key: 'dl_linux', icon: '🐧', asset: findAsset(/linux.*\.zip$/i) },
      { key: 'dl_windows', icon: '🪟', asset: findAsset(/windows.*\.zip$/i) },
      { key: 'dl_android', icon: '🤖', asset: findAsset(/\.apk$/i) }
    ];

    els.downloadLinks.textContent = '';
    items.forEach((item) => {
      const a = document.createElement('a');
      a.className = 'dl-chip';
      a.href = item.asset ? item.asset.browser_download_url : RELEASES_URL;
      a.target = '_blank';
      a.rel = 'noopener noreferrer';
      a.textContent = item.icon + ' ' + I18n.t(item.key);
      els.downloadLinks.appendChild(a);
    });
  }

  function showToast(message) {
    const toast = document.createElement('div');
    toast.className = 'toast';
    toast.textContent = message;
    els.toastContainer.appendChild(toast);
    setTimeout(() => {
      toast.style.opacity = '0';
      toast.style.transition = 'opacity 0.25s ease';
      setTimeout(() => toast.remove(), 260);
    }, 3600);
  }

  function bindEvents() {
    document.querySelectorAll('.lang-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        I18n.setLang(btn.getAttribute('data-lang'));
        applyTranslations();
      });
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

    els.controlsOpenBtn.addEventListener('click', () => { els.controlsModal.hidden = false; });
    els.controlsCloseBtn.addEventListener('click', () => { els.controlsModal.hidden = true; });
    els.controlsModal.addEventListener('click', (e) => {
      if (e.target === els.controlsModal) els.controlsModal.hidden = true;
    });

    els.heroPlayBtn.addEventListener('click', openGameStage);
    els.previewPlayBtn.addEventListener('click', openGameStage);
    els.stageExitBtn.addEventListener('click', closeGameStage);
    els.stageFullscreenBtn.addEventListener('click', () => {
      if (!document.fullscreenElement) {
        els.gameStage.requestFullscreen().catch(() => {});
      } else {
        document.exitFullscreen().catch(() => {});
      }
    });

    els.resetStatsBtn.addEventListener('click', () => {
      if (window.confirm(I18n.t('confirm_reset'))) {
        Storage.clearScores();
        renderDashboard();
      }
    });

    window.addEventListener('message', handleGameMessage);
    document.addEventListener('keydown', (e) => {
      if (e.key !== 'Escape') return;
      if (!els.controlsModal.hidden) els.controlsModal.hidden = true;
      else if (!els.modal.hidden && !els.modalCloseBtn.hidden) closeUsernameModal();
    });
  }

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
