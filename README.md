# Tic Tac Toe

An iPhone app for filling in a tic tac toe board and exporting it as a picture. Built with [xtool](https://xtool.sh) on GitHub Actions; the IPA is unsigned.

- Tap an empty square to place a mark, tap a mark to remove it.
- Take turns between X and O, or place only one of them.
- Eight colors plus a color wheel for each mark.
- Optional line through three in a row.
- Undo and clear.
- Save to Photos or share a 1206 x 1365 PNG.
- The board and settings are kept between launches.

## Files

- `Sources/TicTacToe/Resources/board.png`: the board picture. Mark positions for it are in `BoardLayout` (`BoardView.swift`).
- `TicTacToe-Info.plist`: shown name and version. The build number is set by the workflow.
- `.github/workflows/build-ipa.yml`: builds every branch; `main` also publishes the `latest` release.
