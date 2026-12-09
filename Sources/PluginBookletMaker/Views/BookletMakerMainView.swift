import SwiftUI

/// 主界面视图
struct BookletMakerMainView: View {
    @ObservedObject var viewModel: BookletMakerViewModel

    var body: some View {
        Group {
            switch viewModel.selectedTool {
            case .booklet:
                BookletExplanationView(
                    document: viewModel.currentDocument,
                    settings: viewModel.settings
                )
            case .split:
                PDFSplitWorkspaceView(viewModel: viewModel)
            case .merge:
                PDFMergeWorkspaceView(viewModel: viewModel)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(maxHeight: .infinity)
        .confirmationDialog(
            BookletLocalization.string("Choose what you want to do with your PDF."),
            isPresented: $viewModel.isChoosingToolForIncomingDocument,
            titleVisibility: .visible
        ) {
            Button(BookletLocalization.string("Split PDF")) {
                viewModel.selectedTool = .split
            }
            Button(BookletLocalization.string("Booklet")) {
                viewModel.selectedTool = .booklet
            }
            Button(BookletLocalization.string("Cancel"), role: .cancel) {}
        }
    }
}
