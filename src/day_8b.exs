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

  # tries to find out whether there is the known pattern of a given length, with the most recent check_length chars at the end of the string
  # being one copy of that pattern
  defp detect_duplicates_sequence(s, check_length) do
    slice = String.slice(s, String.length(s) - check_length, check_length)
    indices_of_slice = :binary.matches(s, slice) |> Enum.map(fn {x, _} -> x end)

    last_indices = indices_of_slice |> Enum.reverse() |> Enum.take(4) |> Enum.reverse()

    offsets =
      Enum.zip(last_indices, last_indices |> Enum.reverse() |> Enum.take(3) |> Enum.reverse())
      |> Enum.map(fn {a, b} -> b - a end)

    if Enum.count(offsets) == 3 do
      [a, b, c] = offsets

      if b == a + 1 && c == b + 1 do
        first_increment = a
        [first_index | remainder] = last_indices
        {first_index, first_increment, slice}
      else
        nil
      end
    else
      nil
    end
  end

  # index + increment + (increment + 1) + (increment + 2) ...
  # extend that until it's bigger than desired_length and return the last few indices
  defp extend_pattern_to(index, increment, slice, desired_index, desired_length) do
    eval_at_index = fn k -> k * increment + Integer.floor_div(k * (k - 1), 2) + index end

    double_until_too_big = fn k, self ->
      if eval_at_index.(k) > desired_index do
        k
      else
        self.(k * 2, self)
      end
    end

    binary_search = fn k1, k2, self ->
      value1 = eval_at_index.(k1)
      value2 = eval_at_index.(k2)
      k_midpoint = Integer.floor_div(k1 + k2, 2)
      value_midpoint = eval_at_index.(k_midpoint)

      cond do
        value1 < desired_index && value_midpoint >= desired_index ->
          if k1 + 1 < k_midpoint do
            self.(k1, k_midpoint, self)
          else
            {value1, value_midpoint}
          end

        value_midpoint < desired_index && value2 >= desired_index ->
          if k_midpoint + 1 < k2 do
            self.(k_midpoint, k2, self)
          else
            {value_midpoint, value2}
          end
      end
    end

    IO.inspect(index, label: "index")
    IO.inspect(increment, label: "increment")

    case binary_search.(1, double_until_too_big.(1, double_until_too_big), binary_search) do
      {index1, index2} ->
        [index1, index2]

      nil ->
        []
    end
    |> Enum.map(fn index ->
      if index + String.length(slice) >= desired_index && index < desired_index + desired_length do
        IO.inspect(index, label: "this index is part of the answer")
      end
    end)
  end

  defp extend_string(s, index, copy_length, desired_index, desired_length) do
    result = s <> (String.slice(s, index, copy_length) |> String.reverse())
    # IO.inspect(s, label: "s")
    # IO.inspect(index, label: "index")
    # IO.inspect(copy_length, label: "copy_length")
    # IO.inspect(desired_index, label: "desired_index")
    # IO.inspect(desired_length, label: "desired_length")
    # IO.inspect(result, label: "result")

    case detect_duplicates_sequence(result, desired_length) do
      {index, increment, slice} ->
        # IO.inspect(slice, label: "found duplicate for this slice")
        # IO.inspect({index, increment}, label: "index and increment")

        extend_pattern_to(index, increment, slice, desired_index, desired_length)

      _ ->
        nil
    end

    if String.length(result) >= desired_index + desired_length do
      result
    else
      extend_string(result, index + 1, copy_length + 1, desired_index, desired_length)
    end
  end

  def do_it(path) do
    lines =
      File.stream!(path)
      |> Enum.map(fn line -> parse_line(line) end)
      |> IO.inspect()

    [{:seed, seed}, {:start, start}, {:length, length}] = lines

    full_string =
      extend_string(seed, 0, 1, start + 100_000_000_000_000, length)
      |> IO.inspect(label: "full_string")

    String.slice(full_string, start - 1, length)
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_8a_sample") == "edebcaac"
  end

  # test "puzzle" do
  #   assert Puzzle.do_it("puzzle_inputs/day_8a") == ""
  # end
end

ExUnit.run()
