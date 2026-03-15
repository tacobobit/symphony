defmodule Mix.Tasks.Pilot.WritableFork.Check do
  use Mix.Task

  alias SymphonyElixir.GitRemote

  @moduledoc """
  Verifies writable-fork evidence for a branch/PR checkpoint.

      mix pilot.writable_fork.check --repo tacobobit/symphony --branch bob/bob-33-example

  Optional:

      --remote fork   # defaults to fork
  """
  @shortdoc "Validate remote repo + branch checkpoint for writable-fork pilots"

  @switches [repo: :string, branch: :string, remote: :string]

  @impl Mix.Task
  def run(args) do
    {opts, _argv, invalid} = OptionParser.parse(args, strict: @switches)

    if invalid != [] do
      Mix.raise("invalid options: #{inspect(invalid)}")
    end

    target_repo = required_opt!(opts, :repo)
    branch = required_opt!(opts, :branch)
    remote = Keyword.get(opts, :remote, "fork")

    remote_url = git_output!(["remote", "get-url", remote], "unable to read git remote #{inspect(remote)}")

    case GitRemote.normalize_repo_ref(remote_url) do
      {:ok, normalized_remote_repo} ->
        unless GitRemote.same_repo?(normalized_remote_repo, target_repo) do
          Mix.raise("remote #{remote} points at #{normalized_remote_repo}, expected #{target_repo}")
        end

      {:error, :unsupported_repo_ref} ->
        Mix.raise("unsupported remote URL format for #{remote}: #{remote_url}")
    end

    branch_ref =
      git_output!(
        ["ls-remote", "--heads", remote_url, branch],
        "unable to query branch #{inspect(branch)} on remote #{inspect(remote)}"
      )

    if String.trim(branch_ref) == "" do
      Mix.raise("branch #{branch} was not found on #{remote_url}")
    end

    Mix.shell().info("pilot.writable_fork.check: repo=#{target_repo} remote=#{remote} branch=#{branch}")
    Mix.shell().info("pilot.writable_fork.check: branch_ref=#{branch_ref}")
    :ok
  end

  @spec required_opt!(keyword(), atom()) :: String.t()
  defp required_opt!(opts, key) do
    case Keyword.get(opts, key) do
      value when is_binary(value) and value != "" -> value
      _ -> Mix.raise("missing required --#{key}")
    end
  end

  @spec git_output!([String.t()], String.t()) :: String.t()
  defp git_output!(args, error_prefix) do
    case System.cmd("git", args, stderr_to_stdout: true) do
      {output, 0} -> String.trim(output)
      {output, _code} -> Mix.raise("#{error_prefix}: #{String.trim(output)}")
    end
  end
end
