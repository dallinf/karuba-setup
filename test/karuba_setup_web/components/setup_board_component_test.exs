defmodule KarubaSetupWeb.SetupBoardComponentTest do
  use KarubaSetupWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias KarubaSetup.Setup
  alias KarubaSetupWeb.SetupBoardComponent
  alias LazyHTML

  @colors [:purple, :brown, :blue, :yellow]

  test "renders the full board geometry without markers for an empty setup" do
    html =
      render_component(&SetupBoardComponent.board/1,
        setup: [],
        active_preset: nil
      )

    assert html =~ ~s(id="karuba-player-board")
    assert html =~ ~s(id="player-board-title")
    assert html =~ "Player board"

    dom = LazyHTML.from_fragment(html)

    assert_edge_group(dom, "karuba-player-board__top-edge", "Jungle 10 through 60")
    assert_edge_positions(dom, "karuba-player-board__top-edge", :jungle, 10..60//10)

    assert_edge_group(dom, "karuba-player-board__left-edge", "Beach 10 through 50")
    assert_edge_positions(dom, "karuba-player-board__left-edge", :beach, 10..50//10)

    assert_edge_group(dom, "karuba-player-board__right-edge", "Jungle 70 through 110")
    assert_edge_positions(dom, "karuba-player-board__right-edge", :jungle, 70..110//10)

    assert_edge_group(dom, "karuba-player-board__bottom-edge", "Beach 60 through 110")
    assert_edge_positions(dom, "karuba-player-board__bottom-edge", :beach, 60..110//10)

    assert 30 == Regex.scan(~r/class="karuba-player-board__cell"/, html) |> length()
    refute html =~ "karuba-player-board__edge-spacer"

    for color <- @colors do
      refute html =~ ~s(id="explorer-#{color}")
      refute html =~ ~s(id="temple-#{color}")
    end
  end

  test "places every Corner Dance explorer and temple on its physical board edge" do
    assert {:ok, preset} = Setup.preset(:corner_dance)

    html =
      render_component(&SetupBoardComponent.board/1,
        setup: preset.setup,
        active_preset: preset.name
      )

    assert html =~ "Corner Dance player board"

    dom = LazyHTML.from_fragment(html)

    for {marker_id, position_id} <- [
          {"explorer-purple", "beach-position-10"},
          {"explorer-brown", "beach-position-40"},
          {"explorer-blue", "beach-position-80"},
          {"explorer-yellow", "beach-position-110"},
          {"temple-brown", "jungle-position-10"},
          {"temple-purple", "jungle-position-40"},
          {"temple-yellow", "jungle-position-80"},
          {"temple-blue", "jungle-position-110"}
        ] do
      assert_marker_descends_into_position(dom, marker_id, position_id)
    end
  end

  test "exposes each Corner Dance marker as an image with its full accessible name" do
    assert {:ok, preset} = Setup.preset(:corner_dance)

    html =
      render_component(&SetupBoardComponent.board/1,
        setup: preset.setup,
        active_preset: preset.name
      )

    dom = LazyHTML.from_fragment(html)

    for {marker_id, aria_label} <- [
          {"explorer-purple", "Purple explorer at Beach 10"},
          {"explorer-brown", "Brown explorer at Beach 40"},
          {"explorer-blue", "Blue explorer at Beach 80"},
          {"explorer-yellow", "Yellow explorer at Beach 110"},
          {"temple-brown", "Brown temple at Jungle 10"},
          {"temple-purple", "Purple temple at Jungle 40"},
          {"temple-yellow", "Yellow temple at Jungle 80"},
          {"temple-blue", "Blue temple at Jungle 110"}
        ] do
      assert_marker_accessibility(dom, marker_id, aria_label)
    end
  end

  defp assert_edge_group(dom, edge_class, aria_label) do
    group = LazyHTML.query(dom, ".#{edge_class}")

    assert LazyHTML.tag(group) == ["div"]
    assert LazyHTML.attribute(group, "role") == ["group"]
    assert LazyHTML.attribute(group, "aria-label") == [aria_label]
  end

  defp assert_edge_positions(dom, edge_class, edge, positions) do
    [{"div", _attributes, children}] =
      dom
      |> LazyHTML.query(".#{edge_class}")
      |> LazyHTML.to_tree(skip_whitespace_nodes: true)

    expected_ids = Enum.map(positions, &"#{edge}-position-#{&1}")

    assert Enum.map(children, &edge_position_id/1) == expected_ids
  end

  defp edge_position_id({"div", attributes, _children}), do: Map.fetch!(Map.new(attributes), "id")

  defp assert_marker_descends_into_position(dom, marker_id, position_id) do
    marker = LazyHTML.query_by_id(dom, marker_id)

    assert LazyHTML.attribute(marker, "id") == [marker_id]
    assert LazyHTML.attribute(LazyHTML.parent_node(marker), "id") == [position_id]
  end

  defp assert_marker_accessibility(dom, marker_id, aria_label) do
    marker = LazyHTML.query_by_id(dom, marker_id)

    assert LazyHTML.attribute(marker, "role") == ["img"]
    assert LazyHTML.attribute(marker, "aria-label") == [aria_label]
  end
end
