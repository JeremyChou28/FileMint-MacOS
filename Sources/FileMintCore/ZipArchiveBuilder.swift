import Foundation

struct ZipArchiveBuilder {
    private struct Entry {
        let path: String
        let data: Data
        let crc32: UInt32
        let localHeaderOffset: UInt32
    }

    private var archive = Data()
    private var entries: [Entry] = []

    mutating func addFile(path: String, contents: String) {
        addFile(path: path, data: Data(contents.utf8))
    }

    mutating func addFile(path: String, data: Data) {
        let normalizedPath = path.replacingOccurrences(of: "\\", with: "/")
        let filename = Data(normalizedPath.utf8)
        let crc = CRC32.checksum(data)
        let offset = UInt32(archive.count)

        archive.appendUInt32(0x04034b50)
        archive.appendUInt16(20)
        archive.appendUInt16(0x0800)
        archive.appendUInt16(0)
        archive.appendUInt16(0)
        archive.appendUInt16(0)
        archive.appendUInt32(crc)
        archive.appendUInt32(UInt32(data.count))
        archive.appendUInt32(UInt32(data.count))
        archive.appendUInt16(UInt16(filename.count))
        archive.appendUInt16(0)
        archive.append(filename)
        archive.append(data)

        entries.append(Entry(path: normalizedPath, data: data, crc32: crc, localHeaderOffset: offset))
    }

    mutating func finalize() -> Data {
        let centralDirectoryOffset = UInt32(archive.count)

        for entry in entries {
            let filename = Data(entry.path.utf8)

            archive.appendUInt32(0x02014b50)
            archive.appendUInt16(20)
            archive.appendUInt16(20)
            archive.appendUInt16(0x0800)
            archive.appendUInt16(0)
            archive.appendUInt16(0)
            archive.appendUInt16(0)
            archive.appendUInt32(entry.crc32)
            archive.appendUInt32(UInt32(entry.data.count))
            archive.appendUInt32(UInt32(entry.data.count))
            archive.appendUInt16(UInt16(filename.count))
            archive.appendUInt16(0)
            archive.appendUInt16(0)
            archive.appendUInt16(0)
            archive.appendUInt16(0)
            archive.appendUInt32(0)
            archive.appendUInt32(entry.localHeaderOffset)
            archive.append(filename)
        }

        let centralDirectorySize = UInt32(archive.count) - centralDirectoryOffset

        archive.appendUInt32(0x06054b50)
        archive.appendUInt16(0)
        archive.appendUInt16(0)
        archive.appendUInt16(UInt16(entries.count))
        archive.appendUInt16(UInt16(entries.count))
        archive.appendUInt32(centralDirectorySize)
        archive.appendUInt32(centralDirectoryOffset)
        archive.appendUInt16(0)

        return archive
    }
}

private enum CRC32 {
    private static let table: [UInt32] = (0...255).map { value in
        var crc = UInt32(value)
        for _ in 0..<8 {
            if crc & 1 == 1 {
                crc = (crc >> 1) ^ 0xEDB88320
            } else {
                crc >>= 1
            }
        }
        return crc
    }

    static func checksum(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFFFFFF
        for byte in data {
            crc = (crc >> 8) ^ table[Int((crc ^ UInt32(byte)) & 0xFF)]
        }
        return crc ^ 0xFFFFFFFF
    }
}

private extension Data {
    mutating func appendUInt16(_ value: UInt16) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }

    mutating func appendUInt32(_ value: UInt32) {
        var littleEndian = value.littleEndian
        Swift.withUnsafeBytes(of: &littleEndian) { append(contentsOf: $0) }
    }
}
