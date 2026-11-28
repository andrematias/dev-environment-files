import type { Register } from 'claude-code'

// Edições do Claude aparecem como uma linha curta (arquivo e +/−) em vez do diff inline;
// /tuicr-review abre o tuicr num painel à direita (tmux ou split nativo do Konsole) e, quando
// ele fecha, manda os comentários da revisão para o Claude tratar.

const EDIT_TOOLS = new Set(['Edit', 'Write', 'MultiEdit', 'NotebookEdit'])
const SCRIPT = '~/.local/bin/kde-like-i3-tuicr-review'

type Hunk = { lines: readonly string[] }

function countChanges(output: unknown): { added: number; removed: number } | undefined {
  const patch = (output as { structuredPatch?: readonly Hunk[] } | undefined)?.structuredPatch
  if (!Array.isArray(patch)) {
    return undefined
  }
  let added = 0
  let removed = 0
  for (const hunk of patch) {
    for (const line of hunk.lines) {
      if (line.startsWith('+')) added += 1
      else if (line.startsWith('-')) removed += 1
    }
  }
  return { added, removed }
}

type Review = { repo: string; session: string | null; comments: readonly unknown[] }

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    await $.command.register({
      name: 'tuicr-review',
      description: 'Revisar as alterações no tuicr (painel à direita); os comentários voltam para o Claude',
    })
    return next(e)
  })

  on('ui.render', { component: 'ToolResult' }, async ($, e, next) => {
    if (!EDIT_TOOLS.has(e.props.tool) || e.props.isErrored || e.props.isExpanded === true) {
      return next(e)
    }
    const changes = countChanges(e.props.output)
    if (changes === undefined) {
      return next(e)
    }
    const { Text } = $.ui.resolve(e)
    return (
      <Text dimColor>
        +{changes.added} −{changes.removed} · /tuicr-review para revisar
      </Text>
    )
  })

  on('command.run', { command: 'tuicr-review' }, async ($, e) => {
    const cwd = e.args.trim() || (await $.session.cwd())
    void (async () => {
      let stdout = ''
      let stderr = ''
      let code: number | null = null
      try {
        const run = $.process.spawn({ argv: ['bash', '-lc', `${SCRIPT} "$0"`, cwd] })
        for await (const chunk of run) {
          if (chunk.stream === 'stdout') stdout += chunk.text
          else stderr += chunk.text
        }
        code = (await run.result).code
      } catch (error) {
        $.ui.toast(`tuicr-review: ${String(error)}`)
        return
      }
      if (code !== 0) {
        $.ui.toast(`tuicr-review falhou: ${stderr.trim().slice(0, 200)}`)
        return
      }
      let review: Review
      try {
        review = JSON.parse(stdout) as Review
      } catch {
        $.ui.toast('tuicr-review: saída inesperada do script')
        return
      }
      if (review.comments.length === 0) {
        $.ui.toast('tuicr: revisão fechada sem comentários')
        return
      }
      await $.prompt.submit({
        text:
          `Revisei suas alterações no tuicr (sessão ${review.session}, repo ${review.repo}). ` +
          'Trate os comentários abaixo: issue é bloqueante, suggestion considere ou explique, ' +
          'note responda, praise não exige ação.\n\n```json\n' +
          JSON.stringify(review.comments, null, 2) +
          '\n```',
        asUser: true,
      })
    })()
    return { text: 'tuicr aberto à direita; os comentários voltam quando você fechar (q).' }
  })
}
