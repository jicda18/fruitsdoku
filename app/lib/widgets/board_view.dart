import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/board_rules.dart';
import '../state/game_controller.dart';

// Paleta fija de colores pastel, uno por id de región (N ≤ 10).
const regionColors = <Color>[
  Color(0xFFF4C7C3), // rosa
  Color(0xFFFCE8B2), // amarillo
  Color(0xFFB7E1CD), // verde menta
  Color(0xFFC6DAFC), // azul
  Color(0xFFE1C6F0), // lila
  Color(0xFFFFD8A8), // melocotón
  Color(0xFFCFE8A9), // lima
  Color(0xFFB2EBF2), // turquesa
  Color(0xFFE0D3C3), // arena
  Color(0xFFD7D7E8), // gris lavanda
];

const _conflictColor = Color(0xFFE53935);
const _maxBoardSide = 600.0;

// Tablero jugable: colores de región, marcas y conflictos en rojo.
class BoardView extends StatelessWidget {
  const BoardView({super.key, this.enabled = true});

  // Si es false, el tablero no acepta toques (por ejemplo, tras ganar).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final game = context.watch<GameController>();
    final level = game.level;
    final cells = game.cells;
    final conflicts = game.conflicts;

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(
          _maxBoardSide,
          math.min(constraints.maxWidth, constraints.maxHeight),
        );
        final cellSide = side / level.size;
        return SizedBox(
          width: side,
          height: side,
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: Colors.black54, width: 2)),
            child: Column(
              children: [
                for (var row = 0; row < level.size; row++)
                  Row(
                    children: [
                      for (var col = 0; col < level.size; col++)
                        _Cell(
                          index: row * level.size + col,
                          side: cellSide - 4 / level.size,
                          color: regionColors[level.board[row * level.size + col]],
                          mark: cells[row * level.size + col],
                          conflict: conflicts.contains(row * level.size + col),
                          onTap: enabled ? () => game.tap(row * level.size + col) : null,
                        ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.index,
    required this.side,
    required this.color,
    required this.mark,
    required this.conflict,
    required this.onTap,
  });

  final int index;
  final double side;
  final Color color;
  final CellMark mark;
  final bool conflict;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = switch (mark) {
      CellMark.empty => const SizedBox.shrink(),
      CellMark.cross => Icon(
        Icons.close,
        key: ValueKey('cross-$index'),
        color: Colors.black38,
        size: side * 0.5,
      ),
      CellMark.avocado => Padding(
        key: ValueKey('avocado-$index'),
        padding: EdgeInsets.all(side * 0.1),
        child: SvgPicture.asset('assets/avocado.svg'),
      ),
    };

    return GestureDetector(
      key: ValueKey('cell-$index'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: side,
        height: side,
        decoration: BoxDecoration(
          color: conflict ? Color.lerp(color, _conflictColor, 0.55) : color,
          border: conflict
              ? Border.all(color: _conflictColor, width: 2)
              : Border.all(color: Colors.black12, width: 0.5),
        ),
        child: conflict
            ? KeyedSubtree(key: ValueKey('conflict-$index'), child: Center(child: content))
            : Center(child: content),
      ),
    );
  }
}
