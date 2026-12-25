<p align="center"><img src="docs/assets/icon-256.png" width="128" height="128" alt="Ícone do LilBuddy"></p>

<h1 align="center">LilBuddy</h1>

<p align="center">Um bichinho em pixel art (um desktop pet) que mora no notch do MacBook e anda pela borda dele.<br>
App gratuito e de código aberto para a barra de menus dos MacBooks com notch.</p>

<p align="center">
  <a href="https://github.com/rafabittt/lilbuddy/releases/latest/download/LilBuddy.dmg"><b>Baixar LilBuddy.dmg</b></a> ·
  <a href="https://rafabitt.com.br/lilbuddy/pt/">Site</a> ·
  <a href="README.md">English</a>
</p>

<p align="center"><img src="docs/assets/mascots.png" width="360" alt="Os três bichinhos do LilBuddy (gatinho, robozinho e sapinho) nos quatro quadros da caminhada, em fundo escuro e claro"></p>

O LilBuddy coloca um amiguinho em volta do notch, no alto da tela. Ele desce pela lateral esquerda do notch, cruza por baixo e sobe pela direita, descansa um pouco em cada ponta e volta. Só isso: sem janelas, sem notificações, nada para configurar.

- **Três bichinhos.** Gatinho (laranja), Robozinho (azul) e Sapinho (verde). Escolha no menu da barra de menus.
- **Não atrapalha.** O clique atravessa o bichinho, então ele nunca bloqueia o que está embaixo.
- **Dá uma pausa quando o Mac está ocupado.** Quando a CPU fica em 85% ou mais, o bichinho some devagar e volta quando ela cai abaixo de 80%. Dá para desligar no menu.
- **Abre ao ligar o Mac.** Também dá para desligar no menu.

## Requisitos

- Mac com Apple Silicon. Todo MacBook com notch tem: o notch chegou no MacBook Pro de 14 e 16 polegadas em 2021 e no MacBook Air com M2 em 2022.
- macOS 13 Ventura ou mais novo.

## Instalar

1. Baixe o [LilBuddy.dmg](https://github.com/rafabittt/lilbuddy/releases/latest/download/LilBuddy.dmg).
2. Abra e arraste o LilBuddy para Aplicativos.
3. Abra o LilBuddy. O bichinho aparece no notch e um ícone pequeno da cabeça dele aparece na barra de menus.

O app é assinado com Developer ID e notarizado. Ele procura atualizações sozinho (Sparkle) e você também pode usar **Procurar atualizações…** no menu.

## O menu

| Item | O que faz |
|---|---|
| Mascote | Escolhe o bichinho: Gatinho, Robozinho ou Sapinho |
| Pausar com a CPU acima de 85% | Esconde o bichinho enquanto a CPU está ocupada (ligado por padrão) |
| Abrir ao ligar o Mac | Abre o LilBuddy quando você entra na sua conta (ligado por padrão) |
| Procurar atualizações… | Procura uma versão nova |
| Sair do LilBuddy | Fecha o app |

## Privacidade

O LilBuddy não pede nenhuma permissão. Sem conta, sem estatísticas de uso, sem telemetria. O único acesso à internet é a busca por atualizações, que baixa a lista de versões deste repositório no GitHub.

## Situação e limites conhecidos

Esta é uma versão inicial (0.1). Leia antes de confiar nela:

- **Testado** em um MacBook Pro com Apple Silicon e notch: detecção do notch, a caminhada completa com os três bichinhos, a pausa com a CPU muito ocupada e o registro do "abrir ao ligar".
- **Ainda não testado:** abrir depois de reiniciar o Mac de verdade, clicar em cada item do menu, segunda tela ou monitor externo, apps em tela cheia, Macs sem notch (lá o LilBuddy desenha um notch "virtual" no meio da barra de menus), versões mais antigas do macOS e uso longo na bateria.

Relatos de problemas são bem-vindos em [Issues](https://github.com/rafabittt/lilbuddy/issues).

## Desinstalar

1. No menu, desligue **Abrir ao ligar o Mac** e escolha **Sair do LilBuddy**.
2. Arraste o LilBuddy de Aplicativos para o Lixo.
3. Opcional: `defaults delete br.lilbuddy.app` apaga os ajustes dele.

## Compilar o código

```bash
git clone https://github.com/rafabittt/lilbuddy.git
cd lilbuddy
swift test          # testes
./build.sh --run    # monta o LilBuddy.app (assinatura ad-hoc) e abre
```

Quer desenhar um bichinho novo? Veja o [CONTRIBUTING.md](CONTRIBUTING.md).

## Mais apps grátis

Outros apps de Mac grátis e open source do mesmo autor: [rafabitt.com.br](https://rafabitt.com.br/).

## Licença

[MIT](LICENSE). Feito por [Rafael Bittencourt](https://github.com/rafabittt) · **by rafabittt**.

Se o LilBuddy te fez sorrir, uma ⭐ no GitHub ajuda outras pessoas a encontrarem o app.
