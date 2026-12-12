---
name: antigravity-subagents
description: Delega una tarea a un subagente de Google Antigravity CLI (`agy --print`) desde cualquier orquestador (Claude Code, Codex, Cursor, Grok, OpenCode, otro Antigravity o una terminal), y después lee, retoma o verifica su trabajo. Úsala cuando el trabajo deba ir a modelos Gemini por Antigravity (AGY), con una cuenta de Google gratuita o de pago, o para revisar o continuar una conversación de Antigravity iniciada así.
---

# Subagentes de Antigravity

Cómo manejar Antigravity CLI (`agy`) en modo print desde otro agente. El protocolo que comparten todos los harness (elegir modelo, escribir el encargo, lanzar, verificar, relevar) está en `references/delegation.md`: léelo primero. `S` es el directorio de este archivo.

| | Antigravity CLI |
|---|---|
| Comando | `agy --print=<encargo> --output-format stream-json --mode accept-edits` |
| Modelos | `agy models`; la cuenta decide cuáles (una cuenta gratuita: Gemini 4 Hydrogen) |
| Esfuerzo | parte del id del modelo (`gemini-4-hydrogen-high`), o `EFFORT` (`--effort`) |
| Sesiones | retomar por id de conversación (`--conversation`); sin bifurcación fuera de la interfaz interactiva |
| Solo lectura | `MODE=plan` |
| Permisos | reglas allow, ask y deny en `settings.json` (`permissions`); un modo por encima |
| Cobro | plan de la cuenta de Google: el gratuito y AI Plus reponen una cuota cada semana; Pro y Ultra cada cinco horas, hasta un límite semanal |

## Requisitos

```bash
agy --version   # escrita con la 1.5.30
agy usage       # la cuota que queda; falla sin sesión
jq --version    # 1.6 o superior
```

- Inicio de sesión: corre `agy` una vez en una terminal (OAuth de Google: lo hace el usuario); el modo print reutiliza la sesión guardada y, sin ella, sale con `authentication required`. Una API key solo funciona con `"modelProvider": "gemini"` en `~/.gemini/antigravity-cli/settings.json` más `GEMINI_API_KEY`.

## Modelos y uso

- `$S/scripts/models.sh` agrupa los ids de la cuenta en familias (sin sufijo de esfuerzo) y las cruza con el catálogo. A run.sh pásale el id con sufijo (`gemini-4-hydrogen-high`); `EFFORT` agrega `--effort`.
- `agy usage` muestra la parte que queda del límite semanal y cuándo se reinicia. Una ejecución que no puede responder (cuota, modelo desconocido) termina con `status: "ERROR"` y sale con 1; un `--model` incorrecto no cae en otro modelo.
- El CLI puede recopilar datos de uso para Google; el ajuste está en la cuenta, no en `settings.json`.

## Permisos

- El modo print no puede preguntar: una llamada que necesita aprobación se deniega sin cortar la ejecución (soft-deny), al subagente se le avisa y sigue, y la ejecución igual sale con 0. `ALLOW_SHELL=1` (por defecto) pasa `--dangerously-skip-permissions`, así que corre toda llamada no denegada; las reglas deny aplican en todos los modos. `ALLOW_SHELL=0` deja la shell a las reglas allow.
- `MODE`: `accept-edits` (por defecto) edita archivos en el espacio de trabajo; `plan` es de solo lectura; `auto` deja que un clasificador decida y necesita el sandbox.
- Reglas: `"permissions": {"allow": [], "ask": [], "deny": []}` en `~/.gemini/antigravity-cli/settings.json`. Sintaxis `acción(objetivo)`: `command(git push)` coincide por prefijo de palabras (también el comando sin argumentos); `command(regex:…)` por token; `read_file(ruta)` y `write_file(ruta)` cubren un directorio de forma recursiva (`write_file` implica lectura); `read_url(dominio)` y `execute_url(dominio)` para la web; `mcp(servidor/herramienta)`. `deny` gana a `ask` y `allow`; no hay sintaxis para excepciones.
- Los permisos de proyecto se guardan fuera del repositorio (en los registros de proyectos de Antigravity), así que un repositorio no puede llevarlos. La convención de esta skill: `.agents/antigravity-settings.json` en el espacio de trabajo (ver `templates/`) contiene `{"permissions": …}` y run.sh lo pasa con `--settings` en esa ejecución. `SETTINGS=<archivo>` apunta a otro; `SETTINGS=` lo desactiva.
- Escribir fuera del espacio de trabajo necesita aprobación, así que el modo print lo deniega salvo que `allowNonWorkspaceAccess` esté activado; leer fuera está permitido.
- `SANDBOX=1` (`--sandbox`): namespaces de Linux; escribe solo en el espacio de trabajo, temporales y cachés de compilación; sin red salvo los dominios que permita `read_url`; `~/.ssh` y `.env` ocultos. No hace nada donde los user namespaces sin privilegios están bloqueados.

## Al lanzar

```bash
$S/scripts/run.sh gemini-4-hydrogen-high "$O/encargo.md" "$O/tarea.jsonl"
```

- Además de las variables comunes: `MODE`, `ALLOW_SHELL`, `SANDBOX`, `SETTINGS` y `AGY`. Watchdog por defecto: 120 s.
- El CLI solo recibe el encargo como valor de `--print`: run.sh pasa `--print=<encargo>` (un `-` inicial es seguro) y rechaza un encargo de 128 KiB o más (el límite de Linux para un argumento). Se ve en `ps` mientras dura la ejecución.
- El subagente lee `GEMINI.md` y `AGENTS.md`, y las skills, reglas, hooks y servidores MCP de `.agents/` desde el directorio de trabajo hasta la raíz del repositorio, más `~/.gemini/config/`.

## Sesiones

| Necesidad | Cómo | Efecto |
|---|---|---|
| Devolver hallazgos | `run.sh <mismo modelo> arreglo.md tarea-2.jsonl <conversación>` | Conserva la conversación |
| Relevar a otro modelo | lo mismo con otro modelo | `--model` aplica a la conversación retomada |
| Reintentar sin contaminar | una conversación nueva con un encargo que lleve el estado | `/fork` solo existe en modo interactivo |
| Archivar | `agy conversations list`; se guardan en `~/.gemini/antigravity-cli/` | Las conversaciones quedan atadas al directorio de trabajo: retoma desde el mismo |

## Problemas conocidos

- Los tokens, turnos y duración del evento `result` suman toda la conversación, no solo esta ejecución: report.sh los marca `(conversation)`.
- Una llamada denegada por soft-deny no hace fallar la ejecución: revisa `[error: …]` en `report.sh --tools` y el aviso en stderr.
- Un espacio de trabajo que no está en `trustedWorkspaces` (`settings.json`) no se ha probado en modo print: márcalo como de confianza primero en un `agy` interactivo.
- `agy -p` sin valor es un error: `--print` recibe el prompt como valor.
