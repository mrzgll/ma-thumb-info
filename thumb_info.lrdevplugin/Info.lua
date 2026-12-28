--------------------------------------------------------------------------------
-- MA Thumbnail Info
-- Info.lua
--
-- Combines several metadata values into one string and stores it in a spare
-- metadata field (for example Headline), so that the Library grid can show
-- more information than the four text lines normally allowed.
--------------------------------------------------------------------------------

return {
    LrSdkVersion = 10.0,
    LrSdkMinimumVersion = 6.0,

    LrToolkitIdentifier = 'com.mrzgll.thumbinfo',
    LrPluginName = 'MA Thumbnail Info',

    LrPluginInfoProvider = 'InfoProvider.lua',

    -- uncomment the following 2 lines if you want to use the plugin from the Toolbox plugin manager
    LrInitPlugin = 'ToolboxInit.lua',
    LrForceInitPlugin = true,
    LrPluginInfoUrl = 'https://onslowphotography.com/en/thumbnail-info/',

    LrLibraryMenuItems = {
        {
            title = 'Update Thumbnail Info (all photos)',
            file = 'UpdateAll.lua',
        },
        {
            title = 'Update Thumbnail Info (selected photos)',
            file = 'UpdateSelected.lua',
        },
    },

    VERSION = { major = 1, minor = 0, revision = 0, build = 0 },
}

--------------------------------------------------------------------------------
