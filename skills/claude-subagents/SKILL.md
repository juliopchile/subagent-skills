---
name: claude-subagents
description: Delega una tarea a un subagente de Claude Code (`claude -p`) desde cualquier orquestador (Codex, Cursor, Grok, OpenCode, Antigravity, otro Claude Code o una terminal), y después lee, retoma, bifurca o verifica su trabajo. Úsala cuando el trabajo deba ir a modelos de Claude (Fable, Opus, Sonnet, Haiku) por el CLI de Claude Code, o para revisar o continuar una sesión iniciada así.
---

# Subagentes de Claude Code

Cómo manejar Claude Code en modo print desde otro agente. El protocolo que comparten todos los harness (elegir modelo, escribir el encargo, lanzar, verificar, relevar) está en `references/delegation.md`: léelo primero. `S` es el directorio de este archivo.

| | Claude Code |
|---|---|
| Comando | `claude -p --output-format stream-json --verbose`, encargo por stdin |
| Modelos | alias `fable`, `opus`, `sonnet`, `haiku` (el más nuevo de cada familia) o ids completos; ningún comando los lista |
| Esfuerzo | `EFFORT=low\|medium\|high\|xhigh\|max` (`--effort`) |
| Sesiones | retomar por id, bifurcar (`FORK=1`); se guardan por espacio de trabajo en `~/.claude/projects/` |
| Solo lectura | `PERMISSION_MODE=plan` |
| Permisos | un modo de permisos más reglas allow, ask y deny en `.claude/settings.json` |
| Cobro | suscripción de Claude (límites por 5 horas y semanales) o API key (por token) |

## Requisitos

```bash
claude --version     # escrita con la 2.1.332
claude auth status   # sesión con suscripción, o ANTHROPIC_API_KEY en el entorno
jq --version         # 1.6 o superior
```

## Modelos y uso

- `$S/scripts/models.sh` imprime el catálogo: Claude Code no puede listar modelos. Un alias siempre apunta al modelo más nuevo de su familia; un id completo fija uno.
- Los límites de la suscripción son por ventana de 5 horas y por semana; `/usage` en una sesión interactiva muestra lo que queda. Una ejecución que los alcanza termina con `is_error` (run.sh sale con 95; report.sh imprime el mensaje).
- Cada ejecución informa `total_cost_usd`, su precio de API aunque haya suscripción; report.sh lo imprime como `cost`.

## Permisos

- El modo print no puede preguntarle a nadie: run.sh pasa `--permission-prompts none`, así que todo lo que pediría permiso se deniega y el subagente ve la denegación. report.sh las cuenta (`denied=`) y las marca con `--tools`.
- `PERMISSION_MODE` (por defecto `acceptEdits`): `acceptEdits` edita archivos dentro del espacio de trabajo; `plan` es de solo lectura; `dontAsk` corre solo lo que las reglas aprueban de antemano; `auto` deja que un clasificador apruebe (depende del plan y del modelo); `bypassPermissions` se salta todo control, solo para entornos desechables.
- `ALLOW_SHELL=1` (por defecto) agrega `--allowedTools Bash` solo para esa ejecución, para que el subagente pueda correr sus comprobaciones; las reglas deny siguen ganando. `ALLOW_SHELL=0` deja la shell a las reglas allow.
- Reglas en `.claude/settings.json` (`permissions.allow`, `ask`, `deny`): deny gana a ask y a allow, y un allow no puede abrir una excepción en un deny. `Bash(git push *)` también cubre `git push` sin argumentos; `Read(.env)` y `Edit(.env)` aplican a cualquier profundidad; `Read(!.env.example)` después de un deny excluye ese archivo.

## Al lanzar

```bash
EFFORT=high $S/scripts/run.sh sonnet "$O/encargo.md" "$O/tarea.jsonl"
```

- Además de las variables comunes: `PERMISSION_MODE`, `ALLOW_SHELL` y `FORK=1`. Watchdog por defecto: 120 s.
- El subagente carga el espacio de trabajo como una sesión interactiva: `CLAUDE.md`, settings, skills, hooks y servidores MCP. Un hook o un servidor MCP del proyecto también corre para él.

## Sesiones

| Necesidad | Cómo | Efecto |
|---|---|---|
| Devolver hallazgos | `run.sh <mismo modelo> arreglo.md tarea-2.jsonl <sesión>` | Conserva la conversación; el prefijo sigue en caché |
| Relevar a otro modelo | lo mismo con otro modelo | `--model` cambia el modelo al retomar; sin caché |
| Reintentar sin contaminar | `FORK=1 run.sh … <sesión>` | Id nuevo en `.session`; la original queda intacta |
| Archivar | `~/.claude/projects/<ruta del espacio de trabajo>/<sesión>.jsonl` | Solo se retoma desde el mismo espacio de trabajo |

## Problemas conocidos

- En modo print, un archivo de settings que no valida se ignora en silencio (`claude --help`): un error de tipeo en `.claude/settings.json` borra sus reglas deny sin aviso. Revísalo con `jq . .claude/settings.json` y prueba un comando denegado.
- `--output-format stream-json` exige `--verbose` junto con `-p`; run.sh lo pasa.
- El modo print se salta el diálogo de confianza del espacio de trabajo: delega solo en espacios de trabajo en los que confíes.
- El subagente puede lanzar subagentes propios (la herramienta `Agent`); deniega `Agent` para impedirlo.
- `--no-session-persistence` impide retomar la sesión; run.sh nunca lo usa.
