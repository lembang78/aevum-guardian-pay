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
| Harvest now, decrypt later on RPC traffic | Recorded TLS sessions could later reveal which addresses the agent queried | Prefer hybrid ML-KEM RPC endpoints; Aevum Testnet RPC negotiated X25519MLKEM768 in QDay's 29 Nov 2026 test (via Cloudflare edge). Origin leg and certificates may still be classical, so this is transport hardening only, not PQ signatures | Metadata only; on-chain transfers are public |

Non-goals for the challenge build: mainnet deployment, real funds, ERC-4337
smart-account session keys (documented as roadmap), post-quantum signatures
(Aevum accounts use ECDSA today; ML-DSA-65 is planned for Aevum Testnet in
Q2 2027 and mainnet in Q4 2027 — no PQ signature claims in this build).
Hybrid TLS key agreement noted above is transport-level only and does not
protect signatures or already-recorded traffic.
