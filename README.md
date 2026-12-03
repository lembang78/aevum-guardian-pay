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
No post-quantum claims are made on Aevum (standard EVM).

## Network

- Aevum Testnet, chain ID **44005**, RPC `https://rpc-test.qday.info`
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

1. Owner deposits 100 tUSD8, sets policy 10/tx, 25/day, 24h expiry, allowlists 2 vendors.
2. Agent pays hosting invoice 8 tUSD8 → PAID.
3. Agent tries 50 tUSD8 → REVERT `OverPerTxCap`.
4. Agent pays API credits 10 tUSD8 → PAID (total 18).
5. Agent tries 9 tUSD8 → REVERT `OverDailyCap`.
6. Agent tries a non-allowlisted address → REVERT `NotAllowlisted`.
7. Owner revokes → next payment REVERT `Revoked`.

## Status

Day 1 (3 Dec 2026): scaffold + contract + tests. Deployment addresses and demo
logs are added as they are verified on Aevum Testnet.

## License

MIT. Uses Foundry (forge-std, MIT/Apache-2.0).
