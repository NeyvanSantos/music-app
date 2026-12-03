# Somax Project Rules

## Uso Obrigatório da Pasta `.agent`

- **Utilização de Recursos**: O agente deve obrigatoriamente utilizar a pasta `.agent/` para todas as tarefas do projeto, consumindo ativamente:
  - **Skills (`.agent/skills/`)**: Aplicar as habilidades especializadas, guias de design, padrões de teste e performance (ex: `ui-ux-pro-max`, `flutter-performance`, `testing-patterns`, etc.).
  - **Workflows (`.agent/workflows/`)**: Conduzir as tarefas de acordo com os fluxos operacionais estruturados (`plan.md`, `debug.md`, `test.md`, `ui-ux-pro-max.md`, etc.).
  - **Rules e Scripts (`.agent/rules/`, `.agent/scripts/`)**: Seguir as regras de arquitetura locais e executar os scripts auxiliares apropriados.
- **Prestação de Contas Obrigatória ao Final**: Ao final de **CADA** resposta ou atividade realizada, o agente DEVE declarar explicitamente ao usuário quais skills, workflows ou recursos da pasta `.agent/` foram consultados ou utilizados na execução daquela etapa.

## Releases

- Never publish Somax APKs with Surge or use any `surge.sh` URL.
- Production APKs must be uploaded to Dropbox by the project owner.
- Only publish an OTA release after receiving and validating the direct Dropbox link.
- Update Supabase `app_version_config` only after the Dropbox APK URL and SHA-256 are confirmed.
- Keep the previous release active until the new Dropbox upload is available.

## Memória de Desenvolvimento no Obsidian

- O vault do projeto nesta máquina fica em `C:\Users\neyva\Documents\projetos-obsidia\Projetos\Somax`.
- Siga `.agent/workflows/obsidian-memory.md` no início e no encerramento de toda tarefa que altere, teste, depure ou publique o app.
- Antes de trabalhar, consulte `Como manter a memória`, `Módulos`, a nota do módulo afetado e os registros relevantes de decisões, testes e correções.
- Esta regra vale para qualquer agente usado no projeto, inclusive agentes delegados. Quem delegar deve transmitir o caminho do vault, exigir leitura das notas do módulo e consolidar os resultados no log da sessão.
- Ao terminar, registre a sessão e atualize as notas dos módulos cujo comportamento, estrutura ou integração mudou. Registre decisões duradouras, resultados de testes e causas-raiz confirmadas nos respectivos logs.
- Em cada bloco novo ou atualizado no Obsidian, prefixe um selo pequeno com a hora local exata e fuso, no formato `<sub>🕒 HH:mm:ss UTC±HH:MM</sub>`. A regra vale para todos os agentes e subagentes; mantenha também a data e não altere registros antigos retroativamente.
- Registre comandos e resultados reais. Diferencie `passou`, `falhou`, `não executado` e `bloqueado`; nunca declare teste ou correção como concluídos sem evidência.
- A fonte da verdade é o código e a configuração do repositório. O Obsidian guarda contexto, decisões e histórico útil, não cópias integrais do código.
- Não grave credenciais, tokens, conteúdo de `.env`, dados pessoais ou logs sensíveis no vault.
- Se o vault não estiver acessível, não crie outro caminho por conta própria: conclua o trabalho possível e informe que a memória não pôde ser atualizada.

<!-- gitnexus:start -->
# GitNexus — Code Intelligence

This project is indexed by GitNexus as **music-app** (1529 symbols, 2812 relationships, 67 execution flows).

> Index stale? Run `node .gitnexus/run.cjs analyze --index-only` from the project root — it auto-selects an available runner. No `.gitnexus/run.cjs` yet? Bootstrap with `npx`, `bunx`, or `pnpm dlx` — e.g. `bunx gitnexus@latest analyze` (npm 11 npx crash; #1939).

## Always Do

- **MUST run impact before editing.** Use `impact({target: "symbolName", direction: "upstream"})` or `node .gitnexus/run.cjs impact "symbolName" --direction upstream --repo .`; report callers, processes, and risk. Never substitute grep for graph analysis.
- **MUST analyze graph changes before committing.** Use `detect_changes({scope: "all"})` (MCP) or `node .gitnexus/run.cjs detect-changes --scope all --repo .` (CLI fallback). `partial: true` or `truncated: true` is not a clean check — a zero means unseen, not unaffected; re-run it. For regression review: `detect_changes({scope: "compare", base_ref: "main"})` or `node .gitnexus/run.cjs detect-changes --scope compare --base-ref "main" --repo .`.
- MUST warn on HIGH/CRITICAL `risk` pre-edit; never use `riskSharedAxes` to waive a HIGH/CRITICAL `risk` warning. Compare File/symbol: MCP File omits axes; Graph-RAG expands File.
- **MUST treat `risk: UNKNOWN` as unresolved, not as low.** An empty caller set is not evidence the symbol is unused — it can also mean the callers are not resolvable by the index (plain-object property access, dynamic dispatch, cross-language calls). `impact` pairs `UNKNOWN` with a `riskNote` saying so. Confirm with a text search before treating the symbol as safe to change or delete; do not proceed on the strength of a zero.
- **MUST use `query({search_query: "concept"})` for concepts/flows, `context({name: "symbolName"})` for a named symbol, or `impact` for blast radius, on read-only callers, dependencies, imports, or execution flow.** Graph first; text search only for empty/`UNKNOWN`/literals.
- For security review, `explain({target: "fileOrSymbol"})` lists taint findings (source→sink flows; needs `analyze --pdg`).

## Never Do

- NEVER edit a function, class, or method before MCP/CLI impact analysis.
- NEVER ignore HIGH or CRITICAL risk warnings from impact analysis, and never read `UNKNOWN` as an all-clear — it means the walk could not answer, which is the one verdict that requires confirming by other means.
- NEVER rename symbols with find-and-replace — use `rename` which understands the call graph.
- NEVER commit before MCP/CLI graph change analysis.

## Resources

| Resource | Use for |
| --- | --- |
| `gitnexus://repo/music-app/context` | Codebase overview, check index freshness |
| `gitnexus://repo/music-app/clusters` | All functional areas |
| `gitnexus://repo/music-app/processes` | All execution flows |
| `gitnexus://repo/music-app/process/{name}` | Step-by-step execution trace |

## CLI

| Task | Read this skill file |
| --- | --- |
| Understand architecture / "How does X work?" | `.claude/skills/gitnexus-exploring/SKILL.md` |
| Blast radius / "What breaks if I change X?" | `.claude/skills/gitnexus-impact-analysis/SKILL.md` |
| Trace bugs / "Why is X failing?" | `.claude/skills/gitnexus-debugging/SKILL.md` |
| Rename / extract / split / refactor | `.claude/skills/gitnexus-refactoring/SKILL.md` |
| Tools, resources, schema reference | `.claude/skills/gitnexus-guide/SKILL.md` |
| Index, status, clean, wiki CLI commands | `.claude/skills/gitnexus-cli/SKILL.md` |

<!-- gitnexus:end -->
