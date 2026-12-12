---
name: grok-subagents
description: Delega una tarea a un subagente de Grok Build (`grok -p`, el CLI de programación de xAI) desde cualquier orquestador (Claude Code, Codex, Cursor, OpenCode, Antigravity, otro Grok o una terminal), y después lee, retoma, bifurca o verifica su trabajo. Úsala cuando el trabajo deba ir a modelos Grok, o cuando el usuario diga «Cursor» pero solo `grok` esté instalado o con sesión (Grok Build inicia sesión con una cuenta de Cursor), o para revisar o continuar una sesión de Grok iniciada así.
---

# Subagentes de Grok Build

Cómo manejar Grok Build en modo headless desde otro agente. El protocolo que comparten todos los harness (elegir modelo, escribir el encargo, lanzar, verificar, relevar) está en `references/delegation.md`: léelo primero. `S` es el directorio de este archivo.

**¿Grok o Cursor?** Grok Build ahora inicia sesión con una cuenta de Cursor además de una de Grok, lee las reglas, skills y hooks de `.cursor/`, y su instalador también lo llama `agent`. Los usuarios pueden nombrarlo de cualquiera de las dos formas. Si el usuario pide «Cursor» y `cursor-agent` falta o no tiene sesión mientras `grok` sí (`grok whoami`), usa esta skill y dilo; si pide «Grok» y solo funciona `cursor-agent`, usa `cursor-subagents`.

| | Grok Build |
|---|---|
| Comando | `grok -p --prompt-file <encargo> --output-format stream-json --trust` |
| Modelos | `grok models`; la sesión (Grok, Cursor o `XAI_API_KEY`) decide cuáles |
| Esfuerzo | `EFFORT=none…max` (`--effort`); un modelo solo acepta los niveles que anuncia |
| Sesiones | retomar por id (`-r`), bifurcar (`FORK=1`); se guardan por directorio de trabajo en `~/.grok/sessions/` |
| Solo lectura | `PERMISSION_MODE=plan`, o `SANDBOX=read-only` |
| Permisos | un modo más reglas allow, ask y deny en `.grok/config.toml` y `.claude/settings.json` |
| Cobro | plan de Grok o de Cursor (incluido el gratuito) o una API key de xAI (por token) |

## Requisitos

```bash
grok --version   # escrita con la 2.0.15
grok whoami      # «Logged in as …»; `grok models` nombra la sesión (cursor.com, grok.com)
jq --version     # 1.6 o superior
```

- Instalación: `curl -fsSL https://x.ai/cli/install.sh | bash` deja `grok` (y `agent`) en `~/.local/bin`. run.sh prueba `GROK`, `grok`, `~/.local/bin/grok` y después `~/.grok/bin/agent-host`, nunca `agent`.
- Autenticación: `grok login` (navegador; lo hace el usuario), `grok login --device-auth` en una máquina sin navegador, o `XAI_API_KEY` en el entorno. Una sesión guardada gana a la key.

## Modelos y uso

- `$S/scripts/models.sh` cruza `grok models` con el catálogo. Una sesión de Cursor en el plan gratuito solo ofrece `grok-4.7`.
- `grok usage` imprime el plan, la parte usada y el próximo reinicio. Pasado el límite la ejecución falla: sale con código distinto de cero, o termina sin línea `result` (run.sh sale con 95).
- `total_cost_usd` aparece solo cuando el servidor informa un costo completo, normalmente con API key.

## Permisos

- Una ejecución headless no puede preguntar: lo que pediría permiso se rechaza y al subagente se le dice por qué. `ALLOW_SHELL=1` (por defecto) pasa `--always-approve`, así que corre toda llamada no denegada; las reglas deny y los hooks siguen aplicando. `ALLOW_SHELL=0` corre en `PERMISSION_MODE` (por defecto `acceptEdits`): las ediciones pasan, la shell solo por reglas allow (y los comandos de solo lectura propios de Grok).
- `PERMISSION_MODE=plan` rechaza toda edición salvo el archivo del plan. `SANDBOX=read-only` o `strict` agrega un sandbox del sistema operativo (Linux: escrituras y, en esos dos, la red de los procesos hijos); `workspace` escribe solo en el espacio de trabajo y en los directorios temporales.
- Las reglas vienen de `~/.grok/config.toml`, del `.grok/config.toml` del proyecto (`[permission] deny = ["Bash(git push:*)", …]`) y también de `.claude/settings.json` y `settings.local.json`. Se combinan; `deny` gana a `ask` y `allow` sea cual sea el archivo.
- Las reglas del proyecto, `AGENTS.md` y las skills del proyecto solo se cargan en una carpeta de confianza: run.sh pasa `--trust`. Delega solo en espacios de trabajo en los que confíes.
- `Bash(git push)` es un prefijo simple sin límite de palabra (también coincide con `git pushx`); `Bash(cmd:*)` es el mismo prefijo; `Bash(git push *)` es un glob que no cubre el comando sin argumentos. Una regla de ruta necesita `**/` para coincidir a cualquier profundidad: `Read(.env)` coincide solo con esa ruta exacta, `Read(**/.env)` con cualquier `.env`. No hay sintaxis para excepciones.
- Con reglas deny de Bash, o reglas deny de Read y Edit, un comando que Grok no puede dividir (`$(…)`, comillas invertidas, `grep -r` sobre rutas denegadas) se rechaza incluso con always-approve: pide al subagente que use comandos simples.
- `SUBAGENTS=0` pasa `--no-subagents`: las reglas `Agent(...)` de los archivos de settings se omiten, así que este flag es la forma de prohibir subagentes anidados.

## Al lanzar

```bash
EFFORT=high $S/scripts/run.sh grok-4.7 "$O/encargo.md" "$O/tarea.jsonl"
```

- Además de las variables comunes: `PERMISSION_MODE`, `ALLOW_SHELL`, `SANDBOX`, `SUBAGENTS`, `FORK=1` y `GROK`. Watchdog por defecto: 120 s.
- El encargo va por `--prompt-file`, así que ni su tamaño ni un `-` inicial importan.
- El subagente carga el espacio de trabajo como una sesión interactiva: `AGENTS.md` (y `CLAUDE.md`), las skills de `.grok/`, `.agents/`, `.claude/` y `.cursor/`, hooks y servidores MCP.
- Una ejecución headless espera hasta 10 minutos, antes de salir, el trabajo en segundo plano que haya iniciado el subagente.

## Sesiones

| Necesidad | Cómo | Efecto |
|---|---|---|
| Devolver hallazgos | `run.sh <mismo modelo> arreglo.md tarea-2.jsonl <sesión>` | Conserva la conversación y su caché |
| Relevar a otro modelo | lo mismo con otro modelo | `-m` cambia el modelo al retomar |
| Reintentar sin contaminar | `FORK=1 run.sh … <sesión>` | Id nuevo en `.session`; la original queda intacta |
| Archivar | `~/.grok/sessions/<cwd codificado>/<sesión>/`; `grok export <sesión>` escribe Markdown | `grok sessions list` muestra las recientes |

## Problemas conocidos

- `stream-json` no tiene evento de error: una ejecución fallida termina sin línea `result` y el motivo está en `<salida>.stderr`. report.sh lo dice.
- Un modelo que piensa en silencio durante 300 s termina la ejecución (`GROK_HEADLESS_RETRY_DEADLINE_SECS` lo cambia).
- El texto de un subagente anidado (Task) no sale en el stream; solo se ve la llamada que lo inició.
- `-r` también acepta el título de una sesión; pasa ids, como hace run.sh, para evitar una coincidencia ambigua.
- run.sh fija `GROK_DISABLE_AUTOUPDATER=1` y `--no-auto-update`, así una ejecución nunca actualiza el CLI a mitad de camino.
