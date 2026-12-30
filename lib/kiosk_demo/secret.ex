defmodule KioskDemo.Secret do
  @moduledoc """
  Per-device secrets that are generated once and kept across reboots.

  Firmware images are identical on every device, so anything secret that is
  compiled into one is shared by all of them. This module generates secrets on
  the device instead and stores them on the writable data partition, in the
  directory set by `config :kiosk_demo, :data_dir`.

  If the secret can't be stored, a temporary one is returned and an error is
  logged. The device keeps working, but the secret changes at the next boot.
  """

  require Logger

  @bytes 64

  @doc """
  Return the named secret, creating it on first use.

  ## Options

    * `:dir` - the directory to store it in. Defaults to
      `config :kiosk_demo, :data_dir`.

  ## Examples

      iex> dir = Path.join(System.tmp_dir!(), "secret-doc-#{System.unique_integer([:positive])}")
      iex> secret = KioskDemo.Secret.fetch("session", dir: dir)
      iex> String.length(secret)
      86
      iex> KioskDemo.Secret.fetch("session", dir: dir) == secret
      true
      iex> _ = File.rm_rf!(dir)
  """
  @spec fetch(String.t(), keyword()) :: String.t()
  def fetch(name, opts \\ []) when is_binary(name) do
    dir = Keyword.get_lazy(opts, :dir, fn -> Application.fetch_env!(:kiosk_demo, :data_dir) end)
    path = Path.join(dir, name)

    case File.read(path) do
      {:ok, secret} when byte_size(secret) >= @bytes -> secret
      _missing_or_truncated -> create(path)
    end
  end

  defp create(path) do
    secret = @bytes |> :crypto.strong_rand_bytes() |> Base.url_encode64(padding: false)

    case store(path, secret) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.error("Could not store #{path}: #{inspect(reason)}. Using a temporary secret.")
    end

    secret
  end

  # Write to a temporary file and rename it so that losing power can't leave a
  # half-written secret behind.
  defp store(path, secret) do
    tmp = path <> ".tmp"

    with :ok <- File.mkdir_p(Path.dirname(path)),
         :ok <- File.write(tmp, ""),
         :ok <- File.chmod(tmp, 0o600),
         :ok <- File.write(tmp, secret, [:sync]) do
      File.rename(tmp, path)
    end
  end
end
