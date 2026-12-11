// Reproduction for friction item 17 (not part of any PR).
// Uses the real stellar-sdk Spec + the same errorTypes mapping and Err that
// AssembledTransaction.parseError uses, then Caatinga's normalizeSimulationValue.
import { describe, expect, it } from "vitest";
import { contract, xdr } from "@stellar/stellar-sdk";
import { normalizeSimulationValue } from "./transaction-simulate.js";

function errorFor(doc: string, code: number) {
  const spec = new contract.Spec([
    xdr.ScSpecEntry.scSpecEntryUdtErrorEnumV0(
      new xdr.ScSpecUdtErrorEnumV0({
        doc: "",
        lib: "",
        name: "Error",
        cases: [
          new xdr.ScSpecUdtErrorEnumCaseV0({ doc: "", name: "NotReleased", value: 1 }),
          new xdr.ScSpecUdtErrorEnumCaseV0({ doc, name: "AlreadyClaimed", value: code }),
        ],
      })
    ),
  ]);
  // exactly what contract.Client does (lib/esm/contract/client.js)
  const errorTypes = spec.errorCases().reduce(
    (acc, c) => ({ ...acc, [c.value()]: { message: c.doc().toString() } }),
    {} as Record<number, { message: string }>
  );
  // exactly what AssembledTransaction.parseError returns for "Error(Contract, #3)"
  return new contract.Err(errorTypes[code]);
}

describe("friction 17: contract error without a doc comment", () => {
  it("with a doc comment the message names the error", () => {
    expect(() => normalizeSimulationValue(errorFor("Heir already claimed", 3), "vault", "claim")).toThrow(
      /Heir already claimed/
    );
  });

  it("without a doc comment the code and the variant are both lost", () => {
    let thrown: unknown;
    try {
      normalizeSimulationValue(errorFor("", 3), "vault", "claim");
    } catch (e) {
      thrown = e;
    }
    const err = thrown as { message: string; code: string; cause?: unknown };
    console.log("message:", JSON.stringify(err.message));
    console.log("code:   ", err.code);
    console.log("cause:  ", JSON.stringify(err.cause));
    expect(err.message).toMatch(/#3|AlreadyClaimed/); // fails on main
  });
});
