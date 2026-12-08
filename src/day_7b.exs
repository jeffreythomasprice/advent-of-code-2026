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
            Map.has_key?(points, name) || Map.has_key?(points, other_name)

          {:midpoint, name, {other_name_1, other_name_2}} ->
            if Map.has_key?(points, name) do
              1
            else
              0
            end +
              if Map.has_key?(points, other_name_1) do
                1
              else
                0
              end +
              if Map.has_key?(points, other_name_2) do
                1
              else
                0
              end >= 2
        end
      end)

    # IO.inspect(can_do, label: "can do")
    # IO.inspect(can_not_do, label: "can not do")
    IO.inspect("can do size: #{Enum.count(can_do)}, can not do size: #{Enum.count(can_not_do)}")

    points =
      Enum.reduce(can_do, points, fn line, points ->
        case line do
          {:absolute, name, {x, y}} ->
            Map.put(points, name, {x, y})

          {:relative, name, other_name, {x, y}} ->
            if Map.has_key?(points, name) do
              {name_x, name_y} = Map.get(points, name)
              Map.put(points, other_name, {name_x - x, name_y - y})
            else
              {other_x, other_y} = Map.get(points, other_name)
              Map.put(points, name, {other_x + x, other_y + y})
            end

          {:midpoint, name, {other_name_1, other_name_2}} ->
            cond do
              Map.has_key?(points, other_name_1) && Map.has_key?(points, other_name_2) ->
                {other_1_x, other_1_y} = Map.get(points, other_name_1)
                {other_2_x, other_2_y} = Map.get(points, other_name_2)

                Map.put(
                  points,
                  name,
                  {Integer.floor_div(other_1_x + other_2_x, 2),
                   Integer.floor_div(other_1_y + other_2_y, 2)}
                )

              Map.has_key?(points, name) && Map.has_key?(points, other_name_1) ->
                {name_x, name_y} = Map.get(points, name)
                {other_1_x, other_1_y} = Map.get(points, other_name_1)

                Map.put(
                  points,
                  other_name_2,
                  {name_x + (name_x - other_1_x), name_y + (name_y - other_1_y)}
                )

              Map.has_key?(points, name) && Map.has_key?(points, other_name_2) ->
                {name_x, name_y} = Map.get(points, name)
                {other_2_x, other_2_y} = Map.get(points, other_name_2)

                Map.put(
                  points,
                  other_name_1,
                  {name_x + (name_x - other_2_x), name_y + (name_y - other_2_y)}
                )
            end
        end
      end)

    # |> IO.inspect(label: "updated points")

    # sort the stuff we couldn't process into distinct sets: relative and midpoint rules
    can_not_do_relatives =
      can_not_do
      |> Enum.filter(fn line ->
        case line do
          {:relative, _, _, _} -> true
          _ -> false
        end
      end)

    can_not_do_midpoints =
      can_not_do
      |> Enum.filter(fn line ->
        case line do
          {:midpoint, _, _} -> true
          _ -> false
        end
      end)

    # find me all the connected groups of relative rules
    # since a chain of connected relative rules means we can compute the delta between any two points in that group
    groups_of_relative_rules =
      can_not_do_relatives
      |> Enum.reduce([], fn line, results ->
        {_, relative_name, relative_other_name, _} = line

        existing =
          Enum.find(results, fn {points, _} ->
            MapSet.member?(points, relative_name) ||
              MapSet.member?(points, relative_other_name)
          end)

        if existing do
          {points, lines} = existing

          [
            {
              points |> MapSet.put(relative_name) |> MapSet.put(relative_other_name),
              [line | lines]
            }
            | Enum.filter(results, fn result -> result != existing end)
          ]
        else
          [
            {
              MapSet.new([relative_name, relative_other_name]),
              [line]
            }
            | results
          ]
        end
      end)

    # |> Enum.map(fn {points, lines} = result ->
    #   IO.inspect({points, lines}, label: "group of relative rules")
    #   result
    # end)

    # now go through the midpoint rules and see if there is 1 known point and 2 unknowns that are both in the same relative group
    can_not_do_midpoints
    |> Enum.filter(fn line ->
      {_, midpoint_name, {midpoint_other_name_1, midpoint_other_name_2}} = line

      {midpoint_known_points, midpoint_unknown_points} =
        [midpoint_name, midpoint_other_name_1, midpoint_other_name_2]
        |> Enum.split_with(fn name -> Map.has_key?(points, name) end)

      # it's a 1-2 split
      if Enum.count(midpoint_known_points) == 1 && Enum.count(midpoint_unknown_points) == 2 do
        # the 2 unknown points are in the same group of relative rules
        matching_group =
          groups_of_relative_rules
          |> Enum.find(fn {points, _} ->
            Enum.all?(midpoint_unknown_points, fn name ->
              MapSet.member?(points, name)
            end)
          end)

        if matching_group do
          IO.inspect(line, label: "midpoint rule")

          midpoint_known_points
          |> Enum.map(fn name -> {name, Map.get(points, name)} end)
          |> IO.inspect(label: "midpoint rule known points")

          IO.inspect(matching_group, label: "matching group")
        end
      end
    end)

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
    Map.get(points, "X")
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_7a") == {0, 0}
  end
end

ExUnit.run()
