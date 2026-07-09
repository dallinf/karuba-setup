# Curated Karuba Setups Design

## Goal

Give players six named, hand-crafted Karuba setup patterns to choose alongside the existing random setup generator. Every curated setup must obey the same board-position and corner-distance rules as a random setup.

## Scope

- Preserve the existing random setup generation and its initial page load behavior.
- Add exactly six curated setups with stable names and positions.
- Let a player explicitly choose a curated setup from a native select control and apply it with a button.
- Show the active curated setup name after it is applied.
- Do not add persistence, sharing, rotation, difficulty ratings, or a random curated-setup choice.

## Catalog

Curated setup positions are ordered Purple, Brown, Blue, Yellow. `B` means an explorer's Beach position and `J` means its matching temple's Jungle position.

| Id | Name | Purple | Brown | Blue | Yellow |
| --- | --- | --- | --- | --- | --- |
| `corner_dance` | Corner Dance | B10 / J40 | B40 / J10 | B80 / J110 | B110 / J80 |
| `crosscurrents` | Crosscurrents | B10 / J110 | B40 / J80 | B80 / J40 | B110 / J10 |
| `golden_channel` | Golden Channel | B30 / J90 | B50 / J70 | B70 / J50 | B90 / J30 |
| `outer_reach` | Outer Reach | B10 / J80 | B30 / J100 | B90 / J20 | B110 / J40 |
| `rising_tide` | Rising Tide | B20 / J40 | B40 / J70 | B70 / J100 | B100 / J60 |
| `jungle_echo` | Jungle Echo | B20 / J90 | B50 / J20 | B90 / J60 | B100 / J50 |

Each setup has four distinct Beach positions and four distinct Jungle positions. Each color's explorer and temple pair passes `Setup.valid_pair?/2`; this retains the Karuba rule that like-colored pieces must be at least three positions apart around either board corner.

## Architecture

`KarubaSetup.Setup` owns the curated catalog. It exposes the catalog as preset records containing a stable atom id, display name, and the existing setup-entry shape. The LiveView asks the module for the catalog, retains the selected id, and obtains the matching preset only through the module's lookup function.

The catalog is static application data, not generated state. The core module remains responsible for ensuring its consumer sees valid setup entries, while tests verify the fixed data remains legal and complete.

## Interface

The setup module will expose:

- `presets/0`, returning the six presets in the catalog order above.
- `preset/1`, returning `{:ok, preset}` for a known atom or string id and `:error` for an unknown id.

Each preset has this shape:

```elixir
%{
  id: :corner_dance,
  name: "Corner Dance",
  setup: [Setup.entry()]
}
```

## LiveView Experience

The page still generates a random setup at mount and its existing `Generate setup` button continues to replace it with another random setup.

A compact curated-setup control appears beside the random action:

- A select menu begins with a disabled "Choose a curated setup" option.
- The six named presets appear in the catalog order.
- A `Use setup` button applies the selected preset.
- Until a choice is made, `Use setup` is disabled.
- Applying a preset replaces the displayed rows, increments the setup counter, and displays the preset name in the table header area.
- Generating randomly clears the active preset name and returns the header to the generic position label.

If an event supplies an unknown preset id, the displayed setup remains unchanged and the user sees the existing inline error treatment with a concise selection error.

## Testing

Domain tests will verify that the catalog has exactly six uniquely named ids, its setup entries use the display color order, and every catalog setup has unique Beach positions, unique Jungle positions, and valid explorer-temple pairs. Lookup tests will cover known atom and string ids plus an unknown id.

LiveView tests will verify that the selector and all six labels render, an unselected action is disabled, applying a selected preset displays its name and positions, and random generation clears the active preset name.
