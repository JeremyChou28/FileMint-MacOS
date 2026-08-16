import FileMintCore
import Foundation

enum ValidationError: Error, CustomStringConvertible {
    case assertionFailed(String)
    case processFailed(String)

    var description: String {
        switch self {
        case .assertionFailed(let message):
            return message
        case .processFailed(let message):
            return message
        }
    }
}

func assert(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    if !condition() {
        throw ValidationError.assertionFailed(message)
    }
}

func makeTemporaryFolder() throws -> URL {
    let url = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("FileMintValidator-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

func validateNumberedCreation() throws {
    let folder = try makeTemporaryFolder()
    let template = FileMintDefaultTemplates.all.first { $0.fileExtension == "md" }!
    let creator = FileCreator()

    let first = try creator.createFile(
        from: template,
        in: folder,
        baseName: "Notes",
        conflictResolution: .makeUnique
    )
    let second = try creator.createFile(
        from: template,
        in: folder,
        baseName: "Notes",
        conflictResolution: .makeUnique
    )

    try assert(first.url.lastPathComponent == "Notes.md", "Expected Notes.md")
    try assert(second.url.lastPathComponent == "Notes 2.md", "Expected Notes 2.md")
    try assert(FileManager.default.fileExists(atPath: first.url.path), "First file missing")
    try assert(FileManager.default.fileExists(atPath: second.url.path), "Second file missing")
}

func validateZip(data: Data, fileExtension: String) throws {
    try assert(data.prefix(4) == Data([0x50, 0x4B, 0x03, 0x04]), "\(fileExtension) is not a ZIP file")
    try assert(data.contains(Data("[Content_Types].xml".utf8)), "\(fileExtension) missing content types")

    let folder = try makeTemporaryFolder()
    let url = folder.appendingPathComponent("Blank").appendingPathExtension(fileExtension)
    try data.write(to: url)

    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
    process.arguments = ["-t", url.path]

    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = pipe

    try process.run()
    process.waitUntilExit()

    let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
    if process.terminationStatus != 0 {
        throw ValidationError.processFailed(output)
    }
}

func validatePowerPointSemantics() throws {
    let data = OfficeDocumentFactory.blankPowerPointPresentation()
    let requiredMarkup = [
        "<p:defaultTextStyle>",
        "<p:txStyles>",
        "<a:ea typeface=\"\"/>",
        "<a:cs typeface=\"\"/>",
        "<a:ln w=\"19050\"",
        "<a:effectStyleLst>"
    ]

    for markup in requiredMarkup {
        try assert(data.contains(Data(markup.utf8)), "pptx missing required markup: \(markup)")
    }

    try assert(
        !data.contains(Data("type=\"wide\"".utf8)),
        "pptx uses the invalid PresentationML slide size type 'wide'"
    )
}

do {
    try validateNumberedCreation()
    try validateZip(data: OfficeDocumentFactory.blankWordDocument(), fileExtension: "docx")
    try validateZip(data: OfficeDocumentFactory.blankPowerPointPresentation(), fileExtension: "pptx")
    try validatePowerPointSemantics()
    try validateZip(data: OfficeDocumentFactory.blankExcelWorkbook(), fileExtension: "xlsx")
    print("FileMint validation passed.")
} catch {
    fputs("FileMint validation failed: \(error)\n", stderr)
    exit(1)
}
