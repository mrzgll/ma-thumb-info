--------------------------------------------------------------------------------
-- MA Thumbnail Info
-- ThumbInfoConfig.lua
--
-- Element list, separators, destination fields, default settings and access to
-- the plugin preferences. There are two series of strings. Each series has a
-- source folder and a fixed number of slots. The preference keys are:
--   series<S>Folder       source folder of series S
--   series<S>Kind<I>      element chosen for slot I of series S
--   separator             separator used between elements, for both series
--   destination           metadata field that receives the combined string
--------------------------------------------------------------------------------

local LrPrefs = import 'LrPrefs'

local Core = require 'ThumbInfoCore'

local Config = {}

Config.SERIES_COUNT = 2
Config.SLOT_COUNT = 8

-- Symbol shown for a photo that is part of a stack: U+2261, identical to
-- (three stacked bars). The code point is converted to UTF-8 by
-- Core.utf8char, because Lua 5.1 has no \u escape.
Config.STACK_SYMBOL = Core.utf8char(0x2261)

-- Elements that can be chosen for a slot, in the order shown in the popup.
Config.elements = {
    { value = 'none',        title = '(none)' },
    { value = 'date',        title = 'capture date (YYYY-MM-DD)' },
    { value = 'year',        title = 'capture year' },
    { value = 'time',        title = 'capture time' },
    { value = 'city',        title = 'city' },
    { value = 'location',    title = 'location' },
    { value = 'stacked',     title = 'stacked (' .. Config.STACK_SYMBOL .. ')' },
    { value = 'coll1',       title = 'belongs to collection 1' },
    { value = 'coll2',       title = 'belongs to collection 2' },
    { value = 'coll3',       title = 'belongs to collection 3' },
    { value = 'extension',   title = 'file extension' },
    { value = 'dimOriginal', title = 'image dimensions (original)' },
    { value = 'dimCropped',  title = 'image dimensions (cropped)' },
    { value = 'megapixels',  title = 'megapixels' },
}

-- Separators placed between the elements, shared by both series.
Config.separatorOptions = {
    { value = 'sp1',   title = 'one space',          text = ' ' },
    { value = 'sp2',   title = '2 spaces',           text = '  ' },
    { value = 'sp3',   title = '3 spaces',           text = '   ' },
    { value = 'sp4',   title = '4 spaces',           text = '    ' },
    { value = 'dash',  title = '-',                  text = ' - ' },
    { value = 'pipe',  title = '|',                  text = ' | ' },
    { value = 'slash', title = '/',                  text = ' / ' },
}

-- Metadata fields that can receive the combined string.
Config.destinations = {
    { value = 'headline',      title = 'Headline' },
    { value = 'jobIdentifier', title = 'Job Identifier' },
    { value = 'instructions',  title = 'Instructions' },
    { value = 'source',        title = 'Source' },
}

-- Values used to show an example of the result in the panel.
Config.sampleValues = {
    date = '2026-10-10',
    year = '2026',
    time = '14:22:03',
    city = 'Cagliari',
    location = 'Poetto',
    stacked = Config.STACK_SYMBOL,
    extension = 'RAF',
    dimOriginal = '6000x4000',
    dimCropped = '5400x3600',
    megapixels = '24MP',
}

local defaultKinds = {
    [1] = { 'date', 'city', 'extension', 'none', 'none', 'none', 'none', 'none' },
    [2] = { 'date', 'dimOriginal', 'extension', 'stacked', 'none', 'none', 'none', 'none' },
}

-- Collection conditions. Condition N sets the element collN for a photo that
-- belongs to a collection whose name starts with collMatchN, and shows the
-- character whose code point (in hex) is held in collCodeN.
Config.COLLECTION_COUNT = 3

local defaultCollectionCharacters = {
    Core.utf8char(0x25CF),
    Core.utf8char(0x25C6),
    Core.utf8char(0x25B2),
}

function Config.collMatchKey(n)
    return 'collMatch' .. n
end

function Config.collCodeKey(n)
    return 'collCode' .. n
end

-- Returns the UTF-8 symbol for the text typed in a Character field, or nil
-- when the text is not usable. Two forms are accepted:
--   a hex code point, such as 25CF, U+25CF or 0x25CF;
--   the character itself, such as the triangle or a plain letter.
-- A single typed character can never be mistaken for a hex code, because a
-- code point below 0x20 is a control character and is rejected.
function Config.symbolFromText(text)
    local typed = string.gsub(text or '', '^%s*(.-)%s*$', '%1')
    if typed == '' then return nil end

    local hex = string.gsub(typed, '^[Uu]%+', '')
    hex = string.gsub(hex, '^0[xX]', '')

    if hex ~= '' and not string.find(hex, '%X') then
        local codePoint = tonumber(hex, 16)
        if codePoint and codePoint >= 0x20 and codePoint <= 0x10FFFF
            and not (codePoint >= 0xD800 and codePoint <= 0xDFFF) then
            return Core.utf8char(codePoint)
        end
    end

    -- Exactly one UTF-8 character: a lead byte followed by continuation bytes.
    if string.find(typed, '^[\1-\127\194-\244][\128-\191]*$')
        and (#typed == 1 or string.byte(typed, 1) >= 194) then
        return typed
    end

    return nil
end

function Config.folderKey(series)
    return 'series' .. series .. 'Folder'
end

function Config.kindKey(series, slot)
    return 'series' .. series .. 'Kind' .. slot
end

local function isValidKind(kind)
    for _, element in ipairs(Config.elements) do
        if element.value == kind then return true end
    end
    return false
end

-- Returns the preferences table with every missing value filled in.
function Config.prefs()
    local prefs = LrPrefs.prefsForPlugin()

    if prefs.destination == nil then prefs.destination = 'headline' end
    if prefs.separator == nil then prefs.separator = 'pipe' end

    -- Character shown in place of a yes/no property (stacked, belongs to a
    -- collection) when it is false. Blank means nothing is shown.
    if prefs.falseSymbol == nil then prefs.falseSymbol = '' end

    for n = 1, Config.COLLECTION_COUNT do
        if prefs[Config.collMatchKey(n)] == nil then
            prefs[Config.collMatchKey(n)] = ''
        end
        if prefs[Config.collCodeKey(n)] == nil then
            prefs[Config.collCodeKey(n)] = defaultCollectionCharacters[n]
        end
    end

    for s = 1, Config.SERIES_COUNT do
        if prefs[Config.folderKey(s)] == nil then
            prefs[Config.folderKey(s)] = ''
        end

        -- A series saved by an older version may hold elements that no longer
        -- exist (the separators), so the whole series is reset to its defaults.
        local reset = false
        for i = 1, Config.SLOT_COUNT do
            local kind = prefs[Config.kindKey(s, i)]
            if kind ~= nil and not isValidKind(kind) then reset = true end
        end

        for i = 1, Config.SLOT_COUNT do
            local key = Config.kindKey(s, i)
            if reset or prefs[key] == nil then
                prefs[key] = defaultKinds[s][i] or 'none'
            end
        end
    end

    return prefs
end

-- Returns the text of the separator chosen in the preferences.
function Config.separatorText(prefs)
    for _, option in ipairs(Config.separatorOptions) do
        if option.value == prefs.separator then return option.text end
    end
    return ' | '
end

-- Returns the slots of one series as a plain array of { kind }.
function Config.slots(prefs, series)
    local slots = {}
    for i = 1, Config.SLOT_COUNT do
        slots[i] = { kind = prefs[Config.kindKey(series, i)] or 'none' }
    end
    return slots
end

-- Returns an example of the string produced by one series.
function Config.example(prefs, series)
    local values = {}
    for key, value in pairs(Config.sampleValues) do values[key] = value end

    -- A collection element shows its symbol only when the condition is set.
    for n = 1, Config.COLLECTION_COUNT do
        local match = string.gsub(prefs[Config.collMatchKey(n)] or '', '^%s*(.-)%s*$', '%1')
        if match ~= '' then
            values['coll' .. n] = Config.symbolFromText(prefs[Config.collCodeKey(n)])
        end
    end

    local text = Core.compose(
        Config.slots(prefs, series),
        values,
        Config.separatorText(prefs)
    )
    if text == '' then return '(empty)' end
    return text
end

return Config

--------------------------------------------------------------------------------
