ExUnit.start(autorun: false)

defmodule Puzzle do
  # this is to merge two possible solutions
  # it returns either a string of the longer of the two lengths, or nil
  # for each pair of characters in each input:
  # if both are the same value, keep that value
  # if exactly one is a ?, keep the other one
  # otherwise they must different and be some real value, return nil
  defp intersect_possible_solution_pair(a, b) do
    case {a, b} do
      {nil, nil} ->
        nil

      {nil, _} ->
        nil

      {_, nil} ->
        nil

      {a, b} ->
        results =
          Enum.zip(String.to_charlist(a), String.to_charlist(b))
          |> Enum.map(fn {a, b} ->
            cond do
              a == b -> a
              a == ?? -> b
              b == ?? -> a
              true -> nil
            end
          end)

        if Enum.any?(results, fn x -> x == nil end) do
          nil
        else
          results = List.to_string(results)

          cond do
            String.length(results) < String.length(a) ->
              diff = String.length(a) - String.length(results)
              results <> String.slice(a, String.length(a) - diff, diff)

            String.length(results) < String.length(b) ->
              diff = String.length(b) - String.length(results)
              results <> String.slice(b, String.length(b) - diff, diff)

            true ->
              results
          end
        end
    end
  end

  # check all possible solutions formed by taking a substring of the start of the line of length possible_solution_length
  # if no solution matches, increase possible_solution_length and recurse
  defp check_all_possible_solutions(line, possible_chars, possible_solution_length) do
    cond do
      # early exit, just a base case in case we exceed the length of the line, should be impossible
      possible_solution_length > String.length(line) ->
        String.length(line)

      # also early exit, if there are no possible chars it means the entire puzzle is just ? so we know the answer already
      MapSet.size(possible_chars) == 0 ->
        1

      true ->
        IO.inspect("possible_solution_length = #{possible_solution_length}")

        # before we iterate, first take all possible chunks of the line of possible_solution_length
        # with the last chunk being whatever length of remainder
        chunks_intersection =
          Enum.chunk_every(line |> String.to_charlist(), possible_solution_length)
          |> Enum.map(fn chunk -> List.to_string(chunk) end)
          |> Enum.reduce(fn chunk, result -> intersect_possible_solution_pair(result, chunk) end)

        # if we couldn't make that work, our result will be nil, meaning the ? didn't line up, so we have to move on
        # if we have a valid chunks_intersection that's our new possible_solution
        if chunks_intersection == nil do
          check_all_possible_solutions(line, possible_chars, possible_solution_length + 1)
        else
          possible_solution_length
        end
    end
  end

  defp do_line(line) do
    IO.inspect("solving for line: #{line}")

    # find the set of unique colors
    possible_chars =
      line
      |> String.to_charlist()
      |> Enum.filter(fn c -> c != ?? end)
      |> MapSet.new()

    check_all_possible_solutions(line, possible_chars, MapSet.size(possible_chars))
  end

  def do_it(path) do
    contents =
      File.stream!(path)
      |> Stream.map(&String.trim/1)
      |> Enum.reduce("", fn a, b -> b <> a end)

    do_line(contents)
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_4b_sample") == 16
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_4a") == 1803
  end
end

ExUnit.run()
