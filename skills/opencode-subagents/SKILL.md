---
name: opencode-subagents
description: Delega una tarea a un subagente de OpenCode (`opencode run`) desde cualquier orquestador (Claude Code, Codex, Cursor, Grok, Antigravity, otro OpenCode o una terminal), y después lee, retoma, bifurca o verifica su trabajo. Úsala cuando el trabajo deba ir a modelos de OpenCode Zen (gratuitos como DeepSeek, MiMo o Nemotron, o de pago), a modelos de OpenRouter (incluidos sus gratuitos `:free`) o a cualquier otro proveedor configurado en OpenCode, o para revisar o continuar una sesión de OpenCode iniciada así.
---

# Subagentes de OpenCode

Cómo manejar OpenCode de forma no interactiva desde otro agente. El protocolo que comparten todos los harness (elegir modelo, escribir el encargo, lanzar, verificar, relevar) está en `references/delegation.md`: léelo primero. `S` es el directorio de este archivo.

| | OpenCode |
|---|---|
| Comando | `opencode run --standalone --auto --format json` |
| Modelos | `opencode models`: todos los proveedores en los que tienes sesión; los ids de Zen empiezan con `opencode/` (los gratuitos terminan en `-free`) y los de OpenRouter con `openrouter/` (los gratuitos terminan en `:free`) |
| Esfuerzo | `EFFORT=<variante>`, enviado como `-m <modelo>#<variante>`; la variante debe existir para ese modelo |
| Sesiones | retomar por id, bifurcar (`FORK=1`), exportar e importar como JSON |
| Solo lectura | sin flag: `AGENT=plan` deniega las herramientas de edición, pero la shell aún puede escribir |
| Permisos | reglas ordenadas en `opencode.json` (`permissions`; gana la última coincidencia) |
| Cobro | modelos gratuitos de Zen (con límite; sus proveedores entrenan con tus datos), Zen de pago, OpenRouter (modelos gratuitos con límite, los de pago por token) o tus propias keys de proveedor |

## Requisitos

```bash
opencode --version   # escrita con la 2.5.1
opencode models      # córrelo dentro del espacio de trabajo
jq --version         # 1.6 o superior
```

## Modelos y uso

- `$S/scripts/models.sh` cruza `opencode models` con el catálogo. Por defecto muestra Zen y los modelos gratuitos de OpenRouter; `models.sh .` muestra todos y `models.sh '^openai/'` solo uno.
- Los modelos gratuitos de Zen aparecen y desaparecen sin aviso, y sus proveedores entrenan con prompts y salidas: deja los secretos fuera del encargo.
- La cuota gratuita es por modelo o por cuenta: `provider.free-limit`, o HTTP 429 con `retryAfterMs` (unas 5 h).
- `opencode stats --models --cost` muestra el uso por modelo (`--json` para scripts).
- Una variante que el proveedor no define debe declararse en `opencode.json`. La 2.5 movió la configuración de proveedores de `provider` (aún se lee, obsoleto) a `providers`, donde `variants` es una lista:

  ```json
  {"providers": {"opencode": {"models": {"deepseek-v4.1-flash-free": {"variants": [{"id": "high", "settings": {"reasoningEffort": "high"}}]}}}}}
  ```

## OpenRouter

OpenRouter es una pasarela, no un harness: no corre ningún agente, así que no tiene skill propia. El harness es OpenCode, y OpenRouter es uno de sus proveedores; los modelos van como `openrouter/<proveedor>/<modelo>`.

- Conéctalo una vez con `opencode auth login` (elige OpenRouter, pega la key); `opencode auth list` lo muestra.
- Los modelos gratuitos terminan en `:free`. Límites por cuenta: 20 peticiones por minuto, y 50 al día, o 1000 al día tras comprar 10 créditos o más (en total, desde siempre). Pasados esos límites, OpenRouter responde HTTP 429 `rate_limit_exceeded`; un saldo negativo responde 402 incluso en modelos gratuitos.
- `openrouter/openrouter/free` es un router: elige al azar un modelo gratuito que soporte lo que pide la petición (herramientas, imágenes). El modelo cambia de una llamada a otra, así que una sesión retomada puede seguir con otro: usa un modelo `:free` concreto para delegar.
- Los ids `~proveedor/familia-latest` siguen al modelo más nuevo de la familia (`~recursive/flint-latest:free`); una sesión iniciada con uno puede retomarse con un modelo más nuevo.
- OpenCode solo lista los modelos de OpenRouter que conoce su registro. Con `curl`, models.sh además le pide a OpenRouter sus modelos gratuitos y nombra los que OpenCode no lista (`OPENROUTER=0` omite la consulta); declara uno antes de usarlo:

  ```json
  {"providers": {"openrouter": {"models": {"google/gemma-4-31b-it:free": {"name": "Gemma 4 31B (free)", "limit": {"context": 262144}, "capabilities": {"tools": true}}}}}}
  ```

- OpenRouter no conserva prompts salvo que lo actives; lo que cada proveedor gratuito registra o usa para entrenar es política suya: deja los secretos fuera del encargo, como con Zen.

## Permisos

- Las ejecuciones no interactivas necesitan `--auto` (run.sh lo pasa). Aprueba toda petición que no esté denegada explícitamente, incluidas las reglas `ask` y el `ask` por defecto para leer archivos `.env`: solo `deny` protege.
- `opencode.json` en formato V2: `"permissions": [{"action": "shell", "resource": "git push *", "effect": "deny"}, …]`, aplicadas en orden; gana la última coincidencia. Las acciones incluyen `shell`, `read`, `edit`, `webfetch`, `websearch`, `subagent`, `skill` y `external_directory`. `*` coincide con cualquier cosa, `/` incluido; un patrón de shell que termina en ` *` también cubre el comando sin argumentos. V1 usaba `permission`, `bash` y `task`; la 2.5 todavía lee `permission`, pero lo marca como obsoleto.
- Las rutas fuera del proyecto están permitidas por defecto: deniega `external_directory` y vuelve a permitir lo que la tarea necesite (`/tmp/*`, por ejemplo).

## Al lanzar

```bash
EFFORT=high $S/scripts/run.sh opencode/deepseek-v4.1-flash-free "$O/encargo.md" "$O/tarea.jsonl"
```

- Además de las variables comunes: `AGENT`, `TITLE` (por defecto, el nombre del archivo del encargo) y `FORK=1`. Watchdog por defecto: 60 s, porque Zen a veces se cuelga antes de crear la sesión; usa `WATCHDOG=300` con modelos que piensan mucho antes de su primer evento.
- El encargo va por stdin: `opencode run` lee el mensaje de stdin cuando no recibe un argumento de mensaje, así que ni el tamaño del encargo ni un `-` inicial importan.
- Un turno que falla con salida 0 (cuota, HTTP 429, un error del proveedor) deja un evento `error`: run.sh sale con 95 y report.sh imprime el mensaje.
- `--standalone` da a cada ejecución un servidor privado, independiente del servicio en segundo plano.

## Sesiones

| Necesidad | Cómo | Efecto |
|---|---|---|
| Devolver hallazgos | `run.sh <mismo modelo> arreglo.md tarea-2.jsonl <sesión>` | Conserva la conversación; con el mismo modelo el prefijo sigue en caché. Un id mal escrito inicia una sesión nueva con ese id en lugar de fallar |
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
