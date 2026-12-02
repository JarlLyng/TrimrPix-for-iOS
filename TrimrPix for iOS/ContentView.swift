// SPDX-License-Identifier: AGPL-3.0-only
//
//  ContentView.swift
//  TrimrPix for iOS
//
//  Created by Jarl Lyng on 24/03/2026.
//

import SwiftUI
import PhotosUI
import StoreKit
import IAMJARLDesignTokens

struct ContentView: View {

    @State private var viewModel = ImageOptimizationViewModel()
    @Environment(\.colorScheme) private var scheme

    /// Max content width. On iPad and wide iPhone landscape, content is
    /// centered at this width so the single-column compressor UI stays
    /// readable instead of stretching across the full screen.
    private let maxContentWidth: CGFloat = 640

    var body: some View {
        ZStack {
            DesignTokens.Common.Background.app(scheme)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                header

                // Step content
                switch viewModel.currentStep {
                case .selectPhotos:
                    SelectPhotosStep(viewModel: viewModel)
                case .configure:
                    ConfigureStep(viewModel: viewModel)
                case .confirm:
                    ConfirmStep(viewModel: viewModel)
                case .compressing:
                    CompressingStep(viewModel: viewModel)
                case .result:
                    ResultStep(viewModel: viewModel)
                }
            }
            .frame(maxWidth: maxContentWidth)
            .frame(maxWidth: .infinity) // center in parent on wider screens
        }
        .onChange(of: viewModel.selectedPhotos) {
            Task { await viewModel.loadSelectedPhotos() }
        }
    }

    // MARK: - Header

    private var titleText: some View {
        Text("TrimrPix")
            .dynamicFont(size: DesignTokens.Typography.Size.xl, weight: DesignTokens.Typography.Weight.bold, relativeTo: .title2)
            .foregroundStyle(DesignTokens.Common.Text.primary(scheme))
    }

    @ViewBuilder
    private var startOverButton: some View {
        if viewModel.currentStep != .selectPhotos && viewModel.currentStep != .compressing {
            Button("Start over") {
                withAnimation(AccessibilityAnimation.default) { viewModel.reset() }
            }
            .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
            .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
        }
    }

    private var header: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            // Title and Start over sit on one line until the text is large
            // enough that they would touch, then they stack.
            ViewThatFits(in: .horizontal) {
                HStack {
                    titleText
                    Spacer(minLength: DesignTokens.Spacing.md)
                    startOverButton
                }
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    titleText
                    startOverButton
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Step indicator
            stepIndicator
        }
        .padding(.horizontal, DesignTokens.Spacing.lg)
        .padding(.top, DesignTokens.Spacing.sm)
        .padding(.bottom, DesignTokens.Spacing.md)
    }

    private var stepIndicator: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            ForEach(0..<4, id: \.self) { index in
                let isActive = index <= viewModel.currentStep.index
                Capsule()
                    .fill(isActive
                          ? DesignTokens.Common.primary(scheme)
                          : DesignTokens.Common.Border.subtle(scheme))
                    // Differentiate without color: active steps are taller
                    // so progress is visible even at grayscale or with color
                    // vision deficiencies.
                    .frame(height: isActive ? 4 : 2)
                    .opacity(isActive ? 1.0 : 0.6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(viewModel.currentStep.index + 1) of 4")
        .accessibilityValue(stepName(for: viewModel.currentStep))
    }

    private func stepName(for step: AppStep) -> String {
        switch step {
        case .selectPhotos: return String(localized: "Select photos")
        case .configure: return String(localized: "Configure")
        case .confirm: return String(localized: "Confirm")
        case .compressing: return String(localized: "Compressing")
        case .result: return String(localized: "Result")
        }
    }
}

// MARK: - Step 1: Select Photos

private struct SelectPhotosStep: View {
    @Bindable var viewModel: ImageOptimizationViewModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            Spacer()

            // Icon
            Image(systemName: "photo.on.rectangle.angled")
                .dynamicFont(size: 72, weight: .thin, relativeTo: .largeTitle)
                .foregroundStyle(DesignTokens.Common.primary(scheme))
                .accessibilityHidden(true)

            // Title
            VStack(spacing: DesignTokens.Spacing.sm) {
                Text("Select photos")
                    .dynamicFont(size: DesignTokens.Typography.Size.xl, weight: DesignTokens.Typography.Weight.bold, relativeTo: .title2)
                    .foregroundStyle(DesignTokens.Common.Text.primary(scheme))

                Text("Choose the photos you want to compress from your library")
                    .dynamicFont(size: DesignTokens.Typography.Size.base)
                    .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DesignTokens.Spacing.xxl)
            }

            // Selected count or loading indicator
            if viewModel.isLoadingImages {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Loading photos...")
                        .dynamicFont(size: DesignTokens.Typography.Size.base)
                        .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                }
                .padding(.vertical, DesignTokens.Spacing.md)
                .padding(.horizontal, DesignTokens.Spacing.xl)
                .background(
                    DesignTokens.Common.Background.card(scheme),
                    in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
                )
            } else if viewModel.hasImages {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(DesignTokens.ColorToken.State.success)
                        .accessibilityHidden(true)
                    Group {
                        if viewModel.images.count == 1 {
                            Text("1 photo selected")
                        } else {
                            Text("\(viewModel.images.count) photos selected")
                        }
                    }
                    .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.semibold)
                    .foregroundStyle(DesignTokens.Common.Text.primary(scheme))
                }
                .padding(.vertical, DesignTokens.Spacing.md)
                .padding(.horizontal, DesignTokens.Spacing.xl)
                .background(
                    DesignTokens.Common.Background.card(scheme),
                    in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
                )
            }

            Spacer()

            // Actions
            let hasSelected = viewModel.hasImages
            VStack(spacing: DesignTokens.Spacing.md) {
                PhotosPicker(
                    selection: $viewModel.selectedPhotos,
                    matching: .images,
                    photoLibrary: .shared()
                ) {
                    HStack(spacing: DesignTokens.Spacing.sm) {
                        Image(systemName: hasSelected ? "arrow.triangle.2.circlepath" : "plus")
                            .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.semibold)
                        Group {
                            if hasSelected {
                                Text("Choose different photos")
                            } else {
                                Text("Choose from Photos")
                            }
                        }
                        .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.semibold)
                    }
                    .foregroundStyle(hasSelected
                                     ? DesignTokens.Common.primary(scheme)
                                     : DesignTokens.Common.OnPrimary.text(scheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignTokens.Spacing.lg)
                    .background(
                        hasSelected
                        ? AnyShapeStyle(DesignTokens.Common.Background.card(scheme))
                        : AnyShapeStyle(DesignTokens.Common.primary(scheme)),
                        in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                    )
                    .overlay(
                        hasSelected
                        ? RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                            .stroke(DesignTokens.Common.Border.default(scheme), lineWidth: 1)
                        : nil
                    )
                }

                if viewModel.hasImages {
                    Button {
                        withAnimation(AccessibilityAnimation.default) { viewModel.currentStep = .configure }
                        viewModel.scheduleEstimate()
                    } label: {
                        HStack(spacing: DesignTokens.Spacing.sm) {
                            Text("Next")
                                .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.bold)
                            Image(systemName: "arrow.right")
                        }
                        .foregroundStyle(DesignTokens.Common.OnPrimary.text(scheme))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DesignTokens.Spacing.lg)
                        .background(DesignTokens.Common.primary(scheme), in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                    }
                }
            }
            .padding(.horizontal, DesignTokens.Spacing.lg)
            .padding(.bottom, DesignTokens.Spacing.xxl)
        }
    }
}

// MARK: - Step 2: Configure

private struct ConfigureStep: View {
    @Bindable var viewModel: ImageOptimizationViewModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.xl) {
                    // Summary card
                    summaryCard

                    // Mode + its options (quality preset or per-photo target size)
                    settingsSection(title: String(localized: "Compression")) {
                        VStack(spacing: DesignTokens.Spacing.md) {
                            SegmentedSelector(
                                title: String(localized: "Compression"),
                                options: CompressionModeKind.allCases,
                                selection: $viewModel.modeKind,
                                label: \.displayName
                            )

                            switch viewModel.modeKind {
                            case .quality:
                                SegmentedSelector(
                                    title: String(localized: "Quality"),
                                    options: CompressionQuality.allCases,
                                    selection: $viewModel.quality,
                                    label: \.displayName
                                )

                                Text(viewModel.quality.description)
                                    .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                                    .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                                    .frame(maxWidth: .infinity, alignment: .leading)

                            case .targetSize:
                                SegmentedSelector(
                                    title: String(localized: "Target size"),
                                    options: TargetSizeOption.allCases,
                                    selection: $viewModel.targetSizeOption,
                                    label: \.label
                                )

                                if viewModel.useCustomTarget {
                                    HStack(spacing: DesignTokens.Spacing.sm) {
                                        TextField("Size", value: $viewModel.customTargetMB, format: .number)
                                            .keyboardType(.decimalPad)
                                            .multilineTextAlignment(.trailing)
                                            .frame(maxWidth: 90)
                                            .padding(.vertical, DesignTokens.Spacing.sm)
                                            .padding(.horizontal, DesignTokens.Spacing.md)
                                            .background(
                                                DesignTokens.Common.Background.card(scheme),
                                                in: RoundedRectangle(cornerRadius: DesignTokens.Radius.sm)
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: DesignTokens.Radius.sm)
                                                    .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
                                            )
                                        Text("MB")
                                            .dynamicFont(size: DesignTokens.Typography.Size.base)
                                            .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                                        Spacer()
                                        Text(viewModel.customTargetBytes.formattedSize)
                                            .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                                            .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                                    }
                                }

                                Text("Each photo is compressed to about this size or smaller. Photos already smaller are left unchanged.")
                                    .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                                    .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }

                    // Metadata options
                    metadataSection

                    // Estimation card
                    estimationCard
                }
                .padding(.horizontal, DesignTokens.Spacing.lg)
                .padding(.top, DesignTokens.Spacing.md)
            }

            // Next button
            VStack(spacing: 0) {
                Divider()
                    .overlay(DesignTokens.Common.Border.subtle(scheme))

                Button {
                    withAnimation(AccessibilityAnimation.default) { viewModel.currentStep = .confirm }
                } label: {
                    HStack(spacing: DesignTokens.Spacing.sm) {
                        Image(systemName: "arrow.right")
                        Text("Next")
                            .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.bold)
                    }
                    .foregroundStyle(DesignTokens.Common.OnPrimary.text(scheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignTokens.Spacing.lg)
                    .background(DesignTokens.Common.primary(scheme), in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
                }
                .padding(.horizontal, DesignTokens.Spacing.lg)
                .padding(.vertical, DesignTokens.Spacing.md)
            }
        }
        .onChange(of: viewModel.quality) { viewModel.scheduleEstimate() }
        .onChange(of: viewModel.modeKind) { viewModel.scheduleEstimate() }
        .onChange(of: viewModel.targetSize) { viewModel.scheduleEstimate() }
        .onChange(of: viewModel.useCustomTarget) { viewModel.scheduleEstimate() }
        .onChange(of: viewModel.customTargetMB) { viewModel.scheduleEstimate() }
        .onChange(of: viewModel.metadataOptions) { viewModel.scheduleEstimate() }
    }

    private var summaryCard: some View {
        HStack(spacing: DesignTokens.Spacing.md) {
            // Thumbnail stack
            HStack(spacing: -12) {
                ForEach(viewModel.images.prefix(3)) { item in
                    if let thumb = item.thumbnail {
                        Image(uiImage: thumb)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.sm))
                            .overlay(
                                RoundedRectangle(cornerRadius: DesignTokens.Radius.sm)
                                    .stroke(DesignTokens.Common.Background.app(scheme), lineWidth: 2)
                            )
                    }
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if viewModel.images.count == 1 {
                        Text("1 photo")
                    } else {
                        Text("\(viewModel.images.count) photos")
                    }
                }
                .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.semibold)
                .foregroundStyle(DesignTokens.Common.Text.primary(scheme))
                Text(viewModel.totalOriginalSize.formattedSize)
                    .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                    .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
            }

            Spacer()
        }
        .padding(DesignTokens.Spacing.lg)
        .background(
            DesignTokens.Common.Background.card(scheme),
            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
        )
    }

    private func settingsSection(title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            Text(title)
                .dynamicFont(size: DesignTokens.Typography.Size.sm, weight: DesignTokens.Typography.Weight.semibold, relativeTo: .subheadline)
                .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                .textCase(.uppercase)

            content()
        }
    }

    private var metadataSection: some View {
        settingsSection(title: String(localized: "Metadata")) {
            VStack(spacing: DesignTokens.Spacing.sm) {
                // Explanation
                Text("Choose which metadata to keep. Disabled items will be permanently removed.")
                    .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                    .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 0) {
                    ForEach(Array(MetadataStrippingOptions.labels.enumerated()), id: \.offset) { index, option in
                        let binding = Binding<Bool>(
                            get: { viewModel.metadataOptions[keyPath: option.keyPath] },
                            set: { viewModel.metadataOptions[keyPath: option.keyPath] = $0 }
                        )
                        let isKept = binding.wrappedValue

                        Toggle(isOn: binding) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(option.label)
                                    .dynamicFont(size: DesignTokens.Typography.Size.base)
                                    .foregroundStyle(DesignTokens.Common.Text.primary(scheme))
                                // Localize at source: the ternary's type is String, so a bare
                                // literal here would hit Text(String) and skip the catalog.
                                Text(isKept ? option.description : String(localized: "Will be removed"))
                                    .dynamicFont(size: DesignTokens.Typography.Size.xs, relativeTo: .caption)
                                    .foregroundStyle(isKept
                                        ? DesignTokens.Common.Text.tertiary(scheme)
                                        : DesignTokens.ColorToken.State.warning)
                            }
                        }
                        .tint(DesignTokens.Common.primary(scheme))
                        .padding(.vertical, DesignTokens.Spacing.sm)

                        if index < MetadataStrippingOptions.labels.count - 1 {
                            Divider()
                                .overlay(DesignTokens.Common.Border.subtle(scheme))
                        }
                    }
                }
                .padding(DesignTokens.Spacing.md)
                .background(
                    DesignTokens.Common.Background.card(scheme),
                    in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
                )
            }
        }
    }

    private var savingsPercentText: some View {
        Text("~\(viewModel.estimatedTotalSavingsPercentage)%")
            .dynamicFont(size: DesignTokens.Typography.Size.xl, weight: DesignTokens.Typography.Weight.bold, relativeTo: .title2)
            .foregroundStyle(DesignTokens.ColorToken.State.success)
    }

    // Absolute size, because people think in megabytes rather than percent.
    @ViewBuilder
    private var savingsBytesText: some View {
        if viewModel.estimatedTotalSavingsBytes > 0 {
            Text("~\(viewModel.estimatedTotalSavingsBytes.formattedSize)")
                .dynamicFont(size: DesignTokens.Typography.Size.base)
                .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
        }
    }

    private var estimationCard: some View {
        HStack {
            if viewModel.isEstimating {
                ProgressView()
                    .controlSize(.small)
                Text("Estimating...")
                    .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                    .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
            } else {
                Image(systemName: "arrow.down.circle.fill")
                    .dynamicFont(size: DesignTokens.Typography.Size.xl, relativeTo: .title2)
                    .foregroundStyle(DesignTokens.ColorToken.State.success)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Estimated savings")
                        .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                        .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                    // Side by side while it fits. At accessibility sizes the
                    // two figures stack, because squeezed into one line the
                    // percentage truncates and "~46%" renders as "~46".
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
                            savingsPercentText
                            savingsBytesText
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            savingsPercentText
                            savingsBytesText
                        }
                    }
                }

                Spacer()
            }
        }
        .padding(DesignTokens.Spacing.lg)
        .background(
            DesignTokens.Common.Background.card(scheme),
            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
        )
    }
}

// MARK: - Step 3: Confirm

private struct ConfirmStep: View {
    @Bindable var viewModel: ImageOptimizationViewModel
    @Environment(\.colorScheme) private var scheme

    private var metadataKeptCount: Int {
        let opts = viewModel.metadataOptions
        return [opts.keepDateTime, opts.keepCameraSettings, opts.keepGPS, opts.keepIPTC, opts.keepAppleMaker].filter(\.self).count
    }

    private var metadataStrippedCount: Int {
        MetadataStrippingOptions.labels.count - metadataKeptCount
    }

    var body: some View {
        // The content scrolls. Without this it cannot overflow, so at
        // accessibility text sizes SwiftUI truncates instead, and the line
        // saying the originals are replaced was the first thing to go.
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.xl) {
                    Spacer(minLength: 0)

                    // Icon — informational, not alarming
                    Image(systemName: "info.circle.fill")
                    .dynamicFont(size: 56, relativeTo: .largeTitle)
                    .foregroundStyle(DesignTokens.Common.primary(scheme))
                    .accessibilityHidden(true)

                // Title and description
                VStack(spacing: DesignTokens.Spacing.md) {
                    Text("Ready to compress")
                        .dynamicFont(size: DesignTokens.Typography.Size.xl, weight: DesignTokens.Typography.Weight.bold, relativeTo: .title2)
                        .foregroundStyle(DesignTokens.Common.Text.primary(scheme))

                    Text("The original photos will be replaced with compressed versions. Photos keeps the originals, so you can use Revert to Original or find them in Recently Deleted, where they stay for 30 days.")
                        .dynamicFont(size: DesignTokens.Typography.Size.base)
                        .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, DesignTokens.Spacing.lg)
                }

                // Summary
                VStack(spacing: DesignTokens.Spacing.md) {
                    summaryRow(label: String(localized: "Photos"), value: "\(viewModel.images.count)")
                    switch viewModel.modeKind {
                    case .quality:
                        summaryRow(label: String(localized: "Quality"), value: viewModel.quality.displayName)
                    case .targetSize:
                        summaryRow(
                            label: String(localized: "Target size"),
                            value: viewModel.useCustomTarget ? viewModel.customTargetBytes.formattedSize : viewModel.targetSize.label
                        )
                    }
                    summaryRow(label: String(localized: "Metadata"), value: metadataStrippedCount == 0 ? String(localized: "Keep all") : String(localized: "\(metadataStrippedCount) removed"))
                    summaryRow(
                        label: String(localized: "Est. savings"),
                        value: viewModel.estimatedTotalSavingsBytes > 0
                            ? "~\(viewModel.estimatedTotalSavingsPercentage)% (~\(viewModel.estimatedTotalSavingsBytes.formattedSize))"
                            : "~\(viewModel.estimatedTotalSavingsPercentage)%"
                    )
                }
                .padding(DesignTokens.Spacing.xl)
                .background(
                    DesignTokens.Common.Background.card(scheme),
                    in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
                )
                .padding(.horizontal, DesignTokens.Spacing.lg)

                Spacer(minLength: 0)

                // Slide to confirm
                VStack(spacing: DesignTokens.Spacing.md) {
                    SlideToConfirmView {
                        Task { await viewModel.compress() }
                    }

                    Button("Cancel") {
                        withAnimation(AccessibilityAnimation.default) { viewModel.currentStep = .configure }
                    }
                    .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                    .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                }
                .padding(.horizontal, DesignTokens.Spacing.lg)
                    .padding(.bottom, DesignTokens.Spacing.xxl)
                }
                .frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .alert("Photo access required", isPresented: $viewModel.showPhotosAccessAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("TrimrPix needs full access to your photo library to compress and replace photos. Please enable access in Settings.")
        }
    }

    private func summaryRow(label: String, value: String) -> some View {
        let labelText = Text(label)
            .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
            .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
        let valueText = Text(value)
            .dynamicFont(size: DesignTokens.Typography.Size.sm, weight: DesignTokens.Typography.Weight.semibold, relativeTo: .subheadline)
            .foregroundStyle(DesignTokens.Common.Text.primary(scheme))

        // Side by side while it fits, stacked once the text is too large.
        // Without this the label and the value both truncate at accessibility
        // sizes, and "Est. savings" loses the number it exists to show.
        return ViewThatFits(in: .horizontal) {
            HStack {
                labelText
                Spacer()
                valueText
            }
            VStack(alignment: .leading, spacing: 2) {
                labelText
                valueText
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Step 4a: Compressing

private struct CompressingStep: View {
    @Bindable var viewModel: ImageOptimizationViewModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.xl) {
            Spacer()

            // Circular progress
            ZStack {
                Circle()
                    .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 4)
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: viewModel.compressionProgress)
                    .stroke(DesignTokens.Common.primary(scheme), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                    .animation(AccessibilityAnimation.aware(.linear), value: viewModel.compressionProgress)

                VStack(spacing: 2) {
                    Text("\(Int(viewModel.compressionProgress * 100))%")
                        .dynamicFont(size: DesignTokens.Typography.Size.xl, weight: DesignTokens.Typography.Weight.bold, relativeTo: .title2)
                        .foregroundStyle(DesignTokens.Common.Text.primary(scheme))
                }
            }

            VStack(spacing: DesignTokens.Spacing.sm) {
                Text("Compressing...")
                    .dynamicFont(size: DesignTokens.Typography.Size.lg, weight: DesignTokens.Typography.Weight.semibold, relativeTo: .title3)
                    .foregroundStyle(DesignTokens.Common.Text.primary(scheme))

                Text("Photo \(viewModel.currentImageIndex + 1) of \(viewModel.images.count)")
                    .dynamicFont(size: DesignTokens.Typography.Size.base)
                    .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
            }

            Spacer()

            // Cancel button
            Button {
                viewModel.cancelCompression()
            } label: {
                Text("Cancel")
                    .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                    .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
            }
            .padding(.bottom, DesignTokens.Spacing.xxl)
        }
    }
}

// MARK: - Step 4b: Result

private struct ResultStep: View {
    @Bindable var viewModel: ImageOptimizationViewModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.requestReview) private var requestReview

    /// Thumbnail edge on the per-photo rows. Scaled so it keeps pace with the
    /// text beside it instead of shrinking into a dot at accessibility sizes.
    @ScaledMetric(relativeTo: .subheadline) private var thumbnailSize: CGFloat = 48

    private var successCount: Int {
        viewModel.images.filter(\.isCompressed).count
    }

    /// Number of photos that were successfully compressed but couldn't be
    /// replaced in-place — a new asset was created and the original deleted.
    /// Used to disclose the non-in-place path in the result summary so users
    /// understand why a few photos may briefly appear at the top of their
    /// library.
    private var replacedCount: Int {
        viewModel.images.filter { $0.isCompressed && $0.wasReplaced }.count
    }

    private var failCount: Int {
        viewModel.images.filter { $0.error != nil }.count
    }

    /// Photos left as they are on purpose (#71): a format iOS can't write,
    /// already under the target size, or wouldn't get any smaller. Not
    /// failures.
    private var skippedCount: Int {
        viewModel.images.filter { $0.skipReason != nil }.count
    }

    /// Each distinct skip reason once, in the order first seen, so ten
    /// photos already under the target make one line rather than ten.
    private var skipReasons: [SkipReason] {
        var seen = Set<SkipReason>()
        return viewModel.images.compactMap(\.skipReason).filter { seen.insert($0).inserted }
    }

    /// Counted from each photo's size in the library before the edit, not
    /// the picker's bytes (see `SizeChange`).
    private var totalSaved: Int64 {
        SizeChange.totalSaved(viewModel.sizeChanges)
    }

    private var averageSavings: Int {
        SizeChange.averagePercentage(viewModel.sizeChanges)
    }

    /// The photos this run compressed, each with a before and after size
    /// (#99). `sizeChange` is nil until a photo is compressed, so this is
    /// also the list of rows worth drawing.
    private var compressedItems: [ImageItem] {
        viewModel.images.filter { $0.sizeChange != nil }
    }

    private var hasErrors: Bool { failCount > 0 }
    /// Nothing compressed and nothing skipped. A run where every photo was
    /// skipped changed nothing, but nothing went wrong either.
    private var allFailed: Bool { successCount == 0 && skippedCount == 0 }
    private var wasCancelled: Bool { viewModel.wasCancelled }

    /// Localized result headline. A `LocalizedStringKey` (not a String ternary)
    /// so SwiftUI localizes it.
    private var resultTitle: LocalizedStringKey {
        if allFailed { return "Compression failed" }
        if wasCancelled { return "Cancelled" }
        if hasErrors { return "Partially complete" }
        if successCount == 0 { return "Nothing to compress" }
        return "Done!"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Scrollable summary. The error list grows unbounded with batch
            // size — a 20-photo batch with 15 failures used to push the
            // Compress-more button below the screen. Wrapping content in
            // ScrollView keeps the primary action pinned and everything else
            // reachable.
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.xl) {
                    // Icon
                    Image(systemName: allFailed ? "xmark.circle.fill" : (hasErrors || wasCancelled ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"))
                        .dynamicFont(size: 72, relativeTo: .largeTitle)
                        .foregroundStyle(allFailed ? DesignTokens.ColorToken.State.error : (hasErrors || wasCancelled ? DesignTokens.ColorToken.State.warning : DesignTokens.ColorToken.State.success))
                        .accessibilityHidden(true)
                        .padding(.top, DesignTokens.Spacing.xxl)

                    // Title
                    Text(resultTitle)
                        .dynamicFont(size: DesignTokens.Typography.Size.xl, weight: DesignTokens.Typography.Weight.bold, relativeTo: .title2)
                        .foregroundStyle(DesignTokens.Common.Text.primary(scheme))

            // Stats
            VStack(spacing: DesignTokens.Spacing.lg) {
                statRow(
                    label: String(localized: "Compressed"),
                    value: String(localized: "\(successCount) of \(viewModel.images.count)"),
                    color: allFailed ? DesignTokens.ColorToken.State.error : DesignTokens.Common.Text.primary(scheme)
                )

                if hasErrors {
                    statRow(
                        label: String(localized: "Failed"),
                        value: "\(failCount)",
                        color: DesignTokens.ColorToken.State.error
                    )
                }

                if skippedCount > 0 {
                    statRow(
                        label: String(localized: "Skipped"),
                        value: "\(skippedCount)"
                    )
                }

                if replacedCount > 0 {
                    statRow(
                        label: String(localized: "Replaced"),
                        value: "\(replacedCount)"
                    )
                }

                if successCount > 0 {
                    statRow(label: String(localized: "Space saved"), value: totalSaved.formattedSize)
                    statRow(label: String(localized: "Avg. savings"), value: "\(averageSavings)%")
                }
            }
            .padding(DesignTokens.Spacing.xl)
            .background(
                DesignTokens.Common.Background.card(scheme),
                in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                    .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
            )
            .padding(.horizontal, DesignTokens.Spacing.lg)

                    // Lifetime savings — the number that grows run after run.
                    if successCount > 0 && viewModel.lifetimeBytesSaved > 0 {
                        Text("You've saved \(viewModel.lifetimeBytesSaved.formattedSize) with TrimrPix so far.")
                            .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                            .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, DesignTokens.Spacing.lg)
                    }

                    // What it did to each photo (#99). The totals above say
                    // how much space came back; this says which photo it came
                    // back from. It is the only place in the app that puts a
                    // photo next to its own sizes, which is the proof the run
                    // worked, and the result screen used to ask for that on
                    // trust.
                    if !compressedItems.isEmpty {
                        VStack(spacing: DesignTokens.Spacing.md) {
                            ForEach(compressedItems) { item in
                                if let change = item.sizeChange {
                                    photoRow(item, change: change)
                                }
                            }
                        }
                        .padding(DesignTokens.Spacing.lg)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            DesignTokens.Common.Background.card(scheme),
                            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                                .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
                        )
                        .padding(.horizontal, DesignTokens.Spacing.lg)
                    }

                    // Error details
                    if hasErrors {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                            ForEach(viewModel.images.filter { $0.error != nil }) { item in
                                HStack(spacing: DesignTokens.Spacing.sm) {
                                    Image(systemName: "exclamationmark.circle.fill")
                                        .foregroundStyle(DesignTokens.ColorToken.State.error)
                                        .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                                        .accessibilityHidden(true)

                                    Text(item.error?.localizedDescription ?? String(localized: "Unknown error"))
                                        .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                                        .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                                }
                            }
                        }
                        .padding(DesignTokens.Spacing.lg)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            DesignTokens.Common.Background.card(scheme),
                            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                                .stroke(DesignTokens.ColorToken.State.error.opacity(0.3), lineWidth: 1)
                        )
                        .padding(.horizontal, DesignTokens.Spacing.lg)
                    }

                    // Why photos were skipped, once per reason
                    if !skipReasons.isEmpty {
                        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                            ForEach(skipReasons, id: \.self) { reason in
                                HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.sm) {
                                    Image(systemName: "info.circle.fill")
                                        .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                                        .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                                        .accessibilityHidden(true)

                                    Text(reason.message)
                                        .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                                        .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
                                }
                            }
                        }
                        .padding(DesignTokens.Spacing.lg)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            DesignTokens.Common.Background.card(scheme),
                            in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: DesignTokens.Radius.md)
                                .stroke(DesignTokens.Common.Border.subtle(scheme), lineWidth: 1)
                        )
                        .padding(.horizontal, DesignTokens.Spacing.lg)
                    }
                }
                .padding(.bottom, DesignTokens.Spacing.lg)
            }

            // Done button — pinned below the scroll region
            Button {
                withAnimation(AccessibilityAnimation.default) { viewModel.reset() }
            } label: {
                Text("Compress more photos")
                    .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.bold)
                    .foregroundStyle(DesignTokens.Common.OnPrimary.text(scheme))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignTokens.Spacing.lg)
                    .background(DesignTokens.Common.primary(scheme), in: RoundedRectangle(cornerRadius: DesignTokens.Radius.md))
            }
            .padding(.horizontal, DesignTokens.Spacing.lg)

            // A private route out, next to the review prompt. Without one, the
            // only place an unhappy user can say something is the review (#58).
            if let feedback = SupportContact.feedbackURL {
                Link(destination: feedback) {
                    Text("Send feedback")
                        .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
                        .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
                }
                .padding(.top, DesignTokens.Spacing.md)
            }
        }
        .padding(.bottom, DesignTokens.Spacing.xxl)
        .onAppear {
            // Ask for a review only after a fully successful compression AND
            // once the user has had a few successful runs (see
            // shouldRequestReview) — not on their very first run.
            if successCount > 0 && !hasErrors && !wasCancelled && viewModel.shouldRequestReview {
                requestReview()
            }
        }
    }

    /// One compressed photo: what it looked like, what it weighed, what it
    /// weighs now. The arrow carries the direction rather than colour alone,
    /// and the row reflows at the largest text sizes instead of truncating,
    /// the way `statRow` does (1.5 shipped a confirm screen that clipped).
    private func photoRow(_ item: ImageItem, change: SizeChange) -> some View {
        let before = Text(change.before.formattedSize)
            .dynamicFont(size: DesignTokens.Typography.Size.base)
            .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
        let arrow = Image(systemName: "arrow.right")
            .dynamicFont(size: DesignTokens.Typography.Size.sm, relativeTo: .subheadline)
            .foregroundStyle(DesignTokens.Common.Text.tertiary(scheme))
        let after = Text(change.after.formattedSize)
            .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.bold)
            .foregroundStyle(DesignTokens.Common.Text.primary(scheme))
        let percent = Text(verbatim: "\(change.savedPercentage)%")
            .dynamicFont(size: DesignTokens.Typography.Size.sm, weight: DesignTokens.Typography.Weight.bold)
            .foregroundStyle(DesignTokens.ColorToken.State.success)

        return HStack(spacing: DesignTokens.Spacing.md) {
            Group {
                if let thumb = item.thumbnail {
                    Image(uiImage: thumb)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    // A photo whose thumbnail could not be made still gets a
                    // row, so the count on screen matches the count compressed.
                    RoundedRectangle(cornerRadius: DesignTokens.Radius.sm)
                        .fill(DesignTokens.Common.Border.subtle(scheme))
                }
            }
            .frame(width: thumbnailSize, height: thumbnailSize)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.sm))

            ViewThatFits(in: .horizontal) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    before
                    arrow
                    after
                    Spacer(minLength: DesignTokens.Spacing.sm)
                    percent
                }
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    HStack(spacing: DesignTokens.Spacing.sm) {
                        before
                        arrow
                        after
                    }
                    percent
                }
            }
        }
        // The thumbnail is decoration and the three figures are one fact, so
        // VoiceOver reads the row as a sentence rather than four fragments.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(
            localized: "\(change.before.formattedSize) before, \(change.after.formattedSize) after, \(change.savedPercentage) percent smaller"
        )))
    }

    private func statRow(label: String, value: String, color: Color? = nil) -> some View {
        let labelText = Text(label)
            .dynamicFont(size: DesignTokens.Typography.Size.base)
            .foregroundStyle(DesignTokens.Common.Text.secondary(scheme))
        let valueText = Text(value)
            .dynamicFont(size: DesignTokens.Typography.Size.base, weight: DesignTokens.Typography.Weight.bold)
            .foregroundStyle(color ?? DesignTokens.Common.Text.primary(scheme))

        return ViewThatFits(in: .horizontal) {
            HStack {
                labelText
                Spacer()
                valueText
            }
            VStack(alignment: .leading, spacing: 2) {
                labelText
                valueText
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview {
    ContentView()
}
