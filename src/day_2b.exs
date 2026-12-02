ExUnit.start(autorun: false)

defmodule Puzzle do
  def do_it(puzzle_input) do
    puzzle_input =
      puzzle_input
      |> String.trim()

    total_puzzle_length = String.length(puzzle_input)

    advances =
      puzzle_input
      |> IO.inspect()
      |> String.to_charlist()
      |> Enum.map(fn char_value ->
        Map.get(
          %{
            ?r => 1,
            ?o => 2,
            ?y => 3,
            ?g => 4,
            ?b => 5,
            ?v => 6
          },
          char_value
        )
      end)
      |> IO.inspect()
      |> Enum.reduce(%{}, fn x, a ->
        Map.update(a, x, 1, fn n -> n + 1 end)
      end)
      |> IO.inspect()

    {_, _, result} =
      Enum.reduce(
        1..total_puzzle_length,
        {advances, 1, 0},
        fn _, {advances, current_position, total_distance} ->
          # find the possible choices for next waypoint
          possible_next_waypoints =
            Map.filter(advances, fn {waypoint_value, count} -> count > 0 end)
            |> Map.keys()
            |> IO.inspect()

          # the best one is the one that goes farthest
          {next, delta} =
            possible_next_waypoints
            |> Enum.map(fn possible_next_waypoint ->
              delta =
                if current_position < possible_next_waypoint do
                  possible_next_waypoint - current_position
                else
                  possible_next_waypoint + 6 - current_position
                end

              {possible_next_waypoint, delta}
            end)
            |> Enum.max_by(fn {_, x} -> x end)

          IO.inspect("next = #{next}, delta = #{delta}")

          {Map.update(advances, next, 0, fn count -> count - 1 end), next, total_distance + delta}
        end
      )

    result
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample 1" do
    assert Puzzle.do_it("rybryb") == 32
  end

  test "sample 2" do
    assert Puzzle.do_it("vrvbvg") == 33
  end

  test "sample 3" do
    assert Puzzle.do_it("groovyyoyo") == 55
  end

  test "sample 4" do
    assert Puzzle.do_it("roygbvroygbvroygbv") == 103
  end

  test "puzzle" do
    assert Puzzle.do_it(File.read!("puzzle_inputs/day_2a")) == 6031
  end
end

ExUnit.run()
