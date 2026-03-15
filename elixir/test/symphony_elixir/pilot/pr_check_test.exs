defmodule SymphonyElixir.Pilot.PrCheckTest do
  use ExUnit.Case, async: true

  alias SymphonyElixir.Pilot.PrCheck

  test "returns metadata when gh output matches expected values" do
    runner = fn _args ->
      {
        ~s({"number":2,"url":"https://github.com/tacobobit/symphony/pull/2","state":"OPEN","headRefName":"bob/feature","baseRefName":"main"}),
        0
      }
    end

    assert {:ok, metadata} =
             PrCheck.run(
               [repo: "tacobobit/symphony", number: 2, head: "bob/feature", base: "main"],
               runner
             )

    assert metadata["url"] == "https://github.com/tacobobit/symphony/pull/2"
    assert metadata["state"] == "OPEN"
  end

  test "returns mismatch error when head does not match" do
    runner = fn _args ->
      {
        ~s({"number":2,"url":"https://github.com/tacobobit/symphony/pull/2","state":"OPEN","headRefName":"bob/other","baseRefName":"main"}),
        0
      }
    end

    assert {:error, {:mismatch, :head, "bob/feature", "bob/other"}} =
             PrCheck.run(
               [repo: "tacobobit/symphony", number: 2, head: "bob/feature", base: "main"],
               runner
             )
  end

  test "returns mismatch error when state does not match" do
    runner = fn _args ->
      {
        ~s({"number":2,"url":"https://github.com/tacobobit/symphony/pull/2","state":"MERGED","headRefName":"bob/feature","baseRefName":"main"}),
        0
      }
    end

    assert {:error, {:mismatch, :state, "OPEN", "MERGED"}} =
             PrCheck.run(
               [
                 repo: "tacobobit/symphony",
                 number: 2,
                 head: "bob/feature",
                 base: "main",
                 state: "OPEN"
               ],
               runner
             )
  end

  test "returns gh_failed error when command exits non-zero" do
    runner = fn _args -> {"permission denied", 1} end

    assert {:error, {:gh_failed, "permission denied"}} =
             PrCheck.run(
               [repo: "tacobobit/symphony", number: 2, head: "bob/feature", base: "main"],
               runner
             )
  end

  test "returns invalid_json error when gh output cannot be parsed" do
    runner = fn _args -> {"not-json", 0} end

    assert {:error, {:invalid_json, "not-json"}} =
             PrCheck.run(
               [repo: "tacobobit/symphony", number: 2, head: "bob/feature", base: "main"],
               runner
             )
  end
end
