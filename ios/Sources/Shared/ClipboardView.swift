import SwiftUI

/// 剪贴板历史面板：点一下插入，左滑删除。
struct ClipboardView: View {
    var onPick: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var items: [String] = ClipboardStore.shared.items

    var body: some View {
        NavigationStack {
            Group {
                if items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.on.clipboard")
                            .font(.system(size: 38))
                            .foregroundStyle(.secondary)
                        Text("剪贴板是空的")
                            .font(.headline)
                        Text("复制过的文字会出现在这里，点一下即可插入")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(items, id: \.self) { item in
                            Button {
                                onPick(item)
                                dismiss()
                            } label: {
                                Text(item)
                                    .lineLimit(3)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { indexSet in
                            for i in indexSet { ClipboardStore.shared.remove(items[i]) }
                            items = ClipboardStore.shared.items
                        }
                    }
                }
            }
            .navigationTitle("剪贴板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    if !items.isEmpty {
                        Button("清空") {
                            ClipboardStore.shared.clear()
                            items = []
                        }
                        .foregroundStyle(.red)
                    }
                }
            }
        }
    }
}
