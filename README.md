# RuEn Translator

Traductor de chat **offline** para **World of Warcraft 5.4.8** (Mists of Pandaria, `Interface 50400`). Traduce **ruso, inglés y portugués → español** y, en sentido contrario, lo que **tú escribes en español → ruso o inglés**. Funciona con diccionarios locales, sin internet ni otros addons.

**Diseño y creación original:** isaias4029 (Discord: @isaias4029)
**Mejoras, nuevas opciones y compatibilidad con WIM 3.6.18:** warrinton (Discord: @warrinton)

![RuEn Translator en WoW 5.4.8](docs/captura-juego.png)

*Ventana de opciones (pestaña General) con la vista previa de una traducción, y los botones RU / EN junto a la caja de chat y en una ventana de susurros de WIM.*

## Descargas
- **RuEn Translator 1.1.0.2:** [descargar zip](https://github.com/supermoko/RuENTranslator/archive/refs/heads/main.zip) · [cómo instalarlo](#instalación)

## Instalación
1. Descarga el addon: **[RuEnTranslator (zip)](https://github.com/supermoko/RuENTranslator/archive/refs/heads/main.zip)**.
2. Descomprime el zip. Dentro de la carpeta `RuENTranslator-main` está la carpeta `RuEnTranslator`: cópiala en `World of Warcraft/Interface/AddOns/`.
3. Entra al juego y escribe `/ret ui` para abrir las opciones.

Si tenías **WoWChatTranslator**, desactívalo: RuEn Translator ya incluye su contenido.

## Funciones
- **Lee:** traduce solo los mensajes en ruso, inglés o portugués de los canales que elijas, debajo del original o en la misma línea.
- **Escribe:** botones **RU / EN** junto a la caja de chat. Clic izquierdo traduce tu texto para revisarlo, clic derecho lo traduce y lo envía, y Mayús + clic lo deshace.
- **Nombres oficiales** del juego en los `[enlaces]` (objetos, hechizos, logros...) si tu cliente está en español.
- **Diccionario propio** ampliable desde el juego (`/ret add`), con registro de palabras desconocidas y exportación.
- **Compatibilidad con WIM 3.6.18** (versión adaptada `WIM-3.6.18-ruen1`): susurros traducidos en sus ventanas, botones RU / EN y un botón de historial.
- Ventana de opciones con pestañas (General, Canales, Apariencia, Escribir, Ayuda), botón del minimapa y acceso en Interfaz > AddOns.
- API pública `RuEnTranslatorAPI` para otros addons.

La guía completa, con todos los comandos (`/ret` o `/ruen`) y cómo ampliar el diccionario, está en [`RuEnTranslator/README.md`](RuEnTranslator/README.md).

Historial de cambios: [CHANGELOG.md](CHANGELOG.md).

## Créditos
- **Diseño y creación original:** isaias4029 (Discord: @isaias4029).
- **Mejoras, nuevas opciones y compatibilidad con WIM 3.6.18:** warrinton (Discord: @warrinton).
- **WoWChatTranslator:** su contenido (portugués y entradas de los diccionarios) se incorporó en la v1.1.0.0.
- **WIM** (WoW Instant Messenger) es un addon independiente de sus propios autores y no se incluye aquí.
- Detalles en [`RuEnTranslator/CREDITS.txt`](RuEnTranslator/CREDITS.txt).

World of Warcraft y Blizzard Entertainment son marcas registradas de Blizzard Entertainment, Inc. Este addon no está creado, respaldado ni patrocinado por Blizzard.

## Licencia
Pendiente de definir, de acuerdo con el autor original.
