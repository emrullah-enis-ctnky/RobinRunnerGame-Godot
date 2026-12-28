/* RobinRunner Web Portal — Local Archer Profile & Score Storage Layer
   Designed with a clean adapter interface so a global leaderboard backend can plug in later. */
(function (global) {
  'use strict';

  const STORAGE_KEY = 'robinrunner_portal_state_v1';
  const MAX_HISTORY = 50;

  const RANK_TIERS = [
    { key: 'rank_0', minScore: 0 },
    { key: 'rank_1', minScore: 500 },
    { key: 'rank_2', minScore: 1500 },
    { key: 'rank_3', minScore: 3500 },
    { key: 'rank_4', minScore: 7000 },
    { key: 'rank_5', minScore: 12000 }
  ];

  const RANDOM_NAMES = [
    'SwiftOak', 'EmberBow', 'PineFletcher', 'MossArrow',
    'BriarShot', 'CedarWind', 'HawkSight', 'FernStrider',
    'RowanQuiver', 'SpruceDash', 'WillowSpark', 'AshRunner'
  ];

  function createEmptyState() {
    return {
      activeUser: '',
      profiles: {},
      runs: []
    };
  }

  function loadState() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (!raw) return createEmptyState();
      const parsed = JSON.parse(raw);
      return {
        activeUser: typeof parsed.activeUser === 'string' ? parsed.activeUser : '',
        profiles: parsed.profiles && typeof parsed.profiles === 'object' ? parsed.profiles : {},
        runs: Array.isArray(parsed.runs) ? parsed.runs : []
      };
    } catch (_) {
      return createEmptyState();
    }
  }

  function saveState(state) {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (_) {}
  }

  function sanitizeUsername(raw) {
    return String(raw || '').trim().replace(/\s+/g, ' ');
  }

  function validateUsername(raw) {
    const clean = sanitizeUsername(raw);
    if (clean.length < 2) {
      return { ok: false, errorKey: 'err_name_short', value: clean };
    }
    if (clean.length > 20 || !/^[\p{L}\p{N}_ -]+$/u.test(clean)) {
      return { ok: false, errorKey: 'err_name_chars', value: clean };
    }
    return { ok: true, errorKey: '', value: clean };
  }

  function setActiveUser(rawName) {
    const check = validateUsername(rawName);
    if (!check.ok) return check;
    const state = loadState();
    const name = check.value;
    state.activeUser = name;
    if (!state.profiles[name]) {
      state.profiles[name] = {
        username: name,
        bestScore: 0,
        bestDistance: 0,
        totalCoins: 0,
        totalRuns: 0,
        createdAt: Date.now()
      };
    }
    saveState(state);
    return { ok: true, value: name };
  }

  function getActiveUser() {
    return loadState().activeUser;
  }

  function getSavedUsernames() {
    const state = loadState();
    return Object.keys(state.profiles).sort((a, b) => {
      return (state.profiles[b].bestScore || 0) - (state.profiles[a].bestScore || 0);
    });
  }

  function getProfileStats(username) {
    const state = loadState();
    const name = username || state.activeUser;
    const base = state.profiles[name] || {
      username: name || 'Archer',
      bestScore: 0,
      bestDistance: 0,
      totalCoins: 0,
      totalRuns: 0
    };
    return Object.assign({}, base);
  }

  function recordRun(payload) {
    const state = loadState();
    const name = state.activeUser || 'Archer';
    if (!state.profiles[name]) {
      state.profiles[name] = {
        username: name,
        bestScore: 0,
        bestDistance: 0,
        totalCoins: 0,
        totalRuns: 0,
        createdAt: Date.now()
      };
    }

    const score = Math.max(0, Math.round(Number(payload.score) || 0));
    const distance = Math.max(0, Math.round((Number(payload.distance) || 0) * 10) / 10);
    const coins = Math.max(0, Math.round(Number(payload.coins) || 0));

    const profile = state.profiles[name];
    const isNewBest = score > profile.bestScore && score > 0;
    profile.bestScore = Math.max(profile.bestScore, score);
    profile.bestDistance = Math.max(profile.bestDistance, distance);
    profile.totalCoins += coins;
    profile.totalRuns += 1;

    const entry = {
      id: Date.now() + '-' + Math.random().toString(36).slice(2, 7),
      username: name,
      score: score,
      distance: distance,
      coins: coins,
      timestamp: Date.now()
    };

    state.runs.unshift(entry);
    if (state.runs.length > MAX_HISTORY) {
      state.runs = state.runs.slice(0, MAX_HISTORY);
    }

    saveState(state);
    return { entry, profile, isNewBest };
  }

  function getTopRuns(limit) {
    const state = loadState();
    return state.runs
      .slice()
      .sort((a, b) => b.score - a.score || b.distance - a.distance)
      .slice(0, limit || 15);
  }

  function getRecentRuns(limit) {
    const state = loadState();
    return state.runs.slice(0, limit || 15);
  }

  function getRankInfo(bestScore) {
    const score = Number(bestScore) || 0;
    let currentIdx = 0;
    for (let i = 0; i < RANK_TIERS.length; i++) {
      if (score >= RANK_TIERS[i].minScore) {
        currentIdx = i;
      }
    }
    const current = RANK_TIERS[currentIdx];
    const next = RANK_TIERS[currentIdx + 1] || null;
    let progressPct = 100;
    if (next) {
      const span = Math.max(1, next.minScore - current.minScore);
      progressPct = Math.min(100, Math.max(0, Math.round(((score - current.minScore) / span) * 100)));
    }
    return { current, next, progressPct };
  }

  function pickRandomName() {
    const idx = Math.floor(Math.random() * RANDOM_NAMES.length);
    return RANDOM_NAMES[idx];
  }

  function clearScores() {
    const state = loadState();
    state.runs = [];
    Object.keys(state.profiles).forEach((name) => {
      state.profiles[name].bestScore = 0;
      state.profiles[name].bestDistance = 0;
      state.profiles[name].totalCoins = 0;
      state.profiles[name].totalRuns = 0;
    });
    saveState(state);
  }

  global.RobinStorage = {
    validateUsername,
    setActiveUser,
    getActiveUser,
    getSavedUsernames,
    getProfileStats,
    recordRun,
    getTopRuns,
    getRecentRuns,
    getRankInfo,
    pickRandomName,
    clearScores
  };
})(window);
