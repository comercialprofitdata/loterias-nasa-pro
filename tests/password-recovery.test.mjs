import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import vm from 'node:vm';

const contaJs = fs.readFileSync('js/conta.js', 'utf8');

function carregarConta({ email = '', cliente = null, incluirProvedorCliente = true } = {}) {
  const notificacoes = [];
  const erros = [];
  const campoEmail = {
    value: email,
    focado: false,
    focus() {
      this.focado = true;
    }
  };
  const contexto = {
    document: {
      addEventListener() {},
      getElementById(id) {
        return id === 'input-auth-email' ? campoEmail : null;
      }
    },
    window: { location: { origin: 'https://loterias.pd.dev.br' } },
    toast: (...args) => notificacoes.push(args),
    console: { error: (...args) => erros.push(args) }
  };

  if (incluirProvedorCliente) {
    contexto.obterClienteSupabase = () => cliente;
  }

  vm.runInNewContext(contaJs, contexto);
  return { contexto, campoEmail, notificacoes, erros };
}

test('recuperação pede e-mail antes de chamar o serviço', async () => {
  const { contexto, campoEmail, notificacoes } = carregarConta();

  await contexto.esqueciSenha();

  assert.equal(campoEmail.focado, true);
  assert.match(notificacoes[0][0], /Digite seu e-mail/);
});

test('recuperação informa quando o cliente Supabase não está disponível', async () => {
  const { contexto, notificacoes } = carregarConta({
    email: 'teste@example.com',
    cliente: null
  });

  await assert.doesNotReject(contexto.esqueciSenha());
  assert.match(notificacoes[0][0], /Recuperação indisponível/);
});

test('recuperação trata falhas de rede e informa o usuário', async () => {
  const { contexto, notificacoes, erros } = carregarConta({
    email: 'teste@example.com',
    cliente: {
      auth: {
        resetPasswordForEmail: async () => {
          throw new Error('offline');
        }
      }
    }
  });

  await assert.doesNotReject(contexto.esqueciSenha());
  assert.match(notificacoes[0][0], /Verifique a conexão/);
  assert.equal(erros.length, 1);
});

test('recuperação confirma envio sem revelar se a conta existe', async () => {
  let parametros;
  const { contexto, notificacoes } = carregarConta({
    email: 'teste@example.com',
    cliente: {
      auth: {
        resetPasswordForEmail: async (...args) => {
          parametros = args;
          return { error: null };
        }
      }
    }
  });

  await contexto.esqueciSenha();

  assert.equal(parametros[0], 'teste@example.com');
  assert.equal(parametros[1].redirectTo, 'https://loterias.pd.dev.br/');
  assert.match(notificacoes[0][0], /Se a conta existir/);
});

test('recuperação informa se o provedor Supabase não foi carregado', async () => {
  const { contexto, notificacoes } = carregarConta({
    email: 'teste@example.com',
    incluirProvedorCliente: false
  });

  await assert.doesNotReject(contexto.esqueciSenha());
  assert.match(notificacoes[0][0], /Recuperação indisponível/);
});

test('recuperação informa falha ao inicializar o cliente Supabase', async () => {
  const { contexto, notificacoes } = carregarConta({
    email: 'teste@example.com'
  });
  contexto.obterClienteSupabase = () => {
    throw new Error('config inválida');
  };

  await assert.doesNotReject(contexto.esqueciSenha());
  assert.match(notificacoes[0][0], /Verifique a conexão/);
});
