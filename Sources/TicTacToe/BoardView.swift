import SwiftUI
import UIKit

/// Where things sit in board.png, in its own pixels.
enum BoardLayout {
    static let size = CGSize(width: 1206, height: 1365)
    static let cell: CGFloat = 355
    static let columns: [CGFloat] = [248, 603, 958]
    static let rows: [CGFloat] = [454, 808, 1163]

    static func center(_ index: Int) -> CGPoint {
        CGPoint(x: columns[index % 3], y: rows[index / 3])
    }
}

struct XShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        return path
    }
}

/// A line through the three squares, reaching a little past the outer two.
struct WinLine: Shape {
    let from: CGPoint
    let to: CGPoint

    func path(in rect: CGRect) -> Path {
        let scale = rect.width / BoardLayout.size.width
        let length = hypot(to.x - from.x, to.y - from.y)
        let dx = (to.x - from.x) / length * 145
        let dy = (to.y - from.y) / length * 145
        var path = Path()
        path.move(to: CGPoint(x: (from.x - dx) * scale, y: (from.y - dy) * scale))
        path.addLine(to: CGPoint(x: (to.x + dx) * scale, y: (to.y + dy) * scale))
        return path
    }
}

/// Draws a shape on when it appears; the exported picture skips straight to the end.
private struct Drawn<S: Shape>: View {
    let shape: S
    let color: Color
    let lineWidth: CGFloat
    let animated: Bool
    @State private var progress: CGFloat = 0

    var body: some View {
        shape
            .trim(from: 0, to: animated ? progress : 1)
            .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            .onAppear {
                withAnimation(.easeOut(duration: 0.22)) { progress = 1 }
            }
    }
}

/// The board picture with the marks on top. The screen and the export both use this,
/// so the saved picture matches what you see.
struct BoardView: View {
    let board: Board
    let xColor: Color
    let oColor: Color
    let showsWinLine: Bool
    let width: CGFloat
    let animated: Bool

    static let picture = UIImage(named: "board", in: .module, with: nil) ?? UIImage()

    private var scale: CGFloat { width / BoardLayout.size.width }

    var body: some View {
        ZStack {
            Color.white
            Image(uiImage: BoardView.picture)
                .resizable()
                .interpolation(.high)
            ForEach(0..<9, id: \.self) { index in
                if let mark = board.cells[index] {
                    markView(mark)
                        .position(
                            x: BoardLayout.center(index).x * scale,
                            y: BoardLayout.center(index).y * scale
                        )
                }
            }
            if showsWinLine {
                ForEach(board.winningLines, id: \.self) { line in
                    Drawn(
                        shape: WinLine(from: BoardLayout.center(line[0]), to: BoardLayout.center(line[2])),
                        color: winLineColor(board.cells[line[0]]),
                        lineWidth: 14 * scale,
                        animated: animated
                    )
                }
            }
        }
        .frame(width: width, height: BoardLayout.size.height * scale)
    }

    @ViewBuilder
    private func markView(_ mark: Mark) -> some View {
        switch mark {
        case .x:
            Drawn(shape: XShape(), color: xColor, lineWidth: 28 * scale, animated: animated)
                .frame(width: 200 * scale, height: 200 * scale)
        case .o:
            Drawn(shape: Circle(), color: oColor, lineWidth: 28 * scale, animated: animated)
                .frame(width: 216 * scale, height: 216 * scale)
        }
    }

    /// Black, unless the winner is close to black already.
    private func winLineColor(_ winner: Mark?) -> Color {
        let hex = (winner == .o ? oColor : xColor).hex
        let brightest = max((hex >> 16) & 0xFF, (hex >> 8) & 0xFF, hex & 0xFF)
        return Color(hex: brightest < 0x50 ? Palette.red : 0x111111)
    }
}
