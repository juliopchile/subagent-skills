# Delegar una tarea a un subagente

El protocolo que comparten todas las skills `*-subagents`; el `SKILL.md` de cada una agrega lo propio de su harness. El **orquestador** es quien delega: cualquier agente en cualquier harness, o una persona en una terminal. El **subagente** es una sesión nueva de otro harness (o del mismo) que solo ve el encargo y el espacio de trabajo.

## 1. Elegir harness y modelo

- Corre `scripts/models.sh` del harness de destino: los modelos que ofrece ahora, cruzados con el catálogo de la skill (`references/catalog.json`). Basta una llamada; no investigues modelos en cada delegación.
- Los tiers miden capacidad, no costo:

  | Tier | Para |
  |---|---|
  | S | diseño abierto, depuración difícil, trabajo autónomo largo |
  | A | la mayoría de las implementaciones a partir de un encargo claro |
  | B | tareas acotadas y bien especificadas; cuenta con una ronda de revisión |
  | C | tareas mecánicas, cortas o simples |
  | ? | sin calificar |

- Elige el modelo según la dificultad de la tarea y el esfuerzo por separado: un modelo fuerte con esfuerzo bajo suele superar a uno débil al máximo.
- Los modelos `new` (ofrecidos pero sin catalogar) y `?` solo reciben trabajo de bajo riesgo hasta que se califiquen: análisis de solo lectura, ediciones pequeñas y aisladas. Cuéntale al usuario cómo le fue a uno, para poder actualizar el catálogo.
- `gone` significa catalogado pero ya no ofrecido. Un catálogo con más de 30 días queda marcado: pide que lo actualicen.
- Los planes gratuitos se agotan por modelo o por cuenta. Prueba un modelo con un encargo de una línea («Responde solo: ok») antes de descartarlo, y después pasa a otro modelo u otro harness.

## 2. Escribir el encargo

El subagente parte sin contexto. El encargo es un archivo autocontenido: qué leer, qué entregar, cómo comprobarlo y cómo informar. Con modelos pequeños, cierra la lista de lectura.

```text
Eres un subagente que trabaja en este directorio. No tienes contexto previo: todo lo que necesitas está abajo o en los archivos indicados.

## Objetivo
<el resultado, en una o dos frases>

## Lee primero
1. <archivo>: <por qué>

## Entrega
1. <archivo o comportamiento>: <el contrato exacto>

## Comprobaciones: córrelas y pega la salida tal cual
<un comando por línea, con el resultado esperado en un comentario>

## Restricciones
- Toca solo los archivos de la entrega; no borres nada que no esté indicado.
- No hagas commit ni push, no cambies de rama ni instales dependencias.
- No abras archivos secretos (.env y similares) ni imprimas credenciales.
- Si encuentras un defecto fuera de la tarea, infórmalo con archivo y línea; no lo arregles.

## Mensaje final
1. Archivos creados o modificados, uno por línea.
2. Salida de cada comprobación, tal cual.
3. Desviaciones respecto de este encargo, o «ninguna».
4. Defectos encontrados, o «ninguno».
```

- Da diseño, no pistas: contratos, firmas, fragmentos. En una refactorización, enumera qué cambia y qué debe quedar.
- En los tests, pide un caso positivo y uno negativo por regla, y la prueba de que cada test nuevo falla sin el arreglo.
- Los harness cargan de forma desigual las instrucciones propias del proyecto (`AGENTS.md`, `CLAUDE.md`): repite en el encargo las reglas que importan.

## 3. Lanzar

```bash
S=<directorio de la skill>                                    # contiene SKILL.md y scripts/
O=${XDG_STATE_HOME:-$HOME/.local/state}/subagents/<proyecto>  # fuera del repo y fuera de /tmp
mkdir -p "$O"
$S/scripts/run.sh <modelo|-> "$O/encargo.md" "$O/tarea.jsonl"                                     # sesión nueva
$S/scripts/run.sh <modelo|-> "$O/arreglo.md" "$O/tarea-2.jsonl" "$(cat "$O/tarea.jsonl.session")"  # misma sesión
```

- Los mismos argumentos en todos los harness; `-` es el modelo por defecto del harness. Variables comunes: `EFFORT`, `WORKSPACE` (por defecto, la raíz git del directorio actual) y `WATCHDOG` (segundos sin salida antes de reintentar; 3 intentos).
- Archivos: `<salida>` (eventos), `<salida>.stderr`, `<salida>.session` (el id para retomar) y `<salida>.pid` (el propio run.sh: haz `kill` para detener la ejecución y su CLI).
- Lánzalo en segundo plano con el mecanismo del orquestador (`run_in_background` en Claude Code, `&` en una terminal) y espera el aviso; no hagas polling con `sleep`. Una tarea tarda de minutos a más de una hora.
- Códigos de salida: el del propio CLI, o `2` uso incorrecto, `95` el CLI salió con 0 pero el turno falló (cuota, modelo rechazado), `96` no se pudo crear la sesión, `97` sin salida tras 3 intentos, `98` no se encontró el CLI.
- Nunca uses `pkill -f` con texto del encargo o del comando: algunos harness llevan el encargo en la línea de comandos del CLI, y el shell del propio orquestador contiene el comando, así que te matarías a ti mismo.
- No corras a la vez dos subagentes que editen los mismos archivos.

## 4. Leer el resultado

```bash
$S/scripts/report.sh "$O/tarea.jsonl" --tools    # --texts: todos los mensajes; --raw: tipos de evento
```

Imprime la sesión (y el modelo y la duración cuando el harness los informa), cada llamada a herramienta con su resultado, los tokens y el mensaje final. Ese mensaje es el informe del subagente, **no la verdad**.

## 5. Verificar antes de aceptar

1. Corre tú las comprobaciones y compáralas con lo que pegó el informe.
2. `git status --short` y `git diff`: solo cambiaron los archivos de la entrega.
3. `grep` de lo que debía conservarse.
4. Rojo o desviación: manda los hallazgos a la misma sesión (plantilla abajo). Dos rojos con el mismo modelo: releva la misma sesión a un modelo más fuerte, o a otro harness con un encargo que lleve el estado.
5. Verde: acepta. Si se hace commit y cómo, lo decide la regla del proyecto, nunca el subagente.

```text
Revisión de tu entrega. Aceptada salvo esto:
1. <archivo>: <qué está mal, con evidencia: salida, línea, diff>. <Qué debe quedar>.
Vuelve a correr y pega: <comprobaciones afectadas>. No cambies nada más.
Termina con la lista de archivos que tocaste.
```

Una segunda opinión barata: una sesión nueva de solo lectura (cada skill dice cómo) que revise solo el diff; confirma con `grep` cada cosa que afirme.

## 6. Sesiones entre modelos y harness

- Retomar con el mismo modelo conserva la conversación y su caché. Otro modelo sobre la misma sesión reenvía el historial sin caché y necesita una ventana suficiente.
- Las sesiones no pasan de un harness a otro: escribe un encargo de relevo con el contexto, las reglas, el estado actual y lo que falta.
- El modelo que toma el relevo no sabe qué modelo habló antes; díselo si importa.
- Anota el id de cada sesión donde el proyecto lleve su registro.
