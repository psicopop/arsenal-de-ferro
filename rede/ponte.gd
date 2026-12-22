class_name Ponte extends RefCounted
## JavaScript da conexao. Roda fora do jogo, entao continua valendo com a aba escondida
## (quem cria a sala costuma trocar de aba para mandar o link).
const CODIGO := r"""
if (!window.redeFerro) window.redeFerro = (() => {
  const SERVICO = 'wss://0.peerjs.com/peerjs?key=peerjs&version=1.5.4', PRE = 'arsenal-de-ferro-';
  // stun descobre o caminho direto; turn (publico, do PeerJS) repassa quando a rede bloqueia
  const GELO = {iceServers: [{urls: ['stun:stun.l.google.com:19302', 'stun:stun.cloudflare.com:3478']},
    {urls: ['turn:eu-0.turn.peerjs.com:3478', 'turn:us-0.turn.peerjs.com:3478'], username: 'peerjs', credential: 'peerjsp'}]};
  // o servico so aceita recados no formato da biblioteca PeerJS
  const recado = o => Object.assign({type: 'data', connectionId: ligacao}, o);
  const titulo = document.title;
  let ligacao = '', ws, pc, conf, rap, outro, guarda, prazo = 0, visto = 0, vez = 0, fila = '', pedido = null, tentou = 0;
  let e = 'parado', erro = '', lado = 0, ms = 0, copiado = false, m = [];
  const sorte = () => Array.from(crypto.getRandomValues(new Uint8Array(12)), x => x.toString(16).padStart(2, '0')).join('');
  const sala = (new URLSearchParams(location.search).get('sala') || '').toUpperCase().replace(/[^A-Z]/g, '').slice(0, 5);
  const sinal = (type, dst, payload) => { if (ws && ws.readyState === 1) ws.send(JSON.stringify({type, dst, payload})); };
  function soltar() {
    if (pc) { const p = pc; pc = conf = rap = null; p.onicecandidate = p.onconnectionstatechange = p.ondatachannel = null; p.close(); }
    outro = null; guarda = []; m = [];
  }
  function desligar() { if (ws) { const w = ws; ws = null; w.onclose = w.onmessage = w.onerror = null; w.close(); } }
  function falha(q) {
    console.info('rede: ' + q + ' (' + e + ')');
    soltar(); desligar();
    // tropeco do servico de salas: tenta de novo sozinho antes de desistir
    if (!fila && pedido && (q === 'servico' || q === 'ocupado' && tentou > 0) && tentou < 5) {
      tentou++; e = 'abrindo'; const v = ++vez;
      setTimeout(() => { if (v === vez && pedido) pedido(); }, 800 * tentou);
      return;
    }
    // na fila, tenta de novo: quem esperava pode ter acabado de sair
    if (fila) { e = 'abrindo'; const v = ++vez; setTimeout(() => { if (v === vez && fila) buscar(); }, 500 + Math.random() * 1500 + (q === 'servico' ? 4000 : 0)); }
    else { e = 'erro'; erro = q; }
  }
  function abrir(id, aberto) {
    desligar(); soltar();
    e = 'abrindo'; prazo = Date.now() + 15000;
    const w = ws = new WebSocket(SERVICO + '&id=' + encodeURIComponent(id) + '&token=' + sorte());
    w.onclose = w.onerror = x => { if (w === ws) { console.info('rede: ' + x.type + ' ' + (x.code || '')); falha('servico'); } };
    w.onmessage = async ev => {
      if (w !== ws) return;
      let d; try { d = JSON.parse(ev.data); } catch (x) { return; }
      if (d.type === 'OPEN') { tentou = 0; aberto(); }
      else if (d.type === 'ID-TAKEN') { if (fila) entrarEm(PRE + fila); else falha('ocupado'); }
      else if (d.type === 'ERROR' || d.type === 'INVALID-KEY') falha('servico');
      else try { await conversa(d); } catch (x) { console.warn('rede', x); }
    };
  }
  async function conversa(d) {
    if (d.type === 'OFFER' && lado === 0) {
      if (outro) { if (d.src !== outro) sinal('LEAVE', d.src); return; }
      outro = d.src; ligacao = String(d.payload.connectionId); e = 'ligando'; prazo = Date.now() + 20000;
      const p = novo();
      p.ondatachannel = c => canal(c.channel);
      await p.setRemoteDescription(d.payload.sdp);
      if (p !== pc) return;
      await p.setLocalDescription(await p.createAnswer());
      if (p !== pc) return;
      sinal('ANSWER', outro, recado({sdp: {type: 'answer', sdp: p.localDescription.sdp}}));
      await soltarGelo(p);
    } else if (d.src !== outro) return;
    else if (d.type === 'ANSWER' && pc) { const p = pc; await p.setRemoteDescription(d.payload.sdp); await soltarGelo(p); }
    else if (d.type === 'CANDIDATE' && pc) { if (guarda) guarda.push(d.payload.candidate); else await pc.addIceCandidate(d.payload.candidate); }
    else if (d.type === 'EXPIRE' && lado === 1 && e === 'ligando') falha('sem_sala');
    else if (d.type === 'LEAVE' && lado === 1 && e === 'ligando') falha('cheia');
  }
  async function soltarGelo(p) { const g = guarda || []; guarda = null; for (const c of g) if (p === pc) await p.addIceCandidate(c); }
  function novo() {
    const p = pc = new RTCPeerConnection(GELO);
    guarda = [];
    p.onicecandidate = c => { if (c.candidate && p === pc) sinal('CANDIDATE', outro, recado({candidate: c.candidate.toJSON()})); };
    p.onconnectionstatechange = () => { if (p === pc && p.connectionState === 'failed') caiu(); };
    return p;
  }
  function canal(c) {
    if (c.label === 'conf') conf = c; else rap = c;
    c.onopen = () => {
      if (!conf || !rap || conf.readyState !== 'open' || rap.readyState !== 'open') return;
      e = 'ligado'; fila = ''; pedido = null; visto = Date.now(); desligar();
      if (document.hidden) document.title = '>>> RIVAL CHEGOU! <<<';
    };
    c.onclose = () => { if (c === conf || c === rap) caiu(); };
    c.onmessage = ev => {
      const t = ev.data; visto = Date.now();
      if (typeof t !== 'string' || t.length > 4000) return;
      if (t[0] === 'p') { if (conf && conf.readyState === 'open') conf.send('q' + t.slice(1)); }
      else if (t[0] === 'q') ms = Math.max(0, Math.round(performance.now() - Number(t.slice(1)))) || 0;
      else if (m.length < 3000) m.push(t);
    };
  }
  function caiu() {
    if (e === 'ligado') { soltar(); desligar(); e = 'caiu'; }
    else if (lado === 0 && ws && e === 'ligando') { soltar(); e = 'esperando'; }
    else if (e === 'ligando') falha('falhou');
  }
  function criarEm(id) { lado = 0; abrir(id, () => { e = 'esperando'; }); }
  function entrarEm(id) {
    lado = 1;
    abrir(PRE + sorte(), async () => {
      e = 'ligando'; prazo = Date.now() + 20000; outro = id; ligacao = 'dc_' + sorte();
      const p = novo();
      canal(p.createDataChannel('conf'));
      canal(p.createDataChannel('rap', {ordered: false, maxRetransmits: 0}));
      await p.setLocalDescription(await p.createOffer());
      if (p === pc) sinal('OFFER', id, recado({sdp: {type: 'offer', sdp: p.localDescription.sdp}, label: ligacao, reliable: true, serialization: 'binary'}));
    });
  }
  function buscar() { criarEm(PRE + fila); }
  function limpar() { vez++; fila = ''; pedido = null; tentou = 0; erro = ''; copiado = false; m = []; ms = 0; soltar(); desligar(); e = 'parado'; }
  // relogio num worker: o navegador nao atrasa ele quando a aba esta escondida
  let conta = 0;
  const bate = () => {
    conta++;
    if (ws && ws.readyState === 1 && conta % 5 === 0) ws.send('{"type":"HEARTBEAT"}');
    if (e === 'ligado') {
      if (conf && conf.readyState === 'open') conf.send('p' + performance.now());
      if (Date.now() - visto > 10000) caiu();
    } else if ((e === 'abrindo' && ws || e === 'ligando') && Date.now() > prazo) { if (e === 'abrindo') falha('servico'); else caiu(); }
  };
  try { new Worker(URL.createObjectURL(new Blob(['setInterval(()=>postMessage(0),1000)']))).onmessage = bate; } catch (x) { setInterval(bate, 1000); }
  addEventListener('pagehide', () => { soltar(); desligar(); });
  document.addEventListener('visibilitychange', () => { if (!document.hidden) document.title = titulo; });
  return {
    sala,
    criar(c) { limpar(); pedido = () => criarEm(PRE + 'sala-' + c); pedido(); },
    entrar(c) { limpar(); pedido = () => entrarEm(PRE + 'sala-' + c); pedido(); },
    procurar(v) { limpar(); fila = 'fila-' + v.replace(/[^0-9a-z]/gi, '-'); buscar(); },
    copiar(c) {
      const u = location.origin + location.pathname + '?sala=' + c;
      copiado = false;
      if (navigator.clipboard) navigator.clipboard.writeText(u).then(() => { copiado = true; }, () => {});
    },
    enviar(t) { if (conf && conf.readyState === 'open') conf.send(t); },
    rapido(t) { if (rap && rap.readyState === 'open' && rap.bufferedAmount < 20000) rap.send(t); },
    fechar() { limpar(); if (location.search) history.replaceState(null, '', location.pathname); },
    puxar() { const r = JSON.stringify({e, erro, lado, ms, copiado, m}); m = []; return r; }
  };
})();
"""
