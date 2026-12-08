ExUnit.start(autorun: false)

defmodule Puzzle do
  defp parse_line(line) do
    line = String.trim(line)

    cond do
      result = Regex.run(~r/^Seed: (.+)$/, line) ->
        [_, seed] = result
        {:seed, seed}

      result = Regex.run(~r/^Password start: ([0-9]+)$/, line) ->
        [_, start] = result
        start = String.to_integer(start, 10)
        {:start, start}

      result = Regex.run(~r/^Password length: ([0-9]+)$/, line) ->
        [_, length] = result
        length = String.to_integer(length, 10)
        {:length, length}

      true ->
        IO.inspect("unmatched line: #{line}")
    end
  end

  defp extend_string(s, index, copy_length, desired_length) do
    result = s <> (String.slice(s, index, copy_length) |> String.reverse())
    IO.inspect(s, label: "s")
    IO.inspect(index, label: "index")
    IO.inspect(copy_length, label: "copy_length")
    IO.inspect(desired_length, label: "desired_length")
    IO.inspect(result, label: "result")

    if String.length(result) >= desired_length do
      result
    else
      extend_string(result, index + 1, copy_length + 1, desired_length)
    end
  end

  def do_it(path) do
    lines =
      File.stream!(path)
      |> Enum.map(fn line -> parse_line(line) end)
      |> IO.inspect()

    [{:seed, seed}, {:start, start}, {:length, length}] = lines

    full_string = extend_string(seed, 0, 1, start + length) |> IO.inspect(label: "full_string")

    String.slice(full_string, start - 1, length)
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_8a_sample") == "dceacbed"
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_8a") == "ngtrwmtgjwmkktrw"
  end
end

ExUnit.run()
