# Tabuleiro — Xadrez e Damas

Aplicativo Android com dois jogos clássicos para jogar contra uma IA:
- **Xadrez:** movimentos legais, xeque, xeque-mate, roque, en passant e promoção automática para dama.
- **Damas:** movimentação diagonal, captura obrigatória, damas coroadas e captura com dama voadora.
- **IA local:** joga sem depender de internet, com busca de jogadas e avaliação material/posicional.
- **Modo de dicas opcional:** começa desligado. O jogador ativa quando quiser e solicita uma sugestão manualmente.
- **Controles:** toque nas peças e depois na casa de destino; opção de desfazer e reiniciar.

## Executar
Abra `project.godot` no Godot 4.3+ e pressione F6/F5.

## Android
O workflow em `.github/workflows/android-apk.yml` compila e publica automaticamente o APK de depuração e o pacote de atualização quando há push na branch `main`.

## Observações
A IA é executada localmente. A força atual é de protótipo e será refinada com testes de partidas e melhorias de busca.

## Materiais de estudo

### Xadrez
- [Lei do Xadrez em português — Confederação Brasileira de Xadrez (PDF)](https://www.cbx.org.br/files/downloads/Lei_do_Xadrez.pdf)
- [FIDE Laws of Chess — versão vigente desde 2023](https://handbook.fide.com/chapter/e012023)

### Damas
- [Regras Oficiais de Jogo de Damas — CBJD (PDF)](https://midiasstoragesec.blob.core.windows.net/001/2019/04/cbjd-regras-damas-010113.pdf)
- [Guia de Brincadeiras Tradicionais e Jogos de Tabuleiro — Ministério da Educação (PDF)](https://portal.mec.gov.br/images/pdf/guia_de_brincadeiras_tradicionais.pdf)

Os documentos acima são referências para regras. O estudo de aberturas, táticas, combinações e finais será organizado em material didático próprio do aplicativo.
