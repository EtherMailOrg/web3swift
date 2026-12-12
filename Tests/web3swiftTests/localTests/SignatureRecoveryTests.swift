import Foundation
import XCTest
@testable import Web3Core
import web3swift

final class SignatureRecoveryTests: XCTestCase {
    private let message = Data("Some data".utf8)
    private let signer = "0x2c7536e3605d9c16a7a3d7b1898e529396a65c23"
    private let signatureHex = "0xb91467e570a6466aa9e9876cbcd013baba02900b8979d43fe208a4a4f339f5fd" +
        "6007e74cd82e037b800186422fc2da167c747ef045e5d18a5f5d4300f8e1a0291c"

    func testRestoredV3KeystoreSignsPersonalMessage() throws {
        let password = UUID().uuidString
        let original = try XCTUnwrap(EthereumKeystoreV3(password: password))
        let account = try XCTUnwrap(original.addresses?.first)
        let serialized = try XCTUnwrap(original.serialize())
        let restored = try XCTUnwrap(EthereumKeystoreV3(serialized))
        let signature = try XCTUnwrap(Web3Signer.signPersonalMessage(message,
                                                                     keystore: restored,
                                                                     account: account,
                                                                     password: password))
        XCTAssertEqual(Utilities.personalECRecover(message, signature: signature), account)
    }

    func testPersonalRecoveryPreservesSupportedEncodings() throws {
        let signature = try XCTUnwrap(Data.fromHex(signatureHex))
        for recoveryByte: UInt8 in [1, 28, 32, 36] {
            let encoded = signature.dropLast() + Data([recoveryByte])
            let recovered = Utilities.personalECRecover(message, signature: encoded)
            XCTAssertEqual(recovered?.address.lowercased(), signer)
        }
    }

    func testParserChecksRecoveryByteBeforeCallingNativeCode() throws {
        let signature = try XCTUnwrap(Data.fromHex(signatureHex))
        for recoveryByte in UInt8.min...UInt8.max {
            let encoded = signature.dropLast() + Data([recoveryByte])
            let supported = recoveryByte <= 3 || (27...38).contains(recoveryByte)
            XCTAssertEqual(SECP256K1.parseSignature(signature: encoded) != nil, supported, "v = \(recoveryByte)")
        }
    }

    func testPersonalRecoveryRejectsInvalidSignatures() throws {
        let signature = try XCTUnwrap(Data.fromHex(signatureHex))
        for invalid in [Data(), signature.dropLast(), signature + Data([0]), signature.dropLast() + Data([255])] {
            XCTAssertNil(Utilities.personalECRecover(message, signature: invalid))
        }
    }

    func testSignatureSlicePreservesFieldsAndSigner() throws {
        let signature = try XCTUnwrap(Data.fromHex(signatureHex))
        let slice = (Data(repeating: 0, count: 80) + signature).dropFirst(80)
        XCTAssertNotEqual(slice.startIndex, 0)
        let fields = try XCTUnwrap(SECP256K1.unmarshalSignature(signatureData: slice))
        XCTAssertEqual(Utilities.marshalSignature(unmarshalledSignature: fields), signature)
        let utilityFields = try XCTUnwrap(Utilities.unmarshalSignature(signatureData: slice))
        XCTAssertEqual(Utilities.marshalSignature(unmarshalledSignature: utilityFields), signature)
        XCTAssertEqual(Utilities.personalECRecover(message, signature: slice)?.address.lowercased(), signer)

        let url = try XCTUnwrap(URL(string: "https://rpc.invalid"))
        let web3 = Web3(provider: Web3HttpProvider(url: url, network: .Mainnet))
        XCTAssertEqual(web3.browserFunctions.personalECRecover(message, signature: slice), signer)
    }

    func testMessageSliceHashesLikeItsBytes() throws {
        let bytes = Data(repeating: 42, count: 64)
        let slice = (Data([0]) + bytes).dropFirst()
        XCTAssertNotEqual(slice.startIndex, 0)
        XCTAssertEqual(Utilities.hashPersonalMessage(slice), try XCTUnwrap(Utilities.hashPersonalMessage(bytes)))
    }
}
