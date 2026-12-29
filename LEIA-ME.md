# Arsenal de Ferro (protótipo)

Jogar: dois cliques em `JOGAR.bat`. Abrir no editor: dois cliques em `EDITAR.bat` (F5 roda o jogo).

- `sim/armas.gd`: custo, peso, dano e recarga de cada arma. Comece por aqui para balancear.
- `sim/chassis.gd`: vida, peso máximo e movimento de cada tipo de robô.
- `sim/fases.gd`: desenho das arenas. Para criar uma fase, copie um item da lista.
- `sim/perigos.gd`: perigo de cada fase (tempo, dano e tamanho). O lugar fica em `sim/fases.gd`. `testes/perigos.gd` tira fotos deles.
- `sim/simulacao.gd`: regras da luta.
- `sim/robo.gd`: adversário e seus três níveis (`NIVEIS`). `sim/rotas.gd`: caminhos que cada chassi consegue fazer.
- `sim/treino.gd`: passos, textos e arena do treino. `testes/treino.gd` joga o treino inteiro.
- `sim/campeonato.gd`: rivais, prêmios e progresso salvo do campeonato. `sim/melhorias.gd`: o que a loja vende, quanto melhora e quanto custa. `visual/loja.gd` desenha as telas; `testes/campeonato.gd` confere tudo e mede a dificuldade.
- `rede/`: luta pela internet, só na versão web. `duelo.gd` sincroniza as duas lutas, `ponte.gd` é o JavaScript da conexão e `rede.gd` liga os dois. O serviço público do PeerJS só apresenta os jogadores; se ele sair do ar, ninguém entra em luta nova.
- `visual/`: desenho, letras e som. `arte/`: peças em PNG, que podem ser redesenhadas à mão.
- `visual/ajuda.gd`: tela COMO JOGAR. Teclas, armas e robôs vêm das tabelas e mudam sozinhos.
- `visual/controles.gd`: teclas e botões padrão. As escolhas do jogador ficam salvas fora do projeto.
- `arte/fases/`: cenários e explosões de Luis Zuno (@ansimuz), de uso livre; o do Posto Avançado (`posto_*`) foi feito com IA no SpriteCook. Fontes em `CREDITOS.txt`.
- `visual/som.gd`: qual som e qual música toca em cada momento. `audio/`: arquivos e `CREDITOS.txt`.
- `visual/opcoes.gd`: volumes, vibração, tremor, tela cheia, nomes e cores dos jogadores.
- `ferramentas/gerar_arte.gd`: recria os PNGs. **Sobrescreve** o que estiver em `arte/`; com nomes no fim (`-- laser gancho`), só essas peças. As cores dos robôs são as paletas `p1` a `p4` (`p0` é o robô vazio); os nomes e as cores das letras ficam em `principal.gd` (`COR_NOME`, `COR_TXT`).
- `testes/`: regras e equilíbrio (`testar.gd`), dois jogadores no teclado (`teclado.gd`), luta online com internet ruim simulada (`online.gd`), ritmo por chassi (`ritmo.gd`), bots por fase e nível (`bots.gd`) volume dos arquivos e da mistura (`volume.gd`, `mistura.gd`) e capturas de tela (`captura.gd`, `vitrine.gd`).

## Gerar uma versão para enviar

1. Mude `config/version` em `project.godot`.
2. Coloque `windows_release_x86_64.exe`, do pacote oficial de exportação do Godot 4.8, em `ferramentas/modelos/` (essa pasta não vai para o GitHub).
3. `godot --headless --path . --export-release Windows versoes/ArsenalDeFerro.exe`
4. Junte no `.zip`: o jogo, `docs/COMO-JOGAR.txt`, os créditos e as licenças do Godot (`ferramentas/licencas.gd`).

## Versão web

Fica em https://psicopop.github.io/arsenal-de-ferro/ e vem do ramo `gh-pages`, que só tem os arquivos prontos.

1. Coloque `web_nothreads_release.zip`, do pacote oficial de exportação do Godot 4.8, em `ferramentas/modelos/`.
2. `godot --headless --path . --export-release Web versoes/web/index.html`
3. Para testar: `python -m http.server 8060 --directory versoes/web` e abra http://localhost:8060
4. Envie o conteúdo de `versoes/web`, os créditos, as licenças e um arquivo vazio `.nojekyll` para o ramo `gh-pages`.
