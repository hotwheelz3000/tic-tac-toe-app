import SwiftUI
import UIKit

struct ContentView: View {
    @State private var game = Game()
    @State private var shared: SharedFile?
    @State private var alert: String?
    @State private var justSaved = false
    @State private var isSaving = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 12) {
                    board(width: min(proxy.size.width, 560))
                    controls
                        .padding(.horizontal, 16)
                        .frame(maxWidth: 560)
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .safeAreaInset(edge: .top, spacing: 0) { topBar }
        .safeAreaInset(edge: .bottom, spacing: 0) { exportBar }
        .background(Color.white)
        .tint(.black)
        .sensoryFeedback(.impact(weight: .light), trigger: game.board)
        .sheet(item: $shared) { file in
            ShareSheet(url: file.url)
                .presentationDetents([.medium, .large])
        }
        .alert(
            "Couldn't export",
            isPresented: Binding(get: { alert != nil }, set: { if !$0 { alert = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alert ?? "")
        }
    }

    // MARK: Board

    private func boardView(width: CGFloat, animated: Bool) -> BoardView {
        BoardView(
            board: game.board,
            xColor: Color(hex: game.color(.x)),
            oColor: Color(hex: game.color(.o)),
            showsWinLine: game.showsWinLine,
            width: width,
            animated: animated
        )
    }

    private func board(width: CGFloat) -> some View {
        let scale = width / BoardLayout.size.width
        return boardView(width: width, animated: !reduceMotion)
            .accessibilityHidden(true)
            .overlay {
                ZStack {
                    ForEach(0..<9, id: \.self) { index in
                        Button {
                            game.tap(index)
                        } label: {
                            Color.clear.contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .frame(width: BoardLayout.cell * scale, height: BoardLayout.cell * scale)
                        .position(
                            x: BoardLayout.center(index).x * scale,
                            y: BoardLayout.center(index).y * scale
                        )
                        .accessibilityLabel("Row \(index / 3 + 1), column \(index % 3 + 1)")
                        .accessibilityValue(game.board.cells[index]?.name ?? "Empty")
                        .accessibilityHint(
                            game.board.cells[index] == nil ? "Places \(game.upNext.name)" : "Removes the mark"
                        )
                    }
                }
            }
    }

    // MARK: Controls

    private var topBar: some View {
        HStack {
            Button {
                game.undo()
            } label: {
                Label("Undo", systemImage: "arrow.uturn.backward")
                    .frame(minHeight: 44)
            }
            .disabled(!game.canUndo)
            Spacer()
            Text("Next: \(game.upNext.name)")
                .fontWeight(.semibold)
            Spacer()
            Button {
                game.clear()
            } label: {
                Label("Clear", systemImage: "trash")
                    .frame(minHeight: 44)
            }
            .disabled(game.board.isEmpty)
        }
        .padding(.horizontal, 16)
        .background(Color.white)
    }

    private var controls: some View {
        VStack(spacing: 8) {
            Picker("Turns", selection: $game.mode) {
                ForEach(TurnMode.allCases) { mode in
                    Text(mode.name).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            PaletteRow(mark: .x, game: game)
            PaletteRow(mark: .o, game: game)
            Toggle("Line through three in a row", isOn: $game.showsWinLine)
                .tint(.green)
            Text(BuildInfo.label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var exportBar: some View {
        HStack(spacing: 12) {
            Button {
                save()
            } label: {
                Label(justSaved ? "Saved" : "Save to Photos", systemImage: justSaved ? "checkmark" : "square.and.arrow.down")
                    .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.bordered)
            .disabled(isSaving)
            Button {
                share()
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.borderedProminent)
        }
        .fontWeight(.semibold)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(Color.white)
    }

    // MARK: Export

    /// The board at the picture's full size (1206 x 1365).
    private func renderPNG() -> Data? {
        let renderer = ImageRenderer(content: boardView(width: BoardLayout.size.width, animated: false))
        renderer.scale = 1
        renderer.isOpaque = true
        return renderer.uiImage?.pngData()
    }

    private func save() {
        guard let png = renderPNG() else {
            alert = "The picture couldn't be made. Try again."
            return
        }
        isSaving = true
        Task {
            defer { isSaving = false }
            do {
                try await Exporter.saveToPhotos(png)
                justSaved = true
                try? await Task.sleep(for: .seconds(1.5))
                justSaved = false
            } catch {
                alert = error.localizedDescription
            }
        }
    }

    private func share() {
        guard let png = renderPNG() else {
            alert = "The picture couldn't be made. Try again."
            return
        }
        do {
            shared = SharedFile(url: try Exporter.writeFile(png))
        } catch {
            alert = error.localizedDescription
        }
    }
}

/// One mark's colors: the swatches, then a color wheel for anything else.
private struct PaletteRow: View {
    let mark: Mark
    let game: Game

    var body: some View {
        let current = game.color(mark)
        HStack(spacing: 0) {
            Text(mark.name)
                .font(.title2.bold())
                .foregroundStyle(Color(hex: current))
                .frame(width: 32, alignment: .leading)
                .accessibilityHidden(true)
            ForEach(Palette.swatches) { swatch in
                Button {
                    game.setColor(swatch.hex, for: mark)
                } label: {
                    Circle()
                        .fill(Color(hex: swatch.hex))
                        .frame(width: 26, height: 26)
                        .padding(3)
                        .overlay {
                            if swatch.hex == current {
                                Circle().strokeBorder(.black, lineWidth: 2)
                                    .padding(-1)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(swatch.name) for \(mark.name)")
                .accessibilityAddTraits(swatch.hex == current ? .isSelected : [])
            }
            ColorPicker(
                "Custom color for \(mark.name)",
                selection: Binding(
                    get: { Color(hex: game.color(mark)) },
                    set: { game.setColor($0.hex, for: mark) }
                ),
                supportsOpacity: false
            )
            .labelsHidden()
            .frame(minWidth: 36, minHeight: 44)
        }
    }
}

private struct SharedFile: Identifiable {
    let id = UUID()
    let url: URL
}

private struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
