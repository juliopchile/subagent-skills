---
name: codex-subagents
description: Delega una tarea a un subagente de Codex CLI de OpenAI (`codex exec`) desde cualquier orquestador (Claude Code, Cursor, Grok, OpenCode, Antigravity, otro Codex o una terminal), y después lee, retoma o verifica su trabajo. Úsala cuando el trabajo deba ir a modelos GPT de OpenAI por Codex, con un plan de ChatGPT o una API key, o para revisar o continuar un hilo de Codex iniciado así.
---

# Subagentes de Codex

Cómo manejar Codex CLI en modo exec desde otro agente. El protocolo que comparten todos los harness (elegir modelo, escribir el encargo, lanzar, verificar, relevar) está en `references/delegation.md`: léelo primero. `S` es el directorio de este archivo.

| | Codex CLI |
|---|---|
| Comando | `codex exec --json`, encargo por stdin |
| Modelos | `codex debug models`; la sesión (ChatGPT o API key) decide cuáles |
| Esfuerzo | `EFFORT=low…max` (`ultra` en algunos modelos), enviado como `model_reasoning_effort` |
| Sesiones | `codex exec resume <hilo>`; sin bifurcación fuera de la interfaz interactiva |
| Solo lectura | `SANDBOX=read-only` |
| Permisos | un sandbox más reglas de comandos en `.codex/rules/*.rules`; nada por ruta de archivo |
| Cobro | cuota del plan de ChatGPT (incluido el gratuito) o API key (por token) |

## Requisitos

```bash
codex --version        # escrita con la 0.172.0
codex login status     # «Logged in using ChatGPT» o una API key
jq --version           # 1.6 o superior
```

- Autenticación: `codex login` (ChatGPT en el navegador: lo hace el usuario), `codex login --with-api-key` (lee la key por stdin) o `CODEX_API_KEY` en el entorno para exec.

## Modelos y uso

- `$S/scripts/models.sh` cruza `codex debug models` con el catálogo. El modelo `-` usa `model` y `model_reasoning_effort` de `~/.codex/config.toml`.
- La cuota de ChatGPT se agota por ventana; pasada esa cuota, un turno falla con `turn.failed` «You've hit your usage limit … try again at <fecha>» (run.sh sale con 95). El `/status` interactivo muestra los límites. Una API key no tiene cuota y paga por token; las notas del catálogo traen precios de API.
- Con sesión de ChatGPT, los prompts pueden usarse para entrenamiento según la configuración de la cuenta; con API key no.

## Permisos

Dos capas, y ninguna funciona por ruta de archivo:

1. **Sandbox** (`SANDBOX`, por defecto `workspace-write`): escribe solo dentro del espacio de trabajo y en `/tmp`, sin red (`NETWORK=1` la activa) y con `.git` en solo lectura, así que el subagente no puede hacer commit. `read-only` para revisiones; `danger-full-access` lo quita.
2. **Reglas de comandos** en `.codex/rules/*.rules` y `~/.codex/rules/`: `prefix_rule(pattern=["git", "push"], decision="forbidden")`. Gana la coincidencia más estricta (`forbidden` sobre `prompt` sobre `allow`). run.sh fija `approval_policy="never"`, así que lo que requiere aprobación falla en vez de quedarse colgado.

- Una regla `allow` corre su comando **fuera** del sandbox: nunca hagas listas de permitidos amplias.
- Los comandos con redirecciones, sustituciones, variables o comodines no se dividen y se comparan como un solo `bash -lc "<script>"`, así que las reglas por prefijo no los atrapan; la barrera que aguanta es el sandbox.
- Proteger archivos por ruta (`.env`, lockfiles) queda a cargo del encargo y de `git status --short` al verificar.
- `codex execpolicy check --rules <archivo> -- git push origin main` muestra la decisión para un comando; `match = [...]` y `not_match = [...]` dentro de una regla son ejemplos que se comprueban al cargar el archivo.

## Al lanzar

```bash
EFFORT=high $S/scripts/run.sh gpt-5.6-terra "$O/encargo.md" "$O/tarea.jsonl"
```

- Además de las variables comunes: `SANDBOX` y `NETWORK=1`. Watchdog por defecto: 120 s. También escribe `<salida>.last.md`, el último mensaje tal como lo guarda Codex.
- Codex lee el `AGENTS.md` del espacio de trabajo por su cuenta; aun así, el encargo lleva las reglas de la tarea.
- Bajo el sandbox, los archivos que escriba una comprobación deben ir dentro del espacio de trabajo o en `/tmp`.

## Sesiones

| Necesidad | Cómo | Efecto |
|---|---|---|
| Devolver hallazgos | `run.sh <mismo modelo> arreglo.md tarea-2.jsonl <hilo>` | `codex exec resume`: conserva la conversación; el prefijo sigue en caché |
| Relevar a otro modelo | lo mismo con otro modelo | `resume` acepta `-m` y hereda todo lo leído |
| Reintentar sin contaminar | un hilo nuevo con un encargo que lleve el estado | `codex fork` solo existe en modo interactivo |
| Archivar | `~/.codex/sessions/AAAA/MM/DD/rollout-*-<hilo>.jsonl`; `codex archive <hilo>` | `--ephemeral` impediría retomar; run.sh nunca lo usa |

## Problemas conocidos

- `codex exec` se niega a correr fuera de un repositorio git sin `--skip-git-repo-check`; run.sh lo pasa.
- `resume` no acepta ni `-s` ni `-C`: run.sh fija el sandbox con `-c sandbox_mode=…` y el directorio con `cd`, para que un turno retomado conserve el sandbox de la tarea.
- `~/.codex/rules/default.rules` acumula las reglas `allow` aprobadas en sesiones interactivas (incluso `git commit`); son globales y todo subagente las hereda. Revísalo antes de confiar en las reglas del proyecto.
- Un archivo de reglas mal formado no falla al arrancar: después de editarlo, prueba un comando prohibido.
- `resume`, `fork` y `login` sin argumentos abren selectores interactivos; guarda los ids (run.sh los deja en `.session`).
