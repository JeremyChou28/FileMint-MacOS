import Foundation
import XCTest
@testable import FileMintCore

final class FileMintCoreTests: XCTestCase {
    func testDefaultTemplatesHaveValidExtensions() {
        XCTAssertGreaterThan(FileMintDefaultTemplates.all.count, 5)

        for template in FileMintDefaultTemplates.all {
            XCTAssertTrue(
                FileExtensionValidator.isValid(template.fileExtension),
                "\(template.title) should have a valid extension"
            )
        }
    }

    func testFileCreatorCreatesNumberedTextFiles() throws {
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

        XCTAssertEqual(first.url.lastPathComponent, "Notes.md")
        XCTAssertEqual(second.url.lastPathComponent, "Notes 2.md")
        XCTAssertTrue(FileManager.default.fileExists(atPath: first.url.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.url.path))
    }

    func testOfficeDocumentsAreValidZipArchives() throws {
        try assertZipIsReadable(OfficeDocumentFactory.blankWordDocument(), extension: "docx")
        try assertZipIsReadable(OfficeDocumentFactory.blankPowerPointPresentation(), extension: "pptx")
        try assertZipIsReadable(OfficeDocumentFactory.blankExcelWorkbook(), extension: "xlsx")
    }

    func testPowerPointIncludesRequiredThemeAndTextStyles() {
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
            XCTAssertTrue(data.contains(Data(markup.utf8)), "Missing required markup: \(markup)")
        }

        XCTAssertFalse(
            data.contains(Data("type=\"wide\"".utf8)),
            "The PresentationML slide size type 'wide' is invalid"
        )
    }

    func testConfigurationNotificationCopiesSettingsBetweenProcesses() throws {
        let suiteName = "FileMintTests-\(UUID().uuidString)"
        let targetDefaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { targetDefaults.removePersistentDomain(forName: suiteName) }

        var settings = FileMintSettings.default
        settings.defaultBaseName = "Draft"
        let templatesData = try JSONEncoder().encode(FileMintDefaultTemplates.all)
        let settingsData = try JSONEncoder().encode(settings)
        let notification = Notification(
            name: Notification.Name(FileMintConstants.configurationDidChangeNotification),
            object: FileMintConstants.configurationNotificationObject,
            userInfo: [
                "templatesData": templatesData,
                "settingsData": settingsData
            ]
        )

        XCTAssertTrue(
            FileMintDataStore.applyConfigurationChange(
                from: notification,
                defaults: targetDefaults
            )
        )
        XCTAssertEqual(FileMintDataStore.loadSettings(defaults: targetDefaults).defaultBaseName, "Draft")
        XCTAssertEqual(
            FileMintDataStore.loadTemplates(defaults: targetDefaults).count,
            FileMintDefaultTemplates.all.count
        )
    }

    private func makeTemporaryFolder() throws -> URL {
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("FileMintTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func assertZipIsReadable(_ data: Data, extension fileExtension: String) throws {
        XCTAssertEqual(data.prefix(4), Data([0x50, 0x4B, 0x03, 0x04]))
        XCTAssertTrue(data.contains(Data("[Content_Types].xml".utf8)))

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
        XCTAssertEqual(process.terminationStatus, 0, output)
    }
}
