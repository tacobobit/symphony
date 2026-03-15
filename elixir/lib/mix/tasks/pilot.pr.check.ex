defmodule Mix.Tasks.Pilot.Pr.Check do
  use Mix.Task

  alias SymphonyElixir.Pilot.PrCheck

  @moduledoc """
  Validates that a pull request exists with expected head/base/state.

      mix pilot.pr.check --repo tacobobit/symphony --number 2 \
        --head bob/bob-33-writable-fork-one-ticket-implementation --base main

  Optional:

      --state OPEN   # default OPEN
  """
  @shortdoc "Validate PR head/base/state checkpoints for pilot evidence"

  @switches [repo: :string, number: :integer, head: :string, base: :string, state: :string]

  @impl Mix.Task
  def run(args) do
    {opts, _argv, invalid} = OptionParser.parse(args, strict: @switches)

    if invalid != [] do
      Mix.raise("invalid options: #{inspect(invalid)}")
    end

    case PrCheck.run(opts) do
      {:ok, metadata} ->
        Mix.shell().info("pilot.pr.check: repo=#{Keyword.get(opts, :repo)} number=#{metadata["number"]} state=#{metadata["state"]}")

        Mix.shell().info("pilot.pr.check: head=#{metadata["headRefName"]} base=#{metadata["baseRefName"]} url=#{metadata["url"]}")

        :ok

      {:error, {:missing_opt, key}} ->
        Mix.raise("missing required --#{key}")

      {:error, {:invalid_number, value}} ->
        Mix.raise("invalid --number value: #{inspect(value)}")

      {:error, {:gh_failed, output}} ->
        Mix.raise("gh pr view failed: #{output}")

      {:error, {:invalid_json, output}} ->
        Mix.raise("unexpected gh output while reading PR metadata: #{output}")

      {:error, {:mismatch, field, expected, actual}} ->
        Mix.raise("PR #{field} mismatch: expected #{expected}, got #{actual}")
    end
  end
end
