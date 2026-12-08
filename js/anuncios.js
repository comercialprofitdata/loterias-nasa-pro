// Um único banner do Google AdSense no fim da tela Início.
// Não toca em Gerar, Carteira, Bolão nem em botões de ação.
// Enquanto o Google não tiver anúncio para mostrar, o espaço fica invisível
// (ver .lotolab-anuncio em css/redesign.css).
(function () {
  const CLIENTE = 'ca-pub-8085841865398374';
  const BLOCO = '1468278612';

  function inserirBanner() {
    const home = document.getElementById('view-inicio-new');
    if (!home || document.getElementById('lotolab-anuncio-home')) return;

    const caixa = document.createElement('aside');
    caixa.id = 'lotolab-anuncio-home';
    caixa.className = 'lotolab-anuncio';
    caixa.setAttribute('aria-label', 'Publicidade');
    caixa.innerHTML =
      '<span class="lotolab-anuncio-rotulo">Publicidade</span>' +
      '<ins class="adsbygoogle" style="display:block"' +
      ' data-ad-client="' + CLIENTE + '"' +
      ' data-ad-slot="' + BLOCO + '"' +
      ' data-ad-format="auto"' +
      ' data-full-width-responsive="true"></ins>';
    home.appendChild(caixa);

    try {
      (window.adsbygoogle = window.adsbygoogle || []).push({});
    } catch (_) { }
  }

  // Scripts com defer rodam antes do DOMContentLoaded, e a tela Início só é
  // montada no DOMContentLoaded (js/redesign.js). Por isso espera esse evento,
  // que dispara depois do listener do redesign, registrado antes deste.
  if (document.readyState === 'complete') {
    inserirBanner();
  } else {
    document.addEventListener('DOMContentLoaded', inserirBanner);
  }
})();
