defmodule SymphonyElixir.GitRemote do
  @moduledoc """
  Helpers for normalizing and comparing GitHub repository references.
  """

  @type normalize_error :: :unsupported_repo_ref

  @github_ssh ~r/\Agit@github\.com:(?<owner>[A-Za-z0-9_.-]+)\/(?<repo>[A-Za-z0-9_.-]+?)(?:\.git)?\/?\z/
  @github_ssh_url ~r/\Assh:\/\/git@github\.com\/(?<owner>[A-Za-z0-9_.-]+)\/(?<repo>[A-Za-z0-9_.-]+?)(?:\.git)?\/?\z/
  @github_https ~r/\Ahttps:\/\/github\.com\/(?<owner>[A-Za-z0-9_.-]+)\/(?<repo>[A-Za-z0-9_.-]+?)(?:\.git)?\/?\z/
  @slug ~r/\A(?<owner>[A-Za-z0-9_.-]+)\/(?<repo>[A-Za-z0-9_.-]+)\z/

  @spec normalize_repo_ref(String.t()) :: {:ok, String.t()} | {:error, normalize_error()}
  def normalize_repo_ref(repo_ref) when is_binary(repo_ref) do
    trimmed = String.trim(repo_ref)

    with {:error, :unsupported_repo_ref} <- normalize_slug(trimmed),
         {:error, :unsupported_repo_ref} <- normalize_remote(trimmed) do
      {:error, :unsupported_repo_ref}
    end
  end

  @spec same_repo?(String.t(), String.t()) :: boolean()
  def same_repo?(left, right) when is_binary(left) and is_binary(right) do
    case {normalize_repo_ref(left), normalize_repo_ref(right)} do
      {{:ok, normalized_left}, {:ok, normalized_right}} -> normalized_left == normalized_right
      _ -> false
    end
  end

  @spec normalize_slug(String.t()) :: {:ok, String.t()} | {:error, normalize_error()}
  defp normalize_slug(repo_ref) do
    case Regex.named_captures(@slug, repo_ref) do
      %{"owner" => owner, "repo" => repo} -> {:ok, normalize(owner, repo)}
      _ -> {:error, :unsupported_repo_ref}
    end
  end

  @spec normalize_remote(String.t()) :: {:ok, String.t()} | {:error, normalize_error()}
  defp normalize_remote(remote_url) do
    case Regex.named_captures(@github_ssh, remote_url) || Regex.named_captures(@github_ssh_url, remote_url) ||
           Regex.named_captures(@github_https, remote_url) do
      %{"owner" => owner, "repo" => repo} -> {:ok, normalize(owner, repo)}
      _ -> {:error, :unsupported_repo_ref}
    end
  end

  @spec normalize(String.t(), String.t()) :: String.t()
  defp normalize(owner, repo) do
    "#{String.downcase(owner)}/#{strip_dot_git(repo) |> String.downcase()}"
  end

  @spec strip_dot_git(String.t()) :: String.t()
  defp strip_dot_git(repo_name) do
    String.replace_suffix(repo_name, ".git", "")
  end
end
