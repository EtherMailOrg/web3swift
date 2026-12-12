# EtherMail maintenance

This fork is maintained on `main`. The SwiftPM runtime and relevant tests follow [web3swift 3.4.0](https://github.com/web3swift-team/web3swift/tree/1066e2c7467c60ece7aa5c28b92a2eb827b7de6f). The fork retains the Xcode 27 compatibility work originally merged on top of 3.3.2:

- [PR #910](https://github.com/web3swift-team/web3swift/pull/910): give the HTTP request helper a distinct name and validate the HTTP response type.
- [PR #918](https://github.com/web3swift-team/web3swift/pull/918): replace ambiguous byte-array accesses in HD wallet derivation.

The merge commits retain both contributors' original history. The upstream license and attribution are unchanged.

EtherMail's wallet validation and WalletConnect provider both use `Utilities.personalECRecover`. The utility and browser recovery paths use the same validated signature parser. Unsupported recovery bytes return `nil` before reaching native code, and message and signature slices need not start at index zero. The [web3.js recovery example](https://web3js.readthedocs.io/en/v1.10.0/web3-eth-accounts.html#recover) supplies the offline signer fixture. The Etherscan V2 transport uses the same HTTP response validation as JSON-RPC.

When updating the app, resolve `secp256k1.swift` in the 0.17.x series instead of 0.10.x. The package still ships the native `Bridge` and `wk.bridge.min.js`, but no longer supplies `browser.js` or `browser.min.js`. A web view that injects either legacy provider needs its own replacement. Imported V3 and BIP32 keystores with excessive derivation costs are now rejected.

## Regression checks

The Xcode 27 compatibility workflow runs offline wallet, HTTP, ABI and payment tests. Its dependency fixture at `.github/compatibility/Package.resolved` pins BigInt 5.4.1, CryptoSwift 1.5.1, and secp256k1.swift 0.17.0.

Run the same checks locally with Xcode 27 selected:

```sh
cp .github/compatibility/Package.resolved Package.resolved
swift test --force-resolved-versions --jobs 3 --filter 'localTests\.(BIP32KeystoreTests|BIP32MnemonicPhraseStringTests|BIP32MnemonicPhraseStringArrayTests|BIP39Tests|BIP44Tests|BIP44ErrorTests|HDversionTest|HTTPCompatibilityTests|SignatureRecoveryTests|Secp256k1ValidationTests|KeystoreDerivationLimitsTests|APIRequestHTTPResponseTests|EtherscanTransactionCheckerTests|ABIEncoderTest|EIP681Tests|EIP712Tests|EIP712TypedDataPayloadTests)'
```

The selected suites do not require a blockchain node or external RPC access. The remaining upstream suites keep their existing setup requirements.

## Updating the fork

1. Review changes from upstream `develop` and merge them into `main`.
2. Keep the dependency fixture aligned with the app when updating dependency versions.
3. Run the compatibility checks and the app's simulator build.
4. Resolve the app's `main` branch dependency and rebuild before shipping updates.

Upstream release tags retain their original meaning. The app tracks this fork's `main` branch for fork-specific fixes.
