--------------------------------------------------------------------------------
-- MA Thumbnail Info
-- ThumbInfoCore.lua
--
-- Pure string logic with no dependency on the Lightroom SDK, so that it can be
-- tested outside Lightroom Classic.
--
-- compose(slots, values, separator) joins the values of the chosen elements,
-- in slot order, appending the separator after each one, the last included.
-- An element with an empty value (for example the stack symbol on a photo
-- that is not in a stack) is skipped together with its separator, so the
-- result never contains two separators in a row.
--------------------------------------------------------------------------------

local Core = {}

function Core.compose(slots, values, separator)
    local out = {}
    local suffix = separator or ' '

    for _, slot in ipairs(slots) do
        if slot.kind ~= 'none' then
            local value = values[slot.kind]
            if value ~= nil and value ~= '' then
                out[#out + 1] = value .. suffix
            end
        end
    end

    return table.concat(out)
end

-- Returns the UTF-8 string for a Unicode code point, for example
-- Core.utf8char(0x25BE) gives the small down-pointing triangle. Lua 5.1, used
-- by Lightroom Classic, has no \u escape and no utf8 library, so the bytes are
-- computed here once and the code point can be written as in the Unicode
-- charts.
function Core.utf8char(codePoint)
    local cp = math.floor(codePoint)

    if cp < 0 or cp > 0x10FFFF then
        error('utf8char: code point out of range: ' .. tostring(codePoint))
    end

    if cp < 0x80 then
        return string.char(cp)
    elseif cp < 0x800 then
        return string.char(
            0xC0 + math.floor(cp / 0x40),
            0x80 + cp % 0x40)
    elseif cp < 0x10000 then
        return string.char(
            0xE0 + math.floor(cp / 0x1000),
            0x80 + math.floor(cp / 0x40) % 0x40,
            0x80 + cp % 0x40)
    else
        return string.char(
            0xF0 + math.floor(cp / 0x40000),
            0x80 + math.floor(cp / 0x1000) % 0x40,
            0x80 + math.floor(cp / 0x40) % 0x40,
            0x80 + cp % 0x40)
    end
end

-- Returns a set of the element kinds that the slots actually use, so that
-- expensive lookups are only done when they are needed.
function Core.usedKinds(slots)
    local used = {}
    for _, slot in ipairs(slots) do
        if slot.kind ~= 'none' then
            used[slot.kind] = true
        end
    end
    return used
end

return Core

--------------------------------------------------------------------------------
