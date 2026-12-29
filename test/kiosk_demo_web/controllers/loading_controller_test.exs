defmodule KioskDemoWeb.LoadingControllerTest do
  use KioskDemoWeb.ConnCase, async: true

  for next <- ["https://example.com/", "http://localhost:4000/gpio?a=1&b=2"] do
    test "shows a message and forwards to #{next}", %{conn: conn} do
      html = conn |> get(~p"/loading?#{[next: unquote(next)]}") |> html_response(200)
      assert html =~ "Loading…"

      document = LazyHTML.from_document(html)
      assert LazyHTML.attribute(document["body"], "data-next") == [unquote(next)]
    end
  end

  for next <- [
        "https://example.com/</script><script>alert(1)</script>",
        ~s(https://example.com/"><script>alert(1\)</script>)
      ] do
    test "#{next} can't add a script to the page", %{conn: conn} do
      # Either refusing it or escaping it is fine
      body = conn |> get(~p"/loading?#{[next: unquote(next)]}") |> Map.fetch!(:resp_body)
      refute body =~ "<script>alert(1)"
    end
  end

  for next <- ["javascript:alert(1)", "file:///etc/shadow", "/relative", "https://"] do
    test "refuses #{next}", %{conn: conn} do
      assert conn |> get(~p"/loading?#{[next: unquote(next)]}") |> response(400) =~ "invalid"
    end
  end

  test "requires next", %{conn: conn} do
    assert conn |> get(~p"/loading") |> response(400) =~ "missing"
    assert conn |> get("/loading?next[]=x") |> response(400) =~ "missing"
  end
end
