/* RobinRunner Web Portal — Concise Trilingual Dictionary (EN / TR / DE) */
(function (global) {
  'use strict';

  const TRANSLATIONS = {
    en: {
      greeting_ready: 'Ready for the trail,',
      btn_play: 'PLAY NOW',
      btn_controls: 'CONTROLS',
      stat_best_score: 'BEST SCORE',
      stat_best_distance: 'BEST DISTANCE',
      stat_total_coins: 'COINS',
      stat_total_runs: 'RUNS',
      scores_title: 'HIGH SCORES',
      btn_reset: 'Reset',
      confirm_reset: 'Clear all saved local scores in this browser?',
      col_archer: 'Archer',
      col_score: 'Score',
      col_distance: 'Distance',
      col_coins: 'Coins',
      empty_scores: 'No runs yet. Play a round and your scores will appear here automatically.',
      dl_linux: 'Linux',
      dl_windows: 'Windows',
      dl_android: 'Android APK',
      modal_welcome_title: 'WELCOME, ARCHER',
      modal_switch_title: 'SWITCH ARCHER',
      modal_welcome_desc: 'Enter your name to personalize your camp and save your scores.',
      modal_placeholder: 'e.g. SwiftOak',
      modal_submit: 'START',
      err_name_short: 'Please enter at least 2 characters.',
      err_name_chars: 'Use letters, numbers, spaces, _ or - only.',
      ctrl_lanes: 'Switch Lanes',
      ctrl_jump: 'Jump',
      ctrl_duck: 'Duck / Fast-Fall',
      ctrl_shoot: 'Shoot Arrow',
      ctrl_pause: 'Pause',
      key_click: 'Click',
      ctrl_mobile_summary: 'Android: Swipe to move, jump, or duck • Double-tap to shoot',
      stage_best: 'Best:',
      btn_fullscreen: '⛶ Fullscreen',
      btn_back: '← Exit',
      stage_loading: 'Loading RobinRunner...',
      toast_new_best: '🏆 New Best: {score} pts ({dist}m)!',
      toast_run_saved: '🏹 Run saved: {score} pts • {dist}m',
      toast_profile_saved: 'Welcome, {name}!',
      rank_0: 'Woodland Novice',
      rank_1: 'Forest Scout',
      rank_2: 'Trail Ranger',
      rank_3: 'Flame Archer',
      rank_4: 'Master Marksman',
      rank_5: 'Legend of the Woods'
    },
    tr: {
      greeting_ready: 'Patikaya hazır mısın,',
      btn_play: 'HEMEN OYNA',
      btn_controls: 'KONTROLLER',
      stat_best_score: 'EN İYİ SKOR',
      stat_best_distance: 'EN UZUN MESAFE',
      stat_total_coins: 'SİKKE',
      stat_total_runs: 'KOŞU',
      scores_title: 'YÜKSEK SKORLAR',
      btn_reset: 'Sıfırla',
      confirm_reset: 'Bu tarayıcıdaki kayıtlı tüm yerel skorlar silinsin mi?',
      col_archer: 'Okçu',
      col_score: 'Skor',
      col_distance: 'Mesafe',
      col_coins: 'Sikke',
      empty_scores: 'Henüz kayıtlı koşu yok. Oyunu oynadığında skorların otomatik olarak burada görünür.',
      dl_linux: 'Linux',
      dl_windows: 'Windows',
      dl_android: 'Android APK',
      modal_welcome_title: 'HOŞ GELDİN OKÇU',
      modal_switch_title: 'OKÇU DEĞİŞTİR',
      modal_welcome_desc: 'Skorlarını takip etmek için Okçu Adını gir.',
      modal_placeholder: 'örn. HızlıMeşe',
      modal_submit: 'BAŞLA',
      err_name_short: 'Lütfen en az 2 karakter girin.',
      err_name_chars: 'Yalnızca harf, rakam, boşluk, _ veya - kullanın.',
      ctrl_lanes: 'Şerit Değiştir',
      ctrl_jump: 'Zıpla',
      ctrl_duck: 'Eğil / Hızlı İn',
      ctrl_shoot: 'Ok At',
      ctrl_pause: 'Duraklat',
      key_click: 'Tıkla',
      ctrl_mobile_summary: 'Android: Kaydırarak hareket et, zıpla, eğil • Çift dokunarak ok at',
      stage_best: 'Rekor:',
      btn_fullscreen: '⛶ Tam Ekran',
      btn_back: '← Çık',
      stage_loading: 'RobinRunner yükleniyor...',
      toast_new_best: '🏆 Yeni Rekor: {score} puan ({dist}m)!',
      toast_run_saved: '🏹 Koşu kaydedildi: {score} puan • {dist}m',
      toast_profile_saved: 'Hoş geldin, {name}!',
      rank_0: 'Orman Çaylağı',
      rank_1: 'Orman İzci',
      rank_2: 'Patika Korucusu',
      rank_3: 'Alev Okçusu',
      rank_4: 'Usta Nişancı',
      rank_5: 'Orman Efsanesi'
    },
    de: {
      greeting_ready: 'Bereit für den Pfad,',
      btn_play: 'JETZT SPIELEN',
      btn_controls: 'STEUERUNG',
      stat_best_score: 'BESTLEISTUNG',
      stat_best_distance: 'DISTANZ',
      stat_total_coins: 'MÜNZEN',
      stat_total_runs: 'LÄUFE',
      scores_title: 'HIGHSCORES',
      btn_reset: 'Zurücksetzen',
      confirm_reset: 'Alle lokal gespeicherten Highscores löschen?',
      col_archer: 'Schütze',
      col_score: 'Punkte',
      col_distance: 'Distanz',
      col_coins: 'Münzen',
      empty_scores: 'Noch keine Läufe. Spiele eine Runde und deine Punkte erscheinen automatisch hier.',
      dl_linux: 'Linux',
      dl_windows: 'Windows',
      dl_android: 'Android APK',
      modal_welcome_title: 'WILLKOMMEN, SCHÜTZE',
      modal_switch_title: 'SCHÜTZEN WECHSELN',
      modal_welcome_desc: 'Gib deinen Namen ein, um deine Punkte zu speichern.',
      modal_placeholder: 'z. B. EichenPfeil',
      modal_submit: 'STARTEN',
      err_name_short: 'Bitte mindestens 2 Zeichen eingeben.',
      err_name_chars: 'Nur Buchstaben, Zahlen, Leerzeichen, _ oder - verwenden.',
      ctrl_lanes: 'Spur wechseln',
      ctrl_jump: 'Springen',
      ctrl_duck: 'Ducken / Fast-Fall',
      ctrl_shoot: 'Pfeil schießen',
      ctrl_pause: 'Pause',
      key_click: 'Klick',
      ctrl_mobile_summary: 'Android: Wischen zum Bewegen, Springen, Ducken • Doppeltippen zum Schießen',
      stage_best: 'Rekord:',
      btn_fullscreen: '⛶ Vollbild',
      btn_back: '← Zurück',
      stage_loading: 'RobinRunner wird geladen...',
      toast_new_best: '🏆 Neuer Rekord: {score} Pkt. ({dist}m)!',
      toast_run_saved: '🏹 Lauf gespeichert: {score} Pkt. • {dist}m',
      toast_profile_saved: 'Willkommen, {name}!',
      rank_0: 'Wald-Neuling',
      rank_1: 'Wald-Späher',
      rank_2: 'Pfad-Waldläufer',
      rank_3: 'Flammenschütze',
      rank_4: 'Meisterschütze',
      rank_5: 'Legende des Waldes'
    }
  };

  const LANG_KEY = 'robinrunner_portal_lang';
  let currentLang = detectInitialLang();

  function detectInitialLang() {
    try {
      const saved = localStorage.getItem(LANG_KEY);
      if (saved && TRANSLATIONS[saved]) return saved;
    } catch (_) {}
    const nav = (navigator.language || 'en').slice(0, 2).toLowerCase();
    return TRANSLATIONS[nav] ? nav : 'en';
  }

  function setLang(lang) {
    if (!TRANSLATIONS[lang]) return;
    currentLang = lang;
    try {
      localStorage.setItem(LANG_KEY, lang);
    } catch (_) {}
    document.documentElement.lang = lang;
  }

  function getLang() {
    return currentLang;
  }

  function t(key, vars) {
    const dict = TRANSLATIONS[currentLang] || TRANSLATIONS.en;
    let text = dict[key] !== undefined ? dict[key] : (TRANSLATIONS.en[key] || key);
    if (vars) {
      Object.keys(vars).forEach((k) => {
        text = text.replace(new RegExp('\\{' + k + '\\}', 'g'), String(vars[k]));
      });
    }
    return text;
  }

  global.RobinI18n = { t, setLang, getLang };
})(window);
