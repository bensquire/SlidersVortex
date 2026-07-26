import XCTest

/// Invariants across Info.plist, the Swift view, and build.sh. These three
/// agree only by convention, and macOS reports a disagreement by silently
/// refusing to load the screensaver.
final class BundleTests: XCTestCase {
    func test_principalClassMatchesTheObjCExportedView() throws {
        // Arrange
        let plist = try Repo.plist("Resources/Info.plist")
        let source = try Repo.text("Sources/VortexView.swift")

        // Act — ScreenSaverEngine instantiates NSPrincipalClass by ObjC name,
        // which only exists because of the @objc(...) attribute.
        let exported = regexMatches(#"@objc\((\w+)\)"#, in: source).first?[1]

        // Assert
        XCTAssertNotNil(exported, "no @objc(...) export found in VortexView.swift")
        XCTAssertEqual(plist["NSPrincipalClass"] as? String, exported)
    }

    func test_executableNameMatchesTheBuildProduct() throws {
        // Arrange
        let plist = try Repo.plist("Resources/Info.plist")
        let script = try Repo.text("build.sh")

        // Act
        let productName = regexMatches(#"(?m)^NAME="([^"]+)""#, in: script).first?[1]

        // Assert
        XCTAssertNotNil(productName, "build.sh does not define NAME")
        XCTAssertEqual(plist["CFBundleExecutable"] as? String, productName)
    }

    func test_deploymentTargetMatchesTheDeclaredMinimumSystem() throws {
        // Arrange
        let plist = try Repo.plist("Resources/Info.plist")
        let script = try Repo.text("build.sh")

        // Act
        let deploymentTarget = regexMatches(#"(?m)^DEPLOYMENT_TARGET=([0-9.]+)"#, in: script).first?[1]

        // Assert — a binary built for a newer OS than the plist advertises
        // installs happily and then fails to load.
        XCTAssertNotNil(deploymentTarget, "build.sh does not define DEPLOYMENT_TARGET")
        XCTAssertEqual(plist["LSMinimumSystemVersion"] as? String, deploymentTarget)
    }

    func test_bundleIsPackagedAsALoadableBundle() throws {
        // Arrange
        let plist = try Repo.plist("Resources/Info.plist")

        // Act
        let packageType = plist["CFBundlePackageType"] as? String

        // Assert — .saver bundles are BNDL; APPL is silently ignored.
        XCTAssertEqual(packageType, "BNDL")
    }

    func test_sceneResourceLoadedBySwiftIsTheOneBuildShips() throws {
        // Arrange
        let source = try Repo.text("Sources/VortexView.swift")
        let script = try Repo.text("build.sh")

        // Act
        let requested = regexMatches(
            #"forResource:\s*"(\w+)",\s*withExtension:\s*"(\w+)""#, in: source
        ).first

        // Assert
        XCTAssertNotNil(requested, "VortexView.swift does not load a bundled resource")
        let fileName = "\(requested?[1] ?? "").\(requested?[2] ?? "")"
        XCTAssertTrue(
            script.contains("Resources/\(fileName)"),
            "build.sh does not copy \(fileName) into the bundle")
    }
}
