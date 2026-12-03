---
description: Maintain durable project memory in the Somax Obsidian vault.
---

# Obsidian Project Memory

Use the existing vault folder:

`C:\Users\neyva\Documents\projetos-obsidia\Projetos\Somax`

## Before a task

1. Confirm the vault exists. If it does not, do not create a replacement vault.
2. Read `Como manter a memória.md` and `Módulos.md`.
3. Read the note for each affected module and any relevant entries in:
   - `Memória/Decisões do Projeto.md`
   - `Memória/Registro de Testes & QA.md`
   - `Memória/Correções & Causas-Raiz.md`
4. Treat current source, tests, and configuration as authoritative if they differ
   from a note. Correct the note with evidence rather than coding from stale memory.
5. If work is delegated, include this workflow, the vault path, and the affected
   module notes in every subtask; require each agent to return evidence and test
   results for consolidation.

## After a task

1. Append a dated entry to `Memória/Sessões de Trabalho.md` for implementation,
   debugging, testing, or release work. Include goal, changed modules/files,
   actual verification, outcome, and follow-up.
2. Update module notes when responsibilities, data flow, behavior, dependencies,
   or verification guidance changed. Update `Módulos.md` when adding a module.
3. Add a decision only when a durable choice was made. Include context,
   alternatives considered, decision, and consequences.
4. Log a correction only after its root cause is supported by evidence. Include
   symptom, evidence, root cause, fix, and regression test. Mark unresolved work
   as an investigation, not a confirmed correction.
5. Record each test with its exact command, scope/environment, date, and result.
   Use `passed`, `failed`, `not run`, or `blocked`. If no tests ran, say why.
6. Check new Obsidian links and avoid duplicating large source files.

## Timestamp every vault update

- Prefix every new or materially updated content block in every Obsidian note
  with a small timestamp badge on its own line:
  `<sub>🕒 HH:mm:ss UTC±HH:MM</sub>`.
- Put the badge before the new entry's heading or, when editing an existing
  section, immediately before the updated block. Keep the date field or dated
  heading as well; the badge adds the exact time, it does not replace the date.
- Read the local clock and its UTC offset at the time of writing. Record seconds
  exactly; do not estimate, reuse an earlier time, or retroactively timestamp
  old entries.
- This convention applies to all agents, delegated agents, and note types,
  including decisions, sessions, tests, corrections, and module updates.

Never record secrets, tokens, `.env` values, personal data, or sensitive logs.
Do not claim a test passed or a bug was fixed unless that verification happened.
