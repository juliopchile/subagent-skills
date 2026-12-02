---
name: cursor-subagents
description: Delega una tarea a un subagente de Cursor CLI (`cursor-agent -p`) desde cualquier orquestador (Claude Code, Codex, OpenCode, otro Cursor o una terminal), y después lee, retoma o verifica su trabajo. Úsala cuando el trabajo deba ir a los modelos de una cuenta de Cursor (Auto, Composer, Claude, GPT, Grok, Gemini y otros), o para revisar o continuar un chat de Cursor iniciado así.
---

# Subagentes de Cursor CLI

Cómo manejar Cursor CLI en modo print desde otro agente. El protocolo que comparten todos los harness (elegir modelo, escribir el encargo, lanzar, verificar, relevar) está en `references/delegation.md`: léelo primero. `S` es el directorio de este archivo.

| | Cursor CLI |
|---|---|
| Comando | `cursor-agent -p --output-format stream-json --trust --force` |
| Modelos | `cursor-agent models`; el plan de la cuenta decide cuáles corren |
| Esfuerzo | parte del id del modelo (`grok-4.7-high`); el id sin sufijo es el esfuerzo por defecto; `-fast` es más rápido y más caro |
| Sesiones | `create-chat` más `--resume <chat>`; sin bifurcación; los chats viven en local y en la cuenta |
| Solo lectura | `MODE=plan` o `MODE=ask` |
| Permisos | allow y deny en `.cursor/cli.json` (proyecto) o `~/.cursor/cli-config.json` |
| Cobro | plan de Cursor; el gratuito solo corre `auto`, con una cuota que no se informa |

## Requisitos

```bash
cursor-agent --version   # escrita con la 2026.11.22; las instalaciones nuevas también lo llaman `agent`
cursor-agent models      # falla sin autenticación
jq --version             # 1.6 o superior
```

- Instalación: `curl https://cursor.com/install -fsS | bash` (deja `cursor-agent` y `agent` en `~/.local/bin`). La aplicación de escritorio trae una copia en `~/.config/Cursor/User/globalStorage/anysphere.cursor-agent-worker/agent-cli/.local/bin/`; run.sh prueba `CURSOR_AGENT`, `cursor-agent`, `agent` y después esa ruta.
- Autenticación: `cursor-agent login` (interactivo: lo hace el usuario) o `CURSOR_API_KEY`. Con la key en el entorno, `cursor-agent status` dice «Not logged in» y aun así las ejecuciones funcionan.

## Modelos y uso

- `$S/scripts/models.sh` agrupa los ids de la cuenta en familias (sin sufijo de esfuerzo ni `-fast`) y las cruza con el catálogo. Agrega el sufijo que necesites entre los esfuerzos de la familia; los modelos parametrizados también aceptan `'<modelo>[effort=high,fast=false]'`.
- Plan gratuito: los modelos con nombre fallan con `ActionRequiredError: Named models unavailable … Free plans can only use Auto` (salida 1), y la cuota de `auto` puede agotarse tras una tarea (`usage limit`). run.sh sale con 95 cuando el CLI sale con 0 pero el resultado trae `is_error`.
- El uso restante solo aparece en el panel de cursor.com, no en el CLI.
- Los modelos marcados «NO ZDR» en `cursor-agent models` no tienen retención cero de datos.

## Permisos

- En `-p` se rechaza todo comando de shell salvo que esté en `permissions.allow` o la ejecución lleve `--force`; las ediciones de archivos corren igual. `ALLOW_SHELL=1` (por defecto) pasa `--force`; las reglas deny siguen ganando (`permissionDenied`, `writePermissionDenied`) y el subagente ve el bloqueo y sigue. `ALLOW_SHELL=0` deja la shell a `allow`.
- `.cursor/cli.json`: `{"permissions": {"allow": [], "deny": ["Shell(git push)", "Read(**/.env)", "Write(**/.env)", "WebFetch(*)"]}}`. `allow` es obligatorio aunque vaya vacío, o la validación del esquema falla. `Shell(git commit)` coincide por prefijo de argumentos; `Read` y `Write` necesitan el comodín `**/` porque las herramientas usan rutas absolutas; no hay sintaxis para excepciones.
- Existe `--sandbox enabled|disabled`, que pisa la configuración; run.sh no lo usa.

## Al lanzar

```bash
$S/scripts/run.sh auto "$O/encargo.md" "$O/tarea.jsonl"
```

- Además de las variables comunes: `MODE`, `ALLOW_SHELL` y `CURSOR_AGENT`. `EFFORT` se ignora. Watchdog por defecto: 120 s.
- Sin id de chat, run.sh corre `create-chat` y guarda el id en `.session` antes de lanzar, así un cuelgue nunca pierde el chat; los reintentos retoman el mismo chat.
- Un chat queda atado a su `--workspace`: retómalo desde el mismo.

## Sesiones

| Necesidad | Cómo | Efecto |
|---|---|---|
| Devolver hallazgos | `run.sh <mismo modelo> arreglo.md tarea-2.jsonl <chat>` | Conserva la conversación; el prefijo sigue en caché (`cache_read`) |
| Relevar a otro modelo | lo mismo con otro modelo | Hereda el chat completo |
| Reintentar sin contaminar | un chat nuevo con un encargo que lleve el estado | No hay bifurcación |
| Archivar | `~/.cursor/projects/<espacio de trabajo>/agent-transcripts/<chat>`; el chat también vive en la cuenta | `ls` y `resume` sin id son interactivos |

## Problemas conocidos

- `cursor agent …` (el lanzador de escritorio) abre la interfaz gráfica e ignora `-p`: usa el binario `cursor-agent`.
- `ls`, `resume` sin id y `login` necesitan una terminal («Raw mode is not supported»).
- Sin `--force` la shell se rechaza, y el subagente informa «Rejected» y sigue como si nada: una tarea «sin errores» en la que no corrió ningún comando es esto.
- El evento `result` junta todos los mensajes del turno; si el informe no es el último mensaje, usa `report.sh --texts`.
- El worker de escritorio pasa su API key en la línea de comandos, visible en `ps`; no es una credencial para orquestadores.
- El CLI hace commits con el trailer `Co-authored-by: Cursor`, que delata un commit del subagente si se afloja una regla deny.
