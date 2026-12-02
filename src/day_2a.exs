ExUnit.start(autorun: false)

defmodule Puzzle do
  def do_it(puzzle_input) do
    advances =
      puzzle_input
      |> String.trim()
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

    {_, result} =
      advances
      |> Enum.reduce({1, 0}, fn next, {current_position, total_distance} ->
        IO.inspect(
          "next = #{next}, current_position = #{current_position}, total_distance = #{total_distance}"
        )

        delta =
          if current_position < next do
            next - current_position
          else
            next + 6 - current_position
          end

        IO.inspect("delta = #{delta}")

        {next, total_distance + delta}
      end)
      |> IO.inspect()

    result
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample 1" do
    assert Puzzle.do_it("obbvb") == 16
  end

  test "sample 2" do
    assert Puzzle.do_it("roygbv") == 11
  end

  test "sample 3" do
    assert Puzzle.do_it("vbgyor") == 30
  end

  test "sample 4" do
    assert Puzzle.do_it("vvvvvv") == 35
  end

  test "puzzle" do
    assert Puzzle.do_it(File.read!("puzzle_inputs/day_2a")) == 3665
  end
end

ExUnit.run()
