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

    # for every pair of points that shares either an x or a y coordinate, there must be 2 other points with known locations
    # e.g. if p1.x == p2.x, then there must be:
    # d = abs(p1.y - p2.y)
    # p3 = (p1.x + d, p1.y), p4 = (p2.x + d, p2.y)
    # OR
    # p3 = (p1.x - d, p1.y), p4 = (p2.x - d, p2.y)

    # so find all possible pairs
    pairs(points |> Enum.to_list())
    |> IO.inspect(label: "possible pairs")

    # now filter by just ones that share an x coordinate and don't have the same y coordinate
    |> Enum.filter(fn {{x1, y1}, {x2, y2}} ->
      x1 == x2 && y1 != y2
    end)
    |> IO.inspect(label: "filtered")
    # and now compute d and find out if the other points exist
    |> Enum.map(fn {{x1, y1}, {x2, y2}} ->
      d = abs(y1 - y2)
      IO.inspect("x1=#{x1}, y1=#{y1}, x2=#{x2}, y2=#{y2}, d=#{d}")

      if MapSet.member?(points, {x1 + d, y1}) && MapSet.member?(points, {x2 + d, y2}) do
        1
      else
        0
      end

      +if MapSet.member?(points, {x1 - d, y1}) && MapSet.member?(points, {x2 - d, y2}) do
        1
      else
        0
      end
    end)
    |> Enum.sum()
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample 1" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_1") == 1
  end

  test "sample 2" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_2") == 1
  end

  test "sample 3" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_3") == 1
  end

  test "sample 4" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_4") == 1
  end

  test "sample 5" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_5") == 2
  end

  test "sample 6" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_6") == 2
  end

  test "sample 7" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_7") == 2
  end

  test "sample 8" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_8") == 2
  end

  test "sample 9" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_9") == 5
  end

  test "sample 10" do
    assert Puzzle.do_it("puzzle_inputs/day_3a_sample_10") == 30
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_3a") == 298
  end
end

ExUnit.run()
