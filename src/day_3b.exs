ExUnit.start(autorun: false)

defmodule Puzzle do
  def pairs(e) do
    case e do
      [] ->
        []

      [a] ->
        []

      [a, b] ->
        [{a, b}]

      [a, b | rest] ->
        terms_with_a = [b | rest] |> Enum.map(fn b -> {a, b} end)
        terms_without_a = pairs([b | rest])
        terms_with_a ++ terms_without_a
    end
  end

  def do_it(path) do
    points =
      File.stream!(path)
      |> Stream.map(&String.trim/1)
      |> Enum.to_list()
      |> Enum.filter(fn line -> line |> String.trim() |> String.length() > 0 end)
      |> Enum.with_index()
      |> Enum.reduce(
        [],
        fn {line, y}, points ->
          IO.inspect("y=#{y}, #{line}")

          line
          |> String.to_charlist()
          |> Enum.with_index()
          |> Enum.reduce(
            points,
            fn {value, x}, points ->
              if value == ?# do
                [{x, y} | points]
              else
                points
              end
            end
          )
        end
      )
      |> MapSet.new()
      |> IO.inspect(label: "points")

    # for every pair of points there must be 2 other points that have known coordinates
    # dx = x2-x1
    # dy = y2-y1
    # x3 = x2 - dy
    # y3 = y2 + dx
    # x4 = x3 - dx
    # y4 = y3 - dy

    # so find all possible pairs
    pairs(points |> Enum.to_list())
    |> IO.inspect(label: "possible pairs")

    # and now compute the other points and find out if they exist
    |> Enum.map(fn {{x1, y1}, {x2, y2}} ->
      dx = x2 - x1
      dy = y2 - y1
      x3 = x2 - dy
      y3 = y2 + dx
      x4 = x3 - dx
      y4 = y3 - dy
      d = abs(y1 - y2)
      # IO.inspect("p1=(#{x1}, #{y1}), p2=(#{x2}, #{y2}), p3=(#{x3}, #{y3}), p4=(#{x4}, #{y4})")

      if MapSet.member?(points, {x3, y3}) && MapSet.member?(points, {x4, y4}) do
        MapSet.new([{x1, y1}, {x2, y2}, {x3, y3}, {x4, y4}])
      else
        nil
      end
    end)
    # ignore the ones that didn't produce squares
    |> Enum.filter(fn x -> x end)
    # back to a set to remove duplicates
    |> MapSet.new()
    |> IO.inspect()
    |> MapSet.size()
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample 1" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_1") == 1
  end

  test "sample 2" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_2") == 1
  end

  test "sample 3" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_3") == 1
  end

  test "sample 4" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_4") == 1
  end

  test "sample 5" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_5") == 6
  end

  test "sample 6" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_6") == 6
  end

  test "sample 7" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_7") == 5
  end

  test "sample 8" do
    assert Puzzle.do_it("puzzle_inputs/day_3b_sample_8") == 196
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_3a") == 1119
  end
end

ExUnit.run()
