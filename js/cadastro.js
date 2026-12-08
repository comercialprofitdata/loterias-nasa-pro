// ===================================================================
// Cadastro opcional para sincronizar a carteira entre aparelhos.
// ===================================================================

const DDDS_VALIDOS = new Set([
  11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 27, 28, 31, 32, 33, 34, 35, 37, 38,
  41, 42, 43, 44, 45, 46, 47, 48, 49, 51, 53, 54, 55, 61, 62, 63, 64, 65, 66, 67, 68, 69,
  71, 73, 74, 75, 77, 79, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92, 93, 94, 95, 96, 97, 98, 99
]);
const DOMINIOS_COM_ERRO = {
  'gmal.com': 'gmail.com', 'gmial.com': 'gmail.com', 'gmail.con': 'gmail.com', 'gmail.com.br': 'gmail.com',
  'hotmal.com': 'hotmail.com', 'hotmail.con': 'hotmail.com', 'outlok.com': 'outlook.com', 'yaho.com.br': 'yahoo.com.br'
};
const DOMINIOS_DESCARTAVEIS = new Set(['mailinator.com', 'yopmail.com', 'tempmail.com', '10minutemail.com', 'guerrillamail.com']);

function validarEmail(valor) {
  const email = String(valor || '').trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[a-z]{2,}$/.test(email)) return { erro: 'Confira o e-mail digitado.' };
  const dominio = email.split('@')[1];
  if (DOMINIOS_COM_ERRO[dominio]) return { erro: `Você quis dizer @${DOMINIOS_COM_ERRO[dominio]}?` };
  if (DOMINIOS_DESCARTAVEIS.has(dominio)) return { erro: 'Use um e-mail pessoal, não um temporário.' };
  return { valor: email };
}

function validarCelular(valor) {
  let numeros = String(valor || '').replace(/\D/g, '');
  if (numeros.length === 13 && numeros.startsWith('55')) numeros = numeros.slice(2);
  if (numeros.length !== 11) return { erro: 'Informe o celular com DDD: 11 números.' };
  if (!DDDS_VALIDOS.has(Number(numeros.slice(0, 2)))) return { erro: 'Esse DDD não existe.' };
  if (numeros[2] !== '9') return { erro: 'Informe um número de celular, que começa com 9.' };
  if (/^(\d)\1+$/.test(numeros.slice(2))) return { erro: 'Confira o número digitado.' };
  return { valor: numeros };
}

window.validarEmail = validarEmail;
window.validarCelular = validarCelular;

function temAcessoSemCadastro() {
  if (typeof usuarioSessao !== 'undefined' && usuarioSessao && usuarioSessao.tipo !== 'visitante') return true;
  return Array.isArray(carteiraJogos) && carteiraJogos.length > 0;
}

let acaoAposCadastro = null;

function abrirContaNova(mensagem) {
  window.abrirModalAuth?.();
  window.alternarAbaAuth?.('cadastrar');
  if (mensagem) toast(mensagem, '🔒');
}

window.exigirLeadAntesDeSalvar = function () {
  return true;
};

/** Guarda a ação de salvar para concluí-la assim que a conta for criada. */
window.salvarDepoisDoCadastro = (acao) => { acaoAposCadastro = acao; };

window.limitarGeracaoGratuita = function (qtd) {
  window.__ultimaGeracaoBloqueada = false;
  return qtd;
};

async function criarConta(evento) {
  const nome = document.getElementById('input-auth-nome').value.trim();
  const senha = document.getElementById('input-auth-senha').value;
  const email = validarEmail(document.getElementById('input-auth-email').value);
  const celular = validarCelular(document.getElementById('input-auth-celular').value);
  const erro = nome.length < 2 ? 'Informe seu nome.' : email.erro || celular.erro
    || (senha.length < 8 ? 'A senha precisa ter pelo menos 8 caracteres.' : '');
  if (erro) {
    toast(erro, '⚠️');
    return;
  }

  const cliente = obterClienteSupabase();
  if (!cliente) {
    toast('Autenticação indisponível. Tente novamente mais tarde.', '⚠️');
    return;
  }
  const { data, error } = await cliente.auth.signUp({
    email: email.valor,
    password: senha,
    options: { data: { full_name: nome, phone: celular.valor }, emailRedirectTo: `${window.location.origin}/` }
  });
  if (error || data?.user?.identities?.length === 0) {
    const excesso = error && (error.status === 429 || /rate limit|too many/i.test(error.message || ''));
    // Com a confirmação de e-mail desligada, e-mail já cadastrado volta como
    // erro "user_already_exists". Antes a pessoa via "Confira os dados" e
    // desistia; em 08/12/2026 todas as falhas com e-mail conhecido eram isso.
    const jaExiste = !error || error.code === 'user_already_exists' || error.code === 'email_exists'
      || /already (been )?registered|already exists/i.test(error.message || '');
    const motivo = jaExiste ? 'email_ja_existe' : String(error.code || error.status || 'erro').slice(0, 40);
    window.registrarEvento?.(excesso ? 'cadastro_limite_email' : 'cadastro_falhou', motivo);

    if (jaExiste) {
      // O campo de e-mail é o mesmo nas duas abas: a pessoa só digita a senha.
      window.alternarAbaAuth?.('entrar');
      const campoSenha = document.getElementById('input-auth-senha');
      if (campoSenha) { campoSenha.value = ''; campoSenha.focus(); }
      toast('Você já tem conta com este e-mail. Digite sua senha para entrar ou toque em "Esqueci a senha".', '🔑');
      return;
    }
    const mensagens = {
      email_address_invalid: 'Esse e-mail não foi aceito. Confira se está certo ou use outro.',
      weak_password: 'Escolha uma senha mais forte, com letras e números.',
      signup_disabled: 'Novos cadastros estão pausados no momento. Tente mais tarde.'
    };
    toast(excesso
      ? 'Muita gente se cadastrando agora. Tente de novo em alguns minutos; seus dados estão certos.'
      : (mensagens[error.code] || 'Não foi possível criar a conta agora. Tente de novo em instantes.'), '⚠️');
    return;
  }
  const consentimentoEm = new Date().toISOString();
  const { error: erroContato } = await cliente.from('visitor_leads').insert({
    name: nome,
    email: email.valor,
    phone: celular.valor,
    marketing_consent: Boolean(document.getElementById('check-auth-novidades')?.checked),
    consent_at: consentimentoEm,
    source: 'conta'
  });
  if (erroContato && erroContato.code !== '23505') console.warn('Contato não registrado:', erroContato.message);

  if (!data.session) {
    acaoAposCadastro = null;
    window.alternarAbaAuth?.('entrar');
    toast('Conta criada. Confirme o e-mail e depois entre para salvar seus jogos.', '📧');
    return;
  }

  const sessaoRestaurada = await window.restaurarSessaoSupabase?.();
  if (!sessaoRestaurada) {
    toast('Conta criada, mas não foi possível carregar sua sessão. Entre novamente.', '⚠️');
    return;
  }

  localStorage.setItem('loterias_nasa_visitor_lead', JSON.stringify({ nome, email: email.valor, telefone: celular.valor, consentimentoEm }));
  window.fecharModalAuth?.();
  toast('Conta criada.', '✅');

  if (acaoAposCadastro) {
    const acao = acaoAposCadastro;
    acaoAposCadastro = null;
    acao();
  }
}

function montarContaUnica() {
  const senha = document.getElementById('input-auth-senha');
  const blocoSenha = senha?.closest('.senha-caixa')?.parentElement || senha?.parentElement;
  if (blocoSenha && !document.getElementById('campo-auth-celular')) {
    const campo = document.createElement('div');
    campo.id = 'campo-auth-celular';
    campo.className = 'hidden';
    campo.innerHTML = `
      <label for="input-auth-celular" class="text-[10px] uppercase font-bold text-slate-400 block mb-1">Celular com DDD</label>
      <input id="input-auth-celular" type="tel" inputmode="tel" maxlength="20" placeholder="(00) 00000-0000" class="w-full bg-slate-950 border border-slate-800 rounded-xl px-3 py-2 text-white focus:outline-none focus:border-cyan-500 font-sans" />
      <label class="flex items-start gap-2 text-slate-400 leading-relaxed font-sans mt-2" style="font-size:12px">
        <input id="check-auth-novidades" type="checkbox" class="mt-0.5 accent-cyan-500" />
        <span>Quero receber avisos de resultado e novidades por e-mail e WhatsApp (opcional).</span>
      </label>`;
    blocoSenha.after(campo);
  }
  const alternar = window.alternarAbaAuth;
  window.alternarAbaAuth = function (aba, ...resto) {
    const retorno = alternar.call(this, aba, ...resto);
    const criando = aba === 'cadastrar';
    document.getElementById('campo-auth-celular')?.classList.toggle('hidden', !criando);
    const esqueci = document.getElementById('auth-esqueci');
    if (esqueci) {
      esqueci.classList.toggle('hidden', criando);
      esqueci.style.display = criando ? 'none' : '';
    }
    document.getElementById('input-auth-senha')?.setAttribute('placeholder', criando ? 'Mínimo de 8 caracteres' : 'Sua senha');
    return retorno;
  };

  const enviar = window.submeterFormularioAuth;
  window.submeterFormularioAuth = async function (evento) {
    if (document.getElementById('campo-auth-celular')?.classList.contains('hidden')) return enviar.call(this, evento);
    evento.preventDefault();
    return criarConta(evento);
  };

  window.abrirCadastroVisitante = () => abrirContaNova();
}

document.addEventListener('DOMContentLoaded', () => setTimeout(montarContaUnica, 700));
