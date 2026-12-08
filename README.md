# Heally (WoW Forever — Interface 16001)

Addon standalone de **hover click-casting**, **auto-downrank por tiers de eficiencia (HPM)**, **dispels** y **buffs inteligentes** diseñado específicamente para **World of Warcraft: Forever (`Interface: 16001`)**.

## Instalación

Copia o enlaza la carpeta `Heally` dentro del directorio `AddOns` de tu cliente WoW Forever:

```text
<Tu Carpeta WoW>\_forever_\Interface\AddOns\Heally\
```

Asegúrate de que `Heally.toc` quede directamente en `...\AddOns\Heally\Heally.toc`.

## Características principales

- **Hover Click-Casting sobre Marcos Aliados**
  - Compatible de fábrica con los marcos de Blizzard (`Player`, `Pet`, `Target`, `Focus`, `Party`, `CompactParty`, `CompactRaid`) y con addons externos mediante `ClickCastFrames` (`Cell`, `ElvUI`, `Grid2`, etc.).
  - Soporta botones del ratón (`Click Izq/Der/Central`, `Botón 4/5`, `Rueda Arriba/Abajo`) y teclas de teclado con modificadores (`Shift`, `Ctrl`, `Alt`), activos **solo al hacer hover sobre marcos aliados**.
  - Los marcos enemigos (`Target`/`Focus` hostiles) conservan intacto su comportamiento nativo.

- **Auto-Downrank por Tiers (HPM) + Smart Fuera de Combate**
  - Escanea dinámicamente el Spellbook (`C_SpellBook`), costes de maná (`C_Spell`), tooltips (`C_TooltipInfo`) y tu `+Sanación` (`GetSpellBonusHealing`) teniendo en cuenta la penalización progresiva de downrank de WoW Forever (`>18` niveles por debajo).
  - Calcula automáticamente 3 tiers consistentes dentro y fuera de combate:
    - **Bajo / Poco Maná (`LOW`)**: mínimo gasto de maná manteniendo un % configurable de la cura máxima.
    - **Eficiente (`HPM`)**: mejor relación curación/maná con tu equipo actual.
    - **Máximo (`MAX`)**: rango más alto aprendido.
  - Incluye además el modo **Smart (Fuera de Combate)** que lee la vida faltante y tu maná disponible fuera de combate para escoger automáticamente el rango óptimo (cayendo de forma segura al respaldo configurado al entrar en combate).

- **Dispels y Buffs Automáticos**
  - Detecta automáticamente las habilidades que tu clase tiene aprendidas y prioriza mejoras (*Cleanse > Purify*, *Abolish > Cure*, rango máximo en buffs).
  - Soporta **Priest, Paladin, Druid, Shaman, Mage y Warlock**, además de cualquier hechizo de tu libro, macros propios y utilidades (`Target`, `Menú`).
  - Incluye modos opcionales **Smart Dispel** y **Smart Buff** fuera de combate (con respaldo automático en combate) y pista ligera opcional en tooltips.

## Comandos

- `/heally` o `/hl` — Abre/cierra la ventana de configuración.
- `/heally recalc` — Reescanea hechizos y recalcula tiers de downrank.
- `/heally preset` — Carga los binds predeterminados de tu clase.
- `/heally reset` — Reinicia el perfil activo a valores por defecto.
- `/heally debug` — Muestra en el chat los rangos, HPM y dispels detectados.

## Nota técnica sobre WoW Forever (`16001`)

El cliente de WoW Forever usa el motor moderno de ejecución segura (`SecureActionButtonTemplate`, `InCombatLockdown()` y *Secret Values*). Por diseño del motor del juego, ningún addon puede cambiar hechizos dinámicamente ni leer vida/maná matemáticos para decidir un cast mientras estás en combate; por ello **Heally** mantiene tiers fijos y precalculados durante el combate (memoria muscular constante y cero errores Lua) y habilita la selección inteligente por vida/maná/debuff/buff cuando estás fuera de combate.
