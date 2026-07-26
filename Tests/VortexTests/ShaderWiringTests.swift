import XCTest

/// Invariants that WebGL only enforces at runtime, where a violation shows up
/// as a black screensaver rather than an error anyone sees.
final class ShaderWiringTests: XCTestCase {
    func test_everyProgramReferencesADeclaredShaderScript() throws {
        // Arrange
        let html = try VortexHTML()

        // Act
        let dangling = html.programs.flatMap { name, pair in
            [pair.vs, pair.fs]
                .filter { html.shaderSources[$0] == nil }
                .map { "\(name) -> \($0)" }
        }

        // Assert
        XCTAssertFalse(html.programs.isEmpty, "no program() calls were parsed")
        XCTAssertEqual(dangling, [], "program() names a <script> block that does not exist")
    }

    func test_everyShaderScriptIsUsedByAProgram() throws {
        // Arrange
        let html = try VortexHTML()
        let used = Set(html.programs.values.flatMap { [$0.vs, $0.fs] })

        // Act
        let orphaned = Set(html.shaderSources.keys).subtracting(used).sorted()

        // Assert
        XCTAssertEqual(orphaned, [], "shader block is compiled into no program — dead code")
    }

    func test_everyCachedUniformIsDeclaredByItsProgram() throws {
        // Arrange
        let html = try VortexHTML()

        // Act
        let undeclared = html.cachedUniformReferences.filter { reference in
            guard let pair = html.programs[reference.program] else { return true }
            let declared = html.declaredNames(qualifier: "uniform", inShader: pair.vs)
                .union(html.declaredNames(qualifier: "uniform", inShader: pair.fs))
            return !declared.contains(reference.uniform)
        }

        // Assert
        XCTAssertFalse(html.cachedUniformReferences.isEmpty, "no _u() lookups were parsed")
        XCTAssertEqual(
            undeclared.map { "\($0.program)._u('\($0.uniform)')" }, [],
            "uniform is cached in JS but not declared by either shader stage")
    }

    func test_streakAttributeListMatchesShaderAndStride() throws {
        // Arrange
        let html = try VortexHTML()
        let names = html.stringArray(named: "STREAK_NAMES")

        // Act
        let declared = html.declaredNames(qualifier: "attribute", inShader: "vs-streak")

        // Assert — the JS list defines the interleaved buffer layout, so its
        // order and length are what vertexAttribPointer offsets are built from.
        XCTAssertEqual(Set(names), declared, "STREAK_NAMES disagrees with vs-streak attributes")
        XCTAssertEqual(names.count, html.intConstant(named: "STREAK_STRIDE"))
    }

    func test_pointAttributeListMatchesShaderAndStride() throws {
        // Arrange
        let html = try VortexHTML()
        let names = html.stringArray(named: "PT_NAMES")

        // Act
        let declared = html.declaredNames(qualifier: "attribute", inShader: "vs-pt")

        // Assert
        XCTAssertEqual(Set(names), declared, "PT_NAMES disagrees with vs-pt attributes")
        XCTAssertEqual(names.count, html.intConstant(named: "PT_STRIDE"))
    }

    func test_fragmentVaryingsAreAllSuppliedByTheVertexStage() throws {
        // Arrange
        let html = try VortexHTML()

        // Act — a varying the fragment stage reads but the vertex stage never
        // writes is a link error; the reverse is merely an unused output.
        let unsupplied = html.programs.flatMap { name, pair -> [String] in
            let produced = html.declaredNames(qualifier: "varying", inShader: pair.vs)
            let consumed = html.declaredNames(qualifier: "varying", inShader: pair.fs)
            return consumed.subtracting(produced).sorted().map { "\(name): \($0)" }
        }

        // Assert
        XCTAssertEqual(unsupplied, [], "fragment shader reads a varying its vertex shader never sets")
    }

    func test_sceneLoadsNoResourcesOverTheNetwork() throws {
        // Arrange — a screensaver runs at the login window and on machines
        // that may be offline, so the HTML has to be entirely self-contained.
        let html = try VortexHTML()
        let forbidden = ["http://", "https://", "@import", "fetch(", "XMLHttpRequest"]

        // Act
        let found = forbidden.filter { html.text.contains($0) }

        // Assert
        XCTAssertEqual(found, [], "vortex.html references an external resource")
    }
}
