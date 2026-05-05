/**
 * TS helpers for signing Slipless Permit2 messages.
 */

import {
  type Address,
  type Hex,
  type WalletClient,
  type TypedDataDomain,
  hashTypedData,
} from "viem";

export const PERMIT2_DOMAIN_NAME = "Slipless Permit2";
export const PERMIT2_DOMAIN_VERSION = "1";

export const PERMIT_TRANSFER_FROM_TYPES = {
  PermitTransferFrom: [
    { name: "permitted", type: "TokenPermissions" },
    { name: "spender", type: "address" },
    { name: "nonce", type: "uint256" },
    { name: "deadline", type: "uint256" },
  ],
  TokenPermissions: [
    { name: "token", type: "address" },
    { name: "amount", type: "uint256" },
  ],
} as const;

export interface DomainCtx {
  chainId: number;
  permit2Contract: Address;
}

export interface PermitTransferFrom {
  permitted: { token: Address; amount: bigint };
  spender: Address;
  nonce: bigint;
  deadline: bigint;
}

export function buildDomain(ctx: DomainCtx): TypedDataDomain {
  return {
    name: PERMIT2_DOMAIN_NAME,
    version: PERMIT2_DOMAIN_VERSION,
    chainId: ctx.chainId,
    verifyingContract: ctx.permit2Contract,
  };
}

export function hashPermit(permit: PermitTransferFrom, ctx: DomainCtx): Hex {
  return hashTypedData({
    domain: buildDomain(ctx),
    types: PERMIT_TRANSFER_FROM_TYPES,
    primaryType: "PermitTransferFrom",
    message: permit,
  });
}

export async function signPermit(
  wallet: WalletClient,
  permit: PermitTransferFrom,
  ctx: DomainCtx,
): Promise<Hex> {
  const account = wallet.account;
  if (!account) throw new Error("signPermit: wallet has no account");
  return wallet.signTypedData({
    account,
    domain: buildDomain(ctx),
    types: PERMIT_TRANSFER_FROM_TYPES,
    primaryType: "PermitTransferFrom",
    message: permit,
  });
}

/**
 * Pack a unique nonce. Permit2 uses 256-bit unordered nonces — set bit `i`
 * in word `i >> 8` of the maker's bitmap. Use a randomly-derived nonce per
 * permit so cancellations are surgical.
 */
export function randomNonce(): bigint {
  let n = 0n;
  for (let i = 0; i < 8; i++) {
    n = (n << 32n) | BigInt(Math.floor(Math.random() * 2 ** 32));
  }
  return n;
}
