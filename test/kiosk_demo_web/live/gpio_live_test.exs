defmodule KioskDemoWeb.GPIOLiveTest do
  # The simulated GPIOs are shared
  use KioskDemoWeb.ConnCase, async: false

  import Phoenix.LiveViewTest

  @label "pair_2_0"

  setup %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/gpio")
    render_click(view, "open_gpio", %{"label" => @label})
    {:ok, view: view}
  end

  defp state(view), do: :sys.get_state(view.pid).socket.assigns.open_gpios[@label]

  test "changes the direction, the pull mode and the value", %{view: view} do
    render_click(view, "set_pull_mode", %{"label" => @label, "pull_mode" => "pullup"})
    assert %{direction: :input, pull_mode: :pullup} = state(view)

    render_click(view, "set_direction", %{"label" => @label, "direction" => "output"})
    render_click(view, "set_value", %{"label" => @label, "gpio_value" => "1"})
    assert %{direction: :output, value: 1} = state(view)
  end

  for {event, params} <- [
        {"set_direction", %{"label" => @label, "direction" => "sideways"}},
        {"set_direction", %{"label" => @label, "direction" => %{}}},
        {"set_direction", %{"label" => @label}},
        {"set_pull_mode", %{"label" => @label, "pull_mode" => "sideways"}},
        {"set_value", %{"label" => @label, "gpio_value" => "abc"}},
        {"open_gpio", %{}},
        {"unknown", %{}}
      ] do
    test "ignores #{event} with #{inspect(params)}", %{view: view} do
      before = state(view)
      render_click(view, unquote(event), unquote(Macro.escape(params)))
      assert state(view) == before
    end
  end

  test "ignores values other than 0 and 1", %{view: view} do
    render_click(view, "set_direction", %{"label" => @label, "direction" => "output"})

    for value <- ["abc", "2", "-1", %{}] do
      render_click(view, "set_value", %{"label" => @label, "gpio_value" => value})
      assert %{direction: :output, value: 0} = state(view)
    end
  end

  test "doesn't create atoms from what the browser sends", %{view: view} do
    direction = "direction#{System.unique_integer([:positive])}"

    render_click(view, "set_direction", %{"label" => @label, "direction" => direction})
    assert_raise ArgumentError, fn -> String.to_existing_atom(direction) end
  end
end
