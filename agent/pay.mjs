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

for (const inv of invoices) {
  const amount = BigInt(Math.round(inv.amount * 1e6)); // tUSD8 has 6 decimals
  const invoiceHash = keccak256(toBytes(inv.id));
  try {
    const hash = await wallet.writeContract({
      address: vaultAddress, abi, functionName: "payInvoice",
      args: [inv.vendor, amount, invoiceHash],
    });
    const receipt = await pub.waitForTransactionReceipt({ hash });
    console.log(`PAID    ${inv.id}  ${inv.amount} tUSD8 -> ${inv.vendor}  tx ${hash}  status ${receipt.status}`);
  } catch (err) {
    let reason = "unknown";
    try {
      let node = err, data;
      while (node && !data) { data = node.data || node.cause?.data; node = node.cause; }
      if (data && typeof data === "string" && data.startsWith("0x")) {
        reason = decodeErrorResult({ abi, data }).errorName;
      } else if (err?.cause?.errorName) reason = err.cause.errorName;
    } catch {}
    if (reason === "unknown" && err?.shortMessage) reason = err.shortMessage;
    console.log(`REFUSED ${inv.id}  ${inv.amount} tUSD8 -> ${inv.vendor}  reason ${reason}`);
  }
}
