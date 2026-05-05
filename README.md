<div align="center">
  <a href="https://slipless.xyz">
    <img src=".github/logo.svg" width="140" alt="Slipless" />
  </a>
</div>

<h1 align="center">@slipless/permit2</h1>

<p align="center"><strong>EIP-712 signed token allowances. One signature, one transfer, no per-token approvals.</strong></p>

<p align="center">
  <a href="https://github.com/slipless-dex/permit2/actions"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/slipless-dex/permit2/ci.yml?branch=main&style=flat-square&color=5cd8ff&label=ci"></a>
  <a href="LICENSE"><img alt="License" src="https://img.shields.io/badge/license-MIT-ff6bdb?style=flat-square"></a>
  
</p>

<p align="center">
  <a href="https://slipless.xyz">Site</a> &middot;
  <a href="https://app.slipless.xyz">App</a> &middot;
  <a href="https://docs.slipless.xyz">Docs</a> &middot;
  <a href="https://twitter.com/slipless">Twitter</a>
</p>

---

Signed-message token allowances. Slipless port of Permit2 — a user signs a typed-data message, any contract can pull that exact amount once. Removes the per-token `approve` step from one-shot flows.

```ts
import { signPermit, randomNonce, type PermitTransferFrom } from "@slipless/permit2";

const permit: PermitTransferFrom = {
  permitted: { token: USDC, amount: 1_000_000_000n }, // 1 000 USDC
  spender: UNIVERSAL_ROUTER,
  nonce: randomNonce(),
  deadline: BigInt(Math.floor(Date.now() / 1000) + 1800), // 30 min
};
const signature = await signPermit(wallet, permit, { chainId, permit2Contract });
```

The router then calls `Permit2.permitTransferFrom(permit, owner, to, amount, signature)` to pull the tokens. Nonces are unordered (256-bit bitmap) so cancellations are O(1).

## License

MIT © Slipless Labs
