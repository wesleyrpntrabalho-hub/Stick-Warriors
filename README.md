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