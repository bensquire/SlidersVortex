import Foundation

// Test helpers for reading and parsing the repo's own source files.
//
// The scene lives in Resources/vortex.html as inline <script> blocks: GLSL
// shader sources plus the JS that wires them to buffers and uniforms. WebGL
// reports a mis-wiring (a program naming a shader that no longer exists, a
// cached uniform the shader stopped declaring, an attribute list that
// disagrees with the vertex stride) only at runtime, as a black screen. All
// of it is statically checkable from the file text, which is what these
// helpers exist to do.

/// Repo paths resolved from this file's location, so tests read the real
/// working-tree sources without SwiftPM resource-bundle plumbing.
enum Repo {
    static let root =
        URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // VortexTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // repo root

    static func text(_ relativePath: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(relativePath), encoding: .utf8)
    }

    static func plist(_ relativePath: String) throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent(relativePath))
        let parsed = try PropertyListSerialization.propertyList(from: data, format: nil)
        return parsed as? [String: Any] ?? [:]
    }
}

/// All capture groups of every match of `pattern` in `text`; group 0 first.
func regexMatches(_ pattern: String, in text: String) -> [[String]] {
    let regex = try! NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators])
    let subject = text as NSString
    let range = NSRange(location: 0, length: subject.length)
    return regex.matches(in: text, range: range).map { match in
        (0..<match.numberOfRanges).map { group in
            let groupRange = match.range(at: group)
            return groupRange.location == NSNotFound ? "" : subject.substring(with: groupRange)
        }
    }
}

/// A parsed view of Resources/vortex.html.
struct VortexHTML {
    let text: String

    /// Shader `<script>` blocks, keyed by element id (e.g. "vs-bg").
    let shaderSources: [String: String]

    /// JS program variables mapped to the shader ids they were built from,
    /// e.g. "progBg" -> (vs: "vs-bg", fs: "fs-bg").
    let programs: [String: (vs: String, fs: String)]

    init() throws {
        text = try Repo.text("Resources/vortex.html")

        var sources: [String: String] = [:]
        let scriptPattern = #"<script id="([^"]+)" type="x-shader/[^"]*">(.*?)</script>"#
        for match in regexMatches(scriptPattern, in: text) {
            sources[match[1]] = match[2]
        }
        shaderSources = sources

        var built: [String: (vs: String, fs: String)] = [:]
        let programPattern =
            #"(?:const|let|var)\s+(prog[A-Za-z0-9_]*)\s*=\s*program\(\s*'([^']+)'\s*,\s*'([^']+)'\s*\)"#
        for match in regexMatches(programPattern, in: text) {
            built[match[1]] = (vs: match[2], fs: match[3])
        }
        programs = built
    }

    /// GLSL declarator names for one storage qualifier, flattened across
    /// comma-separated declarators and stripped of any array suffix, so
    /// `uniform vec4 uShocks[4];` yields "uShocks".
    func declaredNames(qualifier: String, inShader id: String) -> Set<String> {
        guard let source = shaderSources[id] else { return [] }
        var names: Set<String> = []
        for match in regexMatches(#"(?m)^\s*\#(qualifier)\s+\w+\s+([^;]+);"#, in: source) {
            for declarator in match[1].split(separator: ",") {
                let name = declarator.trimmingCharacters(in: .whitespacesAndNewlines)
                names.insert(String(name.prefix(while: { $0 != "[" })))
            }
        }
        return names
    }

    /// String literals of a JS array declaration, e.g. `const PT_NAMES = [...]`.
    func stringArray(named name: String) -> [String] {
        let declaration = regexMatches(#"(?:const|let|var)\s+\#(name)\s*=\s*\[(.*?)\]"#, in: text)
        guard let body = declaration.first?[1] else { return [] }
        return regexMatches(#"'([^']*)'"#, in: body).map { $0[1] }
    }

    /// Integer value of a JS numeric constant, e.g. `const PT_STRIDE = 12;`.
    func intConstant(named name: String) -> Int? {
        let declaration = regexMatches(#"(?:const|let|var)\s+\#(name)\s*=\s*(\d+)"#, in: text)
        return declaration.first.flatMap { Int($0[1]) }
    }

    /// Uniform names read back through a program's location cache, as
    /// (program variable, uniform name) pairs. Array subscripts are stripped
    /// so `progStreak._u('uShocks[0]')` resolves against `uniform vec4
    /// uShocks[4]`.
    var cachedUniformReferences: [(program: String, uniform: String)] {
        regexMatches(#"(prog[A-Za-z0-9_]*)\._u\(\s*'([^']+)'\s*\)"#, in: text).map {
            (program: $0[1], uniform: String($0[2].prefix(while: { $0 != "[" })))
        }
    }
}
