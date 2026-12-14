--------------------------------------------------------------------------------
-- MA Thumbnail Info
-- InfoProvider.lua
--
-- Plugin Manager panel. It has a short explanation, two columns with the
-- series of strings (each with the source folder it applies to and an example
-- of the result), and the separator and destination settings shared by both
-- series. Settings are bound directly to the plugin preferences, so they are
-- saved as soon as they are changed.
--
-- Widths are given in pixels so that the two columns stay narrow and the
-- folder field plus the Choose button line up with the popups below them.
--
--------------------------------------------------------------------------------

local LrDialogs = import 'LrDialogs'
local LrTasks = import 'LrTasks'
local LrView = import 'LrView'

local Config = require 'ThumbInfoConfig'

local bind = LrView.bind

local SPACING = 6
local NUMBER_WIDTH = 10
local POPUP_WIDTH = 320
local BUTTON_WIDTH = 60
local FIELD_WIDTH = 150
local COLUMN_WIDTH = 300
local COLUMN_GAP = 0

-- Builds the controls of one slot: its number and the element popup.
local function slotRow(f, prefs, series, slot)
    return f:row {
        spacing = SPACING,
        f:static_text {
            title = tostring(slot),
            width = NUMBER_WIDTH,
            alignment = 'right',
        },
        f:popup_menu {
            items = Config.elements,
            value = bind { key = Config.kindKey(series, slot), bind_to_object = prefs },
            width = POPUP_WIDTH,
        },
    }
end

-- Returns the keys that change the example of a series.
local function exampleKeys(series)
    local keys = { 'separator' }
    for slot = 1, Config.SLOT_COUNT do
        keys[#keys + 1] = Config.kindKey(series, slot)
    end
    for n = 1, Config.COLLECTION_COUNT do
        keys[#keys + 1] = Config.collMatchKey(n)
        keys[#keys + 1] = Config.collCodeKey(n)
    end
    return keys
end

-- Builds the row of one collection condition: the start of the collection
-- name, the hex code of the symbol and a preview of that symbol.
local function collectionRow(f, prefs, n)
    return f:row {
        spacing = SPACING,
        f:static_text {
            title = 'Collection ' .. n .. ':',
            width = LrView.share 'collectionLabelWidth',
            alignment = 'right',
        },
        f:static_text { title = 'Starts with:' },
        f:edit_field {
            value = bind { key = Config.collMatchKey(n), bind_to_object = prefs },
            width = FIELD_WIDTH,
            immediate = true,
        },
        f:static_text { title = 'Character (UTF-8):' },
        f:edit_field {
            value = bind { key = Config.collCodeKey(n), bind_to_object = prefs },
            width = 70,
            immediate = true,
        },
        f:static_text {
            title = bind {
                key = Config.collCodeKey(n),
                bind_to_object = prefs,
                transform = function(value)
                    return Config.symbolFromText(value) or '?'
                end,
            },
            width = 24,
        },
    }
end

-- Builds the column of one series: the source folder it applies to at the top,
-- the slots, and an example of the result at the bottom.
local function seriesColumn(f, prefs, series)
    local folderKey = Config.folderKey(series)

    local column = {
        spacing = SPACING,

        f:static_text {
            title = 'Thumbnail info ' .. series,
            font = '<system/bold>',
        },

        f:static_text { title = 'For photos in folder:' },
        f:row {
            spacing = SPACING,
            f:spacer { width = NUMBER_WIDTH },
            f:edit_field {
                value = bind { key = folderKey, bind_to_object = prefs },
                width = FIELD_WIDTH,
            },
            f:push_button {
                title = 'Choose...',
                width = BUTTON_WIDTH,
                action = function()
                    LrTasks.startAsyncTask(function()
                        local result = LrDialogs.runOpenPanel {
                            title = 'Choose the folder ' .. series,
                            canChooseFiles = false,
                            canChooseDirectories = true,
                            allowsMultipleSelection = false,
                        }
                        if result and result[1] then
                            prefs[folderKey] = result[1]
                        end
                    end)
                end,
            },
                    },
        f:static_text { title = 'display properties:' },
    }

    
    for slot = 1, Config.SLOT_COUNT do
        column[#column + 1] = slotRow(f, prefs, series, slot)
    end

    column[#column + 1] = f:separator { width = COLUMN_WIDTH }
    column[#column + 1] = f:static_text { title = 'Example:' }
    column[#column + 1] = f:static_text {
        title = bind {
            keys = exampleKeys(series),
            bind_to_object = prefs,
            operation = function()
                return Config.example(prefs, series)
            end,
        },
        width = COLUMN_WIDTH,
        height_in_lines = 2,
    }

    return f:column(column)
end

return {

    sectionsForTopOfDialog = function(f, propertyTable)
        local prefs = Config.prefs()
        local share = LrView.share

        local sections = {
            {
                title = 'MA Thumbnail Info',

                f:static_text {
                    title = 'Combines several metadata values into one string and stores it '
                        .. 'in a spare metadata field, so that the Library grid can show more '
                        .. 'than four lines of text. A photo uses the series whose source '
                        .. 'folder contains it; photos outside both folders are left unchanged. '
                        .. 'Refresh the strings with Library > Plug-in Extras > '
                        .. 'Update Thumbnail Info.',
                    width = 2 * COLUMN_WIDTH + COLUMN_GAP,
                    height_in_lines = 5,
                },
            },

            {
                title = 'Metadata selection',

                f:row {
                    spacing = COLUMN_GAP,
                    seriesColumn(f, prefs, 1),
                    seriesColumn(f, prefs, 2),
                },
            },

            {
                title = 'Collection symbols',

                f:static_text {
                    title = 'A photo that belongs to a collection whose name starts with the '
                        .. 'given text gets the symbol of that condition. Use the elements '
                        .. '"belongs to collection 1, 2 or 3" to place the symbols above. '
                        .. 'Type the character itself or its Unicode code point in hex, for example 25CF. '
                        .. 'A condition with an empty name is ignored.',
                    width = 2 * COLUMN_WIDTH + COLUMN_GAP,
                    height_in_lines = 3,
                },
                collectionRow(f, prefs, 1),
                collectionRow(f, prefs, 2),
                collectionRow(f, prefs, 3),
            },

            {
                title = 'Output',
                bind_to_object = prefs,

                f:row {
                    spacing = f:label_spacing(),
                    f:static_text {
                        title = 'Property separator:',
                        alignment = 'right',
                        width = share 'outputLabelWidth',
                    },
                    f:popup_menu {
                        items = Config.separatorOptions,
                        value = bind 'separator',
                        width = POPUP_WIDTH,
                    },
                },
                f:row {
                    spacing = f:label_spacing(),
                    f:static_text {
                        title = 'Character if property is false:',
                        alignment = 'right',
                        width = share 'outputLabelWidth',
                    },
                    f:edit_field {
                        value = bind 'falseSymbol',
                        width = 70,
                        immediate = true,
                    },
                    f:static_text {
                        title = bind {
                            key = 'falseSymbol',
                            transform = function(value)
                                if value == nil or value == '' then return '' end
                                return Config.symbolFromText(value) or '?'
                            end,
                        },
                        width = 24,
                    },
                },
                f:row {
                    spacing = f:label_spacing(),
                    f:static_text {
                        title = 'Store the combined string in:',
                        alignment = 'right',
                        width = share 'outputLabelWidth',
                    },
                    f:popup_menu {
                        items = Config.destinations,
                        value = bind 'destination',
                        width = POPUP_WIDTH,
                    },
                },
            },
        }

        return sections
    end,
}

--------------------------------------------------------------------------------
