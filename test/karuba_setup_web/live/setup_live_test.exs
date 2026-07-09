defmodule KarubaSetupWeb.SetupLiveTest do
  use KarubaSetupWeb.ConnCase

  import Phoenix.LiveViewTest

  test "renders the generated Karuba setup and curated selector", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/")

    assert html =~ "Karuba Setup"
    refute html =~ ~r/<p[^>]*>Karuba Setup<\/p>/
    assert html =~ "All players use this same setup."
    assert has_element?(view, "#karuba-setup-table")
    assert has_element?(view, "#setup-row-purple", "Purple")
    assert has_element?(view, "#setup-row-brown", "Brown")
    assert has_element?(view, "#setup-row-blue", "Blue")
    assert has_element?(view, "#setup-row-yellow", "Yellow")
    assert has_element?(view, "#generate-setup-button", "Generate setup")
    assert has_element?(view, "#curated-setup-form")

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"corner_dance\"]",
             "Corner Dance"
           )

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"crosscurrents\"]",
             "Crosscurrents"
           )

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"golden_channel\"]",
             "Golden Channel"
           )

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"outer_reach\"]",
             "Outer Reach"
           )

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"rising_tide\"]",
             "Rising Tide"
           )

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"jungle_echo\"]",
             "Jungle Echo"
           )

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"\"][disabled]",
             "Choose a curated setup"
           )

    assert has_element?(view, "#use-preset-button[disabled]", "Use setup")
  end

  test "renders the Karuba player board with every numbered edge position", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#karuba-player-board")
    assert has_element?(view, "#player-board-title", "Player board")

    for number <- [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110] do
      assert has_element?(view, "#beach-position-#{number}")
      assert has_element?(view, "#jungle-position-#{number}")
    end
  end

  test "applies the selected curated setup", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    assert has_element?(view, "#use-preset-button[disabled]", "Use setup")

    preset_form = form(view, "#curated-setup-form", %{"preset" => "corner_dance"})

    render_change(preset_form)

    refute has_element?(view, "#use-preset-button[disabled]", "Use setup")

    html = render_submit(preset_form)

    assert has_element?(view, "#setup-title", "Corner Dance setup")
    assert html =~ "Beach 10"
    assert html =~ "Jungle 40"
    assert has_element?(view, "#generation-count", "Setup 2")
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

  test "shows an error without replacing the current setup for an unknown preset", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/")

    view
    |> form("#curated-setup-form", %{"preset" => "corner_dance"})
    |> render_submit()

    assert has_element?(view, "#setup-title", "Corner Dance setup")

    html = render_submit(view, "use_preset", %{"preset" => "made_up_setup"})

    assert has_element?(view, "#setup-error", "That curated setup is not available.")
    assert has_element?(view, "#setup-title", "Corner Dance setup")
    assert html =~ "Beach 10"
    assert html =~ "Jungle 40"
    assert html =~ "Setup 2"
    assert has_element?(view, "#player-board-title", "Corner Dance player board")
    assert has_element?(view, "#beach-position-10 #explorer-purple", "E")
    assert has_element?(view, "#jungle-position-40 #temple-purple", "T")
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
    assert has_element?(view, "#player-board-title", "Player board")
    refute html =~ "Corner Dance setup"
    assert has_element?(view, "#use-preset-button[disabled]", "Use setup")

    for color <- ["purple", "brown", "blue", "yellow"] do
      assert has_element?(view, "#explorer-#{color}", "E")
      assert has_element?(view, "#temple-#{color}", "T")
    end

    assert has_element?(
             view,
             "#curated-setup-select option[value=\"\"][selected]",
             "Choose a curated setup"
           )

    assert has_element?(view, "#generation-count", "Setup 3")
  end
end
