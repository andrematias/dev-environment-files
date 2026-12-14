---
name: claude
description: Delega tarefas pesadas de código ao Claude Code (`claude -p`), um agente mais forte que lê o projeto sozinho. Use para análise profunda, code review, dúvidas de arquitetura, bugs difíceis, refatorações grandes ou mudanças em muitos arquivos, quando a tarefa passa do que você resolve com segurança, e sempre que o usuário pedir o Claude.
---

# Delegar ao Claude Code

## Quando delegar

- Delegue: review de um diff ou PR, causa de um bug que você não achou em duas tentativas, explicar um módulo grande, refatoração em vários arquivos, desenho de uma feature.
- Não delegue: leitura de um arquivo, edição pontual, comando simples. Faça você mesmo.

## Como chamar

Use a ferramenta `claude` (plugin `plugins/claude.ts`) se ela estiver na sua lista. Ela recebe `prompt`, `write` e `session_id`.

Sem a ferramenta, rode pelo Bash, a partir da raiz do projeto, com timeout de 600000 ms. O prompt vai pela entrada padrão, porque `--allowedTools` engole os argumentos que vêm depois dele.

Só leitura (análise, review), o padrão:

```sh
claude -p --output-format json \
  --disallowedTools Edit Write NotebookEdit \
  --allowedTools Read Grep Glob WebSearch WebFetch "Bash(git diff:*)" "Bash(git log:*)" "Bash(git show:*)" "Bash(git status:*)" "Bash(git blame:*)" "Bash(ls:*)" \
  <<'EOF'
<prompt>
EOF
```

Com edição (só quando o usuário pediu a mudança): troque as duas linhas de ferramentas por `--permission-mode acceptEdits`.

Para continuar a mesma sessão do Claude, acrescente `--resume <session_id>`.

A saída é um JSON: a resposta está em `result`, o id para continuar em `session_id`, e `is_error: true` indica falha.

## Como escrever o prompt

O Claude não vê esta conversa. O prompt precisa ser completo:

- o objetivo e por que ele importa;
- os arquivos, funções ou o diff envolvidos (caminhos, não o conteúdo inteiro: ele lê sozinho);
- o que já foi tentado ou descartado;
- o formato da resposta esperada (lista de achados, plano, patch aplicado).

## Depois da resposta

- Repasse ao usuário o que importa da resposta, em resumo. Não cole o JSON.
- Se o Claude editou arquivos, rode `git diff` e diga o que mudou.
- Se `claude` não existir ou falhar por login, diga isso ao usuário em vez de tentar resolver sozinho.
