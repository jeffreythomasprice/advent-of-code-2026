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
        ?# -> :obstruction
        ?. -> :unknown
        ?| -> :vertical
        ?- -> :horizontal
        ?F -> :right_down
        ?7 -> :left_down
        ?L -> :right_up
        ?J -> :left_up
      end
    end)
  end

  defp print_grid(grid) do
    0..(Grid.height(grid) - 1)
    |> Enum.each(fn y ->
      0..(Grid.width(grid) - 1)
      |> Enum.map(fn x ->
        case Grid.get_at(grid, {x, y}) do
          :obstruction -> ?#
          :unknown -> ?.
          :vertical -> ?|
          :horizontal -> ?-
          :right_down -> ?F
          :left_down -> ?7
          :right_up -> ?L
          :left_up -> ?J
          s -> raise "unhandled symbol: #{s}"
        end
      end)
      |> List.to_string()
      |> IO.puts()
    end)

    grid
  end

  defp classify_at(grid, {x, y}) do
    this = Grid.get_at(grid, {x, y})
    left = Grid.get_at(grid, {x - 1, y})
    right = Grid.get_at(grid, {x + 1, y})
    up = Grid.get_at(grid, {x, y - 1})
    down = Grid.get_at(grid, {x, y + 1})

    left_classification =
      case left do
        :horizontal -> :trace
        :right_down -> :trace
        :right_up -> :trace
        :vertical -> :not_trace
        :left_down -> :not_trace
        :left_up -> :not_trace
        :out_of_bounds -> :not_trace
        :obstruction -> :not_trace
        :unknown -> :unknown
      end

    right_classification =
      case right do
        :horizontal -> :trace
        :left_down -> :trace
        :left_up -> :trace
        :vertical -> :not_trace
        :right_down -> :not_trace
        :right_up -> :not_trace
        :out_of_bounds -> :not_trace
        :obstruction -> :not_trace
        :unknown -> :unknown
      end

    up_classification =
      case up do
        :vertical -> :trace
        :right_down -> :trace
        :left_down -> :trace
        :horizontal -> :not_trace
        :right_up -> :not_trace
        :left_up -> :not_trace
        :out_of_bounds -> :not_trace
        :obstruction -> :not_trace
        :unknown -> :unknown
      end

    down_classification =
      case down do
        :vertical -> :trace
        :right_up -> :trace
        :left_up -> :trace
        :horizontal -> :not_trace
        :right_down -> :not_trace
        :left_down -> :not_trace
        :out_of_bounds -> :not_trace
        :obstruction -> :not_trace
        :unknown -> :unknown
      end

    {this, left, right, up, down, left_classification, right_classification, up_classification,
     down_classification}
  end

  defp update_all_unknowns(%Grid{} = grid) do
    updated_grid =
      0..(Grid.height(grid) - 1)
      |> Enum.reduce(grid, fn y, grid ->
        0..(Grid.width(grid) - 1)
        |> Enum.reduce(grid, fn x, grid ->
          {this, _, _, _, _, left_classification, right_classification, up_classification,
           down_classification} = classify_at(grid, {x, y})

          new_value =
            case {this, left_classification, right_classification, up_classification,
                  down_classification} do
              #
              {:unknown, :not_trace, :trace, :not_trace, :trace} -> :right_down
              {:unknown, :not_trace, :unknown, :not_trace, :trace} -> :right_down
              {:unknown, :not_trace, :trace, :not_trace, :unknown} -> :right_down
              {:unknown, :not_trace, :unknown, :not_trace, :unknown} -> :right_down
              {:unknown, :unknown, :trace, :not_trace, :trace} -> :right_down
              {:unknown, :not_trace, :trace, :unknown, :trace} -> :right_down
              {:unknown, :unknown, :trace, :unknown, :trace} -> :right_down
              #
              {:unknown, :not_trace, :trace, :trace, :not_trace} -> :right_up
              {:unknown, :not_trace, :unknown, :trace, :not_trace} -> :right_up
              {:unknown, :not_trace, :trace, :unknown, :not_trace} -> :right_up
              {:unknown, :not_trace, :unknown, :unknown, :not_trace} -> :right_up
              {:unknown, :unknown, :trace, :trace, :not_trace} -> :right_up
              {:unknown, :not_trace, :trace, :trace, :unknown} -> :right_up
              {:unknown, :unknown, :trace, :trace, :unknown} -> :right_up
              #
              {:unknown, :trace, :not_trace, :not_trace, :trace} -> :left_down
              {:unknown, :unknown, :not_trace, :not_trace, :trace} -> :left_down
              {:unknown, :trace, :not_trace, :not_trace, :unknown} -> :left_down
              {:unknown, :unknown, :not_trace, :not_trace, :unknown} -> :left_down
              {:unknown, :trace, :unknown, :not_trace, :trace} -> :left_down
              {:unknown, :trace, :not_trace, :unknown, :trace} -> :left_down
              {:unknown, :trace, :unknown, :unknown, :trace} -> :left_down
              #
              {:unknown, :trace, :not_trace, :trace, :not_trace} -> :left_up
              {:unknown, :unknown, :not_trace, :trace, :not_trace} -> :left_up
              {:unknown, :trace, :not_trace, :unknown, :not_trace} -> :left_up
              {:unknown, :unknown, :not_trace, :unknown, :not_trace} -> :left_up
              {:unknown, :trace, :unknown, :trace, :not_trace} -> :left_up
              {:unknown, :trace, :not_trace, :trace, :unknown} -> :left_up
              {:unknown, :trace, :unknown, :trace, :unknown} -> :left_up
              #
              {:unknown, :trace, :trace, :not_trace, :not_trace} -> :horizontal
              {:unknown, :unknown, :trace, :not_trace, :not_trace} -> :horizontal
              {:unknown, :trace, :unknown, :not_trace, :not_trace} -> :horizontal
              {:unknown, :unknown, :unknown, :not_trace, :not_trace} -> :horizontal
              {:unknown, :trace, :trace, :not_trace, :unknown} -> :horizontal
              {:unknown, :trace, :trace, :unknown, :not_trace} -> :horizontal
              {:unknown, :trace, :trace, :unknown, :unknown} -> :horizontal
              #
              {:unknown, :not_trace, :not_trace, :trace, :trace} -> :vertical
              {:unknown, :not_trace, :not_trace, :unknown, :trace} -> :vertical
              {:unknown, :not_trace, :not_trace, :trace, :unknown} -> :vertical
              {:unknown, :not_trace, :not_trace, :unknown, :unknown} -> :vertical
              {:unknown, :unknown, :not_trace, :trace, :trace} -> :vertical
              {:unknown, :not_trace, :unknown, :trace, :trace} -> :vertical
              {:unknown, :unknown, :unknown, :trace, :trace} -> :vertical
              #
              _ -> this
            end

          # if this != new_value || (x == 1 && y == 0) do
          #   IO.puts("(#{x}, #{y}), this=#{this}, new_value=#{new_value}")

          #   IO.puts(
          #     "(left, right, up, down) = (#{left_classification}, #{right_classification}, #{up_classification}, #{down_classification})"
          #   )
          # end

          Grid.put_at(
            grid,
            {x, y},
            new_value
          )
        end)
      end)

    if grid == updated_grid do
      updated_grid
    else
      # IO.inspect("completed another round and made progress")
      # updated_grid |> print_grid()
      update_all_unknowns(updated_grid)
    end
  end

  defp flood_fill(grid, visited_points, {x, y}) do
    if MapSet.member?(visited_points, {x, y}) do
      visited_points
    else
      {_, _, _, _, _, left_classification, right_classification, up_classification,
       down_classification} = classify_at(grid, {x, y})

      visited_points = MapSet.put(visited_points, {x, y})

      visited_points =
        if left_classification == :trace do
          flood_fill(grid, visited_points, {x - 1, y})
        else
          visited_points
        end

      visited_points =
        if right_classification == :trace do
          flood_fill(grid, visited_points, {x + 1, y})
        else
          visited_points
        end

      visited_points =
        if up_classification == :trace do
          flood_fill(grid, visited_points, {x, y - 1})
        else
          visited_points
        end

      visited_points =
        if down_classification == :trace do
          flood_fill(grid, visited_points, {x, y + 1})
        else
          visited_points
        end

      visited_points
    end
  end

  defp is_solution(grid) do
    if grid do
      visited_points = flood_fill(grid, MapSet.new(), {0, 0})

      num_obstructions =
        0..(Grid.width(grid) - 1)
        |> Enum.sum_by(fn x ->
          0..(Grid.height(grid) - 1)
          |> Enum.sum_by(fn y ->
            if Grid.get_at(grid, {x, y}) == :obstruction do
              1
            else
              0
            end
          end)
        end)

      # IO.puts("checking solution for grid:")
      # print_grid(grid)

      # IO.puts(
      #   "size(visited_points) = #{MapSet.size(visited_points)}, size = (#{Grid.width(grid)} x #{Grid.height(grid)}), num_obstructions = #{num_obstructions}"
      # )

      MapSet.size(visited_points) == Grid.width(grid) * Grid.height(grid) - num_obstructions
    else
      false
    end
  end

  defp find_possible_moves(grid, {x, y}) do
    {_, _, _, _, _, left_classification, right_classification, up_classification,
     down_classification} =
      classify_at(grid, {x, y})

    # |> IO.inspect(label: "what's around that first unknown point")

    # possible pieces we could put here are:
    # right_down
    # right_up
    # left_down
    # left_up
    # vertical
    # horizontal

    possible_moves = []

    possible_moves =
      if right_classification != :not_trace && down_classification != :not_trace &&
           left_classification != :trace && up_classification != :trace do
        [:right_down | possible_moves]
      else
        possible_moves
      end

    possible_moves =
      if right_classification != :not_trace && up_classification != :not_trace &&
           left_classification != :trace && down_classification != :trace do
        [:right_up | possible_moves]
      else
        possible_moves
      end

    possible_moves =
      if left_classification != :not_trace && down_classification != :not_trace &&
           right_classification != :trace && up_classification != :trace do
        [:left_down | possible_moves]
      else
        possible_moves
      end

    possible_moves =
      if left_classification != :not_trace && up_classification != :not_trace &&
           right_classification != :trace && down_classification != :trace do
        [:left_up | possible_moves]
      else
        possible_moves
      end

    possible_moves =
      if up_classification != :not_trace && down_classification != :not_trace &&
           left_classification != :trace && right_classification != :trace do
        [:vertical | possible_moves]
      else
        possible_moves
      end

    possible_moves =
      if left_classification != :not_trace && right_classification != :not_trace &&
           up_classification != :trace && down_classification != :trace do
        [:horizontal | possible_moves]
      else
        possible_moves
      end
  end

  defp search_through_remaining_unknowns(grid) do
    if is_solution(grid) do
      grid
    else
      # find all possible places where we have an unknown, and the possible moves we could make there
      possible_unknown_positions_and_possible_moves =
        0..(Grid.width(grid) - 1)
        |> Enum.flat_map(fn x ->
          0..(Grid.height(grid) - 1)
          |> Enum.map(fn y ->
            if Grid.get_at(grid, {x, y}) == :unknown do
              {{x, y}, find_possible_moves(grid, {x, y})}
            else
              nil
            end
          end)
          |> Enum.filter(fn value -> value end)
        end)
        # sort in ascending order by number of possible moves
        |> Enum.sort_by(fn {_, possible_moves} -> Enum.count(possible_moves) end)

      # early exit, if the list is empty, or if the first item has 0 possible moves it means we can't solve from here
      if Enum.count(possible_unknown_positions_and_possible_moves) == 0 do
        nil
      else
        [{{x, y}, possible_moves}] = Enum.take(possible_unknown_positions_and_possible_moves, 1)

        if Enum.count(possible_moves) == 0 do
          nil
        else
          # now we have a point to place something and a list of possible things we could place there
          # and we know that this list of possible moves is equal to the shortest possible list, so we have the fewest guesses to make
          possible_moves = find_possible_moves(grid, {x, y})

          case possible_moves do
            # no possible pieces we can place here, this is a dead end
            [] ->
              nil

            # we have some things we could try
            possible_moves ->
              # try each possible move here, and try to recursively solve that grid
              possible_moves
              |> Enum.find_value(fn move ->
                # fist place this item, and then solve using the part A method
                grid =
                  grid
                  # place this item
                  |> Grid.put_at({x, y}, move)
                  # now solve using the part A method to get closer to a solution
                  |> update_all_unknowns()

                # IO.puts("placed #{move} at (#{x}, #{y}), resulting grid:")
                # print_grid(grid)

                # recurse, solving using the part B method
                grid = grid |> search_through_remaining_unknowns()

                # if this is non-nil and forms a complete loop we have a valid solution
                if is_solution(grid) do
                  grid
                else
                  nil
                end
              end)
          end
        end
      end
    end
  end

  defp count_times(grid) do
    0..(Grid.height(grid) - 1)
    |> Enum.flat_map(fn y ->
      0..(Grid.width(grid) - 1)
      |> Enum.map(fn x ->
        this = Grid.get_at(grid, {x, y})

        score =
          case this do
            :vertical -> 2
            :horizontal -> 3
            :right_down -> 5
            :left_down -> 7
            :right_up -> 11
            :left_up -> 13
            _ -> 0
          end

        (x * 1000 + y + 1) * score
      end)
    end)
    |> Enum.sum()
  end

  def do_it(path) do
    lines =
      File.stream!(path)
      |> Enum.map(fn line -> parse_line(line) end)
      |> IO.inspect()

    lines |> Enum.filter(fn line -> Enum.count(line) > 0 end)

    grid = Grid.new(lines) |> print_grid()

    grid = update_all_unknowns(grid)
    IO.puts("result of part A search")
    print_grid(grid)

    IO.puts("done with first search, doing the part B search")

    grid = search_through_remaining_unknowns(grid)
    IO.puts("result of part B search")
    print_grid(grid)

    count_times(grid)
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  # test "sample 1" do
  #   assert Puzzle.do_it("puzzle_inputs/day_9a_sample1") == 662_985
  # end

  # test "sample 3" do
  #   assert Puzzle.do_it("puzzle_inputs/day_9a_sample3") == 2_663_193
  # end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_9a") == :dunno
  end
end

ExUnit.run()
