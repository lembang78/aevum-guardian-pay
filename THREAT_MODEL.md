# Threat model — Aevum Guardian Pay

Scope: testnet demo on Aevum (chain 44005) with tUSD8. The vault holds funds;
the agent holds only a scoped session key.

| Threat | Impact if unmitigated | Mitigation in this build | Max loss |
| --- | --- | --- | --- |
| Agent key stolen | Attacker pays vendors until drained | On-chain per-tx + daily caps, allowlist, expiry; owner revoke in 1 tx | Daily cap (25 tUSD8 demo policy) |
| Prompt injection / rogue agent logic | Agent tries arbitrary payments | Contract enforces caps + allowlist; agent has no withdraw path | Daily cap |
| Paying the wrong address (typo, spoofed invoice) | Funds to stranger | Confirmation of Payee: non-allowlisted address reverts `NotAllowlisted` | 0 (reverts) |
| Invoice replay | Same invoice paid twice | `usedInvoice` hash set; replay reverts `InvoiceReplayed` | 0 (reverts) |
| Session key used after window | Late/unauthorized payments | `expiry` check reverts `SessionExpired` | 0 after expiry |
| Owner key compromised | Full vault control | Out of scope for demo; owner is an EOA — use a hardware/multisig owner in production | Vault balance |
| RPC / relayer lies about status | Agent misreports PAID | Agent waits for receipt and logs tx hash; explorer is source of truth | Reporting only |
| Token misbehavior (non-standard ERC-20) | Silent transfer failure | Vault checks boolean return, reverts `TransferFailed` | 0 (reverts) |

Non-goals for the challenge build: mainnet deployment, real funds, ERC-4337
smart-account session keys (documented as roadmap), post-quantum signatures
(Aevum is standard EVM — no PQ claims).
