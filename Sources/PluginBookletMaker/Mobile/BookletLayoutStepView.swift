#if os(iOS)
import BookletMakerCore
import SwiftUI

/// 「版式」步骤：三张带效果图的可选卡片，分册版式再给「每册页数」。
///
/// 版式决定后面每一步的拼版结果，原先埋在参数面板的一个菜单里，用户看不到
/// 三种版式各自印出来是什么样。这里把它单独拎出来，每张卡片用 8 页示例画
/// 出「纸面 → 成品」，选中即生效。
struct BookletLayoutStepView: View {
    @ObservedObject var viewModel: BookletMakerViewModel

    /// 卡片顺序与参数面板、桌面端一致：折叠 / 分册 / 简单并排。
    private static let modes: [LayoutMode] = [.bookletFold, .signatureFold, .simplePair]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(Self.modes) { mode in
                    layoutCard(mode)
                }

                if viewModel.settings.layout == .signatureFold {
                    signaturePagesCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Cards

    private func layoutCard(_ mode: LayoutMode) -> some View {
        let selected = viewModel.settings.layout == mode

        return Button {
            withAnimation(.easeInOut(duration: 0.16)) {
                viewModel.settings.layout = mode
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                BookletLayoutDiagram(
                    layout: mode,
                    signaturePageCount: viewModel.settings.signaturePageCount
                )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(BookletLocalization.string(mode.displayName))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 0)
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .font(.body)
                            .foregroundStyle(selected ? BookletMobileStyle.accent : Color.secondary.opacity(0.4))
                    }
                    Text(BookletLocalization.string(Self.captionKey(mode)))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(BookletMobileStyle.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        selected ? BookletMobileStyle.accent : Color.primary.opacity(0.06),
                        lineWidth: selected ? 2 : 0.5
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("layout.option.\(mode.rawValue)")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityLabel(
            BookletLocalization.string(mode.displayName)
                + ". " + BookletLocalization.string(Self.captionKey(mode))
        )
    }

    private var signaturePagesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(BookletLocalization.string("Pages per signature"))
                .font(.subheadline.weight(.semibold))
            Picker(BookletLocalization.string("Pages per signature"),
                   selection: $viewModel.settings.signaturePageCount) {
                ForEach(BookletSettings.signaturePageCountOptions, id: \.self) { count in
                    Text(BookletLocalization.string("%lld pages", Int64(count)))
                        .tag(count)
                }
            }
            .pickerStyle(.menu)
            .tint(BookletMobileStyle.accent)
            .accessibilityIdentifier("layout.signaturePages")
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BookletMobileStyle.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: - Copy

    private static func captionKey(_ mode: LayoutMode) -> String {
        switch mode {
        case .bookletFold:
            return "One booklet for all pages. Print both sides, then fold and staple."
        case .signatureFold:
            return "Split the pages into several booklets, then stack them."
        case .simplePair:
            return "Two pages per sheet, in reading order. No folding."
        }
    }
}
#endif
