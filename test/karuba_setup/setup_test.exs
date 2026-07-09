defmodule KarubaSetup.SetupTest do
  use ExUnit.Case, async: true

  alias KarubaSetup.Setup

  describe "generate/1" do
    test "returns one setup entry for each Karuba color in display order" do
      assert {:ok, setup} = Setup.generate()

      assert Enum.map(setup, & &1.color) == [:purple, :brown, :blue, :yellow]
      assert length(setup) == 4
    end

    test "uses unique beach explorer numbers and unique jungle temple numbers" do
      assert {:ok, setup} = Setup.generate()

      explorer_numbers = Enum.map(setup, & &1.explorer.number)
      temple_numbers = Enum.map(setup, & &1.temple.number)

      assert Enum.uniq(explorer_numbers) == explorer_numbers
      assert Enum.uniq(temple_numbers) == temple_numbers
    end

    test "can place explorers and temples on different numbers" do
      assert Enum.any?(1..50, fn _ ->
               assert {:ok, setup} = Setup.generate()

               Enum.any?(setup, fn entry ->
                 entry.explorer.number != entry.temple.number
               end)
             end)
    end

    test "generates valid explorer and temple pairs repeatedly" do
      for _ <- 1..100 do
        assert {:ok, setup} = Setup.generate()

        assert Enum.all?(setup, fn entry ->
                 entry.explorer.edge == :beach and
                   entry.temple.edge == :jungle and
                   Setup.valid_pair?(entry.explorer.number, entry.temple.number)
               end)
      end
    end

    test "returns an error when no attempts are allowed" do
      assert Setup.generate(max_attempts: 0) == {:error, :exhausted_attempts}
    end
  end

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

  describe "valid_pair?/2" do
    test "rejects explorer and temple positions too close around the lower corner" do
      refute Setup.valid_pair?(10, 10)
      refute Setup.valid_pair?(10, 20)
      refute Setup.valid_pair?(10, 30)
      refute Setup.valid_pair?(20, 10)
      refute Setup.valid_pair?(20, 20)
      refute Setup.valid_pair?(30, 10)
    end

    test "rejects explorer and temple positions too close around the upper corner" do
      refute Setup.valid_pair?(110, 110)
      refute Setup.valid_pair?(110, 100)
      refute Setup.valid_pair?(110, 90)
      refute Setup.valid_pair?(100, 110)
      refute Setup.valid_pair?(100, 100)
      refute Setup.valid_pair?(90, 110)
    end

    test "accepts positions at least three numbered spaces apart" do
      assert Setup.valid_pair?(10, 40)
      assert Setup.valid_pair?(40, 10)
      assert Setup.valid_pair?(60, 60)
      assert Setup.valid_pair?(80, 30)
      assert Setup.valid_pair?(90, 80)
      assert Setup.valid_pair?(110, 80)
    end

    test "rejects numbers that do not appear on the Karuba board edge labels" do
      refute Setup.valid_pair?(0, 10)
      refute Setup.valid_pair?(10, 0)
      refute Setup.valid_pair?(120, 10)
      refute Setup.valid_pair?(10, 120)
    end
  end
end
