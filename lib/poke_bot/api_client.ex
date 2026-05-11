defmodule PokeBot.ApiClient do
  @default_options [recv_timeout: 10_000, follow_redirect: true, max_redirect: 3]

  def get_json(url, headers \\ [], options \\ []) do
    request_options = Keyword.merge(@default_options, options)

    case HTTPoison.get(url, headers, request_options) do
      {:ok, %{status_code: status_code, body: body}} when status_code in 200..299 ->
        decode_body(body)

      {:ok, %{status_code: 404}} ->
        {:error, :not_found}

      {:ok, %{status_code: status_code, body: body}} ->
        {:error, {:unexpected_status, status_code, body}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp decode_body(body) do
    case Jason.decode(body) do
      {:ok, decoded} -> {:ok, decoded}
      {:error, reason} -> {:error, reason}
    end
  end
end
