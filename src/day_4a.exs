ExUnit.start(autorun: false)

defmodule Puzzle do
  def extend_solution_to_length(solution, desired_length) do
    cond do
      String.length(solution) == desired_length -> solution
      String.length(solution) > desired_length -> String.slice(solution, 0, desired_length)
      true -> extend_solution_to_length(solution <> solution, desired_length)
    end
  end

  # line is the whole line, including the ?
  # solution is the proposed substring, with no ?
  # returns true if we can repeat this solution and fill up line with valid values
  def check_solution(line, solution) do
    solution = extend_solution_to_length(solution, String.length(line))

    Enum.zip(String.to_charlist(line), String.to_charlist(solution))
    |> Enum.all?(fn {l, s} ->
      l == ?? || l == s
    end)
  end

  # replace all the ? in the possible_solution with the values in possible_chars
  def iterate_possible_solutions(possible_solution, possible_chars) do
    possible_solution = possible_solution |> String.to_charlist()

    case possible_solution |> Enum.find_index(fn x -> x == ?? end) do
      # no ? left, just return this one answer
      nil ->
        [List.to_string(possible_solution)]

      index ->
        possible_chars
        # replace the ? at the first index with each possible other char
        |> Enum.map(fn possible_char ->
          List.replace_at(possible_solution, index, possible_char)
        end)
        # then recurse and replace all the rest of the ?
        |> Enum.flat_map(fn possible_solution ->
          iterate_possible_solutions(List.to_string(possible_solution), possible_chars)
        end)
    end
  end

  # check all possible solutions formed by taking a substring of the start of the line of length possible_solution_length
  # if no solution matches, increase possible_solution_length and recurse
  def check_all_possible_solutions(line, possible_chars, possible_solution_length) do
    cond do
      # early exit, just a base case in case we exceed the length of the line, should be impossible
      possible_solution_length > String.length(line) ->
        String.length(line)

      # also early exit, if there are no possible chars it means the entire puzzle is just ? so we know the answer already
      MapSet.size(possible_chars) == 0 ->
        1

      true ->
        possible_solution = String.slice(line, 0, possible_solution_length)

        works? =
          iterate_possible_solutions(possible_solution, possible_chars)
          |> Enum.any?(fn possible_solution -> check_solution(line, possible_solution) end)

        if works? do
          possible_solution_length
        else
          check_all_possible_solutions(line, possible_chars, possible_solution_length + 1)
        end
    end
  end

  def do_line(line) do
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
      |> Stream.map(&do_line/1)
      |> Enum.sum()
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_4a_sample") == 16
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_4a") == 7823
  end
end

ExUnit.run()
