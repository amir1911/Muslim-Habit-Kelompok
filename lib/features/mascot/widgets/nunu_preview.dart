import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/costume_model.dart';
import '../providers/mascot_provider.dart';

/// Widget preview maskot Nunu modular dengan arsitektur berlapis (layered Stack).
///
/// Memisahkan rendering karakter dasar (`nunu.png`) dan layer aksesoris
/// (`AccessoryLayerSpec`) agar aksesoris dapat diaktifkan/dinonaktifkan secara
/// dinamis dan mudah dikembangkan untuk syal, lonceng, maupun aksesoris baru
/// yang dapat dipakai bersamaan.
class NunuPreview extends StatefulWidget {
  final double height;
  final String baseAssetPath;
  final List<String>? equippedAccessories;
  final Map<String, AccessoryLayerSpec> accessoryRegistry;
  final bool includeHeadroom;
  final bool animateFloating;
  final VoidCallback? onTap;

  const NunuPreview({
    super.key,
    this.height = 240,
    this.baseAssetPath = AccessoryPaths.nunuBase,
    this.equippedAccessories,
    this.accessoryRegistry = AccessoryLayerSpec.registry,
    this.includeHeadroom = true,
    this.animateFloating = true,
    this.onTap,
  });

  @override
  State<NunuPreview> createState() => _NunuPreviewState();
}

class _NunuPreviewState extends State<NunuPreview>
    with SingleTickerProviderStateMixin {
  AnimationController? _floatController;
  Animation<double>? _floatAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.animateFloating) {
      _setupFloatingAnimation();
    }
  }

  @override
  void didUpdateWidget(covariant NunuPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animateFloating != oldWidget.animateFloating) {
      if (widget.animateFloating) {
        _setupFloatingAnimation();
      } else {
        _floatController?.dispose();
        _floatController = null;
        _floatAnimation = null;
      }
    }
  }

  void _setupFloatingAnimation() {
    _floatController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: -3.0, end: 3.0).animate(
      CurvedAnimation(
        parent: _floatController!,
        curve: Curves.easeInOutSine,
      ),
    );
  }

  @override
  void dispose() {
    _floatController?.dispose();
    super.dispose();
  }

  List<AccessoryLayerSpec> _resolveActiveLayers(List<String> equippedIds) {
    final layers = <AccessoryLayerSpec>[];
    for (final id in equippedIds) {
      final spec = widget.accessoryRegistry[id];
      if (spec != null) {
        layers.add(spec);
      }
    }
    layers.sort((a, b) => a.zOrder.compareTo(b.zOrder));
    return layers;
  }

  @override
  Widget build(BuildContext context) {
    final mascotProv = widget.equippedAccessories == null
        ? context.watch<MascotProvider?>()
        : null;
    final activeIds =
        widget.equippedAccessories ?? mascotProv?.equippedAccessories ?? const <String>[];
    final activeLayers = _resolveActiveLayers(activeIds);

    return LayoutBuilder(
      builder: (context, constraints) {
        final headroomRatio = widget.includeHeadroom ? 0.045 : 0.0;
        var charH = widget.height / (1.0 + headroomRatio);

        if (constraints.hasBoundedHeight && constraints.maxHeight.isFinite) {
          final maxCharH = constraints.maxHeight / (1.0 + headroomRatio);
          if (charH > maxCharH) charH = maxCharH;
        }

        var charW = charH * AccessoryLayerSpec.baseAspectRatio;
        if (constraints.hasBoundedWidth &&
            constraints.maxWidth.isFinite &&
            charW > constraints.maxWidth) {
          charW = constraints.maxWidth;
          charH = charW / AccessoryLayerSpec.baseAspectRatio;
        }

        final headroom = charH * headroomRatio;

        final layeredCharacter = Padding(
          padding: EdgeInsets.only(top: headroom),
          child: SizedBox(
            width: charW,
            height: charH,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // ── LAYER DASAR: KARAKTER NUNU ──
                _buildBaseCharacter(charW, charH),

                // ── LAYER AKSESORIS (DIURUTKAN BERDASARKAN Z-ORDER) ──
                for (final spec in activeLayers)
                  _buildAccessoryLayer(spec, charW, charH),
              ],
            ),
          ),
        );

        final interactive = GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: widget.onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  widget.onTap?.call();
                },
          child: layeredCharacter,
        );

        if (!widget.animateFloating ||
            _floatController == null ||
            _floatAnimation == null) {
          return interactive;
        }

        return AnimatedBuilder(
          animation: _floatController!,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _floatAnimation!.value),
              child: child,
            );
          },
          child: interactive,
        );
      },
    );
  }

  Widget _buildBaseCharacter(double width, double height) {
    return Positioned.fill(
      child: Image.asset(
        widget.baseAssetPath,
        width: width,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }

  Widget _buildAccessoryLayer(
    AccessoryLayerSpec spec,
    double charW,
    double charH,
  ) {
    return Positioned(
      key: ValueKey<String>('nunu_accessory_${spec.id}'),
      left: charW * spec.leftFactor,
      top: charH * spec.topFactor,
      child: Transform.rotate(
        angle: spec.rotationRad,
        alignment: Alignment.center,
        child: SizedBox(
          width: charH * spec.widthFactor,
          height: charH * spec.heightFactor,
          child: Image.asset(
            spec.assetPath,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    );
  }
}
