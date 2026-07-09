# Karuba Player Board View Design

## Goal

Add a mobile-friendly, board-shaped setup reference that shows the current explorers and temples on a functional facsimile of a Karuba player board. It must make physical setup faster while retaining the existing table as the exact text fallback.

## Scope

- Show the current setup on a 6-column by 5-row jungle grid with all 11 Beach and 11 Jungle numbered positions.
- Update the board after initial random generation, each new random setup, and each curated setup selection.
- Keep the existing generator, curated catalog, controls, table, counter, and error behavior unchanged.
- Use a custom functional board illustration; do not reproduce HABA's printed board artwork or terrain art.
- Do not add tile placement, paths, scoring, persistence, animation, or board interaction.

## Board Geometry

The board uses the same edge layout as a physical Karuba player board:

- The center is a 6-column by 5-row empty jungle tile grid.
- Beach positions 10, 20, 30, 40, and 50 run from top to bottom down the left edge.
- Beach positions 60, 70, 80, 90, 100, and 110 run from left to right along the bottom edge.
- Jungle positions 10, 20, 30, 40, 50, and 60 run from left to right along the top edge.
- Jungle positions 70, 80, 90, 100, and 110 run from top to bottom down the right edge.

This arrangement preserves the two shared corners behind the existing same-color minimum-distance rule: Beach 10 and Jungle 10 meet at the upper-left, while Beach 110 and Jungle 110 meet at the lower-right.

## Visual Treatment

The component is an orientation-and-placement aid, not a reproduction of the board art:

- Beach edges use a quiet blue water color, Jungle edges and central cells use restrained greens, and the grid remains clearly visible before any tiles are played.
- An explorer is a circular marker with an `E`; a temple is a diamond-shaped marker with a `T`.
- Each marker uses its Karuba piece color: Purple, Brown, Blue, or Yellow. Marker labels are backed by an accessible text label that includes piece type, color, edge, and number.
- Empty numbered positions remain visible so players can match the app to their physical board immediately.
- The map shows the active preset name in its local heading when applicable; random setups use the generic "Player board" title.

## Layout and Mobile Behavior

The board and existing position table form one responsive setup-reference region:

- On large screens, the board appears first in a two-column layout and the table appears alongside it.
- Below the large breakpoint, the board is full-width and appears above the table.
- The board has a landscape 8:7 aspect ratio and uses fixed 2.25rem outer-edge tracks, six flexible center columns, and five flexible center rows. At a 320px viewport the interior cells remain about 36px wide, so the three-digit position labels fit without horizontal scrolling.
- Edge labels and markers use fixed, compact text sizes rather than viewport-scaled text. The board never crops the numbered edges.

## Architecture

Create `KarubaSetupWeb.SetupBoardComponent`, a focused Phoenix function component responsible only for rendering the board geometry and placing pieces. It receives the current setup entries plus the active preset name.

`SetupLive` retains setup state and passes it to the board component. The component derives a piece for an edge position by matching the entry's edge and number; it does not add new domain state or modify `KarubaSetup.Setup`.

The component exposes stable DOM ids for its root, every edge position, and each colored piece marker. This makes the board placement behavior testable without asserting layout implementation details.

## Behavior and Error Handling

- A normal random or curated setup renders four explorer markers and four temple markers in the same positions described in the table.
- Selecting a curated setup updates the board and table together in the same LiveView event.
- Generating randomly updates the board, clears the active preset label, and clears the selector exactly as it does today.
- If random generation is exhausted, the board renders only empty numbered positions while the existing inline error remains visible.
- If a forged curated id is submitted, the board remains unchanged with the table and active preset, matching the existing error behavior.

## Testing

LiveView tests will verify:

- The player-board root and the 22 numbered edge positions render on initial load.
- Applying `Corner Dance` renders the eight expected piece markers at Beach 10, Beach 40, Beach 80, Beach 110, Jungle 10, Jungle 40, Jungle 80, and Jungle 110, with their matching colors and roles.
- A random generation clears the active curated board title while continuing to render eight placement markers.
- An unknown curated id leaves the already-rendered board markers and active board title intact.

Visual QA will inspect the page at a desktop viewport and a 320px mobile viewport, confirming that no board labels, markers, controls, or table text overlap or crop.
