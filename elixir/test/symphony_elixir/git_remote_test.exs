defmodule SymphonyElixir.GitRemoteTest do
  use ExUnit.Case, async: true

  alias SymphonyElixir.GitRemote

  describe "normalize_repo_ref/1" do
    test "normalizes owner/repo slugs" do
      assert GitRemote.normalize_repo_ref("Tacobobit/Symphony") == {:ok, "tacobobit/symphony"}
    end

    test "normalizes github ssh refs" do
      assert GitRemote.normalize_repo_ref("git@github.com:tacobobit/symphony.git") ==
               {:ok, "tacobobit/symphony"}

      assert GitRemote.normalize_repo_ref("ssh://git@github.com/tacobobit/symphony") ==
               {:ok, "tacobobit/symphony"}
    end

    test "normalizes github https refs" do
      assert GitRemote.normalize_repo_ref("https://github.com/tacobobit/symphony") ==
               {:ok, "tacobobit/symphony"}

      assert GitRemote.normalize_repo_ref("https://github.com/tacobobit/symphony.git") ==
               {:ok, "tacobobit/symphony"}
    end

    test "rejects unsupported formats" do
      assert GitRemote.normalize_repo_ref("git@example.com:org/repo.git") ==
               {:error, :unsupported_repo_ref}

      assert GitRemote.normalize_repo_ref("not-a-repo") == {:error, :unsupported_repo_ref}
    end
  end

  describe "same_repo?/2" do
    test "compares normalized references" do
      assert GitRemote.same_repo?("git@github.com:tacobobit/symphony.git", "tacobobit/symphony")
      assert GitRemote.same_repo?("Tacobobit/Symphony", "https://github.com/tacobobit/symphony")
      refute GitRemote.same_repo?("openai/symphony", "tacobobit/symphony")
    end
  end
end
