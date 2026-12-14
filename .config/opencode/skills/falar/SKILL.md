---
name: falar
description: Fala em voz alta para o usuário com o Piper (TTS local em pt_BR) pelo comando `falar`. Use quando o usuário pedir para falar, responder, ler ou confirmar "em voz", "por voz", "em áudio", "fala pra mim", ou quando uma instrução ou memória disser para responder sempre em voz naquele contexto.
---

# Falar em voz alta

O binário é `~/.local/bin/falar` (não existe `fala`). É um script que passa o texto para o Piper (`~/.local/share/piper/venv/bin/piper`) e toca o áudio com `paplay`.

```sh
falar "texto a ser lido"
echo "texto" | falar
PIPER_VOZ=pt_BR-jeff-medium falar "texto"   # outra voz
```

Vozes em `~/.local/share/piper/voices/`: `pt_BR-faber-medium` (padrão), `pt_BR-jeff-medium`, `pt_BR-cadu-medium`, `pt_BR-edresson-low`, `en_US-lessac-high`.

## Como escrever o texto falado

- Valores em dinheiro, datas e números por extenso: "cento e vinte e sete reais e oitenta e dois centavos", "vinte e um de dezembro". O Piper lê mal "R$ 127,82" e "21/12".
- Sem markdown, tabela, emoji, código ou caminho de arquivo: só frases.
- Curto: o essencial da resposta e, se houver, a pergunta que espera resposta.
- Se houver uma pergunta, ela vai no fim da fala.

## Execução

- Rode pela ferramenta Bash, com timeout de 180000 ms (texto longo demora a tocar).
- Escreva também a resposta em texto no chat. A fala não substitui o texto.
- Se o comando falhar (`paplay` sem saída de áudio, Piper sem voz), diga isso no texto em vez de fingir que falou.
