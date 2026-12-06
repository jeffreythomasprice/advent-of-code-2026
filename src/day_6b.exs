ExUnit.start(autorun: false)

defmodule Bimap do
  @enforce_keys [:keys_1, :keys_2, :map_1_to_2, :map_2_to_1]
  defstruct [:keys_1, :keys_2, :map_1_to_2, :map_2_to_1]

  def new() do
    %Bimap{
      keys_1: MapSet.new([]),
      keys_2: MapSet.new([]),
      map_1_to_2: %{},
      map_2_to_1: %{}
    }
  end

  def from_map(map) do
    Enum.reduce(map, Bimap.new(), fn {value1, value2}, result ->
      put_1_to_2(result, value1, value2)
    end)
  end

  def member_1?(bimap, key) do
    MapSet.member?(bimap.keys_1, key)
  end

  def member_2?(bimap, key) do
    MapSet.member?(bimap.keys_2, key)
  end

  def get_1(bimap, value1) do
    Map.get(bimap.map_1_to_2, value1)
  end

  def get_2(bimap, value2) do
    Map.get(bimap.map_2_to_1, value2)
  end

  def put_1_to_2(bimap, value1, value2) do
    if MapSet.member?(bimap.keys_1, value1) do
      IO.inspect(value1, label: "bimap already has a value in set 1 for this value, value1")
      IO.inspect(value2, label: "bimap already has a value in set 1 for this value, value2")
      raise "bimap already has a value in set 1 for this value"
    end

    if MapSet.member?(bimap.keys_2, value2) do
      IO.inspect(value1, label: "bimap already has a value in set 2 for this value, value1")
      IO.inspect(value2, label: "bimap already has a value in set 2 for this value, value2")
      raise "bimap already has a value in set 2 for this value"
    end

    %Bimap{
      keys_1: MapSet.put(bimap.keys_1, value1),
      keys_2: MapSet.put(bimap.keys_2, value2),
      map_1_to_2: Map.put(bimap.map_1_to_2, value1, value2),
      map_2_to_1: Map.put(bimap.map_2_to_1, value2, value1)
    }
  end
end

defmodule PlacedPoints do
  @enforce_keys [:bimap]
  defstruct [:bimap]

  def new() do
    %PlacedPoints{bimap: Bimap.new()}
  end

  def has_name?(%PlacedPoints{bimap: bimap}, name) do
    Bimap.member_1?(bimap, name)
  end

  def has_position?(%PlacedPoints{bimap: bimap}, {x, y}) do
    Bimap.member_2?(bimap, {x, y})
  end

  def get_position(%PlacedPoints{bimap: bimap}, name) do
    Bimap.get_1(bimap, name)
  end

  def get_name(%PlacedPoints{bimap: bimap}, {x, y}) do
    Bimap.get_2(bimap, {x, y})
  end

  def points(%PlacedPoints{} = points) do
    points.bimap.keys_1
  end

  def put(%PlacedPoints{bimap: bimap} = points, name, {x, y}) do
    # IO.inspect("placing #{name} at #{x}, #{y}")

    %PlacedPoints{
      points
      | bimap: Bimap.put_1_to_2(bimap, name, {x, y})
    }
  end

  def bounding_rectangle(points) do
    Enum.reduce(points.bimap.keys_2, {{0, 0}, {0, 0}}, fn {x, y}, {{minx, miny}, {maxx, maxy}} ->
      {{min(minx, x), min(miny, y)}, {max(maxx, x), max(maxy, y)}}
    end)
  end

  def center_point(points) do
    {{x1, y1}, {x2, y2}} = bounding_rectangle(points)
    {Integer.floor_div(x1 + x2, 2), Integer.floor_div(y1 + y2, 2)}
  end

  def center_point_name(points) do
    get_name(points, center_point(points))
  end
end

defmodule ConnectedLines do
  @enforce_keys [:map]
  defstruct [:map]

  def new() do
    %ConnectedLines{map: %{}}
  end

  def from_lines_list(lines) do
    Enum.reduce(lines, new(), fn {a, b}, result -> put(result, {a, b}) end)
  end

  def count(%ConnectedLines{map: map}) do
    Enum.sum_by(map, fn {a, neighbors} ->
      Enum.sum_by(neighbors, fn b ->
        if a < b do
          1
        else
          0
        end
      end)
    end)
  end

  def member?(%ConnectedLines{map: map}, {a, b}) do
    MapSet.member?(Map.get(map, a, MapSet.new([])), b)
  end

  def neighbors(lines, a) do
    Map.get(lines.map, a, MapSet.new([]))
  end

  def put(%ConnectedLines{map: map} = lines, {a, b}) do
    %ConnectedLines{
      lines
      | map:
          map
          |> Map.update(a, MapSet.new([b]), fn neighbors -> MapSet.put(neighbors, b) end)
          |> Map.update(b, MapSet.new([a]), fn neighbors -> MapSet.put(neighbors, a) end)
    }
  end

  def delete(%ConnectedLines{map: map} = lines, {a, b}) do
    %ConnectedLines{
      lines
      | map:
          map
          |> Map.update(a, MapSet.new([]), fn neighbors -> MapSet.delete(neighbors, b) end)
          |> Map.update(b, MapSet.new([]), fn neighbors -> MapSet.delete(neighbors, a) end)
    }
  end
end

defmodule Grid do
  def place_points_in_grid(lines) do
    # find any set of lines that make up a square
    first_square = find_square(lines) |> IO.inspect(label: "square")

    # extract from those lines the 4 points in the right order
    [line1, line2, line3, line4] = first_square
    {line1a, line1b} = line1
    {line2a, line2b} = line2
    {line3a, line3b} = line3

    square1 = line1a
    square2 = line1b
    [square3] = [line2a, line2b] |> Enum.filter(fn x -> x != square1 && x != square2 end)

    [square4] =
      [line3a, line3b] |> Enum.filter(fn x -> x != square1 && x != square2 && x != square3 end)

    # arbitrarily assign the unit square to those points
    points =
      PlacedPoints.new()
      |> PlacedPoints.put(square1, {0, 0})
      |> PlacedPoints.put(square2, {1, 0})
      |> PlacedPoints.put(square3, {1, 1})
      |> PlacedPoints.put(square4, {0, 1})

    # remove those lines from our list as we already processed those
    lines =
      ConnectedLines.from_lines_list(lines)
      |> ConnectedLines.delete(line1)
      |> ConnectedLines.delete(line2)
      |> ConnectedLines.delete(line3)
      |> ConnectedLines.delete(line4)

    points = extract_more_lines(lines, points)

    points
  end

  defp find_square(lines) do
    Stream.map(lines, fn line1 ->
      {line1a, line1b} = line1
      # IO.inspect("line1 = #{line1a}->#{line1b}")

      possible_line2 =
        Enum.filter(lines, fn line2 ->
          {line2a, line2b} = line2
          !lines_equal(line1, line2) && (line1b == line2a || line1b == line2b)
        end)

      # |> IO.inspect(label: "possible line2")

      possible_line3 =
        Enum.filter(lines, fn line3 ->
          {line3a, line3b} = line3
          !lines_equal(line1, line3) && (line1a == line3a || line1a == line3b)
        end)

      # |> IO.inspect(label: "possible line3")

      possible_squares =
        Enum.flat_map(possible_line2, fn line2 ->
          {line2a, line2b} = line2
          [line2_new_vertex] = [line2a, line2b] |> Enum.filter(fn x -> x != line1b end)

          Enum.map(possible_line3, fn line3 ->
            {line3a, line3b} = line3
            [line3_new_vertex] = [line3a, line3b] |> Enum.filter(fn x -> x != line1a end)
            [line2, line3, {line2_new_vertex, line3_new_vertex}]
          end)
        end)
        |> Enum.filter(fn [_, _, line4] -> line_exists(lines, line4) end)

      # |> IO.inspect(label: "possible squares")

      case possible_squares do
        [[line2, line3, line4] | _] -> [line1, line2, line4, line3]
        _ -> nil
      end
    end)
    |> Enum.find(fn x -> x != nil end)
  end

  defp lines_equal({line1a, line1b}, {line2a, line2b}) do
    (line1a == line2a && line1b == line2b) || (line1a == line2b && line1b == line2a)
  end

  defp line_exists(lines, line) do
    Enum.any?(lines, fn line2 -> lines_equal(line, line2) end)
  end

  defp extract_more_lines(lines, points) do
    # try to find some lines that match up with points we already have

    # IO.inspect(lines, label: "extact_more_lines lines")
    # IO.inspect(points, label: "extact_more_lines points")
    IO.inspect(ConnectedLines.count(lines), label: "remaining lines to place")

    lines_partially_in_points =
      Enum.flat_map(PlacedPoints.points(points), fn a ->
        ConnectedLines.neighbors(lines, a)
        |> Enum.map(fn b ->
          if !PlacedPoints.has_name?(points, b) do
            {a, b}
          else
            nil
          end
        end)
        |> Enum.filter(fn x -> x != nil end)
      end)

    # |> IO.inspect(label: "lines partially in points")

    {result, lines, points} =
      extract_square(
        lines,
        points,
        lines_partially_in_points
      )

    if result do
      # we found a new square, recurse
      extract_more_lines(lines, points)
    else
      {result, lines, points} =
        extract_corner(
          lines,
          points,
          lines_partially_in_points
        )

      if result do
        # we connected a corner, rescurse
        extract_more_lines(lines, points)
      else
        # we did not find any new lines we could connect, done
        IO.inspect(lines, label: "extract_more_lines done, remaining lines")
        IO.inspect(points, label: "extract_more_lines done, final points")
        points
      end
    end
  end

  # tries to find a set of 3 lines line1, line2, line3 such that:
  # line1 -> line2 -> line3 in a connected segment
  # the vertices on the ends of line1 and line3 are already in points
  # returns {success, lines, points}
  defp extract_square(
         lines,
         points,
         lines_partially_in_points
       ) do
    new_square =
      pairs(lines_partially_in_points)
      |> Stream.map(fn {line1, line2} ->
        {line1a, line1b} = line1
        # |> IO.inspect(label: "line1")
        {line2a, line2b} = line2
        # |> IO.inspect(label: "line2")

        # must have one point in the placed points each and one point not
        # the points that are not in the placed points must be themselves joined by a third line

        [line1_existing, line1_new] =
          case {PlacedPoints.has_name?(points, line1a), PlacedPoints.has_name?(points, line1b)} do
            {true, true} ->
              raise "found existing line that is already fully placed, should be impossible"

            {false, false} ->
              raise "found line that is completely disjoint, should be impossible"

            {true, false} ->
              [line1a, line1b]

            {false, true} ->
              [line1b, line1a]
          end

        [line2_existing, line2_new] =
          case {PlacedPoints.has_name?(points, line2a), PlacedPoints.has_name?(points, line2b)} do
            {true, true} ->
              raise "found existing line that is already fully placed, should be impossible"

            {false, false} ->
              raise "found line that is completely disjoint, should be impossible"

            {true, false} ->
              [line2a, line2b]

            {false, true} ->
              [line2b, line2a]
          end

        if ConnectedLines.member?(lines, {line1_new, line2_new}) do
          {line1_existing_x, line1_existing_y} = PlacedPoints.get_position(points, line1_existing)
          {line2_existing_x, line2_existing_y} = PlacedPoints.get_position(points, line2_existing)

          if abs(line1_existing_x - line2_existing_x) + abs(line1_existing_y - line2_existing_y) ==
               1 do
            [line1, line2, {line1_new, line2_new}]
          else
            nil
          end
        else
          nil
        end
      end)
      |> Enum.find(fn x -> x != nil end)

    # |> IO.inspect(label: "new square")

    if new_square == nil do
      {false, lines, points}
    else
      # success, this is a valid new square, so we need to add the two new points to the grid and remove all 3 lines we used

      [line2, line3, line4] = new_square
      {line2a, line2b} = line2
      {line3a, line3b} = line3
      {line4a, line4b} = line4

      [line2_existing] =
        [line2a, line2b] |> Enum.filter(fn x -> PlacedPoints.has_name?(points, x) end)

      [line2_new] =
        [line2a, line2b] |> Enum.filter(fn x -> !PlacedPoints.has_name?(points, x) end)

      [line3_existing] =
        [line3a, line3b] |> Enum.filter(fn x -> PlacedPoints.has_name?(points, x) end)

      [line3_new] =
        [line3a, line3b] |> Enum.filter(fn x -> !PlacedPoints.has_name?(points, x) end)

      # IO.inspect(line2_existing, label: "line2 existing")
      # IO.inspect(line2_new, label: "line2 new")
      # IO.inspect(line3_existing, label: "line3 existing")
      # IO.inspect(line3_new, label: "line3 new")

      line2_existing_position =
        PlacedPoints.get_position(points, line2_existing)

      # |> IO.inspect(label: "line2 existing")

      line3_existing_position =
        PlacedPoints.get_position(points, line3_existing)

      # |> IO.inspect(label: "line3 existing")

      {x1, y1} = line2_existing_position
      {x2, y2} = line3_existing_position
      dx = x2 - x1
      dy = y2 - y1

      {x3, y3} =
        if PlacedPoints.has_position?(points, {x2 - dy, y2 - dx}) do
          {x2 + dy, y2 + dx}
        else
          {x2 - dy, y2 - dx}
        end

      x4 = x3 - dx
      y4 = y3 - dy

      # remove those lines from our list
      lines =
        lines
        |> ConnectedLines.delete(line2)
        |> ConnectedLines.delete(line3)
        |> ConnectedLines.delete(line4)

      # add the new points
      points =
        points |> PlacedPoints.put(line3_new, {x3, y3}) |> PlacedPoints.put(line2_new, {x4, y4})

      {true, lines, points}
    end
  end

  # tries to find a pair of lines line1, line2 such that:
  # line1 -> line2 is a connected segment
  # the vertices on the ends of line1 and line2 are already in points
  # returns {success, lines, points}
  defp extract_corner(
         lines,
         points,
         lines_partially_in_points
       ) do
    new_corner =
      pairs(lines_partially_in_points)
      |> Stream.map(fn {{line1a, line1b}, {line2a, line2b}} ->
        is_valid_corner =
          case (case {PlacedPoints.get_position(points, line1a),
                      PlacedPoints.get_position(points, line1b),
                      PlacedPoints.get_position(points, line2a),
                      PlacedPoints.get_position(points, line2b)} do
                  {{x1, y1}, nil, {x2, y2}, nil} -> {{x1, x2}, {x1, x2}}
                  {nil, {x1, y1}, {x2, y2}, nil} -> {{x1, x2}, {x1, x2}}
                  {{x1, y1}, nil, nil, {x2, y2}} -> {{x1, x2}, {x1, x2}}
                  {nil, {x1, y1}, nil, {x2, y2}} -> {{x1, x2}, {x1, x2}}
                  _ -> nil
                end) do
            # we have the vertices that have already been placed
            # for this to be a valid corner they must not be adjacent vertically or horizontally, so prove they don't share an axis
            {{x1, y1}, {x2, y2}} ->
              abs(x2 - x1) >= 1 && abs(y2 - y1) >= 1

            # must be nil from the previous case, which means we couldn't figure out which of these vertices is already placed vs unplaced
            # we'll assume that this corner is bad and move on
            _ ->
              false
          end

        if is_valid_corner do
          cond do
            line1a == line2a ->
              [line1b, line1a, line2b]

            line1a == line2b ->
              [line1b, line1a, line2a]

            line1b == line2a ->
              [line1a, line1b, line2b]

            line1b == line2b ->
              [line1a, line1b, line2a]

            true ->
              nil
          end
        else
          nil
        end
      end)
      |> Enum.find(fn x -> x != nil end)

    # |> IO.inspect(label: "new corner")

    if new_corner == nil do
      {false, lines, points}
    else
      [p1, p2, p3] = new_corner

      {p1x, p1y} = PlacedPoints.get_position(points, p1)
      # |> IO.inspect(label: "new corner, p1")
      {p3x, p3y} = PlacedPoints.get_position(points, p3)
      # |> IO.inspect(label: "new corner, p3")

      {p2x, p2y} =
        if PlacedPoints.has_position?(points, {p1x, p3y}) do
          {p3x, p1y}
        else
          {p1x, p3y}
        end

      # |> IO.inspect(label: "new corner, p2")

      # remove those lines from our list
      lines =
        lines
        |> ConnectedLines.delete({p1, p2})
        |> ConnectedLines.delete({p2, p3})

      # add the new points
      points = points |> PlacedPoints.put(p2, {p2x, p2y})

      {true, lines, points}
    end
  end

  defp pairs(e) do
    case e do
      [] ->
        []

      [_a] ->
        []

      [a, b] ->
        [{a, b}]

      [a, b | rest] ->
        terms_with_a = [b | rest] |> Enum.map(fn b -> {a, b} end)
        terms_without_a = pairs([b | rest])
        terms_with_a ++ terms_without_a
    end
  end
end

defmodule Puzzle do
  # returns a list of connected pairs {left,right}
  defp parse_line(line) do
    [_, left, right] = Regex.run(~r/^([0-9]+)\-([0-9]+(?:,[0-9]+)*)?/, line)
    right = String.split(right, ",")
    right |> Enum.map(fn right -> {left, right} end)
  end

  def do_it(path, known_position_1, known_position_2, known_position_3, desired_position) do
    contents =
      File.stream!(path)
      |> Stream.map(&String.trim/1)
      |> Enum.flat_map(&parse_line/1)
      |> IO.inspect()

    points = Grid.place_points_in_grid(contents)

    # find the three known good points, and the point we want to know the info for
    p1 = PlacedPoints.get_position(points, "1")
    p2 = PlacedPoints.get_position(points, "2")
    p3 = PlacedPoints.get_position(points, "3")
    p_desired = PlacedPoints.get_position(points, desired_position)

    # translate all of them so that p1 is at the desired location
    {p1x, p1y} = p1
    {known_1x, known_1y} = known_position_1

    [p1, p2, p3, p_desired] =
      Enum.map(
        [p1, p2, p3, p_desired],
        fn p -> translate_point(p, {known_1x - p1x, known_1y - p1y}) end
      )
      |> IO.inspect(label: "translated")

    # check all possible combinations of rotations and mirrorings
    base = [p1, p2, p3, p_desired]
    base_90 = base |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)
    base_180 = base_90 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)
    base_270 = base_180 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)
    mirrored_x = base |> Enum.map(fn p -> mirror_x(p, known_position_1) end)

    mirrored_x_90 =
      mirrored_x |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_x_180 =
      mirrored_x_90 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_x_270 =
      mirrored_x_180 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_y = base |> Enum.map(fn p -> mirror_y(p, known_position_1) end)

    mirrored_y_90 =
      mirrored_y |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_y_180 =
      mirrored_y_90 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_y_270 =
      mirrored_y_180 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_both = mirrored_x |> Enum.map(fn p -> mirror_y(p, known_position_1) end)

    mirrored_both_90 =
      mirrored_both |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_both_180 =
      mirrored_both_90 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    mirrored_both_270 =
      mirrored_both_180 |> Enum.map(fn p -> rotate_90_degrees_around(p, known_position_1) end)

    [_, _, _, result] =
      [
        base,
        base_90,
        base_180,
        base_270,
        mirrored_x,
        mirrored_x_90,
        mirrored_x_180,
        mirrored_x_270,
        mirrored_y,
        mirrored_y_90,
        mirrored_y_180,
        mirrored_y_270,
        mirrored_both,
        mirrored_both_90,
        mirrored_both_180,
        mirrored_both_270
      ]
      |> Enum.find(fn [a, b, c, _] ->
        a == known_position_1 && b == known_position_2 && c == known_position_3
      end)

    result
  end

  defp translate_points(points, delta) do
    Enum.map(points, fn p -> translate_point(p, delta) end)
  end

  defp translate_point({x, y}, {dx, dy}) do
    {x + dx, y + dy}
  end

  defp rotate_90_degrees_around({x, y}, {center_x, center_y}) do
    # examples of a vector rotation around the origin
    # 2, 1 -> -1, 2
    # -1, 2 -> -2, -1
    # -2, -1 -> 1, -2
    # 1, -2 -> 2, 1

    dx = x - center_x
    dy = y - center_y
    {center_x - dy, center_y + dx}
  end

  defp mirror_x({x, y}, {center_x, _center_y}) do
    dx = x - center_x
    {center_x - dx, y}
  end

  defp mirror_y({x, y}, {_center_x, center_y}) do
    dy = y - center_y
    {x, center_y - dy}
  end
end

defmodule Test do
  use ExUnit.Case, async: true

  test "sample" do
    assert Puzzle.do_it("puzzle_inputs/day_6a_sample", {11, 20}, {10, 22}, {12, 20}, "7") ==
             {12, 22}
  end

  test "puzzle" do
    assert Puzzle.do_it("puzzle_inputs/day_6a", {47, 30}, {29, 59}, {56, 35}, "2026") == {31, 53}
  end
end

ExUnit.run()
