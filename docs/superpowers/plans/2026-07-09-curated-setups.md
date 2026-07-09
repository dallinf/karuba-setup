# Curated Karuba Setups Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (- [ ]) syntax for tracking.

**Goal:** Add six named, legal Karuba setup patterns that players can explicitly select alongside random generation.

**Architecture:** KarubaSetup.Setup owns static preset records and looks them up by stable atom or string id. KarubaSetupWeb.SetupLive keeps the currently selected id and active preset name, delegates lookup to the domain module, and continues to use the existing generator for random setups.

**Tech Stack:** Elixir, Phoenix LiveView, ExUnit, Tailwind CSS.

## Global Constraints

- Preserve the existing random setup generated during initial page load.
- Ship exactly the six curated setups in the approved catalog, in its stated order.
- Every curated setup must have four distinct Beach positions, four distinct Jungle positions, display colors in Setup.colors/0 order, and pass Setup.valid_pair?/2 for every color.
- Use a native select control and an explicit Use setup button; do not add preset randomization, rotation, persistence, sharing, or difficulty ratings.
- A random generation clears both the selected control value and active curated setup name.
- Keep the UI straightforward and use the existing Tailwind utility style.
- Run mix format and mix precommit before considering implementation complete. Attempt mix credo; the current scaffold does not include the task, so do not add a dependency solely for this feature.

---

## File Structure

- Modify lib/karuba_setup/setup.ex: define the static preset catalog and expose read-only catalog and lookup functions.
- Modify test/karuba_setup/setup_test.exs: lock in every curated preset's id, name, positions, structure, uniqueness, legality, and lookup behavior.
- Modify lib/karuba_setup_web/live/setup_live.ex: render and apply the curated setup selector while preserving random generation.
- Modify test/karuba_setup_web/live/setup_live_test.exs: cover the curated controls, successful selection, invalid selection, and clearing preset state with random generation.

---

### Task 1: Add the Curated Setup Catalog

**Files:**
- Modify: lib/karuba_setup/setup.ex:4-95
- Modify: test/karuba_setup/setup_test.exs:5-89

**Interfaces:**
- Consumes: existing colors/0, valid_pair?/2, and the entry map shape.
- Produces:
  - KarubaSetup.Setup.presets/0 :: [preset()]
  - KarubaSetup.Setup.preset/1 :: {:ok, preset()} | :error
  - preset() maps with :id, :name, and :setup keys.
- Preset ids: :corner_dance, :crosscurrents, :golden_channel, :outer_reach, :rising_tide, :jungle_echo.

- [ ] **Step 1: Write the failing catalog and lookup tests**

Add these blocks after the existing generate/1 tests in test/karuba_setup/setup_test.exs:

~~~elixir
  describe "presets/0" do
    test "returns the approved catalog in order with its exact positions" do
      assert Enum.map(Setup.presets(), fn preset ->
               {
                 preset.id,
                 preset.name,
                 Enum.map(preset.setup, fn entry ->
                   {entry.explorer.number, entry.temple.number}
                 end)
               }
             end) == [
               {:corner_dance, "Corner Dance", [{10, 40}, {40, 10}, {80, 110}, {110, 80}]},
               {:crosscurrents, "Crosscurrents", [{10, 110}, {40, 80}, {80, 40}, {110, 10}]},
               {:golden_channel, "Golden Channel", [{30, 90}, {50, 70}, {70, 50}, {90, 30}]},
               {:outer_reach, "Outer Reach", [{10, 80}, {30, 100}, {90, 20}, {110, 40}]},
               {:rising_tide, "Rising Tide", [{20, 40}, {40, 70}, {70, 100}, {100, 60}]},
               {:jungle_echo, "Jungle Echo", [{20, 90}, {50, 20}, {90, 60}, {100, 50}]}
             ]
    end

    test "returns six legal setups using the display color order" do
      presets = Setup.presets()

      assert length(presets) == 6
      assert Enum.uniq(Enum.map(presets, & &1.id)) == Enum.map(presets, & &1.id)
      assert Enum.uniq(Enum.map(presets, & &1.name)) == Enum.map(presets, & &1.name)

      assert Enum.all?(presets, fn preset ->
               explorer_numbers = Enum.map(preset.setup, & &1.explorer.number)
               temple_numbers = Enum.map(preset.setup, & &1.temple.number)

               Enum.map(preset.setup, & &1.color) == Setup.colors() and
                 Enum.uniq(explorer_numbers) == explorer_numbers and
                 Enum.uniq(temple_numbers) == temple_numbers and
                 Enum.all?(preset.setup, fn entry ->
                   entry.explorer.edge == :beach and
                     entry.temple.edge == :jungle and
                     Setup.valid_pair?(entry.explorer.number, entry.temple.number)
                 end)
             end)
    end
  end

  describe "preset/1" do
    test "looks up a preset by atom or string id" do
      assert {:ok, atom_preset} = Setup.preset(:corner_dance)
      assert {:ok, string_preset} = Setup.preset("corner_dance")

      assert atom_preset == string_preset
      assert atom_preset.name == "Corner Dance"
    end

    test "returns an error for an unknown id" do
      assert Setup.preset("made_up_setup") == :error
      assert Setup.preset(:made_up_setup) == :error
    end
  end
~~~

- [ ] **Step 2: Run the focused tests to verify they fail**

Run:

~~~sh
mix test test/karuba_setup/setup_test.exs
~~~

Expected: compilation fails because KarubaSetup.Setup.presets/0 and KarubaSetup.Setup.preset/1 are undefined.

- [ ] **Step 3: Define the catalog and lookup API**

In lib/karuba_setup/setup.ex, add these types below the existing entry type:

~~~elixir
  @type preset_id ::
          :corner_dance
          | :crosscurrents
          | :golden_channel
          | :outer_reach
          | :rising_tide
          | :jungle_echo

  @type preset :: %{
          id: preset_id(),
          name: String.t(),
          setup: [entry()]
        }
~~~

Add this module attribute below the types. Entries must remain in Purple, Brown, Blue, Yellow order:

~~~elixir
  @presets [
    %{
      id: :corner_dance,
      name: "Corner Dance",
      setup: [
        %{color: :purple, explorer: %{edge: :beach, number: 10}, temple: %{edge: :jungle, number: 40}},
        %{color: :brown, explorer: %{edge: :beach, number: 40}, temple: %{edge: :jungle, number: 10}},
        %{color: :blue, explorer: %{edge: :beach, number: 80}, temple: %{edge: :jungle, number: 110}},
        %{color: :yellow, explorer: %{edge: :beach, number: 110}, temple: %{edge: :jungle, number: 80}}
      ]
    },
    %{
      id: :crosscurrents,
      name: "Crosscurrents",
      setup: [
        %{color: :purple, explorer: %{edge: :beach, number: 10}, temple: %{edge: :jungle, number: 110}},
        %{color: :brown, explorer: %{edge: :beach, number: 40}, temple: %{edge: :jungle, number: 80}},
        %{color: :blue, explorer: %{edge: :beach, number: 80}, temple: %{edge: :jungle, number: 40}},
        %{color: :yellow, explorer: %{edge: :beach, number: 110}, temple: %{edge: :jungle, number: 10}}
      ]
    },
    %{
      id: :golden_channel,
      name: "Golden Channel",
      setup: [
        %{color: :purple, explorer: %{edge: :beach, number: 30}, temple: %{edge: :jungle, number: 90}},
        %{color: :brown, explorer: %{edge: :beach, number: 50}, temple: %{edge: :jungle, number: 70}},
        %{color: :blue, explorer: %{edge: :beach, number: 70}, temple: %{edge: :jungle, number: 50}},
        %{color: :yellow, explorer: %{edge: :beach, number: 90}, temple: %{edge: :jungle, number: 30}}
      ]
    },
    %{
      id: :outer_reach,
      name: "Outer Reach",
      setup: [
        %{color: :purple, explorer: %{edge: :beach, number: 10}, temple: %{edge: :jungle, number: 80}},
        %{color: :brown, explorer: %{edge: :beach, number: 30}, temple: %{edge: :jungle, number: 100}},
        %{color: :blue, explorer: %{edge: :beach, number: 90}, temple: %{edge: :jungle, number: 20}},
        %{color: :yellow, explorer: %{edge: :beach, number: 110}, temple: %{edge: :jungle, number: 40}}
      ]
    },
    %{
      id: :rising_tide,
      name: "Rising Tide",
      setup: [
        %{color: :purple, explorer: %{edge: :beach, number: 20}, temple: %{edge: :jungle, number: 40}},
        %{color: :brown, explorer: %{edge: :beach, number: 40}, temple: %{edge: :jungle, number: 70}},
        %{color: :blue, explorer: %{edge: :beach, number: 70}, temple: %{edge: :jungle, number: 100}},
        %{color: :yellow, explorer: %{edge: :beach, number: 100}, temple: %{edge: :jungle, number: 60}}
      ]
    },
    %{
      id: :jungle_echo,
      name: "Jungle Echo",
      setup: [
        %{color: :purple, explorer: %{edge: :beach, number: 20}, temple: %{edge: :jungle, number: 90}},
        %{color: :brown, explorer: %{edge: :beach, number: 50}, temple: %{edge: :jungle, number: 20}},
        %{color: :blue, explorer: %{edge: :beach, number: 90}, temple: %{edge: :jungle, number: 60}},
        %{color: :yellow, explorer: %{edge: :beach, number: 100}, temple: %{edge: :jungle, number: 50}}
      ]
    }
  ]
~~~

Add the public API after positions/0, plus the private helper before random_positions/0:

~~~elixir
  @spec presets() :: [preset()]
  def presets, do: @presets

  @spec preset(term()) :: {:ok, preset()} | :error
  def preset(id) when is_atom(id), do: find_preset(&(&1.id == id))

  def preset(id) when is_binary(id), do: find_preset(&(Atom.to_string(&1.id) == id))

  def preset(_id), do: :error

  defp find_preset(predicate) do
    case Enum.find(@presets, predicate) do
      nil -> :error
      preset -> {:ok, preset}
    end
  end
~~~

The lookup only converts known compile-time atom ids to strings. Do not call String.to_atom/1 on a request value.

- [ ] **Step 4: Run the focused tests to verify they pass**

Run:

~~~sh
mix test test/karuba_setup/setup_test.exs
~~~

Expected: all existing generator tests and the new preset tests pass.

- [ ] **Step 5: Format and run the full suite**

Run:

~~~sh
mix format
mix test
~~~

Expected: formatting completes without errors and every test passes.

- [ ] **Step 6: Commit the catalog**

Run:

~~~sh
git add lib/karuba_setup/setup.ex test/karuba_setup/setup_test.exs
git commit -m "feat: add curated Karuba setups"
~~~

Expected: one commit containing only the preset domain catalog and tests.

---

### Task 2: Add the Curated Setup Selector

**Files:**
- Modify: lib/karuba_setup_web/live/setup_live.ex:6-136
- Modify: test/karuba_setup_web/live/setup_live_test.exs:6-35

**Interfaces:**
- Consumes: KarubaSetup.Setup.generate/1, colors/0, presets/0, and preset/1 from Task 1.
- Produces:
  - LiveView events: "select_preset", "use_preset", and existing "generate_setup".
  - DOM ids: curated-setup-form, curated-setup-select, use-preset-button, and setup-title.
  - Assigns: presets, selected_preset_id, and active_preset.

- [ ] **Step 1: Write the failing LiveView tests**

Replace test/karuba_setup_web/live/setup_live_test.exs with:

~~~elixir
defmodule KarubaSetupWeb.SetupLiveTest do
  use KarubaSetupWeb.ConnCase

  import Phoenix.LiveViewTest

  test "renders the generated Karuba setup and curated selector", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "Karuba Setup"
    assert html =~ "All players use this same setup."
    assert has_element?(view, "#karuba-setup-table")
    assert has_element?(view, "#setup-row-purple", "Purple")
    assert has_element?(view, "#setup-row-brown", "Brown")
    assert has_element?(view, "#setup-row-blue", "Blue")
    assert has_element?(view, "#setup-row-yellow", "Yellow")
    assert has_element?(view, "#generate-setup-button", "Generate setup")
    assert has_element?(view, "#curated-setup-form")
    assert has_element?(view, "#curated-setup-select option[value=\"corner_dance\"]", "Corner Dance")
    assert has_element?(view, "#curated-setup-select option[value=\"crosscurrents\"]", "Crosscurrents")
    assert has_element?(view, "#curated-setup-select option[value=\"golden_channel\"]", "Golden Channel")
    assert has_element?(view, "#curated-setup-select option[value=\"outer_reach\"]", "Outer Reach")
    assert has_element?(view, "#curated-setup-select option[value=\"rising_tide\"]", "Rising Tide")
    assert has_element?(view, "#curated-setup-select option[value=\"jungle_echo\"]", "Jungle Echo")
    assert has_element?(view, "#use-preset-button[disabled]", "Use setup")
  end

  test "applies the selected curated setup", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    html =
      view
      |> form("#curated-setup-form", %{"preset" => "corner_dance"})
      |> render_submit()

    assert has_element?(view, "#setup-title", "Corner Dance setup")
    assert html =~ "Beach 10"
    assert html =~ "Jungle 40"
    assert has_element?(view, "#generation-count", "Setup 2")
  end

  test "shows an error without replacing the current setup for an unknown preset", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    html =
      view
      |> form("#curated-setup-form", %{"preset" => "made_up_setup"})
      |> render_submit()

    assert has_element?(view, "#setup-error", "That curated setup is not available.")
    assert has_element?(view, "#setup-title", "Explorer and temple positions")
    assert html =~ "Setup 1"
  end

  test "generates a random setup and clears the active curated setup", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#curated-setup-form", %{"preset" => "corner_dance"})
    |> render_submit()

    html =
      view
      |> element("#generate-setup-button")
      |> render_click()

    assert has_element?(view, "#setup-title", "Explorer and temple positions")
    refute html =~ "Corner Dance setup"
    assert has_element?(view, "#use-preset-button[disabled]", "Use setup")
    assert has_element?(view, "#generation-count", "Setup 3")
  end
end
~~~

- [ ] **Step 2: Run the focused LiveView tests to verify they fail**

Run:

~~~sh
mix test test/karuba_setup_web/live/setup_live_test.exs
~~~

Expected: selector assertions fail because the curated controls and events do not yet exist.

- [ ] **Step 3: Extend the LiveView state, events, and template**

Initialize these additional assigns in mount/3:

~~~elixir
    {:ok,
     socket
     |> assign(
       setup: [],
       error: nil,
       generation: 0,
       presets: Setup.presets(),
       selected_preset_id: nil,
       active_preset: nil
     )
     |> generate_setup()}
~~~

Add these event handlers after the existing generate_setup handler:

~~~elixir
  @impl true
  def handle_event("select_preset", %{"preset" => ""}, socket) do
    {:noreply, assign(socket, selected_preset_id: nil, error: nil)}
  end

  def handle_event("select_preset", %{"preset" => preset_id}, socket) do
    {:noreply, assign(socket, selected_preset_id: preset_id, error: nil)}
  end

  @impl true
  def handle_event("use_preset", %{"preset" => preset_id}, socket) do
    case Setup.preset(preset_id) do
      {:ok, preset} ->
        {:noreply,
         socket
         |> assign(
           setup: sort_setup(preset.setup),
           selected_preset_id: Atom.to_string(preset.id),
           active_preset: preset.name,
           error: nil
         )
         |> update(:generation, &(&1 + 1))}

      :error ->
        {:noreply, assign(socket, error: "That curated setup is not available.")}
    end
  end
~~~

Replace the header action area in render/1 with the existing random button and this native form:

~~~heex
            <div class="flex flex-col gap-3 sm:flex-row sm:items-end">
              <button
                id="generate-setup-button"
                type="button"
                phx-click="generate_setup"
                class="inline-flex items-center justify-center rounded-md bg-emerald-700 px-4 py-3 text-sm font-bold text-white transition hover:bg-emerald-800"
              >
                Generate setup
              </button>

              <form
                id="curated-setup-form"
                phx-change="select_preset"
                phx-submit="use_preset"
                class="flex flex-col gap-2 sm:flex-row sm:items-end"
              >
                <label for="curated-setup-select" class="text-sm font-bold text-slate-700">
                  Curated setup
                </label>
                <select
                  id="curated-setup-select"
                  name="preset"
                  value={@selected_preset_id || ""}
                  class="rounded-md border border-slate-300 bg-white px-3 py-3 text-sm text-slate-900"
                >
                  <option value="">Choose a curated setup</option>
                  <%= for preset <- @presets do %>
                    <option value={preset.id}>{preset.name}</option>
                  <% end %>
                </select>
                <button
                  id="use-preset-button"
                  type="submit"
                  disabled={is_nil(@selected_preset_id)}
                  class="inline-flex items-center justify-center rounded-md bg-slate-800 px-4 py-3 text-sm font-bold text-white transition enabled:hover:bg-slate-950 disabled:cursor-not-allowed disabled:bg-slate-300"
                >
                  Use setup
                </button>
              </form>
            </div>
~~~

Replace the table heading with this conditional title:

~~~heex
            <h2 id="setup-title" class="text-lg font-black">
              <%= if @active_preset do %>
                {@active_preset} setup
              <% else %>
                Explorer and temple positions
              <% end %>
            </h2>
~~~

Update the successful random-generation branch so it clears curated state:

~~~elixir
      {:ok, setup} ->
        socket
        |> assign(
          setup: sort_setup(setup),
          active_preset: nil,
          selected_preset_id: nil,
          error: nil
        )
        |> update(:generation, &(&1 + 1))
~~~

In the failed random-generation branch, retain the existing user-facing error string and the existing behavior of clearing the setup rows. Also assign active_preset: nil and selected_preset_id: nil so no stale curated state remains. For a curated lookup error, leave the current setup rows and active preset unchanged.

- [ ] **Step 4: Run the focused LiveView tests to verify they pass**

Run:

~~~sh
mix test test/karuba_setup_web/live/setup_live_test.exs
~~~

Expected: all four LiveView tests pass.

- [ ] **Step 5: Verify the full application checks**

Run:

~~~sh
mix format
mix precommit
mix credo
~~~

Expected: mix format and mix precommit pass. mix credo currently reports that the task is unavailable because this project has no Credo dependency; record that fact without adding a linter dependency for this focused feature.

Start the server and verify the root page renders:

~~~sh
mix phx.server
~~~

In a separate terminal:

~~~sh
curl -I http://127.0.0.1:4000
~~~

Expected: the server logs a successful start and curl returns HTTP/1.1 200 OK. Stop the server after the smoke check.

- [ ] **Step 6: Commit the selector**

Run:

~~~sh
git add lib/karuba_setup_web/live/setup_live.ex test/karuba_setup_web/live/setup_live_test.exs
git commit -m "feat: add curated setup selector"
~~~

Expected: one commit containing the LiveView selector and its tests.

---

## Plan Self-Review

- Spec coverage: Task 1 implements the exact six static catalog entries, atom and string lookup, unique position and legality assertions. Task 2 preserves random generation, adds explicit native selection, shows the active name, disables unselected use, clears curated state after random generation, and handles forged unknown ids without replacing the setup.
- Placeholder scan: no implementation steps rely on deferred decisions or undefined APIs.
- Type consistency: Task 1 defines preset/1, presets/0, preset, and preset ids. Task 2 consumes those exact function names and the %{id, name, setup} map shape.
