/// ズーム・パン・表示サイズモードに対応した画像表示ウィジェット。
///
/// Ctrl+ホイールズーム、ドラッグパン、キーボードによる表示サイズモード切り替え、
/// クリック・ダブルクリックによるページ送りをサポートする。
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/display_size_state.dart';
import '../../domain/models/image_entry.dart';
import '../../domain/models/input_bindings.dart';
import '../../domain/models/zoom_state.dart';
import '../../domain/services/display_size_service.dart';
import '../../viewmodels/providers.dart';
import '../keyboard/keyboard_shortcuts.dart';

/// ズーム・パン対応の画像表示ウィジェット
///
/// [ZoomState] に基づくCtrl+ホイールズームとドラッグパン、
/// および [DisplaySizeState] に基づく表示サイズモードの両方に対応する。
///
/// - フィットモード（DisplaySizeMode.fit）: 画像全体が表示領域に収まるよう最大化
/// - その他のモード: DisplaySizeService.computeScale でスケール算出し、
///   画像が表示領域より大きい場合は左上基準でスクロールバーを表示する
/// - 上矢印・下矢印キー: フィットモード以外で画像が大きい場合はスクロール専用
///   （ページ送りには使用しない）
///
/// キーボードショートカットは MainScaffold の Shortcuts/Actions で一元管理される。
/// このウィジェットはマウス操作と上下矢印スクロールを担当し、
/// 操作の解釈は [inputBindingsProvider] のバインディング設定に従う。
///
/// Requirements: 2.8, 3.3, 3.4, 3.5, 3.6, 3.9, 6.1, 6.3, 6.4, 6.5,
///               11.1, 11.2, 11.3, 11.5, 11.6, 11.7, 11.8, 11.9, 11.11
class ImageCanvas extends ConsumerStatefulWidget {
  final ImageEntry imageEntry;

  const ImageCanvas({
    super.key,
    required this.imageEntry,
  });

  @override
  ConsumerState<ImageCanvas> createState() => _ImageCanvasState();
}

class _ImageCanvasState extends ConsumerState<ImageCanvas> {
  final TransformationController _transformationController =
      TransformationController();
  final FocusNode _focusNode = FocusNode();

  /// 縦方向スクロールコントローラ（DisplaySizeモード用）
  final ScrollController _verticalScrollController = ScrollController();

  /// 横方向スクロールコントローラ（DisplaySizeモード用）
  final ScrollController _horizontalScrollController = ScrollController();

  /// 1回の上下矢印キー操作でスクロールするピクセル数
  static const double _scrollStep = 80.0;

  /// ダブルクリック検出フラグ
  bool _isDoubleTap = false;

  /// キャッシュされた画像の自然サイズ
  Size? _cachedImageSize;

  /// 現在監視中の ImageStream
  ImageStream? _imageStream;
  ImageStreamListener? _imageStreamListener;

  @override
  void initState() {
    super.initState();
    _subscribeImageStream();
  }

  @override
  void didUpdateWidget(ImageCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageEntry != widget.imageEntry) {
      _cachedImageSize = null;
      _unsubscribeImageStream();
      _subscribeImageStream();
    }
  }

  @override
  void dispose() {
    _unsubscribeImageStream();
    _transformationController.dispose();
    _focusNode.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  // ─── 画像サイズ取得 ────────────────────────────────────────────────────────

  /// ImageStream を購読して画像の自然サイズをキャッシュする
  void _subscribeImageStream() {
    final ImageProvider provider = _resolveImageProvider();
    final stream = provider.resolve(ImageConfiguration.empty);
    _imageStream = stream;

    _imageStreamListener = ImageStreamListener((info, _) {
      if (!mounted) return;
      final image = info.image;
      final size = Size(image.width.toDouble(), image.height.toDouble());
      if (_cachedImageSize != size) {
        setState(() {
          _cachedImageSize = size;
        });
      }
    });

    stream.addListener(_imageStreamListener!);
  }

  void _unsubscribeImageStream() {
    if (_imageStreamListener != null) {
      _imageStream?.removeListener(_imageStreamListener!);
      _imageStreamListener = null;
      _imageStream = null;
    }
  }

  /// [ImageEntry] に対応する [ImageProvider] を返す
  ImageProvider _resolveImageProvider() {
    return switch (widget.imageEntry.source) {
      FileImageSource(:final absolutePath) => FileImage(File(absolutePath)),
      ZipImageSource(:final bytes) => MemoryImage(bytes),
    };
  }

  // ─── コマンド実行 ──────────────────────────────────────────────────────────

  /// [AppCommand] を実行する
  void _dispatch(AppCommand command, BuildContext context) {
    final intent = commandToIntent(command);
    Actions.maybeInvoke(context, intent);
  }

  /// Ctrl+ホイールによるズーム操作を処理する
  ///
  /// Requirements: 6.1
  void _handleCtrlScroll(
    PointerScrollEvent event,
    AppCommand command,
    BuildContext context,
  ) {
    final currentState = ref.read(zoomStateProvider);
    final oldScale = currentState.scale;

    _dispatch(command, context);

    final newScale = ref.read(zoomStateProvider).scale;
    if (newScale == oldScale) return;

    final cursor = event.localPosition;
    final ratio = newScale / oldScale;
    final oldPanOffset = currentState.panOffset;
    final newPanOffset = Offset(
      cursor.dx * (1.0 - ratio) + oldPanOffset.dx * ratio,
      cursor.dy * (1.0 - ratio) + oldPanOffset.dy * ratio,
    );
    ref.read(zoomStateProvider.notifier).updatePanOffset(
          newPanOffset - oldPanOffset,
        );
  }

  // ─── スクロール処理 ────────────────────────────────────────────────────────

  /// 上矢印キーのスクロール処理
  ///
  /// フィットモード以外かつ画像が表示領域より大きい場合に上スクロールする。
  /// フィットモードの場合は何もしない（ページ送りには使用しない）。
  /// Requirements: 11.8, 11.11
  void _handleScrollUp() {
    final displaySizeState = ref.read(displaySizeProvider);
    if (displaySizeState.mode == DisplaySizeMode.fit) return;

    if (_verticalScrollController.hasClients) {
      final current = _verticalScrollController.offset;
      final target = (current - _scrollStep).clamp(
        0.0,
        _verticalScrollController.position.maxScrollExtent,
      );
      _verticalScrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    }
  }

  /// 下矢印キーのスクロール処理
  ///
  /// フィットモード以外かつ画像が表示領域より大きい場合に下スクロールする。
  /// フィットモードの場合は何もしない（ページ送りには使用しない）。
  /// Requirements: 11.9, 11.11
  void _handleScrollDown() {
    final displaySizeState = ref.read(displaySizeProvider);
    if (displaySizeState.mode == DisplaySizeMode.fit) return;

    if (_verticalScrollController.hasClients) {
      final current = _verticalScrollController.offset;
      final target = (current + _scrollStep).clamp(
        0.0,
        _verticalScrollController.position.maxScrollExtent,
      );
      _verticalScrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
      );
    }
  }

  // ─── イベントハンドラ ──────────────────────────────────────────────────────

  /// キーダウンイベントを処理する
  ///
  /// 上矢印・下矢印キーはスクロール専用として処理する（ページ送りは行わない）。
  /// Requirements: 11.8, 11.9, 11.11
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _handleScrollUp();
      // フィットモードでも consumed にしてページ送りに使われないようにする
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _handleScrollDown();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// マウスホイールイベントを処理する
  ///
  /// Requirements: 3.3, 3.4, 6.1
  void _handlePointerSignal(PointerSignalEvent event, BuildContext context) {
    if (event is! PointerScrollEvent) return;

    final bindings =
        ref.read(inputBindingsProvider).value ?? InputBindings.defaults();

    final isCtrl = HardwareKeyboard.instance.isControlPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final direction = event.scrollDelta.dy > 0
        ? MouseWheelDirection.down
        : MouseWheelDirection.up;

    final command = bindings.resolveWheel(
      direction: direction,
      ctrl: isCtrl,
      shift: isShift,
      alt: isAlt,
    );
    if (command == null) return;

    if (command == AppCommand.zoomIn || command == AppCommand.zoomOut) {
      _handleCtrlScroll(event, command, context);
    } else {
      _dispatch(command, context);
    }
  }

  /// クリックイベントを処理する
  ///
  /// Requirements: 3.5, 3.6
  void _handleTapUp(TapUpDetails details, BuildContext context) {
    if (_isDoubleTap) {
      _isDoubleTap = false;
      return;
    }

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final area = details.localPosition.dx >= renderBox.size.width / 2
        ? MouseClickArea.rightHalf
        : MouseClickArea.leftHalf;

    final bindings =
        ref.read(inputBindingsProvider).value ?? InputBindings.defaults();
    final isCtrl = HardwareKeyboard.instance.isControlPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final isAlt = HardwareKeyboard.instance.isAltPressed;

    final command = bindings.resolveClick(
      area: area,
      doubleClick: false,
      ctrl: isCtrl,
      shift: isShift,
      alt: isAlt,
    );
    if (command == null) return;
    _dispatch(command, context);
  }

  /// ダブルクリックイベントを処理する
  ///
  /// Requirements: 6.3
  void _handleDoubleTap(BuildContext context) {
    _isDoubleTap = true;

    final bindings =
        ref.read(inputBindingsProvider).value ?? InputBindings.defaults();
    final isCtrl = HardwareKeyboard.instance.isControlPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final isAlt = HardwareKeyboard.instance.isAltPressed;

    AppCommand? command = bindings.resolveClick(
      area: MouseClickArea.rightHalf,
      doubleClick: true,
      ctrl: isCtrl,
      shift: isShift,
      alt: isAlt,
    );
    command ??= bindings.resolveClick(
      area: MouseClickArea.leftHalf,
      doubleClick: true,
      ctrl: isCtrl,
      shift: isShift,
      alt: isAlt,
    );
    if (command == null) return;
    _dispatch(command, context);
  }

  // ─── 描画ヘルパー ──────────────────────────────────────────────────────────

  /// [ZoomState] の scale と panOffset を [TransformationController] に反映する
  void _applyZoomState(ZoomState zoomState) {
    final s = zoomState.scale;
    final tx = zoomState.panOffset.dx;
    final ty = zoomState.panOffset.dy;
    final matrix = Matrix4(
      s, 0, 0, 0,
      0, s, 0, 0,
      0, 0, 1, 0,
      tx, ty, 0, 1,
    );
    _transformationController.value = matrix;
  }

  Widget _buildImage() {
    final source = widget.imageEntry.source;
    return switch (source) {
      FileImageSource() => Image.file(
          File(source.absolutePath),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => _buildErrorPlaceholder(),
        ),
      ZipImageSource() => Image.memory(
          source.bytes,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => _buildErrorPlaceholder(),
        ),
    };
  }

  Widget _buildErrorPlaceholder() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image, size: 64, color: Colors.grey),
          SizedBox(height: 8),
          Text('画像の読み込みに失敗しました', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  /// ZoomState（Ctrl+ホイールズーム・ドラッグパン）用のコンテンツを構築する
  Widget _buildZoomContent(ZoomState zoomState) {
    if (zoomState.isFitMode) {
      return SizedBox.expand(child: _buildImage());
    }

    _applyZoomState(zoomState);

    return Scrollbar(
      thumbVisibility: true,
      child: Scrollbar(
        thumbVisibility: true,
        notificationPredicate: (n) => n.depth == 1,
        child: InteractiveViewer(
          transformationController: _transformationController,
          scaleEnabled: false,
          panEnabled: false,
          constrained: false,
          minScale: ZoomState.minScale,
          maxScale: ZoomState.maxScale,
          child: _buildImage(),
        ),
      ),
    );
  }

  /// DisplaySizeState（キーボードモード切り替え）用のコンテンツを構築する
  ///
  /// フィットモード以外で画像が表示領域より大きい場合は左上基準でスクロールバーを表示する。
  /// Requirements: 11.1, 11.2, 11.3, 11.5, 11.7
  Widget _buildDisplaySizeContent(
    DisplaySizeState displaySizeState,
    BoxConstraints constraints,
  ) {
    final viewportSize = Size(constraints.maxWidth, constraints.maxHeight);
    final imageSize = _cachedImageSize;

    // 画像サイズが未取得の場合はフィット表示で待機
    if (imageSize == null) {
      return SizedBox.expand(child: _buildImage());
    }

    final scale = DisplaySizeService.computeScale(
      displaySizeState,
      imageSize,
      viewportSize,
    );

    final scaledWidth = imageSize.width * scale;
    final scaledHeight = imageSize.height * scale;

    // 画像が表示領域より大きいかどうか確認
    final needsHorizontalScroll = scaledWidth > viewportSize.width;
    final needsVerticalScroll = scaledHeight > viewportSize.height;

    // スクロール不要な場合は中央表示（フィットモードと同様）
    if (!needsHorizontalScroll && !needsVerticalScroll) {
      return Center(
        child: SizedBox(
          width: scaledWidth,
          height: scaledHeight,
          child: _buildScaledImage(),
        ),
      );
    }

    // 左上基準でスクロールバーを表示する
    // Requirements: 11.7
    return Scrollbar(
      controller: _verticalScrollController,
      thumbVisibility: true,
      child: Scrollbar(
        controller: _horizontalScrollController,
        thumbVisibility: true,
        notificationPredicate: (n) => n.depth == 1,
        child: SingleChildScrollView(
          controller: _verticalScrollController,
          child: SingleChildScrollView(
            controller: _horizontalScrollController,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: scaledWidth,
              height: scaledHeight,
              child: _buildScaledImage(),
            ),
          ),
        ),
      ),
    );
  }

  /// スケール適用済みの画像ウィジェットを構築する（BoxFit.fill で指定サイズに合わせる）
  Widget _buildScaledImage() {
    final source = widget.imageEntry.source;
    return switch (source) {
      FileImageSource() => Image.file(
          File(source.absolutePath),
          fit: BoxFit.fill,
          errorBuilder: (_, _, _) => _buildErrorPlaceholder(),
        ),
      ZipImageSource() => Image.memory(
          source.bytes,
          fit: BoxFit.fill,
          errorBuilder: (_, _, _) => _buildErrorPlaceholder(),
        ),
    };
  }

  /// ZoomState と DisplaySizeState を組み合わせてコンテンツを構築する
  ///
  /// - ZoomState.isFitMode == false（ズーム/パン中）: ZoomStateを優先
  /// - DisplaySizeState.mode != fit: DisplaySizeStateを優先
  /// - それ以外: フィット表示（SizedBox.expand）
  Widget _buildContent(
    ZoomState zoomState,
    DisplaySizeState displaySizeState,
    BoxConstraints constraints,
  ) {
    // Ctrl+ホイールズームでズーム中の場合は ZoomState を優先する
    if (!zoomState.isFitMode) {
      return _buildZoomContent(zoomState);
    }

    // DisplaySizeMode がフィットモード以外の場合は DisplaySizeState を優先する
    if (displaySizeState.mode != DisplaySizeMode.fit) {
      return _buildDisplaySizeContent(displaySizeState, constraints);
    }

    // フィットモード（デフォルト）: 表示領域全体に収まるよう最大化
    return SizedBox.expand(child: _buildImage());
  }

  @override
  Widget build(BuildContext context) {
    final zoomState = ref.watch(zoomStateProvider);
    final displaySizeState = ref.watch(displaySizeProvider);

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: MouseRegion(
        // マウスカーソル移動時にフォーカスを取得する（Requirement 3.9）
        onHover: (_) {
          if (!_focusNode.hasFocus) _focusNode.requestFocus();
        },
        child: Listener(
          onPointerSignal: (event) => _handlePointerSignal(event, context),
          child: GestureDetector(
            onTapUp: (details) => _handleTapUp(details, context),
            onDoubleTap: () => _handleDoubleTap(context),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final content = _buildContent(
                  zoomState,
                  displaySizeState,
                  constraints,
                );
                return content;
              },
            ),
          ),
        ),
      ),
    );
  }
}
