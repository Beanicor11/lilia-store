(function () {
  'use strict';

  // Configure your Supabase project credentials here (or inject via build/env)
  var SUPABASE_URL = window.LILIA_SUPABASE_URL || 'https://uknqzsnfmxecidsxmwzu.supabase.co';
  var SUPABASE_KEY = window.LILIA_SUPABASE_ANON_KEY || 'sb_publishable_W1alpu_h7_ujjALhXkx6Jg_UH3TfWTb';
  var SESSION_KEY = 'lilia_store_owner_session';

  if (!window.supabase || !window.supabase.createClient) {
    console.error('Supabase JS SDK failed to load.');
    return;
  }

  var client = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY, {
    auth: {
      storageKey: SESSION_KEY,
      autoRefreshToken: true,
      persistSession: true,
      detectSessionInUrl: false,
    },
  });

  window.liliaSupabase = client;

  window.liliaConfig = {
    isConfigured: function () {
      return SUPABASE_URL.indexOf('YOUR_PROJECT_REF') === -1 &&
        SUPABASE_KEY.indexOf('YOUR_SUPABASE_PUBLISHABLE') === -1;
    }
  };

  window.formatPeso = function (value) {
    var num = Number(value || 0);
    return '₱' + num.toLocaleString('en-PH', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    });
  };

  window.formatDate = function (value) {
    if (!value) return '—';
    var d = new Date(value);
    if (isNaN(d.getTime())) return String(value);
    return d.toLocaleDateString('en-PH', { year: 'numeric', month: 'short', day: 'numeric' });
  };

  window.formatDateTime = function (value) {
    if (!value) return '—';
    var d = new Date(value);
    if (isNaN(d.getTime())) return String(value);
    return d.toLocaleString('en-PH', {
      year: 'numeric', month: 'short', day: 'numeric',
      hour: 'numeric', minute: '2-digit'
    });
  };

  window.escapeHtml = function (str) {
    return String(str == null ? '' : str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  };

  window.requireOwnerSession = async function () {
    var sessionRes = await client.auth.getSession();
    var session = sessionRes.data && sessionRes.data.session;
    if (!session) {
      window.location.href = 'login.html';
      return null;
    }

    var profileRes = await client
      .from('profiles')
      .select('id, full_name, email, role, active')
      .eq('id', session.user.id)
      .maybeSingle();

    var profile = profileRes.data;
    if (!profile || !profile.active || profile.role !== 'owner') {
      await client.auth.signOut();
      window.location.href = 'login.html?error=owner_only';
      return null;
    }
    return { session: session, profile: profile };
  };

  window.subscribeStoreRealtime = function (tables, onChange) {
    var channel = client.channel('lilia-store-owner-live');
    tables.forEach(function (table) {
      channel.on(
        'postgres_changes',
        { event: '*', schema: 'public', table: table },
        function (payload) {
          onChange(table, payload);
        }
      );
    });
    channel.subscribe();
    return channel;
  };
})();
