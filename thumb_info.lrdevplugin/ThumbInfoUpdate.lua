--------------------------------------------------------------------------------
-- MA Thumbnail Info
-- ThumbInfoUpdate.lua
--
-- Writes the combined string into the destination metadata field of the given
-- photos. The value is written directly, without reading the current value of
-- the field first. Photos that are not in the source folder of either series
-- are left untouched. Work is done in batches so that Lightroom stays
-- responsive and the progress bar can be cancelled.
--
-- Every write is protected, so a key rejected by Lightroom is reported in a
-- dialog instead of an internal error.
--------------------------------------------------------------------------------

local LrApplication = import 'LrApplication'
local LrDialogs = import 'LrDialogs'
local LrProgressScope = import 'LrProgressScope'
local LrTasks = import 'LrTasks'

local Builder = require 'ThumbInfoBuilder'

local Update = {}

local BATCH_SIZE = 100

-- photosProvider is called inside the async task and returns the photos.
local function run(caption, photosProvider)
    LrTasks.startAsyncTask(function()
        local catalog = LrApplication.activeCatalog()
        local photos = photosProvider(catalog)
        local total = #photos

        if total == 0 then
            LrDialogs.message('MA Thumbnail Info', 'There are no photos to update.', 'info')
            return
        end

        local context = Builder.newContext(catalog)
        local destination = context.destination

        local progress = LrProgressScope {
            title = caption,
        }

        local written = 0
        local skipped = 0
        local index = 1
        local failure = nil

        while index <= total and not failure do
            if progress:isCanceled() then break end

            local last = math.min(index + BATCH_SIZE - 1, total)

            -- Build the strings before taking write access.
            local pending = {}
            for i = index, last do
                local value = Builder.buildString(photos[i], context)
                if value == nil then
                    skipped = skipped + 1
                else
                    pending[#pending + 1] = { photo = photos[i], value = value }
                end
            end

            if #pending > 0 then
                catalog:withWriteAccessDo('Update thumbnail info', function()
                    for _, item in ipairs(pending) do
                        local ok, err = pcall(function()
                            item.photo:setRawMetadata(destination, item.value)
                        end)
                        if not ok then
                            failure = tostring(err)
                            break
                        end
                        written = written + 1
                    end
                end, { timeout = 30 })
            end

            if not failure then
                progress:setPortionComplete(last, total)
                index = last + 1
                LrTasks.yield()
            end
        end

        local cancelled = progress:isCanceled()
        progress:done()

        if failure then
            LrDialogs.message(
                'MA Thumbnail Info',
                'Lightroom refused to write the destination field "' .. destination
                    .. '".\n\n' .. failure
                    .. '\n\nChoose another destination field in the Plugin Manager.',
                'critical'
            )
            return
        end

        local message = string.format('%d of %d photos updated.', written, total)
        if skipped > 0 then
            message = message .. string.format(
                ' %d photos are outside the source folders and were left unchanged.', skipped)
        end
        if cancelled then
            message = message .. ' The update was cancelled before the end.'
        end
        LrDialogs.message('MA Thumbnail Info', message, 'info')
    end)
end

function Update.runAll()
    run('Updating thumbnail info (all photos)', function(catalog)
        return catalog:getAllPhotos()
    end)
end

function Update.runSelected()
    run('Updating thumbnail info (selected photos)', function(catalog)
        return catalog:getTargetPhotos()
    end)
end

return Update

--------------------------------------------------------------------------------
