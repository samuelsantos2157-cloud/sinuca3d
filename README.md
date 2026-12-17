# Sinuca 3D

Sinuca brasileira (bola da vez) em 3D, offline, para dois jogadores no mesmo computador. Protótipo, versão 0.1.0.

## Como jogar

Precisa do [Godot 4.8](https://godotengine.org/download). No Windows, abra `JOGAR.bat`; ou abra a pasta no Godot e aperte F5.

| Comando | Ação |
|---|---|
| Mouse | Mirar |
| Segurar e soltar o botão esquerdo | Força da tacada (sobe e desce) |
| Botão direito e arrastar | Girar a câmera |
| Rolagem | Aproximar e afastar |
| C | Vista de cima |
| Setas | Mover a branca dentro do D, quando ela está na mão |
| Esc | Pausar |

## Regras desta versão (simplificadas)

- A branca precisa tocar primeiro na bola da vez, a de menor número na mesa: vermelha (1), amarela (2), verde (3), marrom (4), azul (5), rosa (6), preta (7).
- Encaçapou a bola da vez: ganha o número dela, ela sai da mesa e você joga de novo.
- Outra bola que caia numa jogada válida vale o número dela e volta para a marca.
- Falta (não tocar em nada, tocar na errada ou derrubar a branca): 7 pontos para o adversário.
- A partida acaba quando a preta é encaçapada na vez dela. Vence quem tem mais pontos.

## Testes

```
godot --headless --path . -s testes/testes.gd
godot --headless --path . -s testes/teste_jogo.gd
```

## Ainda não tem

Efeito na bola (puxar, seguir, lateral), jogo contra o computador, online e versão para celular.
