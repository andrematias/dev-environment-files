---
name: mermaid-studio
description: Create, validate, and render Mermaid diagrams (flowcharts, sequence, class, ER, state, gantt) to SVG/PNG. Use whenever a task needs a diagram authored, checked for syntax errors, themed, or exported to an image file. Triggers include "draw a diagram", "render this mermaid", "validate my mermaid", "export diagram to PNG/SVG", or any architecture/data-flow/sequence diagram in specs and docs.
---

# Mermaid Studio

Authoring, validation, and rendering for Mermaid diagrams. Backed by the
`@mermaid-js/mermaid-cli` (`mmdc`) run via `npx` — no global install required.

> Local skill (scaffolded in this environment). It wraps `mermaid-cli`; it is not
> a published marketplace plugin.

## When to use

- A spec/design/doc needs an architecture, data-flow, component, sequence, state,
  ER, or gantt diagram.
- You wrote Mermaid and want to confirm it parses before committing it.
- You need to export a diagram to `SVG` or `PNG` for sharing or embedding.

## Authoring rules

- Prefer `flowchart`/`graph TD|LR` for architecture and component maps,
  `sequenceDiagram` for call/lifecycle flows, `classDiagram` for contracts.
- Keep node labels short; put detail in the surrounding prose, not the diagram.
- Match the surrounding doc: if a repo forbids decorative Unicode (e.g. uses `->`
  not arrows in prose), keep diagram labels ASCII too.
- Always validate before declaring a diagram done.

## Validate (parse check, no image)

Validation = render to a throwaway file; a non-zero exit means a syntax error.

```bash
~/.claude/skills/mermaid-studio/scripts/render.sh validate path/to/diagram.mmd
# or pipe inline source:
echo 'graph TD; A-->B' | ~/.claude/skills/mermaid-studio/scripts/render.sh validate -
```

## Render to image

```bash
# SVG (default), light theme
~/.claude/skills/mermaid-studio/scripts/render.sh render diagram.mmd diagram.svg

# PNG with a theme and transparent background
~/.claude/skills/mermaid-studio/scripts/render.sh render diagram.mmd out.png --theme dark --bg transparent
```

Supported `--theme`: `default`, `dark`, `forest`, `neutral`.
Supported `--bg`: any CSS color or `transparent`.

## Notes

- First invocation downloads `mermaid-cli` via `npx` (one-time, cached). It also
  pulls a headless Chromium through Puppeteer; in sandboxes without network this
  step fails — fall back to inline ```mermaid fenced blocks and say so.
- For embedding in Markdown that renders Mermaid natively (GitHub, many docs
  tools), you usually do NOT need to export an image — a fenced ```mermaid block
  is enough. Export only when the target can't render Mermaid.
