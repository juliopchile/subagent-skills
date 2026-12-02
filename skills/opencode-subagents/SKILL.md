---
name: opencode-subagents
description: Delega una tarea a un subagente de OpenCode (`opencode run`) desde cualquier orquestador (Claude Code, Codex, Cursor, otro OpenCode o una terminal), y después lee, retoma, bifurca o verifica su trabajo. Úsala cuando el trabajo deba ir a modelos de OpenCode Zen (gratuitos como DeepSeek, MiMo o Nemotron, o de pago) o a cualquier proveedor configurado en OpenCode, o para revisar o continuar una sesión de OpenCode iniciada así.
---

# Subagentes de OpenCode

Cómo manejar OpenCode de forma no interactiva desde otro agente. El protocolo que comparten todos los harness (elegir modelo, escribir el encargo, lanzar, verificar, relevar) está en `references/delegation.md`: léelo primero. `S` es el directorio de este archivo.

| | OpenCode |
|---|---|
| Comando | `opencode run --standalone --auto --format json` |
| Modelos | `opencode models`: todos los proveedores en los que tienes sesión; los ids de Zen empiezan con `opencode/` y los gratuitos terminan en `-free` |
| Esfuerzo | `EFFORT=<variante>`, enviado como `-m <modelo>#<variante>`; la variante debe existir para ese modelo |
| Sesiones | retomar por id, bifurcar (`FORK=1`), exportar e importar como JSON |
| Solo lectura | sin flag: `AGENT=plan` deniega las herramientas de edición, pero la shell aún puede escribir |
| Permisos | reglas ordenadas en `opencode.json` (`permissions`; gana la última coincidencia) |
| Cobro | modelos gratuitos de Zen (con límite; sus proveedores entrenan con tus datos), Zen de pago, o tus propias keys de proveedor |

## Requisitos

```bash
opencode --version   # escrita con la 2.4.2
opencode models      # córrelo dentro del espacio de trabajo
jq --version         # 1.6 o superior
```

## Modelos y uso

- `$S/scripts/models.sh` cruza `opencode models` con el catálogo. Por defecto muestra el proveedor Zen; `models.sh .` muestra todos y `models.sh '^openai/'` solo uno.
- Los modelos gratuitos de Zen aparecen y desaparecen sin aviso, y sus proveedores entrenan con prompts y salidas: deja los secretos fuera del encargo.
- La cuota gratuita es por modelo o por cuenta: `provider.free-limit`, o HTTP 429 con `retryAfterMs` (unas 5 h).
- `opencode stats --models --cost` muestra el uso por modelo (`--json` para scripts).
- Una variante que el proveedor no define debe declararse en `opencode.json`:

  ```json
  {"provider": {"opencode": {"models": {"deepseek-v4.1-flash-free": {"variants": {"high": {"reasoningEffort": "high"}}}}}}}
  ```

## Permisos

- Las ejecuciones no interactivas necesitan `--auto` (run.sh lo pasa). Aprueba toda petición que no esté denegada explícitamente, incluidas las reglas `ask` y el `ask` por defecto para leer archivos `.env`: solo `deny` protege.
- `opencode.json` en formato V2: `"permissions": [{"action": "shell", "resource": "git push *", "effect": "deny"}, …]`, aplicadas en orden; gana la última coincidencia. Las acciones incluyen `shell`, `read`, `edit`, `webfetch`, `websearch`, `subagent`, `skill` y `external_directory`. `*` coincide con cualquier cosa, `/` incluido; un patrón de shell que termina en ` *` también cubre el comando sin argumentos. V1 usaba `permission`, `bash` y `task`.
- Las rutas fuera del proyecto están permitidas por defecto: deniega `external_directory` y vuelve a permitir lo que la tarea necesite (`/tmp/*`, por ejemplo).

## Al lanzar

```bash
EFFORT=high $S/scripts/run.sh opencode/deepseek-v4.1-flash-free "$O/encargo.md" "$O/tarea.jsonl"
```

- Además de las variables comunes: `AGENT`, `TITLE` (por defecto, el nombre del archivo del encargo) y `FORK=1`. Watchdog por defecto: 60 s, porque Zen a veces se cuelga antes de crear la sesión; usa `WATCHDOG=300` con modelos que piensan mucho antes de su primer evento.
- `--standalone` da a cada ejecución un servidor privado, independiente del servicio en segundo plano.

## Sesiones

| Necesidad | Cómo | Efecto |
|---|---|---|
| Devolver hallazgos | `run.sh <mismo modelo> arreglo.md tarea-2.jsonl <sesión>` | Conserva la conversación; con el mismo modelo el prefijo sigue en caché |
| Relevar a otro modelo | lo mismo con otro modelo | Reenvía el historial sin caché: el destino necesita una ventana suficiente |
| Reintentar sin contaminar | `FORK=1 run.sh … <sesión>` | Id nuevo en `.session`; la original queda intacta |
| Archivar o mover | `opencode session export <id> > s.json`, `opencode session import s.json` | La sesión completa en JSON |

## Problemas conocidos

- Cuelgue antes de que exista la sesión: el log (`~/.local/share/opencode/log/`) muestra `init` y nunca `created id=`. Es intermitente y afecta a cualquier modelo; el watchdog reintenta.
- Si run.sh falla a mitad de la tarea (un 400 del proveedor, por ejemplo), revisa si la sesión terminó igual antes de relanzar: `opencode session export <id>` muestra su último mensaje.
- Cada turno reenvía unos 8K tokens del prompt de sistema de OpenCode, en caché dentro de una sesión; cambiar de modelo a mitad de sesión pierde la caché.
- `AI_APICallError: Insufficient balance` en el log viene del agente que titula las sesiones: es inofensivo.
- Los modelos MiniMax terminan su turno cuando anuncian un paso («ahora voy a…»): manda bloques cortos, uno por mensaje sobre la misma sesión, y pide que no escriban texto entre herramientas.
- Los modelos Beam se saltan tests e inflan el código en tareas grandes; como relevo terminan bien una tarea empezada.
