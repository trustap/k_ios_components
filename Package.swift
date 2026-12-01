// swift-tools-version: 5.9
// Trustap Components for iOS, as prebuilt XCFrameworks: the manifest of a
// binary release, and what a partner pastes into its own package (for
// example a Flutter plugin's `ios/<plugin>/Package.swift`).
//
// A template: scripts/build-xcframework.sh builds the zips, and the release
// step replaces each @NAME@ placeholder below (RELEASING.md, "Binary
// distribution"):
//   VERSION                TrustapVersion.current, BUILD_INFO's `version`
//   BASE_URL               the https directory holding this version's zips:
//                          https://raw.githubusercontent.com/<owner>/<repo>/<version>
//                          (the zips are at the root of the release's tag)
//   CORE_CHECKSUM          TrustapCore.xcframework.zip's line in checksums.txt
//   COMPONENTS_CHECKSUM    TrustapComponents.xcframework.zip's line
//   STRIPE_PACKAGE_URL     BUILD_INFO's `stripe_package_url`
//   STRIPE_PACKAGE         that URL's SwiftPM identity: its last path
//                          component without `.git`, lowercased (stripe-ios,
//                          stripe-ios-spm)
//   STRIPE_VERSION         BUILD_INFO's `stripe_version`
//
// A binary target cannot declare dependencies, so the product is a wrapper
// target: it depends on both frameworks and on Stripe, at exactly the version
// the frameworks were built against. TrustapComponents is a static framework
// compiled against that Stripe's layout; the app must resolve the same
// Stripe package and version (one that also ships Stripe, e.g. through
// flutter_stripe, has to pin the same one).
//
// This release: TrustapComponents 1.1.0, against https://github.com/stripe/stripe-ios
// 25.14.0.
import PackageDescription

let base = "https://raw.githubusercontent.com/trustap/k_ios_components/1.1.0"

let package = Package(
    name: "TrustapComponents",
    platforms: [.iOS(.v16)],
    products: [
        .library(name: "TrustapComponents", targets: ["TrustapComponentsWrapper"]),
    ],
    dependencies: [
        .package(url: "https://github.com/stripe/stripe-ios", exact: "25.14.0"),
    ],
    targets: [
        .binaryTarget(
            name: "TrustapCore",
            url: "\(base)/TrustapCore.xcframework.zip",
            checksum: "430d1044bfd88db7a971516225da2b43e06ad8c658080b52e58f0f29c2265a3e"
        ),
        .binaryTarget(
            name: "TrustapComponents",
            url: "\(base)/TrustapComponents.xcframework.zip",
            checksum: "2890a6793bcc19cfeec550989de0555d47dcb507cd6896e1fb2e5fe709853e27"
        ),
        // One empty source file (Sources/TrustapComponentsWrapper/Wrapper.swift):
        // it only links the frameworks and Stripe into the app. Apps import
        // TrustapComponents, never the wrapper.
        .target(
            name: "TrustapComponentsWrapper",
            dependencies: [
                "TrustapCore",
                "TrustapComponents",
                .product(name: "StripePaymentSheet", package: "stripe-ios"),
                .product(name: "StripeConnect", package: "stripe-ios"),
            ]
        ),
    ]
)
