--------------------------------------------------------------------------------
-- MA Thumbnail Info
-- ThumbInfoBuilder.lua
--
-- Reads the metadata of a photo and turns it into the combined string.
-- A context is created once per update run. It holds, for each of the two
-- series, the slots, the elements in use and the source folder. The series
-- applied to a photo is the one whose source folder is the start of the
-- photo path. When both match, the longer (more specific) folder wins. A photo
-- that matches neither series gets no string.
--
-- Collection conditions are resolved once per run. The catalog is walked
-- (regular collections, collection sets and publish services, but not smart
-- collections), and
-- for every collection whose name starts with the text of a condition, the
-- photos of that collection are added to the set of that condition. A photo
-- then only needs a set lookup, instead of asking Lightroom for its
-- collections one photo at a time.
--------------------------------------------------------------------------------

local LrDate = import 'LrDate'
local LrPathUtils = import 'LrPathUtils'

local Config = require 'ThumbInfoConfig'
local Core = require 'ThumbInfoCore'

local Builder = {}

local function trim(s)
    return (string.gsub(s or '', '^%s*(.-)%s*$', '%1'))
end

local function lower(s)
    return string.lower(s or '')
end

-- Lower case, forward slashes, so that paths can be compared as text.
local function normalise(path)
    local p = string.gsub(path or '', '\\', '/')
    return string.lower(p)
end

-- Returns the normalised folder with a trailing slash, or nil when empty.
local function folderPrefix(folder)
    local p = normalise(trim(folder))
    if p == '' then return nil end
    if string.sub(p, -1) ~= '/' then p = p .. '/' end
    return p
end

-- Adds the photos of every collection under parent whose name starts with the
-- text of a condition to the set of that condition. The parent can be the
-- catalog, a collection set, or a publish service.
local function collectFromParent(parent, conditions, sets)
    local collections = parent:getChildCollections() or {}
    for _, collection in ipairs(collections) do
        -- Smart collections are ignored on purpose, only regular collections
        -- count.
        if not collection:isSmartCollection() then
            local name = lower(collection:getName())
            local photos = nil

            for n, condition in pairs(conditions) do
                if string.sub(name, 1, #condition.match) == condition.match then
                    photos = photos or collection:getPhotos() or {}
                    for _, photo in ipairs(photos) do
                        sets[n][photo.localIdentifier] = true
                    end
                end
            end
        end
    end

    local collectionSets = parent:getChildCollectionSets() or {}
    for _, collectionSet in ipairs(collectionSets) do
        collectFromParent(collectionSet, conditions, sets)
    end
end

-- Returns the sets of photo identifiers, one per active condition.
local function collectionSets(catalog, conditions)
    local sets = {}
    local any = false
    for n in pairs(conditions) do
        sets[n] = {}
        any = true
    end
    if not any then return sets end

    collectFromParent(catalog, conditions, sets)

    local services = catalog:getPublishServices() or {}
    for _, service in ipairs(services) do
        collectFromParent(service, conditions, sets)
    end

    return sets
end

-- Creates the context used for one update run.
function Builder.newContext(catalog)
    local prefs = Config.prefs()

    local context = {
        prefs = prefs,
        destination = prefs.destination or 'headline',
        separator = Config.separatorText(prefs),
        falseSymbol = Config.symbolFromText(prefs.falseSymbol) or '',
        series = {},
        collectionSets = {},
    }

    for s = 1, Config.SERIES_COUNT do
        local slots = Config.slots(prefs, s)
        context.series[s] = {
            slots = slots,
            used = Core.usedKinds(slots),
            prefix = folderPrefix(prefs[Config.folderKey(s)]),
        }
    end

    -- A collection condition is active when its element is used by a series,
    -- its name start is not empty and its character is valid.
    context.collections = {}
    local activeConditions = {}
    for n = 1, Config.COLLECTION_COUNT do
        local match = lower(trim(prefs[Config.collMatchKey(n)]))
        local symbol = Config.symbolFromText(prefs[Config.collCodeKey(n)])
        local usedBySeries = false
        for _, series in ipairs(context.series) do
            if series.used['coll' .. n] then usedBySeries = true end
        end
        if match ~= '' and symbol and usedBySeries then
            context.collections[n] = { match = match, symbol = symbol }
            activeConditions[n] = context.collections[n]
        end
    end

    context.collectionSets = collectionSets(catalog, activeConditions)

    return context
end

-- Returns the series that applies to the photo, or nil.
function Builder.seriesFor(photo, context)
    local path = normalise(photo:getRawMetadata('path'))
    local best = nil
    local bestLength = 0

    for _, series in ipairs(context.series) do
        local prefix = series.prefix
        if prefix and #prefix > bestLength
            and string.sub(path, 1, #prefix) == prefix then
            best = series
            bestLength = #prefix
        end
    end

    return best
end

local function formatCapture(photo, format)
    local time = photo:getRawMetadata('dateTimeOriginal') or photo:getRawMetadata('dateTime')
    if not time then return '' end
    return LrDate.timeToUserFormat(time, format)
end

local function formatDimensions(photo, cropped)
    local width, height
    if cropped then
        width = photo:getRawMetadata('croppedWidth')
        height = photo:getRawMetadata('croppedHeight')
    else
        width = photo:getRawMetadata('width')
        height = photo:getRawMetadata('height')
    end
    if not width or not height then return '' end
    return string.format('%dx%d', math.floor(width + 0.5), math.floor(height + 0.5))
end

-- Megapixels of the original image, rounded to a whole number, for example
-- 24MP.
local function formatMegapixels(photo)
    local width = photo:getRawMetadata('width')
    local height = photo:getRawMetadata('height')
    if not width or not height then return '' end
    return string.format('%dMP', math.floor(width * height / 1000000 + 0.5))
end

local function formatExtension(photo)
    local path = photo:getRawMetadata('path')
    if not path then return '' end
    return string.upper(LrPathUtils.extension(path) or '')
end

local function formattedText(photo, key)
    return trim(photo:getFormattedMetadata(key) or '')
end

-- Returns the combined string for one photo, or nil when the photo is not in
-- the source folder of either series.
function Builder.buildString(photo, context)
    local series = Builder.seriesFor(photo, context)
    if not series then return nil end

    local used = series.used
    local values = {}

    if used.date then values.date = formatCapture(photo, '%Y-%m-%d') end
    if used.year then values.year = formatCapture(photo, '%Y') end
    if used.time then values.time = formatCapture(photo, '%H:%M:%S') end
    if used.city then values.city = formattedText(photo, 'city') end
    if used.location then values.location = formattedText(photo, 'location') end
    if used.stacked then
        if photo:getRawMetadata('isInStackInFolder') then
            values.stacked = Config.STACK_SYMBOL
        else
            values.stacked = context.falseSymbol
        end
    end
    if used.extension then values.extension = formatExtension(photo) end
    if used.dimOriginal then values.dimOriginal = formatDimensions(photo, false) end
    if used.dimCropped then values.dimCropped = formatDimensions(photo, true) end
    if used.megapixels then values.megapixels = formatMegapixels(photo) end

    for n, condition in pairs(context.collections) do
        if used['coll' .. n] then
            if context.collectionSets[n][photo.localIdentifier] then
                values['coll' .. n] = condition.symbol
            else
                values['coll' .. n] = context.falseSymbol
            end
        end
    end

    return Core.compose(series.slots, values, context.separator)
end

return Builder

--------------------------------------------------------------------------------
