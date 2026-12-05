ExUnit.start(autorun: false)

defmodule Puzzle do
  # returns {button, remainder} or nil if no match
  defp parse_button(line) do
    number_button_re = ~r/^\[([0-9]+)\]\s*(.*)?/
    multiply_button_re = ~r/^\[\*([0-9]+)\]\s*(.*)?/
    divide_button_re = ~r/^\[\/([0-9]+)\]\s*(.*)?/
    exchange_button_re = ~r/^\[([0-9]+)\->([0-9]+)\]\s*(.*)?/
    octal_button_re = ~r/^\[oct\]\s*(.*)?/
    backspace_button_re = ~r/^\[bksp\]\s*(.*)?/

    cond do
      Regex.match?(number_button_re, line) ->
        [result, remainder] = Regex.run(number_button_re, line, capture: :all_but_first)
        {{:number, result}, remainder}

      Regex.match?(multiply_button_re, line) ->
        [result, remainder] = Regex.run(multiply_button_re, line, capture: :all_but_first)
        {{:multiply, result}, remainder}

      Regex.match?(divide_button_re, line) ->
        [result, remainder] = Regex.run(divide_button_re, line, capture: :all_but_first)
        {{:divide, result}, remainder}

      Regex.match?(exchange_button_re, line) ->
        [left, right, remainder] = Regex.run(exchange_button_re, line, capture: :all_but_first)
        {{:exchange, {left, right}}, remainder}

      Regex.match?(octal_button_re, line) ->
        [remainder] = Regex.run(octal_button_re, line, capture: :all_but_first)
        {{:octal, nil}, remainder}

      Regex.match?(backspace_button_re, line) ->
        [remainder] = Regex.run(backspace_button_re, line, capture: :all_but_first)
        {{:backspace, nil}, remainder}

      true ->
        nil
    end
  end

  # returns list of buttons
  defp parse_all_buttons(line) do
    if line == nil do
      []
    else
      case parse_button(line) do
        {button, remainder} -> [button | parse_all_buttons(remainder)]
        nil -> []
      end
    end
  end

  # state = the string of digits
  # button = one button
  # returns the new state after applying that button
  defp press_button(state, button) do
    proposed_new_state =
      case button do
        {:number, value} ->
          case state do
            "0" -> value
            _ -> state <> value
          end

        {:multiply, value} ->
          Integer.to_string(String.to_integer(state, 10) * String.to_integer(value, 10))

        {:divide, value} ->
          Integer.to_string(
            Integer.floor_div(String.to_integer(state, 10), String.to_integer(value, 10))
          )

        {:exchange, {left, right}} ->
          String.replace(state, left, right)

        {:octal, _} ->
          Integer.to_string(String.to_integer(state, 10), 8)

        {:backspace, _} ->
          if String.length(state) >= 2 do
            String.slice(state, 0, String.length(state) - 1)
          else
            "0"
          end
      end

    if String.length(proposed_new_state) > 4 do
      state
    else
      proposed_new_state
    end
  end

  # state = the current digits
  # buttons = the list of buttons
  # history = MapSet of possible states we know we can reach
  # returns updated history MapSet
  defp find_reachable(state, buttons, history) do
    if MapSet.member?(history, state) do
      history
    else
      history = MapSet.put(history, state)

      Enum.reduce(buttons, history, fn button, history ->
        state = press_button(state, button)
        find_reachable(state, buttons, history)
      end)
    end
  end

  def do_it(path) do
    contents =
      File.stream!(path)
      |> Stream.map(&String.trim/1)
      |> Enum.reduce("", fn a, b -> b <> a end)
      |> IO.inspect()

    buttons = parse_all_buttons(contents) |> IO.inspect()

    find_reachable("0", buttons, MapSet.new([]))
    |> Enum.map(fn result -> String.to_integer(result) end)
    |> Enum.sum()
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_5a_sample") == 35_332_647
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_5a") == 42_939_414
  end
end

ExUnit.run()
