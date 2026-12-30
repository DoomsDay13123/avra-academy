(() => {
  'use strict';
  const SUPABASE_URL = 'https://krejbkvbfcjuifanunjn.supabase.co';
  const SUPABASE_KEY = 'sb_publishable_T4XmUGZRynA7-eKWwNsiNw__e8Xe4CJ';
  const $ = id => document.getElementById(id);
  const modal = $('avraAdminBackdrop');
  if (!modal || !window.supabase?.createClient) {
    console.error('AVRA admin authentication could not initialize.');
    return;
  }
  const client = window.supabase.createClient(SUPABASE_URL, SUPABASE_KEY);
  const login = $('avraAdminLogin');
  const warning = $('avraAdminWarning');
  const demoContent = $('avraAdminContent');
  if (warning) warning.hidden = true;
  if (demoContent) demoContent.hidden = true;
  login.innerHTML = `
    <div class="avra-admin-auth">
      <p id="avraAuthIntro">Entre com o e-mail autorizado da administração. Enviaremos um link seguro de acesso.</p>
      <label for="avraAdminEmail" style="display:block;margin:16px 0 7px">E-mail de administrador</label>
      <div class="avra-admin-login">
        <input id="avraAdminEmail" type="email" autocomplete="email" placeholder="support1.arva@atomicmail.io" style="flex:1;min-width:0" />
        <button class="primary" id="avraAdminSendLink" type="button">Enviar link de acesso</button>
      </div>
      <p class="avra-admin-muted" id="avraAuthStatus" role="status" aria-live="polite">Acesso protegido por autenticação segura.</p>
    </div>`;
  const status = (message, kind='') => {
    const el = $('avraAuthStatus');
    if (el) { el.textContent = message; el.style.color = kind === 'error' ? '#ff9f96' : kind === 'ok' ? '#a9dfb7' : ''; }
  };
  const showSession = async session => {
    if (!session) {
      login.hidden = false;
      status('Digite seu e-mail e solicite um link de acesso.');
      return;
    }
    const email = (session.user.email || '').toLowerCase();
    if (email !== 'support1.arva@atomicmail.io') {
      await client.auth.signOut();
      login.hidden = false;
      status('Este e-mail não está autorizado para administrar o AVRA Academy.', 'error');
      return;
    }
    const { data, error } = await client.from('avra_admins').select('user_id').eq('user_id', session.user.id).maybeSingle();
    if (error || !data) {
      login.hidden = false;
      status('E-mail confirmado. Falta ativar a permissão de administrador no banco de dados. Avise a equipe AVRA para concluir a ativação.', 'error');
      return;
    }
    login.hidden = false;
    status('Autenticação concluída. A permissão de administrador está ativa.', 'ok');
    const send = $('avraAdminSendLink');
    if (send) { send.disabled = true; send.textContent = 'Acesso autorizado'; }
  };
  const oldButton = $('avraAdminEnter');
  if (oldButton) oldButton.replaceWith(oldButton.cloneNode(true));
  const sendButton = $('avraAdminSendLink');
  sendButton.addEventListener('click', async () => {
    const email = ($('avraAdminEmail').value || '').trim().toLowerCase();
    if (email !== 'support1.arva@atomicmail.io') {
      status('Use o e-mail administrativo autorizado: support1.arva@atomicmail.io', 'error');
      return;
    }
    sendButton.disabled = true;
    status('Enviando link seguro…');
    const { error } = await client.auth.signInWithOtp({
      email,
      options: { emailRedirectTo: window.location.href.split('#')[0] }
    });
    sendButton.disabled = false;
    if (error) status('Não foi possível enviar o link: ' + error.message, 'error');
    else status('Link enviado para support1.arva@atomicmail.io. Abra o e-mail neste dispositivo para concluir a autenticação.', 'ok');
  });
  client.auth.onAuthStateChange((_event, session) => { showSession(session); });
  client.auth.getSession().then(({ data }) => showSession(data.session));
})();