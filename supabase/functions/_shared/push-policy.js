export const MAX_PUSHES_PER_WEEK = 7;

const MODALIDADES_SUPORTADAS = new Set(["megasena", "lotofacil"]);

const PREFERENCIAS_PADRAO = Object.freeze({
  resultados: false,
  acumulados: false,
  conteudo: false,
  modalidades: ["megasena"]
});

function jogosSalvos(jogos) {
  const lista = (valor) => (Array.isArray(valor) ? valor.map(Number).filter(Number.isInteger) : []);
  return {
    megasena: lista(jogos?.megasena),
    lotofacil: lista(jogos?.lotofacil),
    virada: jogos?.virada === true
  };
}

export function temJogoNoConcurso(preferencias, modalidade, resultado) {
  const jogos = jogosSalvos(preferencias?.jogos);
  if ((jogos[modalidade] || []).includes(Number(resultado?.concurso))) return true;
  return modalidade === "megasena" && jogos.virada && resultado?.especial === true;
}

export function normalizarPreferenciasPush(preferencias) {
  const modalidades = Array.isArray(preferencias?.modalidades)
    ? [...new Set(preferencias.modalidades.filter((modalidade) => MODALIDADES_SUPORTADAS.has(modalidade)))]
    : [...PREFERENCIAS_PADRAO.modalidades];
  return {
    resultados: preferencias?.resultados === true,
    acumulados: preferencias?.acumulados === true,
    conteudo: preferencias?.conteudo === true,
    modalidades,
    jogos: jogosSalvos(preferencias?.jogos)
  };
}

function ehResultado(tipo) {
  return tipo === "resultado" || tipo === "resultado_diario";
}

function resultadosSelecionados(preferencias, payload) {
  const resultados = payload?.resultadosPorModalidade;
  if (!resultados || typeof resultados !== "object") return [];
  return Object.entries(resultados).filter(([modalidade]) =>
    preferencias.modalidades.includes(modalidade)
  );
}

export function resultadoDisponivelNaData(dados, data) {
  return dados?.dataApuracao === data
    && Boolean(dados?.numero)
    && Array.isArray(dados?.listaDezenas)
    && dados.listaDezenas.length > 0;
}

export function deveEnviarPush(preferencias, tipo, payload = {}) {
  const prefs = normalizarPreferenciasPush(preferencias || PREFERENCIAS_PADRAO);
  if (ehResultado(tipo) || tipo === "acumulado") {
    const selecionados = resultadosSelecionados(prefs, payload);
    if (payload.resultadosPorModalidade) {
      if (tipo === "acumulado") {
        return prefs.acumulados
          && selecionados.some(([, resultado]) => resultado?.acumulado === true);
      }
      return selecionados.some(([, resultado]) =>
        (prefs.resultados && resultado?.disponivel === true)
        || (prefs.acumulados && resultado?.acumulado === true)
      );
    }
    if (tipo === "acumulado") return prefs.acumulados;
    return prefs.resultados || (payload.acumulado === true && prefs.acumulados);
  }
  return prefs.conteudo;
}

export function categoriaPush(tipo) {
  if (ehResultado(tipo)) return "resultado";
  if (tipo === "acumulado") return "acumulado";
  return "conteudo";
}

export function personalizarPayloadPush(preferencias, tipo, payload) {
  const prefs = normalizarPreferenciasPush(preferencias || PREFERENCIAS_PADRAO);
  if ((ehResultado(tipo) || tipo === "acumulado") && payload.resultadosPorModalidade) {
    let selecionados = resultadosSelecionados(prefs, payload);
    if (!prefs.resultados || tipo === "acumulado") {
      selecionados = selecionados.filter(([, resultado]) => resultado?.acumulado === true);
    }
    if (selecionados.length === 0) return null;

    const comJogo = prefs.resultados && tipo !== "acumulado"
      && selecionados.some(([modalidade, resultado]) => temJogoNoConcurso(prefs, modalidade, resultado));
    const linhas = selecionados.map(([modalidade, resultado]) => {
      if (!prefs.resultados) {
        const estimativa = resultado.estimativa > 0
          ? ` Próximo prêmio estimado: ${resultado.estimativaFormatada}.`
          : "";
        return `${resultado.nome} acumulou.${estimativa}`;
      }

      const acumulado = prefs.acumulados && resultado.acumulado
        ? ` Acumulou${resultado.estimativa > 0 ? `; próximo prêmio estimado em ${resultado.estimativaFormatada}` : ""}.`
        : "";
      const seu = temJogoNoConcurso(prefs, modalidade, resultado) ? " (você tem jogo)" : "";
      return `${resultado.nome} #${resultado.concurso}${seu}: ${resultado.dezenas}.${acumulado}`;
    });
    const somenteAcumulados = !prefs.resultados || tipo === "acumulado";
    return {
      title: somenteAcumulados
        ? (selecionados.length === 1 ? `${selecionados[0][1].nome} acumulou` : "Prêmios acumulados")
        : (comJogo ? "🎯 Saiu o resultado do seu jogo de ontem" : "🎯 Resultados de ontem"),
      body: `${linhas.join(" | ")} ${comJogo ? "Toque para conferir seu jogo." : "Toque para conferir seus jogos salvos."}`,
      url: payload.url
    };
  }

  if (tipo !== "resultado" || payload.acumulado !== true) return payload;
  if (prefs.resultados && prefs.acumulados) return payload;
  if (prefs.acumulados) {
    return {
      ...payload,
      title: payload.acumuladoTitle,
      body: payload.acumuladoBody
    };
  }
  return {
    ...payload,
    body: payload.resultadoBody
  };
}
