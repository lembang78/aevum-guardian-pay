# Aevum Guardian Pay

An AI invoice-paying agent for the QDay Aevum Testnet with on-chain spending
limits: a scoped session key can only pay allowlisted vendors (Confirmation of
Payee) in tUSD8, within per-transaction and daily caps, before expiry — and the
owner can revoke it in one transaction. Every refusal comes from the contract,
not from agent-side checks.

Built for **Aevum Builder Challenge #1** (QDay / PQA Labs) — Invoice Payments,
Confirmation of Payee, Native AI Assistants.

## What is new in this build

The security pattern (allowlist + caps + expiry + revoke + audit events) is
adapted from the author's QoreChain PQ Guardian Agent concept. Everything here
is new code written during the 16 Nov – 11 Dec 2026 build window for Aevum:
`GuardianVault.sol`, the tUSD8 payment flow, Foundry tests, and the viem agent.
No post-quantum signature claims are made on Aevum (standard EVM, ECDSA today).

Transport note (not a signature claim): QDay's 29 Nov 2026 test of 10 public
chain endpoints found the Aevum Testnet RPC negotiated hybrid X25519MLKEM768
TLS key agreement (via Cloudflare edge), while account signatures remain ECDSA
today — ML-DSA-65 accounts are planned for Aevum Testnet in Q2 2027 and mainnet
in Q4 2027. See https://qday.io/news/harvest-now-decrypt-later .

## Network

- Aevum Testnet, chain ID **44005**, RPC `https://rpc-test.qday.info`
  (hybrid X25519MLKEM768 TLS key agreement per QDay's 29 Nov 2026 test, via
  Cloudflare edge; signatures ECDSA)
- Explorer: https://explorer-test.qday.info
- Gas: tQDAY from https://faucet.qday.info (5 per 24h per address)
- tUSD8 (ERC-20, 6 decimals): `0x456569838f1d43009A91ebA4263147Afd7233483`

## Run the tests

```bash
forge test -vv
```

## Deploy (testnet throwaway only)

Copy `.env.example` to `.env`, fill with **throwaway testnet keys only**, then:

```bash
forge script script/Deploy.s.sol --rpc-url https://rpc-test.qday.info --broadcast
```

Never use mainnet keys or real funds. Never commit `.env`.

## Demo flow

Two invoice sets ship in `agent/`:

- `invoices.example.json` — full-size demo (deposit 100, policy 10/tx, 25/day)
  for when the web faucet (5 tQDAY + tUSD8) is reachable.
- `invoices.faucet5.json` — scaled demo for the Discord faucet's 5 tUSD8
  (deposit 5, policy 2/tx, 4/day): pay 1.5 → try 3 (`OverPerTxCap`) → pay 2 →
  try 1 (`OverDailyCap`) → stranger 0.5 (`NotAllowlisted`) → revoke (`Revoked`).

Either way the sequence is: owner deposits and sets policy + allowlist, the
agent pays within caps, over-cap and non-allowlisted attempts revert with named
custom errors, and a revoked session key can pay nothing. Local proof (mock
token, anvil): `docs/local-demo-log.txt`.

## Status

Day 1 (3 Dec 2026): scaffold + contract + tests.

**Deployed on Aevum Testnet (10 Dec 2026)** — GuardianVault:
[`0x5874acd58853c419d3ef09fa52a18ebf6b5bb53a`](https://explorer-test.qday.info/address/0x5874acd58853c419d3ef09fa52a18ebf6b5bb53a)
(deploy tx [`0x331afc3d…e87b2`](https://explorer-test.qday.info/tx/0x331afc3d5f202adc42e2705b0cca5beb3b44eed0f73d7193d926547d079e87b2)).

On-chain demo run with the Discord faucet's 5 tUSD8 (deposit 5, policy 2/tx,
4/day, vendors `0x…01` hosting / `0x…02` api). Every refusal is a real
reverted transaction from the contract, not an agent-side check:

| Step | Result | Tx |
| --- | --- | --- |
| Deposit 5 tUSD8 | success | [`0x7cbee1c0…e47b`](https://explorer-test.qday.info/tx/0x7cbee1c0c75279b5ec614c645aa577d69ade6487daae3c126b3526d929eeb47b) |
| Pay hosting 1.5 | **PAID** | [`0xf7b847f0…fafc`](https://explorer-test.qday.info/tx/0xf7b847f04eebb9e708b8ec7b7bb15006799930b131d441f529a917f4386ffafc) |
| Pay 3 (over per-tx cap) | REFUSED `OverPerTxCap` | [`0x101f0767…aee3`](https://explorer-test.qday.info/tx/0x101f0767336d06f4130c5afbc845d810618d3c71b5dea69a10578c6bba89aee3) |
| Pay api credits 2 | **PAID** | [`0x842b9de2…d264f`](https://explorer-test.qday.info/tx/0x842b9de28003de237b67b01e5e1abee6c4c6f3f02d9ca20c3bcb9be707fc264f) |
| Pay 1 (over daily cap) | REFUSED `OverDailyCap` | [`0x246aa39b…dd1d`](https://explorer-test.qday.info/tx/0x246aa39bd5cc9287d550508438353a3f515c22180b77ce50450e6f758663dd1d) |
| Pay stranger 0.5 | REFUSED `NotAllowlisted` | [`0x01f798b8…f10`](https://explorer-test.qday.info/tx/0x01f798b8c41f208140a895f384346aab3be253a439cf08eb655ea1d0fdec5f10) |
| Owner revokes session key | success | [`0x2514c079…eed6`](https://explorer-test.qday.info/tx/0x2514c0792edf84222f56bd3437f9cd028496f611d7efa0a1814d4bc9f045eed6) |
| Pay after revoke | REFUSED `Revoked` | [`0x014363ba…1100`](https://explorer-test.qday.info/tx/0x014363ba2c25657edb863f61c09aaacf670297471c1f8fd7dbe52e2be0911100) |

Final balances: vault 1.5 tUSD8, vendor `0x…01` 1.5 tUSD8, vendor `0x…02`
2 tUSD8. Full log: `docs/aevum-demo-log.txt`.

## License

MIT. Uses Foundry (forge-std, MIT/Apache-2.0).
