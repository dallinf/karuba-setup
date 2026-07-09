# Karuba Player Board View Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (- [ ]) syntax for tracking.

**Goal:** Show the active Karuba setup directly on a mobile-friendly player-board facsimile while retaining the current position table.

**Architecture:** A dedicated SetupBoardComponent renders the static 6-column by 5-row board geometry and derives explorer or temple markers from the existing setup-entry maps. SetupLive remains the state owner and places the board beside the existing table at large sizes and above it on mobile.

**Tech Stack:** Elixir, Phoenix LiveView function components, HEEx, ExUnit, Tailwind CSS.

## Global Constraints

- Preserve the existing random setup generated during initial page load.
- Keep the existing generator, curated catalog, controls, table, counter, and error behavior unchanged.
- Render a custom functional board illustration; do not reproduce HABA artwork or add gameplay features.
- Center grid: 6 columns by 5 rows of empty jungle cells.
- Beach 10 through 50: left edge from top to bottom; Beach 60 through 110: bottom edge from left to right.
- Jungle 10 through 60: top edge from left to right; Jungle 70 through 110: right edge from top to bottom.
- Explorers use circular E markers; temples use diamond-shaped T markers; both use Purple, Brown, Blue, and Yellow piece colors.
- On large screens, board then table are two columns. Below the large breakpoint, board is full-width above the table.
- The board uses fixed 2.25rem edge tracks, six flexible center columns, five flexible center rows, fixed compact label text, and never horizontally scrolls or crops at 320px.
- Run mix format and mix precommit before considering implementation complete. Attempt mix credo; the current scaffold does not include that task, so do not add a dependency solely for this feature.

---

## File Structure

- Create lib/karuba_setup_web/components/setup_board_component.ex: pure function component for board geometry, marker lookup, semantic labels, and stable DOM ids.
- Create test/karuba_setup_web/components/setup_board_component_test.exs: component tests for empty geometry and exact Corner Dance marker mapping.
- Modify assets/css/app.css: scoped board grid, edge, cell, and marker styling that preserves 320px readability.
- Modify lib/karuba_setup_web/live/setup_live.ex: render the board and table as one responsive reference region.
- Modify test/karuba_setup_web/live/setup_live_test.exs: cover board presence and board behavior through curated, random, and forged-id flows.

---

### Task 1: Create the Player Board Component

**Files:**
- Create: lib/karuba_setup_web/components/setup_board_component.ex
- Create: test/karuba_setup_web/components/setup_board_component_test.exs
- Modify: assets/css/app.css:21-24

**Interfaces:**
- Consumes: a list of existing setup entries with color, explorer edge/number, and temple edge/number keys.
- Produces: SetupBoardComponent.board/1 with assigns setup: [Setup.entry()] and active_preset: String.t() | nil.
- DOM contract:
  - root: karuba-player-board
  - title: player-board-title
  - edge positions: beach-position-N or jungle-position-N
  - markers: explorer-COLOR or temple-COLOR

- [ ] **Step 1: Write failing board-component tests**

Create test/karuba_setup_web/components/setup_board_component_test.exs:

~~~elixir
defmodule KarubaSetupWeb.SetupBoardComponentTest do
  use KarubaSetupWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias KarubaSetup.Setup
  alias KarubaSetupWeb.SetupBoardComponent

  test "renders the full board geometry without markers for an empty setup" do
    html =
      render_component(&SetupBoardComponent.board/1,
        setup: [],
        active_preset: nil
      )

    assert html =~ ~s(id="karuba-player-board")
    assert html =~ ~s(id="player-board-title")
    assert html =~ "Player board"

    for number <- [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110] do
      assert html =~ ~s(id="beach-position-#{number}")
      assert html =~ ~s(id="jungle-position-#{number}")
    end

    refute html =~ ~s(id="explorer-purple")
    refute html =~ ~s(id="temple-purple")
  end

  test "places every Corner Dance explorer and temple on its physical board edge" do
    assert {:ok, preset} = Setup.preset(:corner_dance)

    html =
      render_component(&SetupBoardComponent.board/1,
        setup: preset.setup,
        active_preset: preset.name
      )

    assert html =~ "Corner Dance player board"

    for {id, label} <- [
          {"explorer-purple", "Purple explorer at Beach 10"},
          {"explorer-brown", "Brown explorer at Beach 40"},
          {"explorer-blue", "Blue explorer at Beach 80"},
          {"explorer-yellow", "Yellow explorer at Beach 110"},
          {"temple-brown", "Brown temple at Jungle 10"},
          {"temple-purple", "Purple temple at Jungle 40"},
          {"temple-yellow", "Yellow temple at Jungle 80"},
          {"temple-blue", "Blue temple at Jungle 110"}
        ] do
      assert html =~ ~s(id="#{id}")
      assert html =~ ~s(aria-label="#{label}")
    end
  end
end
~~~

- [ ] **Step 2: Run the new component tests to verify RED**

Run:

~~~sh
mix test test/karuba_setup_web/components/setup_board_component_test.exs
~~~

Expected: compilation fails because KarubaSetupWeb.SetupBoardComponent is undefined.

- [ ] **Step 3: Implement the board component**

Create lib/karuba_setup_web/components/setup_board_component.ex:

~~~elixir
defmodule KarubaSetupWeb.SetupBoardComponent do
  use KarubaSetupWeb, :html

  @beach_left_positions Enum.to_list(10..50//10)
  @beach_bottom_positions Enum.to_list(60..110//10)
  @jungle_top_positions Enum.to_list(10..60//10)
  @jungle_right_positions Enum.to_list(70..110//10)

  attr :setup, :list, required: true
  attr :active_preset, :string, default: nil

  def board(assigns) do
    assigns =
      assign(assigns,
        beach_left_positions: @beach_left_positions,
        beach_bottom_positions: @beach_bottom_positions,
        jungle_top_positions: @jungle_top_positions,
        jungle_right_positions: @jungle_right_positions,
        title: board_title(assigns.active_preset)
      )

    ~H"""
    <section id="karuba-player-board" class="karuba-player-board" aria-labelledby="player-board-title">
      <h2 id="player-board-title" class="karuba-player-board__title">{@title}</h2>
      <div class="karuba-player-board__frame">
        <div class="karuba-player-board__top-edge">
          <%= for number <- @jungle_top_positions do %>
            <.edge_position
              setup={@setup}
              edge={:jungle}
              number={number}
              role={:temple}
              position_class="karuba-player-board__position--jungle"
            />
          <% end %>
        </div>

        <div class="karuba-player-board__left-edge">
          <%= for number <- @beach_left_positions do %>
            <.edge_position
              setup={@setup}
              edge={:beach}
              number={number}
              role={:explorer}
              position_class="karuba-player-board__position--beach"
            />
          <% end %>
        </div>

        <div class="karuba-player-board__grid" aria-hidden="true">
          <%= for _ <- 1..30 do %>
            <span class="karuba-player-board__cell"></span>
          <% end %>
        </div>

        <div class="karuba-player-board__right-edge">
          <%= for number <- @jungle_right_positions do %>
            <.edge_position
              setup={@setup}
              edge={:jungle}
              number={number}
              role={:temple}
              position_class="karuba-player-board__position--jungle"
            />
          <% end %>
        </div>

        <div class="karuba-player-board__bottom-edge">
          <%= for number <- @beach_bottom_positions do %>
            <.edge_position
              setup={@setup}
              edge={:beach}
              number={number}
              role={:explorer}
              position_class="karuba-player-board__position--beach"
            />
          <% end %>
        </div>

        <span class="karuba-player-board__edge-label karuba-player-board__edge-label--beach">Beach</span>
        <span class="karuba-player-board__edge-label karuba-player-board__edge-label--jungle">Jungle</span>
      </div>
    </section>
    """
  end

  attr :setup, :list, required: true
  attr :edge, :atom, required: true
  attr :number, :integer, required: true
  attr :role, :atom, required: true
  attr :position_class, :string, required: true

  defp edge_position(assigns) do
    assigns = assign(assigns, entry: piece_for(assigns.setup, assigns.role, assigns.edge, assigns.number))

    ~H"""
    <div
      id={"#{@edge}-position-#{@number}"}
      class={["karuba-player-board__position", @position_class]}
    >
      <span class="karuba-player-board__number">{@number}</span>
      <%= if @entry do %>
        <span
          id={"#{@role}-#{@entry.color}"}
          class={[
            "karuba-player-board__marker",
            "karuba-player-board__marker--#{@role}",
            "karuba-player-board__marker--#{@entry.color}"
          ]}
          aria-label={"#{color_label(@entry.color)} #{role_label(@role)} at #{edge_label(@edge)} #{@number}"}
        >
          <span class={if @role == :temple, do: "karuba-player-board__marker-letter--temple"}>
            {marker_label(@role)}
          </span>
        </span>
      <% end %>
    </div>
    """
  end

  defp piece_for(setup, role, edge, number) do
    Enum.find(setup, fn entry ->
      piece = Map.fetch!(entry, role)
      piece.edge == edge and piece.number == number
    end)
  end

  defp board_title(nil), do: "Player board"
  defp board_title(active_preset), do: "#{active_preset} player board"

  defp marker_label(:explorer), do: "E"
  defp marker_label(:temple), do: "T"

  defp role_label(:explorer), do: "explorer"
  defp role_label(:temple), do: "temple"

  defp edge_label(:beach), do: "Beach"
  defp edge_label(:jungle), do: "Jungle"

  defp color_label(:purple), do: "Purple"
  defp color_label(:brown), do: "Brown"
  defp color_label(:blue), do: "Blue"
  defp color_label(:yellow), do: "Yellow"
end
~~~

Append this scoped CSS to assets/css/app.css:

~~~css
.karuba-player-board {
  width: 100%;
  max-width: 40rem;
}

.karuba-player-board__title {
  margin: 0 0 0.75rem;
  font-size: 1rem;
  font-weight: 800;
  color: #1e293b;
}

.karuba-player-board__frame {
  display: grid;
  grid-template-areas:
    ". top ."
    "left grid right"
    ". bottom .";
  grid-template-columns: 2.25rem minmax(0, 1fr) 2.25rem;
  grid-template-rows: 2.25rem minmax(0, 1fr) 2.25rem;
  width: 100%;
  aspect-ratio: 8 / 7;
  overflow: hidden;
  border: 2px solid #4f7f59;
  border-radius: 8px;
  background: #edf5d7;
}

.karuba-player-board__top-edge,
.karuba-player-board__bottom-edge {
  display: grid;
  grid-template-columns: repeat(6, minmax(0, 1fr));
}

.karuba-player-board__left-edge,
.karuba-player-board__right-edge {
  display: grid;
  grid-template-rows: repeat(5, minmax(0, 1fr));
}

.karuba-player-board__top-edge { grid-area: top; }
.karuba-player-board__bottom-edge { grid-area: bottom; }
.karuba-player-board__left-edge { grid-area: left; }
.karuba-player-board__right-edge { grid-area: right; }

.karuba-player-board__grid {
  grid-area: grid;
  display: grid;
  grid-template-columns: repeat(6, minmax(0, 1fr));
  grid-template-rows: repeat(5, minmax(0, 1fr));
  background: #c9df9f;
}

.karuba-player-board__cell {
  border-right: 1px solid rgba(65, 104, 65, 0.25);
  border-bottom: 1px solid rgba(65, 104, 65, 0.25);
  background: #dce9b7;
}

.karuba-player-board__position {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: center;
  min-width: 0;
  font-size: 0.625rem;
  font-weight: 800;
}

.karuba-player-board__position--beach { background: #bdeaf3; color: #195f7a; }
.karuba-player-board__position--jungle { background: #bbda85; color: #315f35; }

.karuba-player-board__marker {
  position: absolute;
  z-index: 1;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 1.5rem;
  height: 1.5rem;
  border: 2px solid #ffffff;
  border-radius: 999px;
  box-shadow: 0 1px 2px rgba(15, 23, 42, 0.3);
  color: #ffffff;
  font-size: 0.625rem;
  font-weight: 900;
}

.karuba-player-board__marker--temple {
  border-radius: 4px;
  transform: rotate(45deg);
}

.karuba-player-board__marker-letter--temple {
  display: block;
  transform: rotate(-45deg);
}

.karuba-player-board__marker--purple { background: #7146b7; }
.karuba-player-board__marker--brown { background: #86522f; }
.karuba-player-board__marker--blue { background: #267bc1; }
.karuba-player-board__marker--yellow { background: #f6c646; color: #45360d; }

.karuba-player-board__edge-label {
  position: absolute;
  overflow: hidden;
  width: 1px;
  height: 1px;
  clip: rect(0, 0, 0, 0);
  white-space: nowrap;
}
~~~

- [ ] **Step 4: Run the component tests to verify GREEN**

Run:

~~~sh
mix test test/karuba_setup_web/components/setup_board_component_test.exs
~~~

Expected: both component tests pass.

- [ ] **Step 5: Format and run the existing full suite**

Run:

~~~sh
mix format
mix test
~~~

Expected: formatting succeeds and all existing tests plus the new component tests pass.

- [ ] **Step 6: Commit the standalone board renderer**

Run:

~~~sh
git add lib/karuba_setup_web/components/setup_board_component.ex test/karuba_setup_web/components/setup_board_component_test.exs assets/css/app.css
git commit -m "feat: add Karuba player board component"
~~~

Expected: one commit containing only the reusable board component, its unit tests, and its scoped styling.

---

### Task 2: Integrate the Board into the Setup Page

**Files:**
- Modify: lib/karuba_setup_web/live/setup_live.ex:4-172
- Modify: test/karuba_setup_web/live/setup_live_test.exs:6-117

**Interfaces:**
- Consumes: SetupBoardComponent.board/1 from Task 1.
- Produces: a responsive setup-reference region where the board receives setup: @setup and active_preset: @active_preset.
- Preserves existing DOM ids: karuba-setup-table, generation-count, generate-setup-button, curated-setup-form, curated-setup-select, use-preset-button, and setup-title.

- [ ] **Step 1: Write the failing LiveView integration tests**

Add these tests to test/karuba_setup_web/live/setup_live_test.exs:

~~~elixir
  test "renders the Karuba player board with every numbered edge position", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#karuba-player-board")
    assert has_element?(view, "#player-board-title", "Player board")

    for number <- [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110] do
      assert has_element?(view, "#beach-position-#{number}")
      assert has_element?(view, "#jungle-position-#{number}")
    end
  end

  test "updates board markers with the selected curated setup", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#curated-setup-form", %{"preset" => "corner_dance"})
    |> render_submit()

    assert has_element?(view, "#player-board-title", "Corner Dance player board")
    assert has_element?(view, "#beach-position-10 #explorer-purple", "E")
    assert has_element?(view, "#beach-position-40 #explorer-brown", "E")
    assert has_element?(view, "#beach-position-80 #explorer-blue", "E")
    assert has_element?(view, "#beach-position-110 #explorer-yellow", "E")
    assert has_element?(view, "#jungle-position-10 #temple-brown", "T")
    assert has_element?(view, "#jungle-position-40 #temple-purple", "T")
    assert has_element?(view, "#jungle-position-80 #temple-yellow", "T")
    assert has_element?(view, "#jungle-position-110 #temple-blue", "T")
  end
~~~

Extend the existing random-reset test with these assertions after the random button click:

~~~elixir
    assert has_element?(view, "#player-board-title", "Player board")

    for color <- ["purple", "brown", "blue", "yellow"] do
      assert has_element?(view, "#explorer-#{color}", "E")
      assert has_element?(view, "#temple-#{color}", "T")
    end
~~~

Extend the existing forged-id test after its current assertions:

~~~elixir
    assert has_element?(view, "#player-board-title", "Corner Dance player board")
    assert has_element?(view, "#beach-position-10 #explorer-purple", "E")
    assert has_element?(view, "#jungle-position-40 #temple-purple", "T")
~~~

- [ ] **Step 2: Run the focused LiveView tests to verify RED**

Run:

~~~sh
mix test test/karuba_setup_web/live/setup_live_test.exs
~~~

Expected: the new assertions fail because SetupLive does not yet render the board component.

- [ ] **Step 3: Render the component and make the reference region responsive**

In lib/karuba_setup_web/live/setup_live.ex, add this alias below the existing Setup alias:

~~~elixir
  alias KarubaSetupWeb.SetupBoardComponent
~~~

Replace the existing standalone position-table section, from its opening section tag through its closing section tag, with this responsive region. Preserve the existing table markup exactly inside the right-hand section:

~~~heex
        <section class="grid items-start gap-6 lg:grid-cols-[minmax(0,0.95fr)_minmax(0,1.05fr)]">
          <SetupBoardComponent.board setup={@setup} active_preset={@active_preset} />

          <section class="overflow-hidden rounded-lg border border-slate-200 bg-white">
            <div class="flex items-center justify-between border-b border-slate-200 px-4 py-3">
              <h2 id="setup-title" class="text-lg font-black">
                <%= if @active_preset do %>
                  {@active_preset} setup
                <% else %>
                  Explorer and temple positions
                <% end %>
              </h2>
              <p id="generation-count" class="text-sm font-semibold text-slate-500">
                Setup {@generation}
              </p>
            </div>

            <div class="overflow-x-auto">
              <table id="karuba-setup-table" class="w-full border-collapse text-left">
                <thead>
                  <tr class="bg-slate-50 text-sm text-slate-500">
                    <th class="px-4 py-3 font-bold">Color</th>
                    <th class="px-4 py-3 font-bold">Explorer</th>
                    <th class="px-4 py-3 font-bold">Temple</th>
                  </tr>
                </thead>
                <tbody class="divide-y divide-slate-100">
                  <%= for entry <- @setup do %>
                    <tr id={"setup-row-#{entry.color}"} class="text-base">
                      <td class="px-4 py-4 font-bold">
                        <span class="inline-flex items-center gap-3">
                          <span class={[
                            "size-4 rounded-full border border-slate-300",
                            color_swatch_class(entry.color)
                          ]}>
                          </span>
                          {color_label(entry.color)}
                        </span>
                      </td>
                      <td class="px-4 py-4">Beach {entry.explorer.number}</td>
                      <td class="px-4 py-4">Jungle {entry.temple.number}</td>
                    </tr>
                  <% end %>
                </tbody>
              </table>
            </div>
          </section>
        </section>
~~~

The unprefixed grid declaration is the mobile layout: board first, table second. The lg:grid-cols declaration moves them to two columns only at the large breakpoint. Do not change any generator, curated-selector, error, title, or counter logic.

- [ ] **Step 4: Run the focused LiveView tests to verify GREEN**

Run:

~~~sh
mix test test/karuba_setup_web/live/setup_live_test.exs
~~~

Expected: every LiveView test passes, including board geometry, curated marker placement, random marker preservation, and forged-id preservation.

- [ ] **Step 5: Run full checks and visual QA**

Run:

~~~sh
mix format
mix precommit
mix credo
~~~

Expected: mix format and mix precommit pass. mix credo reports that the task is unavailable because this project has no Credo dependency; record that result without adding a dependency.

Start a fresh server on an unused port:

~~~sh
PORT=4001 mix phx.server
~~~

Verify the root response in a separate terminal:

~~~sh
curl -fsS http://127.0.0.1:4001/ > /tmp/karuba-board-view.html
~~~

Expected: exit code 0 and the response contains karuba-player-board.

In the in-app browser, inspect the running page at 1440px wide and at 320px wide. At both widths, verify the following before stopping the server:

- all 22 numbered edge positions are visible;
- explorer and temple markers remain inside their edge cells;
- board and table are two columns only on desktop and stack with board first on mobile;
- selector controls, title, counter, error region, board, and table do not overlap or crop;
- no horizontal page scroll is introduced at 320px.

- [ ] **Step 6: Commit the LiveView integration**

Run:

~~~sh
git add lib/karuba_setup_web/live/setup_live.ex test/karuba_setup_web/live/setup_live_test.exs
git commit -m "feat: show setup on Karuba player board"
~~~

Expected: one commit containing only the responsive page integration and LiveView tests.

---

## Plan Self-Review

- Spec coverage: Task 1 implements all board geometry, static edge positions, custom colors, accessible markers, empty setup handling, and mobile-safe board dimensions. Task 2 renders that board from existing LiveView state and tests initial, curated, random, and forged-id behavior while retaining the table.
- Placeholder scan: no implementation task defers a choice or references an undefined component API.
- Type consistency: Task 1 produces SetupBoardComponent.board/1 with setup and active_preset assigns; Task 2 consumes those exact assigns and leaves Setup entry maps unchanged.
