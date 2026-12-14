# MA Thumbnail Info

A Lightroom Classic (LrC) plugin that combines several properties of a photo into one string and stores it in a spare metadata field, such as Headline. Show that field in the Library grid and a single text row can display much more than the four text rows the grid normally allows.

For example, a grid cell can show:

```
2026-10-10 | Cagliari | RAF | ≡ | ●
```

which reads as capture date, city, file extension, stacked, and member of a collection of your choice.

## Features

The string is a series of properties, each chosen from a popup list:

- Capture date (YYYY-MM-DD), capture year, capture time
- City and location
- Stacked, shown as `≡` (U+2261) when the photo is part of a stack
- Belongs to collection 1, 2 or 3, shown as a character of your choice when the photo is in a collection whose name starts with a text of your choice
- File extension
- Image dimensions, original or cropped
- Megapixels of the original image, rounded to a whole number, for example `24MP`

Further features:

- Two series of properties, each applied to the photos of its own source folder, for example one for scanned film and one for digital files
- One separator, shared by both series: one to four spaces, `-`, `|` or `/`
- A character shown in place of a stacked or collection property when it is false, which can be used to keep columns aligned
- A live example of the result in the settings panel
- Two commands to refresh the strings: all photos, or the selected photos

## Requirements

Lightroom Classic. The plugin declares SDK version 10.0 and minimum SDK version 6.0.

## Installation

1. Download or clone this repository.
2. In Lightroom Classic, open File > Plug-in Manager.
3. Click Add and select the folder `thumb_info.lrdevplugin` from this repository.
4. Check that the status of MA Thumbnail Info is Installed and running.

To update, replace the files in the plugin folder and use Reload Plug-in in the Plug-in Manager.

## Configuration

Select MA Thumbnail Info in the Plug-in Manager. The panel has these parts.

### Thumbnail info 1 and Thumbnail info 2

Each of the two columns has:

- **For photos in folder:** the source folder the column applies to. Type a path or use Choose. A photo uses the column whose folder contains its file. If both match, the more specific (longer) folder wins. Photos outside both folders are left unchanged.
- **Display properties:** eight slots, in order. Pick a property for each slot, or `(none)` to leave it empty.
- **Example:** the result for sample values, updated as you change the settings.

### Collection symbols

Three conditions, each with:

- **Starts with:** the beginning of a collection name. The match ignores case, and a condition with an empty text is disabled.
- **Character (UTF-8):** the character to show. Type the character itself, or its Unicode code point in hex, for example `25CF`, `U+25CF` or `0x25CF`.

Place "belongs to collection 1", "2" or "3" in a slot to show the symbol of that condition. Only regular collections are checked, including those inside collection sets and under publish services. Smart collections are ignored.

### Output

- **Property separator:** the text placed after every property, the last one included. An empty property is skipped together with its separator, so two separators never appear in a row.
- **Character if property is false:** optional. When a stacked or collection property is false, this character is shown in its place. It accepts a character or a hex code. Leave it blank to show nothing. A plain space cannot be typed, so use `20` for a space or `2003` for an em space.
- **Store the combined string in:** the destination field: Headline, Job Identifier, Instructions or Source. Choose a field you do not use for anything else, because the plugin overwrites it.

## Usage

1. Configure the plugin as described above.
2. Run Library > Plug-in Extras > Update Thumbnail Info (all photos), or Update Thumbnail Info (selected photos).
3. Show the destination field in the grid: in Library, open View > View Options, go to Grid View, and set one of the label rows to the destination field. Check that the field you chose appears in the list of metadata fields offered.

The strings are not refreshed automatically. Run the update again after you change the settings, capture dates, stacks or collection membership.

## Notes and limitations

- The plugin writes the destination field of every photo it handles on each run, even when the value is unchanged. If Lightroom is set to write changes into XMP automatically, this rewrites the metadata of those photos.
- Photos not in the source folder of either column are never changed, and any old value in their destination field stays as it is.
- Changing the destination field does not clear the old one.
- The collection lookup is done once per run, by reading the matching collections, so it stays fast on large catalogs.

## AI-assisted development

This plugin was developed with the help of generative AI tools (mostly Claude free plan), which were used for code design, implementation and debugging.

The maintainer defines the requirements and tests the code in Lightroom Classic against them before each release. The maintainer also reviews the design and implementation and is responsible for the quality, behaviour and maintenance of the plugin.

## Disclaimer

This is a hobby project, shared as it is. It changes metadata in your catalog, so back up your catalog before the first run on all photos. Use it at your own risk.

## Licence

Released under the MIT licence. See the [LICENSE](LICENSE) file.
