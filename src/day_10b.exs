ExUnit.start(autorun: false)

defmodule Grid do
  defstruct [:width, :height, :data]

  def new(lines) do
    height = Enum.count(lines)

    width =
      case MapSet.new(Enum.map(lines, fn line -> Enum.count(line) end)) |> MapSet.to_list() do
        [width] -> width
        _ -> raise "grid does not have an even width per row"
      end

    IO.inspect(lines, label: "lines", limit: :infinity)
    IO.inspect(width, label: "width")
    IO.inspect(height, label: "height")

    %Grid{
      width: width,
      height: height,
      data:
        Enum.with_index(lines)
        |> Enum.reduce(%{}, fn {row, y}, map ->
          Enum.with_index(row)
          |> Enum.reduce(map, fn {value, x}, map ->
            Map.put(map, {x, y}, value)
          end)
        end)
    }
  end

  def width(%Grid{width: width}) do
    width
  end

  def height(%Grid{height: height}) do
    height
  end

  def get_at(%Grid{width: width, height: height, data: data}, {x, y}) do
    cond do
      x < 0 || x >= width || y < 0 || y >= height ->
        :out_of_bounds

      true ->
        Map.get(data, {x, y})
    end
  end

  def put_at(%Grid{width: width, height: height, data: data} = grid, {x, y}, value) do
    cond do
      x < 0 || x >= width || y < 0 || y >= height ->
        grid

      true ->
        %Grid{
          width: width,
          height: height,
          data: Map.put(data, {x, y}, value)
        }
    end
  end
end

defmodule PriorityQueue do
  defstruct [:queue, :map_value_to_score]

  def new() do
    %PriorityQueue{
      queue: :gb_sets.new(),
      map_value_to_score: Map.new()
    }
  end

  def size(%PriorityQueue{queue: queue}) do
    :gb_sets.size(queue)
  end

  def put(
        %PriorityQueue{queue: queue, map_value_to_score: map_value_to_score} = existing,
        {score, value}
      ) do
    existing_score = Map.get(map_value_to_score, value)

    if existing_score == nil do
      %PriorityQueue{
        queue: :gb_sets.add({score, value}, queue),
        map_value_to_score: map_value_to_score |> Map.put(value, score)
      }
    else
      if existing_score < score do
        existing
      else
        %PriorityQueue{
          queue: :gb_sets.add({score, value}, :gb_sets.delete({existing_score, value}, queue)),
          map_value_to_score: map_value_to_score |> Map.put(value, score)
        }
      end
    end
  end

  def take_smallest(%PriorityQueue{queue: queue, map_value_to_score: map_value_to_score}) do
    {result, queue} = :gb_sets.take_smallest(queue)
    {_, value} = result

    {
      result,
      %PriorityQueue{
        queue: queue,
        map_value_to_score: map_value_to_score |> Map.delete(value)
      }
    }
  end
end

defmodule Puzzle do
  defp parse_line(line) do
    line
    |> String.trim()
    |> String.to_charlist()
    |> Enum.map(fn c ->
      case c do
        ?. -> :path
        ?# -> :crystal
        ?@ -> :robot
        ?S -> :shelter
      end
    end)
  end

  defp split_into_blocks(lines) do
    i = Enum.find_index(lines, fn line -> Enum.count(line) == 0 end)

    if i == nil do
      [lines]
    else
      {first, rest} = Enum.split(lines, i)
      [_ | rest] = rest
      [first | split_into_blocks(rest)]
    end
  end

  defp print_grid(grid) do
    0..(Grid.height(grid) - 1)
    |> Enum.each(fn y ->
      0..(Grid.width(grid) - 1)
      |> Enum.map(fn x ->
        case Grid.get_at(grid, {x, y}) do
          :path -> ?.
          :crystal -> ?#
          :robot -> ?@
          :shelter -> ?S
          s -> raise "unhandled symbol: #{s}"
        end
      end)
      |> List.to_string()
      |> IO.puts()
    end)

    grid
  end

  defp is_path(grid, p) do
    case Grid.get_at(grid, p) do
      :path -> true
      :robot -> true
      :shelter -> true
      _ -> false
    end
  end

  defp flood_fill(grid, {x, y} = p, reachable_points \\ MapSet.new()) do
    if MapSet.member?(reachable_points, p) do
      reachable_points
    else
      [{x - 1, y}, {x + 1, y}, {x, y - 1}, {x, y + 1}]
      |> Enum.reduce(
        reachable_points |> MapSet.put(p),
        fn neighbor, reachable_points ->
          if is_path(grid, neighbor) do
            flood_fill(grid, neighbor, reachable_points)
          else
            reachable_points
          end
        end
      )
    end
  end

  defp shortest_path_between_points(
         reachable_points,
         start,
         goal,
         distances \\ nil,
         predecessor \\ Map.new(),
         to_visit \\ nil,
         visited \\ MapSet.new()
       ) do
    distances =
      if distances == nil do
        Map.new() |> Map.put(start, 0)
      else
        distances
      end

    to_visit =
      if to_visit == nil do
        PriorityQueue.new() |> PriorityQueue.put({0, start})
      else
        to_visit
      end

    # IO.puts(
    #   "TODO to_visit size = #{PriorityQueue.size(to_visit)}, visited size = #{Enum.count(visited)}, reachable size = #{Enum.count(reachable_points)}"
    # )

    {{next_distance, next_point}, to_visit} = PriorityQueue.take_smallest(to_visit)
    # |> IO.inspect(label: "next")

    visited = visited |> MapSet.put(next_point)

    {distances, predecessor, to_visit} =
      [{-1, 0}, {1, 0}, {0, -1}, {0, 1}]
      |> Enum.reduce(
        {distances, predecessor, to_visit},
        fn {offset_x, offset_y}, {distances, predecessor, to_visit} ->
          neighbor =
            next_point
            |> Enum.map(fn {x, y} = point ->
              proposed = {x + offset_x, y + offset_y}

              if MapSet.member?(reachable_points, proposed) do
                proposed
              else
                point
              end
            end)

          if MapSet.member?(visited, neighbor) do
            {distances, predecessor, to_visit}
          else
            proposed_distance = next_distance + 1

            if proposed_distance < Map.get(distances, neighbor, :infinity) do
              {
                Map.put(distances, neighbor, proposed_distance),
                Map.put(predecessor, neighbor, next_point),
                PriorityQueue.put(to_visit, {proposed_distance, neighbor})
              }
            else
              {distances, predecessor, to_visit}
            end
          end
        end
      )

    is_goal =
      Enum.all?(next_point, fn p ->
        Enum.find(goal, fn p2 -> p == p2 end)
      end)

    if is_goal do
      IO.inspect(distances, label: "distances")
      IO.inspect(predecessor, label: "predecessor")

      walk_path = fn p, this ->
        if p == nil do
          raise "p is nil"
        end

        if p == start do
          [p]
        else
          [p | this.(Map.get(predecessor, p), this)]
        end
      end

      path = walk_path.(next_point, walk_path) |> IO.inspect(label: "path")
      # subtract 1 because we don't count the start node as an instruction we need to give
      IO.inspect(Enum.count(path) - 1, label: "path size")
    else
      if PriorityQueue.size(to_visit) > 0 do
        shortest_path_between_points(
          reachable_points,
          start,
          goal,
          distances,
          predecessor,
          to_visit,
          visited
        )
      else
        raise "didn't find goal and also have no points to visit any more"
      end
    end
  end

  defp count_min_instructions_to_solve_grid(grid) do
    IO.puts("")
    print_grid(grid)

    robot_locations =
      Map.filter(grid.data, fn {_, value} -> value == :robot end)
      |> Enum.map(fn {key, _} -> key end)
      |> IO.inspect(label: "robots")

    shelter_locations =
      Map.filter(grid.data, fn {_, value} -> value == :shelter end)
      |> Enum.map(fn {key, _} -> key end)
      |> IO.inspect(label: "shelters")

    reachable_locations =
      robot_locations
      |> Enum.reduce(MapSet.new(), fn robot, reachable_locations ->
        MapSet.union(reachable_locations, flood_fill(grid, robot))
      end)

    # |> IO.inspect(label: "reachable locations")

    shortest_path_between_points(reachable_locations, robot_locations, shelter_locations)
  end

  def do_it(path) do
    lines =
      File.stream!(path)
      |> Enum.map(fn line -> parse_line(line) end)
      |> IO.inspect()

    grids =
      lines
      |> split_into_blocks()
      |> Enum.map(fn lines -> Grid.new(lines) end)

    IO.inspect(Enum.count(grids), label: "num grids")

    grids
    |> Enum.with_index()
    |> Enum.each(fn {grid, i} ->
      IO.puts("grid[#{i}]")
      print_grid(grid)
      IO.puts("")
    end)

    grids
    |> Enum.map(fn grid -> count_min_instructions_to_solve_grid(grid) end)
    |> Enum.reduce(1, fn a, b -> a * b end)
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  # test "sample" do
  #   assert Puzzle.do_it("puzzle_inputs/day_10a_sample") == 11424
  # end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_10a") == :dunno
  end
end

ExUnit.run()
