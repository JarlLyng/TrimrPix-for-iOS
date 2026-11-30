// SPDX-License-Identifier: AGPL-3.0-only
//
//  TrimrPix_for_iOSTests.swift
//  TrimrPix for iOSTests
//
//  Unit tests for the core, platform-independent services and models (#21).
//  Test images are generated in memory (no bundled fixtures) so the suite is
//  self-contained.
//
//  Created by Jarl Lyng on 24/03/2026.
//

import Testing
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import PhotosUI
import SwiftUI
@testable import TrimrPix_for_iOS

// MARK: - Image fixtures

/// Builds an in-memory image. `noisy` produces high-frequency content that
/// resists compression (good for exercising quality/target search); the smooth
/// gradient otherwise compresses easily. `embedMetadata` writes GPS + EXIF so
/// metadata-stripping can be verified on a real round-trip.
private func makeImageData(
    width: Int = 256,
    height: Int = 256,
    utType: UTType = .png,
    noisy: Bool = false,
    embedMetadata: Bool = false
) -> Data {
    let bytesPerRow = width * 4
    var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)
    for y in 0..<height {
        for x in 0..<width {
            let i = y * bytesPerRow + x * 4
            if noisy {
                pixels[i]     = UInt8((x &* 73 &+ y &* 151 &+ x &* y) & 0xFF)
                pixels[i + 1] = UInt8((x &* 91 &+ y &* 13) & 0xFF)
                pixels[i + 2] = UInt8((x &* 7 &+ y &* 197) & 0xFF)
            } else {
                pixels[i]     = UInt8((x * 255) / max(1, width - 1))
                pixels[i + 1] = UInt8((y * 255) / max(1, height - 1))
                pixels[i + 2] = 128
            }
            pixels[i + 3] = 255
        }
    }

    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
        data: &pixels, width: width, height: height,
        bitsPerComponent: 8, bytesPerRow: bytesPerRow,
        space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    let cgImage = context.makeImage()!

    let output = NSMutableData()
    let destination = CGImageDestinationCreateWithData(output, utType.identifier as CFString, 1, nil)!

    var properties: [CFString: Any] = [:]
    if embedMetadata {
        properties[kCGImagePropertyGPSDictionary] = [
            kCGImagePropertyGPSLatitude: 55.6761,
            kCGImagePropertyGPSLongitude: 12.5683,
        ] as CFDictionary
        properties[kCGImagePropertyExifDictionary] = [
            kCGImagePropertyExifISOSpeedRatings: [100],
            kCGImagePropertyExifDateTimeOriginal: "2026:01:01 10:00:00",
        ] as CFDictionary
    }

    CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
    _ = CGImageDestinationFinalize(destination)
    return output as Data
}

/// Decodes `data` and encodes it again at a fixed lossy quality.
private func reencoded(_ data: Data, as utType: UTType, quality: Double) -> Data? {
    guard let image = decodedImage(from: data) else { return nil }
    let output = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(output, utType.identifier as CFString, 1, nil) else { return nil }
    let options = [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary
    CGImageDestinationAddImage(destination, image, options)
    guard CGImageDestinationFinalize(destination) else { return nil }
    return output as Data
}

private func decodedImage(from data: Data) -> CGImage? {
    CGImageSourceCreateWithData(data as CFData, nil)
        .flatMap { CGImageSourceCreateImageAtIndex($0, 0, nil) }
}

private func uniqueColorCount(of image: CGImage) -> Int {
    let w = image.width, h = image.height
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    let context = CGContext(
        data: &pixels, width: w, height: h,
        bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    var colors = Set<UInt32>()
    for i in stride(from: 0, to: pixels.count, by: 4) {
        let packed = UInt32(pixels[i]) << 24 | UInt32(pixels[i + 1]) << 16
            | UInt32(pixels[i + 2]) << 8 | UInt32(pixels[i + 3])
        colors.insert(packed)
    }
    return colors.count
}

// MARK: - CompressionService

@Suite struct CompressionServiceTests {

    @Test func compressesToValidImageOfSameDimensions() throws {
        let service = CompressionService()
        let source = makeImageData(width: 256, height: 256, utType: .png, noisy: true)

        let out = try service.compress(data: source, mode: .quality(.good), format: .jpeg)
        #expect(!out.isEmpty)

        let image = decodedImage(from: out)
        #expect(image?.width == 256)
        #expect(image?.height == 256)
    }

    @Test func smallerQualityProducesSmallerOrEqualOutput() throws {
        let service = CompressionService()
        // Lossless PNG source so JPEG encoding always actually compresses.
        let source = makeImageData(width: 512, height: 512, utType: .png, noisy: true)

        let same = try service.compress(data: source, mode: .quality(.same), format: .jpeg)
        let smaller = try service.compress(data: source, mode: .quality(.smaller), format: .jpeg)

        #expect(smaller.count <= same.count)
    }

    @Test func invalidDataThrows() {
        let service = CompressionService()
        #expect(throws: TrimrPixError.self) {
            try service.compress(data: Data([0x00, 0x01, 0x02, 0x03]), mode: .quality(.good), format: .jpeg)
        }
    }

    @Test func targetSizeFitsWhenAchievable() throws {
        let service = CompressionService()
        let source = makeImageData(width: 512, height: 512, utType: .png, noisy: false)

        let out = try service.compress(data: source, mode: .targetSize(1_000_000), format: .jpeg)
        #expect(Int64(out.count) <= 1_000_000)
        #expect(decodedImage(from: out)?.width == 512)
    }

    @Test func targetSizeNeverExceedsMaxQualitySize() throws {
        let service = CompressionService()
        let source = makeImageData(width: 512, height: 512, utType: .png, noisy: true)

        let maxQuality = try service.compress(data: source, mode: .quality(.same), format: .jpeg)
        let targeted = try service.compress(data: source, mode: .targetSize(40_000), format: .jpeg)

        // A tight target must not produce a file larger than the highest-quality encode.
        #expect(targeted.count <= maxQuality.count)
    }

    @Test func estimateIsPositiveAndCappedAtOriginal() {
        let service = CompressionService()
        let source = makeImageData(width: 512, height: 512, utType: .jpeg, noisy: false)

        let estimate = service.estimateCompressedSize(data: source, quality: .good, format: .jpeg)
        #expect(estimate > 0)
        #expect(estimate <= Int64(source.count))
    }

    // MARK: Skipping (#71)

    /// A 16x16 lossy WebP made with `cwebp`. Inlined because ImageIO can read
    /// WebP but has no WebP encoder on iOS, so the suite can't generate one.
    private static let webpFixture = Data(base64Encoded:
        "UklGRlAAAABXRUJQVlA4IEQAAADwAQCdASoQABAAAgA0JbACdAEPC/vL1QAA/vxrUVaE1U+Ecy6/cFnZ//BZZvJta7pDdcdXZBV/+AYL//88f/P0MgAAAA=="
    )!

    @Test func canEncodeAsksImageIOAtRuntime() {
        let writable = Set((CGImageDestinationCopyTypeIdentifiers() as? [String]) ?? [])
        for format in OutputFormat.allCases {
            #expect(CompressionService.canEncode(format) == writable.contains(format.utType.identifier))
        }
        #expect(CompressionService.canEncode(.jpeg))
        #expect(CompressionService.canEncode(.png))
    }

    @Test func webpOriginalIsSkippedWhenItCannotBeWritten() throws {
        let service = CompressionService()
        let source = Self.webpFixture

        // ImageIO reads it, and it resolves to WebP like a real WebP asset.
        #expect(decodedImage(from: source)?.width == 16)
        let uti = CGImageSourceCreateWithData(source as CFData, nil).flatMap { CGImageSourceGetType($0) as String? }
        #expect(OutputFormat.from(uti: uti ?? "") == .webp)

        // If iOS ever ships a WebP encoder, WebP photos compress like any other.
        guard !CompressionService.canEncode(.webp) else {
            #expect(service.formatSkipReason(for: source) == nil)
            return
        }

        // Skipped in either mode: the format check doesn't depend on it.
        #expect(service.formatSkipReason(for: source) == .formatNotWritable(.webp))

        // The estimate counts it as unchanged.
        #expect(service.estimateCompressedSize(data: source, quality: .smaller, format: .jpeg) == Int64(source.count))

        // Calling the encoder anyway names the format instead of a generic failure.
        do {
            _ = try service.compress(data: source, mode: .quality(.good), format: .webp)
            Issue.record("Expected WebP compression to throw")
        } catch TrimrPixError.formatNotSupported(let name) {
            #expect(name == "WebP")
        } catch {
            Issue.record("Unexpected error: \(error)")
        }
    }

    @Test func photoAlreadyUnderTargetIsSkipped() {
        let target: Int64 = 1_000_000

        #expect(CompressionService.targetSkipReason(librarySize: target, mode: .targetSize(target)) == .alreadyUnderTarget)
        #expect(CompressionService.targetSkipReason(librarySize: target - 1, mode: .targetSize(target)) == .alreadyUnderTarget)
        #expect(CompressionService.targetSkipReason(librarySize: target + 1, mode: .targetSize(target)) == nil)
        // Quality mode never skips on size.
        #expect(CompressionService.targetSkipReason(librarySize: 1, mode: .quality(.good)) == nil)
    }

    @Test func photoThatWouldNotShrinkIsSkipped() {
        let librarySize: Int64 = 2_808_983

        // Bigger than the library's file, like the HEIC whose picker copy was larger.
        #expect(CompressionService.shrinkSkipReason(compressedSize: 3_008_024, librarySize: librarySize) == .wouldNotShrink)
        // The same size saves nothing, so it isn't worth an edit either.
        #expect(CompressionService.shrinkSkipReason(compressedSize: librarySize, librarySize: librarySize) == .wouldNotShrink)
        #expect(CompressionService.shrinkSkipReason(compressedSize: librarySize - 1, librarySize: librarySize) == nil)
    }

    @Test func largerPickerCopyDoesNotHideAGrowingPhoto() throws {
        // The library holds a small JPEG; the picker hands over a bigger
        // re-encode of it, as Photos did with a HEIC.
        let library = try #require(reencoded(makeImageData(utType: .jpeg, noisy: true), as: .jpeg, quality: 0.3))
        let picker = try #require(reencoded(library, as: .jpeg, quality: 1.0))
        #expect(picker.count > library.count)

        let service = CompressionService()
        let output = try service.compress(data: picker, mode: .quality(.good), format: .jpeg)

        // Against the picker's copy it looks like a saving...
        #expect(output.count < picker.count)
        #expect(CompressionService.shrinkSkipReason(compressedSize: Int64(output.count), librarySize: Int64(picker.count)) == nil)
        // ...but it isn't smaller than the photo in the library, so it is skipped.
        #expect(CompressionService.shrinkSkipReason(compressedSize: Int64(output.count), librarySize: Int64(library.count)) == .wouldNotShrink)
    }

    @Test func eachSkipReasonHasItsOwnMessage() {
        // Hardcoded rather than derived, so adding a case means adding it here
        // too. SkipReason is not CaseIterable: formatNotWritable carries a
        // format, so there is no finite list to enumerate.
        let reasons: [SkipReason] = [
            .formatNotWritable(.webp), .alreadyUnderTarget, .wouldNotShrink, .userCancelled
        ]
        let messages = reasons.map(\.message)
        #expect(messages.allSatisfy { !$0.isEmpty })
        #expect(Set(messages).count == reasons.count)
    }

    @Test func writablePhotoHasNoFormatSkipReason() {
        let service = CompressionService()
        #expect(service.formatSkipReason(for: makeImageData(width: 64, height: 64, utType: .jpeg)) == nil)
        #expect(service.formatSkipReason(for: makeImageData(width: 64, height: 64, utType: .png)) == nil)
    }
}

// MARK: - DiagnosticsRedaction

@Suite struct DiagnosticsRedactionTests {

    @Test func redactsTheBundleContainerUUID() {
        let path = "/var/containers/Bundle/Application/3F2A9C41-55B2-4E0A-9A77-1C0D9E6B2A10/TrimrPix for iOS.app/TrimrPix for iOS"
        let redacted = DiagnosticsRedaction.redactContainerPaths(path)
        #expect(!redacted.contains("3F2A9C41-55B2-4E0A-9A77-1C0D9E6B2A10"))
        #expect(redacted.contains(DiagnosticsRedaction.redactedUUID))
        // The rest of the path has to survive, or frames stop grouping.
        #expect(redacted.hasSuffix("/TrimrPix for iOS.app/TrimrPix for iOS"))
        #expect(redacted.hasPrefix("/var/containers/Bundle/Application/"))
    }

    @Test func redactsTheDataContainerUUID() {
        let path = "/var/mobile/Containers/Data/Application/9B1E77C0-0000-4A11-8E3D-ABCDEF012345/Documents/x.log"
        let redacted = DiagnosticsRedaction.redactContainerPaths(path)
        #expect(!redacted.contains("9B1E77C0-0000-4A11-8E3D-ABCDEF012345"))
        #expect(redacted.contains(DiagnosticsRedaction.redactedUUID))
        #expect(redacted.hasSuffix("/Documents/x.log"))
    }

    @Test func redactsEveryContainerUUIDInOnePath() {
        let path = "/var/containers/Bundle/Application/3F2A9C41-55B2-4E0A-9A77-1C0D9E6B2A10/a"
            + ":/var/mobile/Containers/Data/Application/9B1E77C0-0000-4A11-8E3D-ABCDEF012345/b"
        let redacted = DiagnosticsRedaction.redactContainerPaths(path)
        #expect(!redacted.lowercased().contains("3f2a9c41"))
        #expect(!redacted.lowercased().contains("9b1e77c0"))
    }

    @Test func leavesSystemPathsAlone() {
        // The common case: most frames are system frames with no UUID at all.
        for path in ["/usr/lib/libSystem.B.dylib",
                     "/System/Library/Frameworks/UIKit.framework/UIKit",
                     ""] {
            #expect(DiagnosticsRedaction.redactContainerPaths(path) == path)
        }
    }

    @Test func leavesAUUIDThatIsNotAContainerAlone() {
        // Only a UUID in a container position is a per-install ID. A debug
        // image's own build UUID is not, and is needed to symbolicate.
        let path = "/some/path/3F2A9C41-55B2-4E0A-9A77-1C0D9E6B2A10/thing"
        #expect(DiagnosticsRedaction.redactContainerPaths(path) == path)
    }

    @Test func passesNilThrough() {
        let none: String? = nil
        #expect(DiagnosticsRedaction.redactContainerPaths(none) == nil)
    }
}

// MARK: - ColorQuantizer

@Suite struct ColorQuantizerTests {

    @Test func reducesToAtMostMaxColors() throws {
        let source = makeImageData(width: 48, height: 48, utType: .png, noisy: true)
        let cgImage = try #require(decodedImage(from: source))

        let quantized = try #require(ColorQuantizer().quantize(cgImage, maxColors: 8))
        #expect(quantized.width == 48)
        #expect(quantized.height == 48)
        // Allow one extra slot for a possible transparent palette entry.
        #expect(uniqueColorCount(of: quantized) <= 8 + 1)
    }

    @Test func fewerColorsThanMoreColors() throws {
        let source = makeImageData(width: 48, height: 48, utType: .png, noisy: true)
        let cgImage = try #require(decodedImage(from: source))

        let coarse = uniqueColorCount(of: try #require(ColorQuantizer().quantize(cgImage, maxColors: 4)))
        let fine = uniqueColorCount(of: try #require(ColorQuantizer().quantize(cgImage, maxColors: 64)))
        #expect(coarse <= fine)
    }
}

// MARK: - MetadataStrippingOptions

@Suite struct MetadataStrippingOptionsTests {

    private func properties(from data: Data, options: MetadataStrippingOptions) -> [CFString: Any]? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return options.processedProperties(from: source) as? [CFString: Any]
    }

    @Test func stripsGPSByDefault() {
        let data = makeImageData(utType: .jpeg, embedMetadata: true)
        let props = properties(from: data, options: MetadataStrippingOptions())
        #expect(props?[kCGImagePropertyGPSDictionary] == nil)
    }

    @Test func keepsGPSWhenRequested() {
        let data = makeImageData(utType: .jpeg, embedMetadata: true)
        var options = MetadataStrippingOptions()
        options.keepGPS = true
        let props = properties(from: data, options: options)
        #expect(props?[kCGImagePropertyGPSDictionary] != nil)
    }

    @Test func keepsDateTimeButStripsCameraSettingsByDefault() {
        // Defaults: keepDateTime = true, keepCameraSettings = false.
        let data = makeImageData(utType: .jpeg, embedMetadata: true)
        let props = properties(from: data, options: MetadataStrippingOptions())
        let exif = props?[kCGImagePropertyExifDictionary] as? [CFString: Any]

        #expect(exif?[kCGImagePropertyExifDateTimeOriginal] != nil)   // kept
        #expect(exif?[kCGImagePropertyExifISOSpeedRatings] == nil)    // stripped
    }
}

// MARK: - Models

@Suite struct ModelTests {

    @Test func outputFormatFromUTI() {
        #expect(OutputFormat.from(uti: "public.jpeg") == .jpeg)
        #expect(OutputFormat.from(uti: "public.png") == .png)
        #expect(OutputFormat.from(uti: "public.heic") == .heic)
        #expect(OutputFormat.from(uti: "org.webmproject.webp") == .webp)
        #expect(OutputFormat.from(uti: "com.adobe.raw-image") == nil)
    }

    @Test func outputFormatFromPathExtension() {
        #expect(OutputFormat.from(pathExtension: "JPG") == .jpeg)
        #expect(OutputFormat.from(pathExtension: "jpeg") == .jpeg)
        #expect(OutputFormat.from(pathExtension: "heif") == .heic)
        #expect(OutputFormat.from(pathExtension: "dng") == nil)
    }

    @Test func pngMaxColorsDifferentiatesQualityLevels() {
        #expect(CompressionQuality.same.pngMaxColors == nil)   // lossless
        #expect(CompressionQuality.good.pngMaxColors == 256)
        #expect(CompressionQuality.smaller.pngMaxColors == 64)
        // Lossy quality decreases from Same → Smaller.
        #expect(CompressionQuality.same.quality > CompressionQuality.smaller.quality)
    }

    @Test func targetSizeBytesAreDecimal() {
        #expect(TargetSize.kb500.bytes == 500_000)
        #expect(TargetSize.mb1.bytes == 1_000_000)
        #expect(TargetSize.mb5.bytes == 5_000_000)
        #expect(TargetSize.mb1.label == "1 MB")
    }
}

// MARK: - Savings

/// Savings are counted from the photo's size in the library before the edit,
/// not the picker's bytes, which can be a re-encoded copy of another size.
@Suite struct SavingsTests {

    // The stock waterfall JPEG: 1,268,382 bytes in the library, handed over
    // by the picker as 993 KB, written back at 956,583 bytes.
    private let library: Int64 = 1_268_382
    private let picker: Int64 = 993_000
    private let compressed: Int64 = 956_583

    @Test func countsFromLibrarySizeWhenKnown() {
        let change = SizeChange(librarySize: library, pickerSize: picker, after: compressed)
        #expect(change.before == library)
        #expect(change.savedBytes == library - compressed)
        #expect(change.savedPercentage == 25)
    }

    @Test func fallsBackToPickerSizeWithoutLibrarySize() {
        let change = SizeChange(librarySize: nil, pickerSize: picker, after: compressed)
        #expect(change.before == picker)
        #expect(change.savedBytes == picker - compressed)
    }

    @Test func largerOutputSavesNothing() {
        let change = SizeChange(librarySize: 500_000, pickerSize: 400_000, after: 520_000)
        #expect(change.savedBytes == 0)
        #expect(change.savedPercentage == 0)
    }

    @Test func zeroSizeHasNoPercentage() {
        #expect(SizeChange(librarySize: 0, pickerSize: 0, after: 0).savedPercentage == 0)
    }

    @Test func totalAndAverageOverPhotos() {
        let changes = [
            SizeChange(librarySize: 1_000_000, pickerSize: 900_000, after: 500_000),  // 500 KB, 50%
            SizeChange(librarySize: 2_000_000, pickerSize: 2_000_000, after: 1_500_000),  // 500 KB, 25%
            SizeChange(librarySize: 100_000, pickerSize: 100_000, after: 120_000),  // grew: 0, 0%
        ]
        #expect(SizeChange.totalSaved(changes) == 1_000_000)
        #expect(SizeChange.averagePercentage(changes) == 25)
        #expect(SizeChange.totalSaved([]) == 0)
        #expect(SizeChange.averagePercentage([]) == 0)
    }

    @MainActor @Test func imageItemUsesLibrarySizeOnceCompressed() {
        let data = makeImageData(width: 64, height: 64, utType: .jpeg)
        var item = ImageItem(pickerItem: PhotosPickerItem(itemIdentifier: "test"), assetIdentifier: "test", data: data)
        let pickerSize = Int64(data.count)

        // Nothing to report until the photo is compressed.
        #expect(item.sizeChange == nil)
        item.compressedSize = 100
        #expect(item.sizeChange == nil)

        item.isCompressed = true
        #expect(item.sizeChange?.before == pickerSize)

        item.librarySize = pickerSize * 2
        #expect(item.sizeChange == SizeChange(librarySize: pickerSize * 2, pickerSize: pickerSize, after: 100))
    }

    /// The result screen counts "Compressed N of M" from `isCompressed`, and
    /// draws one row per photo whose `sizeChange` is set (#99). If those two
    /// ever disagree, the screen claims more photos than it shows. The row
    /// also needs the thumbnail, or it falls back to a grey placeholder and
    /// the point of showing the photo is lost.
    @MainActor @Test func everyCompressedPhotoHasARowToDraw() {
        let data = makeImageData(width: 64, height: 64, utType: .jpeg)
        var item = ImageItem(pickerItem: PhotosPickerItem(itemIdentifier: "test"), assetIdentifier: "test", data: data)
        item.librarySize = 2_000_000
        item.compressedSize = 900_000
        item.isCompressed = true

        #expect(item.sizeChange != nil)
        #expect(item.thumbnail != nil)
        #expect(item.sizeChange?.before == 2_000_000)
        #expect(item.sizeChange?.after == 900_000)
        #expect(item.sizeChange?.savedPercentage == 55)
    }
}
