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
         unvisited \\ nil
       ) do
    distances =
      if distances == nil do
        reachable_points
        |> Enum.reduce(%{}, fn point, distances ->
          Map.put(distances, point, :infinity)
        end)
        |> Map.put(start, 0)
      else
        distances
      end

    unvisited =
      if unvisited == nil do
        MapSet.new(reachable_points)
      else
        unvisited
      end

    {next_point, next_distance} =
      distances
      |> Enum.filter(fn {point, _} ->
        MapSet.member?(unvisited, point)
      end)
      |> Enum.min_by(fn {_, distance} ->
        distance
      end)
      |> IO.inspect(label: "next")

    {x, y} = next_point

    {distances, predecessor} =
      [{x - 1, y}, {x + 1, y}, {x, y - 1}, {x, y + 1}]
      |> Enum.reduce({distances, predecessor}, fn neighbor_point, {distances, predecessor} ->
        if MapSet.member?(reachable_points, neighbor_point) do
          proposed_distance = next_distance + 1

          if proposed_distance < Map.get(distances, neighbor_point) do
            {
              Map.put(distances, neighbor_point, proposed_distance),
              Map.put(predecessor, neighbor_point, next_point)
            }
          else
            {distances, predecessor}
          end
        else
          {distances, predecessor}
        end
      end)

    unvisited = unvisited |> MapSet.delete(next_point)

    if MapSet.size(unvisited) > 0 do
      shortest_path_between_points(
        reachable_points,
        start,
        goal,
        distances,
        predecessor,
        unvisited
      )
    else
      IO.inspect(distances, label: "distances")
      IO.inspect(predecessor, label: "predecessor")

      walk_path = fn p, this ->
        if p == start do
          [p]
        else
          [p | this.(Map.get(predecessor, p), this)]
        end
      end

      path = walk_path.(goal, walk_path) |> IO.inspect(label: "path")
      # subtract 1 because we don't count the start node as an instruction we need to give
      IO.inspect(Enum.count(path) - 1, label: "path size")
    end
  end

  defp count_min_instructions_to_solve_grid(grid) do
    IO.puts("")
    print_grid(grid)

    robot_locations =
      Map.filter(grid.data, fn {_, value} -> value == :robot end)
      |> Enum.map(fn {key, _} -> key end)
      |> IO.inspect(label: "robots")

    robot_locations
    |> Enum.map(fn robot ->
      IO.puts("")
      IO.inspect(robot, label: "robot location")
      reachable_locations = flood_fill(grid, robot)
      # |> IO.inspect(label: "reachable locations")

      locations_by_value =
        reachable_locations
        |> Enum.map(fn p -> {p, Grid.get_at(grid, p)} end)
        |> Enum.reduce(%{}, fn {location, value}, map ->
          {_, map} =
            Map.get_and_update(map, value, fn current_value ->
              {current_value,
               if current_value == nil do
                 MapSet.new([location])
               else
                 MapSet.put(current_value, location)
               end}
            end)

          map
        end)

      # |> IO.inspect(label: "locations organized by value")

      num_robots = Map.get(locations_by_value, :robot) |> MapSet.size()

      if num_robots != 1 do
        raise "num robots was supposed to be 1, got #{num_robots}"
      end

      num_shelters = Map.get(locations_by_value, :shelter) |> MapSet.size()

      if num_shelters != 1 do
        raise "num shelters was supposed to be 1, got #{num_shelters}"
      end

      [shelter] = MapSet.to_list(Map.get(locations_by_value, :shelter))
      IO.inspect(shelter, label: "shelter location")

      shortest_path_between_points(reachable_locations, robot, shelter)
    end)
    |> Enum.sum()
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

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_10a_sample") == 48384
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_10a") == 37_430_231_040
  end
end

ExUnit.run()
