defmodule SymphonyElixir.Pilot.PrCheck do
  @moduledoc false

  @type metadata :: map()

  @type error_reason ::
          {:missing_opt, atom()}
          | {:invalid_number, term()}
          | {:gh_failed, String.t()}
          | {:invalid_json, String.t()}
          | {:mismatch, atom(), String.t(), String.t()}

  @type command_runner :: (list(String.t()) -> {String.t(), integer()})

  @spec run(keyword(), command_runner()) :: {:ok, metadata()} | {:error, error_reason()}
  def run(opts, command_runner \\ &default_command_runner/1)

  def run(opts, command_runner) when is_list(opts) and is_function(command_runner, 1) do
    with {:ok, repo} <- required_string_opt(opts, :repo),
         {:ok, number} <- required_number_opt(opts, :number),
         {:ok, expected_head} <- required_string_opt(opts, :head),
         {:ok, expected_base} <- required_string_opt(opts, :base),
         expected_state = Keyword.get(opts, :state, "OPEN") |> String.upcase(),
         {:ok, metadata} <- fetch_metadata(repo, number, command_runner),
         :ok <- match_field(metadata, "headRefName", expected_head, :head),
         :ok <- match_field(metadata, "baseRefName", expected_base, :base),
         :ok <- match_field(metadata, "state", expected_state, :state) do
      {:ok, metadata}
    end
  end

  @spec fetch_metadata(String.t(), pos_integer(), command_runner()) ::
          {:ok, metadata()} | {:error, error_reason()}
  defp fetch_metadata(repo, number, command_runner) do
    args = [
      "pr",
      "view",
      Integer.to_string(number),
      "--repo",
      repo,
      "--json",
      "number,url,state,headRefName,baseRefName",
      "--jq",
      "."
    ]

    case command_runner.(args) do
      {output, 0} ->
        parse_metadata(output)

      {output, _code} ->
        {:error, {:gh_failed, String.trim(output)}}
    end
  end

  @spec parse_metadata(String.t()) :: {:ok, metadata()} | {:error, error_reason()}
  defp parse_metadata(output) do
    case Jason.decode(output) do
      {:ok,
       %{
         "number" => number,
         "url" => url,
         "state" => state,
         "headRefName" => head,
         "baseRefName" => base
       } = metadata}
      when is_integer(number) and is_binary(url) and is_binary(state) and is_binary(head) and
             is_binary(base) ->
        {:ok, metadata}

      _ ->
        {:error, {:invalid_json, String.trim(output)}}
    end
  end

  @spec match_field(metadata(), String.t(), String.t(), atom()) :: :ok | {:error, error_reason()}
  defp match_field(metadata, key, expected, field) do
    actual = Map.fetch!(metadata, key)

    if String.upcase(actual) == String.upcase(expected) do
      :ok
    else
      {:error, {:mismatch, field, expected, actual}}
    end
  end

  @spec required_string_opt(keyword(), atom()) :: {:ok, String.t()} | {:error, error_reason()}
  defp required_string_opt(opts, key) do
    case Keyword.get(opts, key) do
      value when is_binary(value) and value != "" -> {:ok, value}
      _ -> {:error, {:missing_opt, key}}
    end
  end

  @spec required_number_opt(keyword(), atom()) :: {:ok, pos_integer()} | {:error, error_reason()}
  defp required_number_opt(opts, key) do
    case Keyword.get(opts, key) do
      value when is_integer(value) and value > 0 -> {:ok, value}
      value -> {:error, {:invalid_number, value}}
    end
  end

  @spec default_command_runner(list(String.t())) :: {String.t(), integer()}
  defp default_command_runner(args) do
    System.cmd("gh", args, stderr_to_stdout: true)
  end
end
