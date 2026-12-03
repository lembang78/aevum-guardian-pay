// Aevum Guardian Pay — agent runner.
// Reads invoices.json, pays each via GuardianVault.payInvoice with the scoped
// session key, and logs PAID / REFUSED with the contract's custom error name.
// The agent performs NO cap or allowlist checks of its own: every refusal
// must come from the contract, which is the point of the demo.
//
// Env: AEVUM_RPC_URL, VAULT_ADDRESS, AGENT_PRIVATE_KEY (throwaway testnet only).
// Usage: node pay.mjs [invoices.json]
import { readFileSync } from "node:fs";
import { createPublicClient, createWalletClient, http, keccak256, toBytes, decodeErrorResult } from "viem";
import { privateKeyToAccount } from "viem/accounts";

const rpcUrl = process.env.AEVUM_RPC_URL || "https://rpc-test.qday.info";
const vaultAddress = process.env.VAULT_ADDRESS;
const pk = process.env.AGENT_PRIVATE_KEY;
if (!vaultAddress || !pk) {
  console.error("Set VAULT_ADDRESS and AGENT_PRIVATE_KEY (throwaway testnet only).");
  process.exit(1);
}

const abi = [
  {
    type: "function", name: "payInvoice", stateMutability: "nonpayable",
    inputs: [
      { name: "vendor", type: "address" },
      { name: "amount", type: "uint256" },
      { name: "invoiceHash", type: "bytes32" },
    ], outputs: [],
  },
  { type: "error", name: "NotAgent", inputs: [] },
  { type: "error", name: "Revoked", inputs: [] },
  { type: "error", name: "SessionExpired", inputs: [] },
  { type: "error", name: "NotAllowlisted", inputs: [] },
  { type: "error", name: "OverPerTxCap", inputs: [] },
  { type: "error", name: "OverDailyCap", inputs: [] },
  { type: "error", name: "InvoiceReplayed", inputs: [] },
  { type: "error", name: "ZeroAmount", inputs: [] },
];

const file = process.argv[2] || new URL("./invoices.json", import.meta.url).pathname;
const invoices = JSON.parse(readFileSync(file, "utf8"));

const account = privateKeyToAccount(pk);
const pub = createPublicClient({ transport: http(rpcUrl) });
const wallet = createWalletClient({ account, transport: http(rpcUrl) });

function decodeReason(err) {
  try {
    let node = err;
    while (node) {
      const d = node.data;
      if (d && typeof d === "object" && d.errorName) return d.errorName;
      if (d && typeof d === "string" && d.startsWith("0x") && d.length >= 10) {
        return decodeErrorResult({ abi, data: d }).errorName;
      }
      if (node.errorName) return node.errorName;
      node = node.cause;
    }
  } catch {}
  return err?.shortMessage || "unknown";
}

for (const inv of invoices) {
  const amount = BigInt(Math.round(inv.amount * 1e6)); // tUSD8 has 6 decimals
  const invoiceHash = keccak256(toBytes(inv.id));
  const args = [inv.vendor, amount, invoiceHash];
  // Simulate first so viem decodes the contract's custom error by name.
  // The simulation decides nothing: the real transaction is still sent below
  // so every refusal is proven on-chain, not by agent-side checks.
  let simReason = null;
  try {
    await pub.simulateContract({ account, address: vaultAddress, abi, functionName: "payInvoice", args });
  } catch (err) {
    simReason = decodeReason(err);
  }
  try {
    const hash = await wallet.writeContract({
      address: vaultAddress, abi, functionName: "payInvoice", args,
      ...(simReason ? { gas: 200000n } : {}), // force the revert on-chain for the audit trail
    });
    const receipt = await pub.waitForTransactionReceipt({ hash });
    if (receipt.status === "success") {
      console.log(`PAID    ${inv.id}  ${inv.amount} tUSD8 -> ${inv.vendor}  tx ${hash}  status success`);
    } else {
      console.log(`REFUSED ${inv.id}  ${inv.amount} tUSD8 -> ${inv.vendor}  reason ${simReason || "reverted"}  tx ${hash}`);
    }
  } catch (err) {
    console.log(`REFUSED ${inv.id}  ${inv.amount} tUSD8 -> ${inv.vendor}  reason ${simReason || decodeReason(err)}`);
  }
}
