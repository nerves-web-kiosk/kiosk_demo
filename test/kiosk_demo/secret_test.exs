defmodule KioskDemo.SecretTest do
  use ExUnit.Case, async: true

  import Bitwise
  import ExUnit.CaptureLog

  alias KioskDemo.Secret

  doctest Secret

  @moduletag :tmp_dir

  test "keeps the secret across calls and creates the directory", %{tmp_dir: tmp_dir} do
    dir = Path.join(tmp_dir, "not/there/yet")
    secret = Secret.fetch("key", dir: dir)

    assert Secret.fetch("key", dir: dir) == secret
    assert Secret.fetch("other", dir: dir) != secret
  end

  test "different devices get different secrets", %{tmp_dir: tmp_dir} do
    assert Secret.fetch("key", dir: Path.join(tmp_dir, "a")) !=
             Secret.fetch("key", dir: Path.join(tmp_dir, "b"))
  end

  test "only the owner can read the file", %{tmp_dir: tmp_dir} do
    Secret.fetch("key", dir: tmp_dir)
    assert (File.stat!(Path.join(tmp_dir, "key")).mode &&& 0o777) == 0o600
  end

  test "replaces a truncated secret", %{tmp_dir: tmp_dir} do
    path = Path.join(tmp_dir, "key")
    File.write!(path, "short")

    secret = Secret.fetch("key", dir: tmp_dir)
    assert byte_size(secret) >= 64
    assert File.read!(path) == secret
  end

  test "still returns a secret if it can't be stored", %{tmp_dir: tmp_dir} do
    not_a_dir = Path.join(tmp_dir, "file")
    File.write!(not_a_dir, "")

    log =
      capture_log(fn ->
        assert byte_size(Secret.fetch("key", dir: not_a_dir)) >= 64
      end)

    assert log =~ "Using a temporary secret"
  end
end
