# RuEn Translator

Traductor de chat **offline** para World of Warcraft **5.4.8 (Mists of Pandaria)**.
Traduce **ruso, inglés y portugués → español** y, en sentido contrario, lo que **tú
escribes en español → ruso o inglés**. Funciona con diccionarios locales, sin conexión a
internet ni dependencias.

**Diseño y creación original:** isaias4029 (Discord: @isaias4029).
**Mejoras, nuevas opciones y compatibilidad con WIM 3.6.18:** warrinton (Discord: @warrinton).

## Novedades de la v1.1.0.2

- Créditos: `CREDITS.txt`, autores en el `.toc`, en la cabecera de `Core.lua` y en el panel
  de Menú > Interfaz > AddOns > RuEn Translator. Sin cambios en el funcionamiento.

## Novedades de la v1.1.0.1

- API pública `RuEnTranslatorAPI` para que otros addons usen los botones RU/EN (la usa WIM).
- Mayús + clic solo deshace si la caja sigue con la traducción (no borra lo que hayas escrito después).

## Novedades de la v1.1.0.0 (fusión con WoWChatTranslator)

- **Portugués → español** (`[PT>ES]`), con detección propia (ã, õ, ç, "você", "kkk"...).
  La jerga de WoW (tank, heal, soo, lfm...) se toma del diccionario inglés.
- **Escribir en ruso o inglés**: botones **RU / EN** junto a la caja de chat.
- **Diccionarios ampliados**: +2.110 entradas en ruso, +554 en inglés y 554 en portugués.
  Si una palabra estaba en los dos addons, se mantuvo la nuestra.
- **Ruso**: se reconocen más declinaciones (se quita la terminación: "танками" → "танк").
- **Palabras desconocidas**: las que el diccionario ya conoce salen solas de la lista.
- Los mensajes en chino, japonés o coreano se ignoran.
- Ventana con dos pestañas nuevas: **Escribir** (opciones y prueba en vivo) y **Ayuda**
  (cuadros explicativos y todos los comandos).
- Corrección: `soo` ya no se traduce como "así que" sino como "Asedio de Orgrimmar (SoO)".

## Instalación

1. Copia la carpeta `RuEnTranslator` a:
   `World of Warcraft\Interface\AddOns\`
   (debe quedar `...\AddOns\RuEnTranslator\RuEnTranslator.toc`).
2. Si tenías **WoWChatTranslator**, desactívalo: este addon ya incluye todo lo suyo, y con
   los dos activos verías dos traducciones del mismo mensaje.
3. Inicia el juego. En la pantalla de selección de personaje, pulsa **Addons** y comprueba
   que *RuEn Translator* está activado. Si aparece como "desactualizado", marca
   **Cargar addons desactualizados**.
4. Al entrar verás en el chat: `[RuEn] v1.1.0.2 cargado`.

## Uso rápido

### Leer: el addon traduce solo

Cuando alguien escriba en ruso, inglés o portugués en un canal activado, verás el mensaje
original y, debajo, la traducción:

```
[Ledii]: Ищу танка и хила в рейд
[RU>ES] Busco tanque y sanador en banda
```

Canales activados por defecto: Decir, Grupo, Banda, Hermandad, Susurros, Instancia y
canales numerados (World). Gritar y Oficiales están desactivados.

### Escribir: botones RU / EN

1. Abre la caja de chat (Intro) y escribe en español: `busco tanque para la banda`
2. Junto a la caja aparecen **RU** y **EN**:
   - **Clic izquierdo**: tu texto cambia a la traducción (`ищу танк для рейд`); revísalo y
     pulsa Intro.
   - **Clic derecho**: traduce y envía al momento.
   - **Mayús + clic**: deshace (vuelve tu texto en español).
3. Funciona en todos los canales y con comandos: `/g hola a todos`, `/w Nombre gracias`
   (el comando y el nombre del destinatario no se tocan).

Puedes probarlo sin enviar nada en la pestaña **Escribir** o con `/ret out ru <texto>`.

#### Con WIM (ventanas de susurros)

Con la versión adaptada de **WIM 3.6.18** (`WIM-3.6.18-ruen1`):

- Los susurros que recibes salen traducidos dentro de la ventana de WIM.
- Cada ventana de WIM lleva los botones **RU / EN** (mismo uso que en el chat) y un botón
  de **historial** que abre toda la conversación, con sus traducciones, en una ventana
  aparte para leerla o copiarla. Si tienes **ElvUI**, se usa su ventana de historial.
- Qué botones se ven se decide en la pestaña **Escribir** de este addon.

## Ventana de opciones

`/ret ui`, o el botón del minimapa (también hay un acceso directo en
Menú > Interfaz > AddOns > RuEn Translator). Pestañas:

| Pestaña | Contenido |
|---|---|
| General | Mostrar original, disposición, idiomas (ruso/inglés/portugués), nombres oficiales en `[enlaces]`, cobertura mínima |
| Canales | Qué canales se traducen |
| Apariencia | Color, tamaño de fuente y botón del minimapa |
| Escribir | Botones RU/EN junto a la caja de chat y cuadro de prueba en vivo |
| Ayuda | Explicación de cada función y lista de comandos (`/ret ayuda` la abre directamente) |

Botón del minimapa: clic izq. abre la ventana, clic der. activa/desactiva y al
arrastrarlo se mueve (`/ret minimap reset` lo devuelve a su sitio).

## Comandos (`/ret` o `/ruen`)

| Comando | Acción |
|---|---|
| `/ret ui` (o `config`) | Abre la ventana principal con todas las opciones |
| `/ret ayuda` | Abre la ventana en la pestaña Ayuda |
| `/ret minimap <on\|off\|reset>` | Muestra/oculta el botón del minimapa, o lo devuelve a su posición original |
| `/ret on` · `off` · `toggle` | Activa/desactiva la traducción |
| `/ret status` | Muestra la configuración |
| `/ret lang <ru\|en\|pt> <on\|off>` | Idiomas de origen |
| `/ret channel <canal> <on\|off>` | Canales: say, yell, party, raid, guild, officer, whisper, instance, world |
| `/ret original <on\|off>` | Mostrar/ocultar el mensaje original |
| `/ret layout <below\|inline>` | Traducción debajo o en la misma línea |
| `/ret color RRGGBB` | Color de la traducción |
| `/ret fontsize <8-24\|off>` | Tamaño de fuente de las ventanas de chat |
| `/ret gamedb <on\|off\|clear>` | Nombres oficiales del juego en los `[enlaces]` (`clear` olvida los aprendidos) |
| `/ret out <ru\|en> <texto>` | Prueba cómo quedaría tu texto en ruso o inglés (no lo envía) |
| `/ret buttons <on\|off>` | Botones RU/EN junto a la caja de chat |
| `/ret coverage <0-100>` | % mínimo de palabras reconocidas para mostrar una traducción |
| `/ret translate <texto>` | Prueba el traductor y muestra la cobertura |
| `/ret detect <texto>` | Prueba la detección de idioma |
| `/ret add <ru\|en\|pt> <origen> = <traducción>` | Añade una entrada al diccionario |
| `/ret del <ru\|en\|pt> <origen>` | Elimina una entrada propia |
| `/ret list [ru\|en\|pt]` | Lista tus entradas propias |
| `/ret learn <on\|off>` | Registra las palabras que el diccionario no conoce |
| `/ret unknown [ru\|en\|pt] [n]` · `clear` | Muestra las desconocidas más frecuentes |
| `/ret export` | Ventana con desconocidas y mensajes, lista para copiar |
| `/ret stats` · `clearcache` | Estadísticas / vaciar caché |
| `/ret debug <on\|off>` | Muestra por qué cada mensaje se traduce o no |
| `/ret reset` | Restablece ajustes (conserva tu diccionario propio) |

## Cómo funciona (y sus límites)

La traducción es **palabra por palabra con frases**, sin gramática, en los dos sentidos.
Funciona muy bien con jerga de WoW (LFM, tanque, sanador, banda, botín...) y de forma
aceptable con frases cortas; la conversación libre solo se traduce en parte. Para no
mostrar resultados confusos, si se reconoce menos del 50 % de las palabras no se muestra
nada (ajustable con `/ret coverage`). Si la "traducción" queda igual que el original,
tampoco se muestra.

Al escribir, la traducción usa primero una tabla revisada a mano con lo más habitual del
chat (`Outgoing.lua`) y después el diccionario al revés. El ruso sale sin declinar
(`для рейд` en vez de `для рейда`), pero se entiende.

## Nombres entre corchetes: base de datos del juego

Si tu cliente está en **español (esES o esMX)**, el texto de los enlaces `[Nombre]`
(objetos, hechizos, logros, monedas, misiones, bandas, mascotas, Diario de encuentros...)
se cambia por su **nombre oficial en español**, sacado del propio juego a partir del ID que
lleva el enlace. El enlace sigue funcionando al hacer clic.

- Si el juego no conoce el nombre (o tu cliente está en otro idioma), se usa el
  **diccionario como respaldo**.
- Cada nombre resuelto se **recuerda**, así que los corchetes escritos a mano sin enlace
  (`LFM [Siege of Orgrimmar]`) también se traducen una vez visto el enlace.
- Se activa/desactiva en la pestaña **General** o con `/ret gamedb on|off`.

## Ampliar el diccionario

1. **Dentro del juego**: `/ret add ru привет = hola`, `/ret add pt obrigado = gracias`.
   Para declinaciones rusas usa una raíz con asterisco: `/ret add ru рейд* = banda`.
2. **Con datos reales**: `/ret learn on`, deja correr el chat y luego `/ret unknown`
   para ver qué palabras faltan con más frecuencia (o **Exportar palabras** para copiarlas).
   Al añadir una, sale sola de la lista. Con `learn` activo también se guardan los últimos
   300 mensajes en `WTF\Account\<CUENTA>\SavedVariables\RuEnTranslator.lua`.
3. **Editando archivos**: líneas `origen = traducción` en `Dict\Custom.lua` (tuyas), o en
   `Dict\ru.lua` / `Dict\en.lua` / `Dict\pt.lua`. Para lo que escribes, la tabla
   `OVERRIDES` de `Outgoing.lua`.

## Problemas frecuentes

- **No traduce nada**: comprueba `/ret status` (¿activado? ¿canal e idioma activos?) y
  prueba `/ret translate <texto>`.
- **Toma español por portugués (o al revés)**: `/ret detect <texto>` muestra qué detecta.
- **No veo los botones RU/EN**: pestaña Escribir, o `/ret buttons on`. Solo aparecen con
  la caja de chat abierta y la traducción activada.
- **Errores de Lua**: `/console scriptErrors 1` y envía el texto del error.
- **"Se desactivó para proteger el chat"**: tras 5 fallos seguidos el addon se apaga solo.
  `/ret debug on` y `/ret on` para reintentar.

## Estructura

```
RuEnTranslator.toc   Core.lua      Detect.lua    Chat.lua      Outgoing.lua
Translator.lua       Options.lua   GameDB.lua    Locales\esES.lua
Dict\Dict.lua  Dict\ru.lua  Dict\en.lua  Dict\pt.lua  Dict\Custom.lua
```
