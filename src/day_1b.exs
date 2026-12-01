ExUnit.start(autorun: false)

defmodule Puzzle do
  def do_it(path) do
    contents =
      File.stream!(path)
      |> Stream.map(&String.trim/1)
      |> Stream.map(&Integer.parse/1)
      |> Stream.flat_map(fn
        {n, ""} -> [n]
        _ -> []
      end)
      |> Enum.to_list()

    contents
    |> Enum.with_index()
    |> Enum.each(fn {item, index} -> IO.puts("contents[#{index}]: #{item}") end)

    contents
    |> Enum.reduce(%{}, fn x, a ->
      Map.update(a, x, 1, fn n -> n + 1 end)
    end)
    |> Map.to_list()
    |> Enum.sort(fn {_, a}, {_, b} -> a <= b end)
    |> Enum.take(3)
    |> Enum.map(fn {x, _} -> x end)
    |> Enum.reduce(1, fn a, b -> a * b end)
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_1a_sample") == 193_050
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_1a") == 117_046_800
  end
end

ExUnit.run()
