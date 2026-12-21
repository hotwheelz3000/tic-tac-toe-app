import Foundation
import Observation

enum Mark: String, Codable {
    case x, o

    var other: Mark { self == .x ? .o : .x }
    var name: String { self == .x ? "X" : "O" }
}

/// Who gets placed on the next tap: take turns, or always the same mark.
enum TurnMode: String, Codable, CaseIterable, Identifiable {
    case auto, x, o

    var id: String { rawValue }
    var name: String {
        switch self {
        case .auto: "Take turns"
        case .x: "Only X"
        case .o: "Only O"
        }
    }
}

struct Board: Codable, Equatable {
    var cells: [Mark?] = Array(repeating: nil, count: 9)
    var next: Mark = .x

    static let lines = [
        [0, 1, 2], [3, 4, 5], [6, 7, 8],
        [0, 3, 6], [1, 4, 7], [2, 5, 8],
        [0, 4, 8], [2, 4, 6],
    ]

    var winningLines: [[Int]] {
        Board.lines.filter { line in
            guard let first = cells[line[0]] else { return false }
            return cells[line[1]] == first && cells[line[2]] == first
        }
    }

    var isEmpty: Bool { cells.allSatisfy { $0 == nil } }
}

/// The board plus settings. Everything except the undo list is kept between launches.
@MainActor
@Observable
final class Game {
    private struct Saved: Codable {
        var board = Board()
        var mode = TurnMode.auto
        var xColor = Palette.green
        var oColor = Palette.red
        var showsWinLine = true
    }

    private static let key = "game"
    private var saved: Saved {
        didSet {
            if let data = try? JSONEncoder().encode(saved) {
                UserDefaults.standard.set(data, forKey: Game.key)
            }
        }
    }
    private var history: [Board] = []

    init() {
        if let data = UserDefaults.standard.data(forKey: Game.key),
            let old = try? JSONDecoder().decode(Saved.self, from: data),
            old.board.cells.count == 9 {
            saved = old
        } else {
            saved = Saved()
        }
    }

    var board: Board { saved.board }
    var canUndo: Bool { !history.isEmpty }

    var mode: TurnMode {
        get { saved.mode }
        set { saved.mode = newValue }
    }
    var showsWinLine: Bool {
        get { saved.showsWinLine }
        set { saved.showsWinLine = newValue }
    }

    func color(_ mark: Mark) -> UInt32 {
        mark == .x ? saved.xColor : saved.oColor
    }

    func setColor(_ hex: UInt32, for mark: Mark) {
        if mark == .x { saved.xColor = hex } else { saved.oColor = hex }
    }

    /// The mark the next tap places.
    var upNext: Mark {
        switch mode {
        case .auto: board.next
        case .x: .x
        case .o: .o
        }
    }

    /// Fills an empty square, or empties a filled one.
    func tap(_ cell: Int) {
        var board = saved.board
        if let mark = board.cells[cell] {
            board.cells[cell] = nil
            board.next = mark
        } else {
            let mark = upNext
            board.cells[cell] = mark
            board.next = mark.other
        }
        change(to: board)
    }

    func clear() {
        change(to: Board())
    }

    func undo() {
        guard let last = history.popLast() else { return }
        saved.board = last
    }

    private func change(to board: Board) {
        history.append(saved.board)
        saved.board = board
    }
}
