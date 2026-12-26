import 'package:material_ui/material_ui.dart';

import '../figure/figure_stage.dart';
import '../ui.dart';

/// The guide on the whole screen, to turn, zoom and move.
class FigureViewScreen extends StatefulWidget {
  const FigureViewScreen({super.key, required this.female});
  final bool female;

  @override
  State<FigureViewScreen> createState() => _FigureViewScreenState();
}

class _FigureViewScreenState extends State<FigureViewScreen> {
  final _zoom = FigureZoom();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            FigureStage(
              id: 'idle',
              label: 'Your 3D guide on the full screen. Drag to turn it, pinch to zoom.',
              female: widget.female,
              zoom: _zoom,
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconTap(Glyph.close, label: 'Close full screen', color: C.white, onTap: () => Navigator.of(context).pop()),
                    const Spacer(),
                    Center(
                      child: IgnorePointer(
                        child: Text('Drag to turn. Use two fingers to zoom and move.', textAlign: TextAlign.center, style: type(14, line: 20, color: C.grey)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: [
                          IconTap(Glyph.minus, label: 'Zoom out', color: C.white, onTap: () => _zoom.by(1 / 1.5)),
                          Tap(
                            onTap: _zoom.reset,
                            color: C.white,
                            radius: 24,
                            child: Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Center(widthFactor: 1, child: Text('Reset', style: type(15, weight: 700, color: C.ink))),
                            ),
                          ),
                          IconTap(Glyph.plus, label: 'Zoom in', color: C.white, onTap: () => _zoom.by(1.5)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
