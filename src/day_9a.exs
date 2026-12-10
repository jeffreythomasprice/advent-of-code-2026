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
      data: lines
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
        data |> Enum.at(y) |> Enum.at(x)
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
          data: data |> List.replace_at(y, data |> Enum.at(y) |> List.replace_at(x, value))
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

  defp update_all_unknowns(%Grid{} = grid) do
    updated_grid =
      0..(Grid.height(grid) - 1)
      |> Enum.reduce(grid, fn y, grid ->
        0..(Grid.width(grid) - 1)
        |> Enum.reduce(grid, fn x, grid ->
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

    IO.puts("completed grid")
    grid = update_all_unknowns(grid) |> print_grid()

    count_times(grid)
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample 1" do
    assert Puzzle.do_it("puzzle_inputs/day_9a_sample1") == 290_521
  end

  test "sample 2" do
    assert Puzzle.do_it("puzzle_inputs/day_9a_sample2") == 50104
  end

  test "sample 3" do
    assert Puzzle.do_it("puzzle_inputs/day_9a_sample3") == 1_853_455
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_9a") == 7_983_854_902
  end
end

ExUnit.run()
