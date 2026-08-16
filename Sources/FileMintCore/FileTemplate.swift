import Foundation

public enum FileMintPayloadKind: String, Codable, CaseIterable, Sendable {
    case empty
    case text
    case wordDocument
    case powerpointPresentation
    case excelWorkbook
}

public struct FileMintTemplate: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var title: String
    public var fileExtension: String
    public var payloadKind: FileMintPayloadKind
    public var textTemplate: String
    public var symbolName: String
    public var isBuiltIn: Bool
    public var isEnabled: Bool
    public var isFavorite: Bool
    public var sortIndex: Int

    public init(
        id: UUID = UUID(),
        title: String,
        fileExtension: String,
        payloadKind: FileMintPayloadKind,
        textTemplate: String = "",
        symbolName: String = "doc",
        isBuiltIn: Bool = false,
        isEnabled: Bool = true,
        isFavorite: Bool = false,
        sortIndex: Int = 0
    ) {
        self.id = id
        self.title = title
        self.fileExtension = FileExtensionValidator.normalized(fileExtension)
        self.payloadKind = payloadKind
        self.textTemplate = textTemplate
        self.symbolName = symbolName
        self.isBuiltIn = isBuiltIn
        self.isEnabled = isEnabled
        self.isFavorite = isFavorite
        self.sortIndex = sortIndex
    }

    public var normalizedExtension: String {
        FileExtensionValidator.normalized(fileExtension)
    }

    public var displayExtension: String {
        ".\(normalizedExtension)"
    }

    public func renderedText(baseName: String, date: Date = Date()) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]

        return textTemplate
            .replacingOccurrences(of: "{{name}}", with: baseName)
            .replacingOccurrences(of: "{{date}}", with: formatter.string(from: date))
    }
}

public enum FileExtensionValidator {
    public static func normalized(_ rawValue: String) -> String {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        let withoutDot = trimmed.hasPrefix(".") ? String(trimmed.dropFirst()) : trimmed

        let allowed = withoutDot.unicodeScalars.filter { scalar in
            CharacterSet.alphanumerics.contains(scalar) || scalar == "-" || scalar == "_" || scalar == "+"
        }

        return String(String.UnicodeScalarView(allowed)).lowercased()
    }

    public static func isValid(_ rawValue: String) -> Bool {
        let normalized = normalized(rawValue)
        return !normalized.isEmpty && normalized.count <= 24
    }
}

public extension Array where Element == FileMintTemplate {
    var finderVisibleTemplates: [FileMintTemplate] {
        filter { $0.isEnabled && FileExtensionValidator.isValid($0.fileExtension) }
            .sorted { lhs, rhs in
                if lhs.isFavorite != rhs.isFavorite {
                    return lhs.isFavorite && !rhs.isFavorite
                }

                if lhs.sortIndex != rhs.sortIndex {
                    return lhs.sortIndex < rhs.sortIndex
                }

                return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
            }
    }
}

public enum FileMintDefaultTemplates {
    public static let all: [FileMintTemplate] = [
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000001")!,
            title: "Text File",
            fileExtension: "txt",
            payloadKind: .text,
            textTemplate: "",
            symbolName: "doc.text",
            isBuiltIn: true,
            isFavorite: true,
            sortIndex: 10
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000002")!,
            title: "Markdown",
            fileExtension: "md",
            payloadKind: .text,
            textTemplate: "# {{name}}\n\n",
            symbolName: "doc.richtext",
            isBuiltIn: true,
            isFavorite: true,
            sortIndex: 20
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000003")!,
            title: "Python",
            fileExtension: "py",
            payloadKind: .text,
            textTemplate: "#!/usr/bin/env python3\n\n",
            symbolName: "chevron.left.forwardslash.chevron.right",
            isBuiltIn: true,
            sortIndex: 30
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000004")!,
            title: "HTML",
            fileExtension: "html",
            payloadKind: .text,
            textTemplate: """
            <!doctype html>
            <html lang="en">
            <head>
              <meta charset="utf-8">
              <meta name="viewport" content="width=device-width, initial-scale=1">
              <title>{{name}}</title>
            </head>
            <body>
              <main>
                <h1>{{name}}</h1>
              </main>
            </body>
            </html>
            """,
            symbolName: "globe",
            isBuiltIn: true,
            sortIndex: 40
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000005")!,
            title: "JavaScript",
            fileExtension: "js",
            payloadKind: .text,
            textTemplate: "\"use strict\";\n\n",
            symbolName: "curlybraces",
            isBuiltIn: true,
            sortIndex: 50
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000006")!,
            title: "CSS",
            fileExtension: "css",
            payloadKind: .text,
            textTemplate: ":root {\n  color-scheme: light dark;\n}\n\n",
            symbolName: "paintbrush",
            isBuiltIn: true,
            sortIndex: 60
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000007")!,
            title: "JSON",
            fileExtension: "json",
            payloadKind: .text,
            textTemplate: "{\n  \n}\n",
            symbolName: "list.bullet.rectangle",
            isBuiltIn: true,
            sortIndex: 70
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000008")!,
            title: "Word Document",
            fileExtension: "docx",
            payloadKind: .wordDocument,
            symbolName: "doc.text.fill",
            isBuiltIn: true,
            isFavorite: true,
            sortIndex: 80
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000009")!,
            title: "PowerPoint",
            fileExtension: "pptx",
            payloadKind: .powerpointPresentation,
            symbolName: "rectangle.on.rectangle.angled",
            isBuiltIn: true,
            isFavorite: true,
            sortIndex: 90
        ),
        FileMintTemplate(
            id: UUID(uuidString: "F11E0001-0000-4000-9000-000000000010")!,
            title: "Excel Workbook",
            fileExtension: "xlsx",
            payloadKind: .excelWorkbook,
            symbolName: "tablecells",
            isBuiltIn: true,
            isFavorite: true,
            sortIndex: 100
        )
    ]
}
