local _, ns = ...

local Locale = {}
ns.Locale = Locale

local Strings = {
    en = {
        ADDON_TITLE = "Heally",
        ADDON_SUBTITLE = "Hover Click-Casting, Auto-Downrank & Smart Dispels (WoW Forever)",

        TAB_BINDINGS = "Bindings",
        TAB_DOWNRANK = "Downrank & HPM",
        TAB_SMART = "Smart Buffs & Dispels",
        TAB_PROFILES = "Profiles & Settings",

        LOADED_MSG = "Heally loaded (%s). Type /heally to configure.",
        COMBAT_DEFER_MSG = "In combat: binding changes queued until combat ends.",
        RECALC_DONE_MSG = "Recalculated healing tiers and rebuilt click-cast bindings.",
        PRESET_APPLIED_MSG = "Loaded default preset for %s.",
        RESET_DONE_MSG = "Profile reset to class defaults.",

        -- Mouse & Key names
        KEY_BUTTON1 = "Left Click",
        KEY_BUTTON2 = "Right Click",
        KEY_BUTTON3 = "Middle Click",
        KEY_BUTTON4 = "Button 4",
        KEY_BUTTON5 = "Button 5",
        KEY_MOUSEWHEELUP = "Wheel Up",
        KEY_MOUSEWHEELDOWN = "Wheel Down",

        -- Action types
        ACT_HEAL_TIER = "Heal (Auto-Tier)",
        ACT_DISPEL = "Dispel",
        ACT_BUFF = "Buff",
        ACT_SPELL = "Spellbook Spell",
        ACT_MACRO = "Custom Macro",
        ACT_TARGET = "Target Unit",
        ACT_MENU = "Unit Menu",

        -- Tiers
        TIER_LOW = "Low / OOM",
        TIER_EFFICIENT = "Efficient (HPM)",
        TIER_MAX = "Maximum",
        TIER_SMART_OOC = "Smart (OOC Auto)",
        TIER_FIXED = "Fixed Rank",

        TIER_BADGE_LOW = "LOW",
        TIER_BADGE_EFFICIENT = "HPM",
        TIER_BADGE_MAX = "MAX",

        -- Dispel modes
        DISPEL_PRIMARY = "Primary Dispel",
        DISPEL_SECONDARY = "Secondary Dispel",
        DISPEL_MAGIC = "Magic",
        DISPEL_DISEASE = "Disease",
        DISPEL_POISON = "Poison",
        DISPEL_CURSE = "Curse",
        DISPEL_SMART = "Smart Dispel (OOC)",

        -- Buff modes
        BUFF_SINGLE = "Specific Buff",
        BUFF_SMART = "Smart Buff (OOC)",

        -- Bindings Tab
        BINDINGS_LIST_TITLE = "Configured Hover Bindings (Allied Frames Only)",
        BINDING_EDITOR_TITLE = "Add / Edit Binding",
        CAPTURE_BTN = "Click or Press Key...",
        CAPTURE_LISTENING = "Press mouse button, wheel or key (ESC to cancel)...",
        CAPTURE_HINT = "Captured:",
        ACTION_TYPE_LABEL = "Action Type:",
        SPELL_LABEL = "Spell:",
        TIER_LABEL = "Tier:",
        FIXED_RANK_LABEL = "Rank:",
        COMBAT_FALLBACK_LABEL = "Combat Fallback:",
        DISPEL_MODE_LABEL = "Dispel Mode:",
        BUFF_MODE_LABEL = "Buff Mode:",
        BUFF_LABEL = "Buff:",
        SEARCH_LABEL = "Search:",
        MACRO_LABEL = "Macro Text:",
        MACRO_NAME_LABEL = "Label:",
        SAVE_BINDING_BTN = "Save Binding",
        NEW_BINDING_BTN = "New",
        DELETE_BTN = "Delete",
        EDIT_BTN = "Edit",
        LOAD_PRESET_BTN = "Load Class Preset",
        NOT_LEARNED = "Not learned",
        NO_BINDINGS = "No bindings configured. Click 'Load Class Preset' or create one below.",
        NO_COMBO_ERR = "Please capture a mouse button or key first.",

        -- Downrank Tab
        STATS_HEADER = "+Healing: %d  |  Level: %d  |  Heal Spells: %d",
        RECALC_BTN = "Recalculate Now",
        SLIDER_EFFICIENT_MIN = "Efficient HPM min % of Max Heal:",
        SLIDER_LOW_MIN = "Low/OOM min % of Max Heal:",
        SLIDER_SMART_OVERHEAL = "Smart OOC Overheal Tolerance %:",
        CHECK_FOREVER_PENALTY = "Apply WoW Forever Downrank Scaling Penalty (>18 lvls below)",
        COL_RANK = "Rank",
        COL_HEAL = "Est. Heal",
        COL_MANA = "Mana",
        COL_HPM = "HPM",
        COL_SCALE = "Scale%",
        COL_TIERS = "Tiers",
        NO_HEALS_KNOWN = "No healing spells learned for this character yet.",

        -- Smart Tab
        DISPEL_CAP_TITLE = "Detected Dispel Capabilities",
        SMART_BUFF_TITLE = "Smart Buff Priority Order (Out of Combat)",
        SMART_BUFF_HINT = "Check buffs to auto-apply when using Smart Buff. Use Up/Down to set priority.",
        CHECK_PREFER_GROUP_BUFFS = "Prefer Group/Greater Buffs when in party or raid",
        DISPEL_NONE = "None learned",
        UP_BTN = "Up",
        DOWN_BTN = "Down",
        NO_BUFFS_CLASS = "No tracked friendly buffs configured for this class.",

        -- Profiles & Settings Tab
        PROFILE_ACTIVE_LABEL = "Active Profile:",
        PROFILE_NEW_LABEL = "New Profile Name:",
        CREATE_BTN = "Create",
        COPY_FROM_LABEL = "Copy From:",
        COPY_BTN = "Copy",
        DELETE_PROFILE_BTN = "Delete Profile",
        RESET_PROFILE_BTN = "Reset to Class Defaults",
        SETTINGS_TITLE = "General Settings",
        LANGUAGE_LABEL = "Language:",
        LANG_AUTO = "Auto (Client Locale)",
        LANG_ES = "Español",
        LANG_EN = "English",
        CHECK_MINIMAP = "Show Minimap Button",
        CHECK_TOOLTIP_HINT = "Show Smart Buff / Dispel / Heal hint in unit tooltips (OOC)",
        CHECK_TOOLTIP_BINDS = "Show active hover bindings summary in unit tooltips (OOC)",
        CHECK_CAST_ON_DOWN = "Trigger keyboard hover bindings on Key Down",

        -- Tooltip & Minimap
        MINIMAP_TT_TITLE = "Heally",
        MINIMAP_TT_LEFT = "Left Click: Open Configuration",
        MINIMAP_TT_RIGHT = "Right Click: Recalculate Tiers",
        TT_SMART_DISPEL = "Smart Dispel: %s (%s)",
        TT_SMART_DISPEL_CLEAN = "Smart Dispel: No dispellable debuff",
        TT_SMART_BUFF = "Smart Buff: %s",
        TT_SMART_BUFF_FULL = "Smart Buff: All active buffs present",
        TT_SMART_HEAL = "Smart Heal: %s",
        TT_BINDS_HEADER = "Heally Binds:",

        -- Debug
        DEBUG_HEADER = "Heally Debug Info:",

        -- Blizzard AddOns Options
        BLIZZ_OPT_DESC = "Configure hover click-casting, automatic HPM downrank tiers, smart dispels and buffs for WoW Forever.",
        OPEN_CONFIG_BTN = "Open Heally Configuration",
        SLASH_HINT = "Tip: You can also type /heally or /hl anytime.",

        -- Streamlined 1-Step Bindings Tab
        KEY_SHORT_BUTTON1 = "L",
        KEY_SHORT_BUTTON2 = "R",
        KEY_SHORT_BUTTON3 = "M",
        KEY_SHORT_BUTTON4 = "B4",
        KEY_SHORT_BUTTON5 = "B5",
        KEY_SHORT_MOUSEWHEELUP = "WhUp",
        KEY_SHORT_MOUSEWHEELDOWN = "WhDn",

        TIER_PILL_LOW = "Low",
        TIER_PILL_EFFICIENT = "HPM",
        TIER_PILL_MAX = "Max",
        TIER_PILL_SMART_OOC = "Auto",

        CHECK_SHOW_UNLEARNED = "Show unlearned",
        CLICK_TO_BIND_HINT = "Left-click: bind  |  Right-click: clear",
        CAPTURE_BANNER = "Press click, wheel or key for %s (ESC to cancel)",
        SEC_HEALS = "HEALS (Auto-Downrank)",
        SEC_DISPELS = "DISPELS",
        SEC_BUFFS = "BUFFS",
        SEC_UTILITIES = "UTILITIES / OTHER",
        PILL_UNBOUND = "+",
        BIND_UNBOUND = "+ Bind",
        ADD_CUSTOM_BTN = "+ Spellbook Spell / Macro",
        CUSTOM_MODAL_TITLE = "Add Spellbook Spell or Macro",
        CUSTOM_TAB_SPELL = "Spellbook",
        CUSTOM_TAB_MACRO = "Macro",
        ASSIGN_SHORTCUT_BTN = "Assign Shortcut...",
        AUTO_FALLBACK_HINT = "Combat fallback: auto (1st checked buff)",
        TT_PILL_CLICK = "Left-click: assign shortcut",
        TT_PILL_RIGHT_CLEAR = "Right-click: clear shortcut",
        TT_CASTS_LINE = "Casts: %s (ID %d)",
    },
    es = {
        ADDON_TITLE = "Heally",
        ADDON_SUBTITLE = "Click-Casting al pasar el ratón, Auto-Downrank y Dispels inteligentes (WoW Forever)",

        TAB_BINDINGS = "Atajos",
        TAB_DOWNRANK = "Downrank y HPM",
        TAB_SMART = "Buffs y Dispels",
        TAB_PROFILES = "Perfiles y Opciones",

        LOADED_MSG = "Heally cargado (%s). Escribe /heally para configurar.",
        COMBAT_DEFER_MSG = "En combate: cambios en cola hasta salir de combate.",
        RECALC_DONE_MSG = "Tiers de curación recalculados y binds reconstruidos.",
        PRESET_APPLIED_MSG = "Preset predeterminado cargado para %s.",
        RESET_DONE_MSG = "Perfil reiniciado a los valores de clase.",

        -- Mouse & Key names
        KEY_BUTTON1 = "Click Izq",
        KEY_BUTTON2 = "Click Der",
        KEY_BUTTON3 = "Click Central",
        KEY_BUTTON4 = "Botón 4",
        KEY_BUTTON5 = "Botón 5",
        KEY_MOUSEWHEELUP = "Rueda Arriba",
        KEY_MOUSEWHEELDOWN = "Rueda Abajo",

        -- Action types
        ACT_HEAL_TIER = "Cura (Tier Auto)",
        ACT_DISPEL = "Dispel",
        ACT_BUFF = "Buff",
        ACT_SPELL = "Hechizo del Libro",
        ACT_MACRO = "Macro Personalizado",
        ACT_TARGET = "Seleccionar Objetivo",
        ACT_MENU = "Menú de Unidad",

        -- Tiers
        TIER_LOW = "Bajo / Poco Maná",
        TIER_EFFICIENT = "Eficiente (HPM)",
        TIER_MAX = "Máximo",
        TIER_SMART_OOC = "Smart (Auto Fuera Combate)",
        TIER_FIXED = "Rango Fijo",

        TIER_BADGE_LOW = "BAJO",
        TIER_BADGE_EFFICIENT = "HPM",
        TIER_BADGE_MAX = "MÁX",

        -- Dispel modes
        DISPEL_PRIMARY = "Dispel Primario",
        DISPEL_SECONDARY = "Dispel Secundario",
        DISPEL_MAGIC = "Magia",
        DISPEL_DISEASE = "Enfermedad",
        DISPEL_POISON = "Veneno",
        DISPEL_CURSE = "Maldición",
        DISPEL_SMART = "Smart Dispel (Fuera Combate)",

        -- Buff modes
        BUFF_SINGLE = "Buff Específico",
        BUFF_SMART = "Smart Buff (Fuera Combate)",

        -- Bindings Tab
        BINDINGS_LIST_TITLE = "Binds de Hover Configurados (Solo Marcos Aliados)",
        BINDING_EDITOR_TITLE = "Añadir / Editar Bind",
        CAPTURE_BTN = "Haz Click o Pulsa Tecla...",
        CAPTURE_LISTENING = "Pulsa botón del ratón, rueda o tecla (ESC para cancelar)...",
        CAPTURE_HINT = "Capturado:",
        ACTION_TYPE_LABEL = "Tipo de Acción:",
        SPELL_LABEL = "Hechizo:",
        TIER_LABEL = "Tier:",
        FIXED_RANK_LABEL = "Rango:",
        COMBAT_FALLBACK_LABEL = "Respaldo en Combate:",
        DISPEL_MODE_LABEL = "Modo Dispel:",
        BUFF_MODE_LABEL = "Modo Buff:",
        BUFF_LABEL = "Buff:",
        SEARCH_LABEL = "Buscar:",
        MACRO_LABEL = "Texto Macro:",
        MACRO_NAME_LABEL = "Etiqueta:",
        SAVE_BINDING_BTN = "Guardar Bind",
        NEW_BINDING_BTN = "Nuevo",
        DELETE_BTN = "Borrar",
        EDIT_BTN = "Editar",
        LOAD_PRESET_BTN = "Cargar Preset de Clase",
        NOT_LEARNED = "No aprendido",
        NO_BINDINGS = "Sin binds configurados. Pulsa 'Cargar Preset de Clase' o crea uno abajo.",
        NO_COMBO_ERR = "Primero captura un botón del ratón o una tecla.",

        -- Downrank Tab
        STATS_HEADER = "+Sanación: %d  |  Nivel: %d  |  Hechizos de Cura: %d",
        RECALC_BTN = "Recalcular Ahora",
        SLIDER_EFFICIENT_MIN = "% Mín. de Cura Máx para Eficiente (HPM):",
        SLIDER_LOW_MIN = "% Mín. de Cura Máx para Bajo / OOM:",
        SLIDER_SMART_OVERHEAL = "Tolerancia Overheal Smart (Fuera Combate) %:",
        CHECK_FOREVER_PENALTY = "Aplicar penalización de Downrank de WoW Forever (>18 niv. menos)",
        COL_RANK = "Rango",
        COL_HEAL = "Cura Est.",
        COL_MANA = "Maná",
        COL_HPM = "HPM",
        COL_SCALE = "Escala%",
        COL_TIERS = "Tiers",
        NO_HEALS_KNOWN = "Aún no tienes hechizos de curación aprendidos en este personaje.",

        -- Smart Tab
        DISPEL_CAP_TITLE = "Capacidades de Dispel Detectadas",
        SMART_BUFF_TITLE = "Orden de Prioridad Smart Buff (Fuera de Combate)",
        SMART_BUFF_HINT = "Marca los buffs que Smart Buff aplicará automáticamente. Usa Subir/Bajar para ordenar.",
        CHECK_PREFER_GROUP_BUFFS = "Preferir Buffs de Grupo/Superiores en grupo o banda",
        DISPEL_NONE = "Ninguno aprendido",
        UP_BTN = "Subir",
        DOWN_BTN = "Bajar",
        NO_BUFFS_CLASS = "No hay buffs aliados configurados para esta clase.",

        -- Profiles & Settings Tab
        PROFILE_ACTIVE_LABEL = "Perfil Activo:",
        PROFILE_NEW_LABEL = "Nombre del Nuevo Perfil:",
        CREATE_BTN = "Crear",
        COPY_FROM_LABEL = "Copiar Desde:",
        COPY_BTN = "Copiar",
        DELETE_PROFILE_BTN = "Borrar Perfil",
        RESET_PROFILE_BTN = "Reiniciar a Valores de Clase",
        SETTINGS_TITLE = "Ajustes Generales",
        LANGUAGE_LABEL = "Idioma:",
        LANG_AUTO = "Auto (Idioma del Cliente)",
        LANG_ES = "Español",
        LANG_EN = "English",
        CHECK_MINIMAP = "Mostrar Botón del Minimapa",
        CHECK_TOOLTIP_HINT = "Mostrar pista de Smart Buff / Dispel / Cura en tooltips (Fuera Combate)",
        CHECK_TOOLTIP_BINDS = "Mostrar resumen de binds activos en tooltips (Fuera Combate)",
        CHECK_CAST_ON_DOWN = "Activar binds de teclado al pulsar (Key Down)",

        -- Tooltip & Minimap
        MINIMAP_TT_TITLE = "Heally",
        MINIMAP_TT_LEFT = "Click Izquierdo: Abrir Configuración",
        MINIMAP_TT_RIGHT = "Click Derecho: Recalcular Tiers",
        TT_SMART_DISPEL = "Smart Dispel: %s (%s)",
        TT_SMART_DISPEL_CLEAN = "Smart Dispel: Sin debuffs disipables",
        TT_SMART_BUFF = "Smart Buff: %s",
        TT_SMART_BUFF_FULL = "Smart Buff: Todos los buffs activos",
        TT_SMART_HEAL = "Smart Cura: %s",
        TT_BINDS_HEADER = "Binds Heally:",

        -- Debug
        DEBUG_HEADER = "Info Debug de Heally:",

        -- Blizzard AddOns Options
        BLIZZ_OPT_DESC = "Configura click-casting en hover, tiers automáticos de downrank (HPM), dispels y buffs inteligentes para WoW Forever.",
        OPEN_CONFIG_BTN = "Abrir Configuración de Heally",
        SLASH_HINT = "Consejo: También puedes escribir /heally o /hl en cualquier momento.",

        -- Streamlined 1-Step Bindings Tab
        KEY_SHORT_BUTTON1 = "Izq",
        KEY_SHORT_BUTTON2 = "Der",
        KEY_SHORT_BUTTON3 = "Med",
        KEY_SHORT_BUTTON4 = "B4",
        KEY_SHORT_BUTTON5 = "B5",
        KEY_SHORT_MOUSEWHEELUP = "RdArr",
        KEY_SHORT_MOUSEWHEELDOWN = "RdAbj",

        TIER_PILL_LOW = "Bajo",
        TIER_PILL_EFFICIENT = "HPM",
        TIER_PILL_MAX = "Máx",
        TIER_PILL_SMART_OOC = "Auto",

        CHECK_SHOW_UNLEARNED = "Mostrar no aprendidos",
        CLICK_TO_BIND_HINT = "Clic izq: asignar  |  Clic der: borrar",
        CAPTURE_BANNER = "Pulsa click, rueda o tecla para %s (ESC cancela)",
        SEC_HEALS = "CURAS (Auto-Downrank)",
        SEC_DISPELS = "DISPELS",
        SEC_BUFFS = "BUFFS",
        SEC_UTILITIES = "UTILIDADES / OTROS",
        PILL_UNBOUND = "+",
        BIND_UNBOUND = "+ Asignar",
        ADD_CUSTOM_BTN = "+ Hechizo del libro / Macro",
        CUSTOM_MODAL_TITLE = "Añadir Hechizo del libro o Macro",
        CUSTOM_TAB_SPELL = "Libro",
        CUSTOM_TAB_MACRO = "Macro",
        ASSIGN_SHORTCUT_BTN = "Asignar atajo...",
        AUTO_FALLBACK_HINT = "Respaldo en combate: automático (1.er buff marcado)",
        TT_PILL_CLICK = "Clic izquierdo: asignar atajo",
        TT_PILL_RIGHT_CLEAR = "Clic derecho: borrar atajo",
        TT_CASTS_LINE = "Lanza: %s (ID %d)",
    },
}

Locale.Strings = Strings

function Locale.GetActiveCode()
    local pref = "auto"
    if ns.Database and ns.Database.GetProfile then
        local prof = ns.Database.GetProfile()
        if prof and prof.language then
            pref = prof.language
        end
    end
    if pref == "es" or pref == "en" then
        return pref
    end
    local clientLoc = GetLocale and GetLocale() or "enUS"
    if clientLoc == "esES" or clientLoc == "esMX" then
        return "es"
    end
    return "en"
end

local L = setmetatable({}, {
    __index = function(_, key)
        local lang = Locale.GetActiveCode()
        local tbl = Strings[lang] or Strings.en
        return tbl[key] or Strings.en[key] or tostring(key)
    end,
})

ns.L = L
