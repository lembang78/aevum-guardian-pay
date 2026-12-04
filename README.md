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

Day 1 (3 Dec 2026): scaffold + contract + tests. Deployment addresses and demo
logs are added as they are verified on Aevum Testnet.

## License

MIT. Uses Foundry (forge-std, MIT/Apache-2.0).
