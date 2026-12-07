ExUnit.start(autorun: false)

defmodule Puzzle do
  defp parse_line(line) do
    line = String.trim(line)

    cond do
      result = Regex.run(~r/^([A-Z]+) is at ([0-9]+),([0-9]+)$/, line) ->
        [_, name, x, y] = result
        {:absolute, name, {String.to_integer(x, 10), String.to_integer(y, 10)}}

      result = Regex.run(~r/^([A-Z]+) is ([+-])([0-9]+),([+-])([0-9]+) from ([A-Z]+)$/, line) ->
        [_, name, x_sign, x, y_sign, y, other_name] = result

        parse_num = fn sign, value ->
          value = String.to_integer(value, 10)

          case sign do
            "+" -> value
            "-" -> -value
          end
        end

        {:relative, name, other_name, {parse_num.(x_sign, x), parse_num.(y_sign, y)}}

      result = Regex.run(~r/^([A-Z]+) is between ([A-Z]+) and ([A-Z]+)$/, line) ->
        [_, name, other_name_1, other_name_2] = result
        {:midpoint, name, {other_name_1, other_name_2}}

      true ->
        IO.inspect("unmatched line: #{line}")
    end
  end

  defp process_lines(lines, points) do
    {can_do, can_not_do} =
      Enum.split_with(lines, fn line ->
        case line do
          {:absolute, name, {x, y}} ->
            true

          {:relative, name, other_name, {x, y}} ->
            Map.has_key?(points, other_name)

          {:midpoint, name, {other_name_1, other_name_2}} ->
            Map.has_key?(points, other_name_1) && Map.has_key?(points, other_name_2)
        end
      end)

    IO.inspect(can_do, label: "can do")
    IO.inspect(can_not_do, label: "can not do")

    points =
      Enum.reduce(can_do, points, fn line, points ->
        case line do
          {:absolute, name, {x, y}} ->
            Map.put(points, name, {x, y})

          {:relative, name, other_name, {x, y}} ->
            {other_x, other_y} = Map.get(points, other_name)
            Map.put(points, name, {x + other_x, y + other_y})

          {:midpoint, name, {other_name_1, other_name_2}} ->
            {other_1_x, other_1_y} = Map.get(points, other_name_1)
            {other_2_x, other_2_y} = Map.get(points, other_name_2)

            Map.put(
              points,
              name,
              {Integer.floor_div(other_1_x + other_2_x, 2),
               Integer.floor_div(other_1_y + other_2_y, 2)}
            )
        end
      end)
      |> IO.inspect(label: "updated points")

    case {can_do, can_not_do} do
      {[], _} ->
        # aborting because we can't make progress
        points

      {_, []} ->
        # aborting because we're just done
        points

      {_, remainder} ->
        process_lines(remainder, points)
    end
  end

  def do_it(path) do
    contents =
      File.stream!(path)
      |> Enum.map(fn line -> parse_line(line) end)
      |> IO.inspect()

    points = process_lines(contents, %{})
    Map.get(points, "SHOVEL")
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_7a_sample") == {10185, 13797}
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_7a") == {17946, 15472}
  end
end

ExUnit.run()
