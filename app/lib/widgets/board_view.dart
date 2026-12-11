import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/board_rules.dart';
import '../state/game_controller.dart';
import '../theme/motion.dart';
import '../theme/palette.dart';
import 'victory_overlay.dart';

const _maxBoardSide = 600.0;
const _boardRadius = 16.0;
const _colorDuration = Duration(milliseconds: 150);
const _popDuration = Duration(milliseconds: 250);
const _shakeDuration = Duration(milliseconds: 300);

// Hueco entre celdas según el tamaño del tablero.
double boardGap(int size) => size <= 8 ? 3 : 2;

// Tablero jugable: celdas redondeadas separadas por un hueco, colores de
// región según el tema, marcas y conflictos en rojo.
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
    final theme = Theme.of(context);
    final regionColors = regionColorsFor(theme.brightness);
    final gap = boardGap(level.size);

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(_maxBoardSide, math.min(constraints.maxWidth, constraints.maxHeight));
        // El padding del contenedor es igual al hueco entre celdas.
        final cellSide = (side - gap * (level.size + 1)) / level.size;
        return Container(
          width: side,
          height: side,
          padding: EdgeInsets.all(gap),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(_boardRadius),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var row = 0; row < level.size; row++)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var col = 0; col < level.size; col++)
                      _Cell(
                        index: row * level.size + col,
                        row: row,
                        rows: level.size,
                        side: cellSide,
                        color: regionColors[level.board[row * level.size + col]],
                        mark: cells[row * level.size + col],
                        conflict: conflicts.contains(row * level.size + col),
                        onTap: enabled ? () => game.tap(row * level.size + col) : null,
                      ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Cell extends StatefulWidget {
  const _Cell({
    required this.index,
    required this.row,
    required this.rows,
    required this.side,
    required this.color,
    required this.mark,
    required this.conflict,
    required this.onTap,
  });

  final int index;
  final int row;
  final int rows;
  final double side;
  final Color color;
  final CellMark mark;
  final bool conflict;
  final VoidCallback? onTap;

  @override
  State<_Cell> createState() => _CellState();
}

class _CellState extends State<_Cell> with SingleTickerProviderStateMixin {
  // Sacudida del aguacate al entrar en conflicto.
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: _shakeDuration,
  );

  @override
  void didUpdateWidget(_Cell old) {
    super.didUpdateWidget(old);
    if (widget.conflict &&
        !old.conflict &&
        widget.mark == CellMark.avocado &&
        !reduceMotion(context)) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  // Rebote de victoria, en cadena por filas, si hay un VictoryOverlay encima.
  Widget _bounce(BuildContext context, Widget child) {
    final animation = VictoryOverlay.of(context);
    if (animation == null) return child;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          -VictoryOverlay.bounceOf(animation, widget.row, widget.rows) * widget.side * 0.3,
        ),
        child: child,
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    final side = widget.side;
    final conflict = widget.conflict;
    final theme = Theme.of(context);
    final red = conflictColor(theme.brightness);
    final crossColor = theme.brightness == Brightness.dark ? Colors.white54 : Colors.black38;
    final content = switch (widget.mark) {
      CellMark.empty => const SizedBox.shrink(),
      CellMark.cross => Icon(
        Icons.close_rounded,
        key: ValueKey('cross-$index'),
        color: crossColor,
        size: side * 0.5,
      ),
      CellMark.avocado => _PopIn(
        key: ValueKey('avocado-$index'),
        child: _bounce(
          context,
          AnimatedBuilder(
            animation: _shake,
            builder: (context, child) => Transform.translate(
              // Tres vaivenes que se amortiguan.
              offset: Offset(
                math.sin(_shake.value * math.pi * 6) * (1 - _shake.value) * side * 0.08,
                0,
              ),
              child: child,
            ),
            child: Padding(
              padding: EdgeInsets.all(side * 0.1),
              child: SvgPicture.asset(conflict ? 'assets/avocado_sad.svg' : 'assets/avocado.svg'),
            ),
          ),
        ),
      ),
    };

    return GestureDetector(
      key: ValueKey('cell-$index'),
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: motionDuration(context, _colorDuration),
        width: side,
        height: side,
        decoration: BoxDecoration(
          color: conflict ? Color.lerp(widget.color, red, 0.45) : widget.color,
          borderRadius: BorderRadius.circular(side * 0.18),
          border: Border.all(color: conflict ? red : Colors.transparent, width: 2.5),
        ),
        child: conflict
            ? KeyedSubtree(
                key: ValueKey('conflict-$index'),
                child: Stack(
                  children: [
                    Center(child: content),
                    // X roja pequeña en la esquina, para no tapar el aguacate.
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Icon(
                        Icons.close_rounded,
                        key: ValueKey('conflict-badge-$index'),
                        color: red,
                        size: side * 0.3,
                        shadows: [Shadow(color: theme.colorScheme.surface, blurRadius: 3)],
                      ),
                    ),
                  ],
                ),
              )
            : Center(child: content),
      ),
    );
  }
}

// Aparición con escala al colocar un aguacate.
class _PopIn extends StatelessWidget {
  const _PopIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: _popDuration,
      curve: Curves.easeOutBack,
      builder: (context, value, child) => Transform.scale(scale: value, child: child),
      child: child,
    );
  }
}
