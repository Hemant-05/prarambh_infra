import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomTeamTreeController {
  VoidCallback? _centerOnRootCallback;

  void _attach(VoidCallback onCenter) {
    _centerOnRootCallback = onCenter;
  }

  void _detach() {
    _centerOnRootCallback = null;
  }

  void centerOnRoot() {
    _centerOnRootCallback?.call();
  }
}

class _TreeLayoutNode<T> {
  final T data;
  final String id;
  final int depth;
  final List<_TreeLayoutNode<T>> children;
  double subtreeSpan = 0;
  Rect rect = Rect.zero;

  _TreeLayoutNode({
    required this.data,
    required this.id,
    required this.depth,
    required this.children,
  });
}

class _TreeEdge {
  final String parentId;
  final String childId;
  final Offset start;
  final Offset end;

  const _TreeEdge({
    required this.parentId,
    required this.childId,
    required this.start,
    required this.end,
  });
}

/// Custom interactive tree view with deterministic layout across Top-Down,
/// Left-Right, and Bottom-Up orientations, plus accurate search match cycling.
class CustomTeamTreeView<T> extends StatefulWidget {
  final T root;
  final List<T> Function(T node) childrenOf;
  final String Function(T node) idOf;
  final Widget Function(
    BuildContext context,
    T node,
    bool isMatch,
    bool isActiveMatch,
    bool isOnPath,
  ) nodeBuilder;
  final bool Function(T node, String query) matches;
  final String searchQuery;
  final int layoutType; // 0: Top-Down, 1: Left-Right, 2: Bottom-Up
  final Color primaryColor;
  final CustomTeamTreeController? controller;

  const CustomTeamTreeView({
    super.key,
    required this.root,
    required this.childrenOf,
    required this.idOf,
    required this.nodeBuilder,
    required this.matches,
    required this.primaryColor,
    this.searchQuery = '',
    this.layoutType = 0,
    this.controller,
  });

  @override
  State<CustomTeamTreeView<T>> createState() => _CustomTeamTreeViewState<T>();
}

class _CustomTeamTreeViewState<T> extends State<CustomTeamTreeView<T>>
    with SingleTickerProviderStateMixin {
  static const double _cardWidth = 170.0;
  static const double _cardHeight = 164.0;
  static const double _siblingGap = 24.0;
  static const double _levelGap = 76.0;
  static const double _canvasPadding = 160.0;

  final GlobalKey _viewportKey = GlobalKey();
  final TransformationController _transformController = TransformationController();
  late final AnimationController _animController;
  Animation<Matrix4>? _panAnimation;

  List<_TreeLayoutNode<T>> _flatNodes = [];
  List<_TreeEdge> _edges = [];
  Map<String, _TreeLayoutNode<T>> _nodeById = {};
  double _canvasWidth = 600;
  double _canvasHeight = 600;

  List<String> _matchedIds = [];
  int _activeMatchIndex = 0;
  Set<String> _highlightedPathIds = {};

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _animController.addListener(() {
      if (_panAnimation != null) {
        _transformController.value = _panAnimation!.value;
      }
    });

    widget.controller?._attach(_centerOnRoot);
    _rebuildLayout();
    _computeSearchState(shouldPan: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.searchQuery.trim().isNotEmpty && _matchedIds.isNotEmpty) {
        _panToNodeId(_matchedIds[_activeMatchIndex], animate: false);
      } else {
        _centerOnRoot(animate: false);
      }
    });
  }

  @override
  void didUpdateWidget(covariant CustomTeamTreeView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._detach();
      widget.controller?._attach(_centerOnRoot);
    }

    final rootChanged = !identical(oldWidget.root, widget.root) &&
        widget.idOf(oldWidget.root) != widget.idOf(widget.root);
    final layoutChanged = oldWidget.layoutType != widget.layoutType;
    final treeDataMightHaveChanged = !identical(oldWidget.root, widget.root);
    final searchChanged = oldWidget.searchQuery != widget.searchQuery;

    if (rootChanged || layoutChanged || treeDataMightHaveChanged) {
      _rebuildLayout();
    }

    if (searchChanged || treeDataMightHaveChanged || layoutChanged) {
      _computeSearchState(
        shouldPan: searchChanged && widget.searchQuery.trim().isNotEmpty,
      );
    }

    if (layoutChanged || rootChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.searchQuery.trim().isNotEmpty && _matchedIds.isNotEmpty) {
          _panToNodeId(_matchedIds[_activeMatchIndex], animate: true);
        } else {
          _centerOnRoot();
        }
      });
    }
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _animController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  Size get _viewportSize {
    final box = _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      return box.size;
    }
    return Size.zero;
  }

  String _safeId(T node, Set<String> seen) {
    String base = widget.idOf(node).trim();
    if (base.isEmpty) {
      base = 'node_${identityHashCode(node)}';
    }
    String unique = base;
    int counter = 1;
    while (seen.contains(unique)) {
      unique = '${base}_$counter';
      counter++;
    }
    seen.add(unique);
    return unique;
  }

  void _rebuildLayout() {
    final seenIds = <String>{};

    _TreeLayoutNode<T> buildTree(T data, int depth) {
      final id = _safeId(data, seenIds);
      final children = widget.childrenOf(data)
          .map((c) => buildTree(c, depth + 1))
          .toList();
      return _TreeLayoutNode<T>(
        data: data,
        id: id,
        depth: depth,
        children: children,
      );
    }

    final rootLayout = buildTree(widget.root, 0);
    final isHorizontal = widget.layoutType == 1;
    final siblingCardExtent = isHorizontal ? _cardHeight : _cardWidth;
    final levelCardExtent = isHorizontal ? _cardWidth : _cardHeight;

    double computeSubtreeSpan(_TreeLayoutNode<T> node) {
      if (node.children.isEmpty) {
        node.subtreeSpan = siblingCardExtent;
        return node.subtreeSpan;
      }
      double sum = 0;
      for (int i = 0; i < node.children.length; i++) {
        sum += computeSubtreeSpan(node.children[i]);
        if (i > 0) sum += _siblingGap;
      }
      node.subtreeSpan = sum < siblingCardExtent ? siblingCardExtent : sum;
      return node.subtreeSpan;
    }

    computeSubtreeSpan(rootLayout);

    int maxDepth = 0;
    final flat = <_TreeLayoutNode<T>>[];
    final byId = <String, _TreeLayoutNode<T>>{};

    void assignCoords(_TreeLayoutNode<T> node, double spanStart) {
      if (node.depth > maxDepth) maxDepth = node.depth;
      final levelPos = node.depth * (levelCardExtent + _levelGap);
      final siblingPos = spanStart + (node.subtreeSpan - siblingCardExtent) / 2;

      if (isHorizontal) {
        node.rect = Rect.fromLTWH(
          _canvasPadding + levelPos,
          _canvasPadding + siblingPos,
          _cardWidth,
          _cardHeight,
        );
      } else {
        node.rect = Rect.fromLTWH(
          _canvasPadding + siblingPos,
          _canvasPadding + levelPos,
          _cardWidth,
          _cardHeight,
        );
      }

      flat.add(node);
      byId[node.id] = node;

      double childCursor = spanStart;
      for (final child in node.children) {
        assignCoords(child, childCursor);
        childCursor += child.subtreeSpan + _siblingGap;
      }
    }

    assignCoords(rootLayout, 0);

    final totalSpan = rootLayout.subtreeSpan;
    final totalLevelSpan = (maxDepth + 1) * levelCardExtent + maxDepth * _levelGap;

    if (isHorizontal) {
      _canvasWidth = totalLevelSpan + _canvasPadding * 2;
      _canvasHeight = totalSpan + _canvasPadding * 2;
    } else {
      _canvasWidth = totalSpan + _canvasPadding * 2;
      _canvasHeight = totalLevelSpan + _canvasPadding * 2;

      if (widget.layoutType == 2) {
        for (final node in flat) {
          final mirroredTop = _canvasHeight - node.rect.top - _cardHeight;
          node.rect = Rect.fromLTWH(
            node.rect.left,
            mirroredTop,
            _cardWidth,
            _cardHeight,
          );
        }
      }
    }

    final edges = <_TreeEdge>[];
    void collectEdges(_TreeLayoutNode<T> node) {
      for (final child in node.children) {
        edges.add(
          _TreeEdge(
            parentId: node.id,
            childId: child.id,
            start: node.rect.center,
            end: child.rect.center,
          ),
        );
        collectEdges(child);
      }
    }

    collectEdges(rootLayout);

    _flatNodes = flat;
    _edges = edges;
    _nodeById = byId;
  }

  /// Mutates search state directly without calling setState (safe for initState/didUpdateWidget).
  void _computeSearchState({required bool shouldPan}) {
    final query = widget.searchQuery.trim();
    if (query.isEmpty) {
      _matchedIds = [];
      _activeMatchIndex = 0;
      _highlightedPathIds = {};
      return;
    }

    final matches = <String>[];
    for (final node in _flatNodes) {
      if (widget.matches(node.data, query)) {
        matches.add(node.id);
      }
    }

    if (matches.isEmpty) {
      _matchedIds = [];
      _activeMatchIndex = 0;
      _highlightedPathIds = {};
      return;
    }

    _matchedIds = matches;
    _activeMatchIndex = 0;
    _highlightedPathIds = _buildPathToId(matches[0]);

    if (shouldPan) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _panToNodeId(matches[0], animate: true);
      });
    }
  }

  Set<String> _buildPathToId(String targetId) {
    if (_flatNodes.isEmpty) return {};
    final root = _flatNodes.first;
    final path = <String>[];

    bool dfs(_TreeLayoutNode<T> node) {
      path.add(node.id);
      if (node.id == targetId) return true;
      for (final c in node.children) {
        if (dfs(c)) return true;
      }
      path.removeLast();
      return false;
    }

    dfs(root);
    return path.toSet();
  }

  void _cycleMatch(int delta) {
    if (_matchedIds.isEmpty) return;
    final nextIndex =
        (_activeMatchIndex + delta + _matchedIds.length) % _matchedIds.length;
    final targetId = _matchedIds[nextIndex];
    final path = _buildPathToId(targetId);

    setState(() {
      _activeMatchIndex = nextIndex;
      _highlightedPathIds = path;
    });

    _panToNodeId(targetId, animate: true);
  }

  void _centerOnRoot({bool animate = true}) {
    if (!mounted || _flatNodes.isEmpty) return;
    final viewportSize = _viewportSize;
    if (viewportSize == Size.zero) return;

    final root = _flatNodes.first;
    final center = root.rect.center;

    double targetX = viewportSize.width / 2 - center.dx;
    double targetY;

    if (widget.layoutType == 0) {
      targetY = 28.0 + _cardHeight / 2 - center.dy;
    } else if (widget.layoutType == 2) {
      targetY = viewportSize.height - 36.0 - _cardHeight / 2 - center.dy;
    } else {
      targetX = 28.0 + _cardWidth / 2 - center.dx;
      targetY = viewportSize.height / 2 - center.dy;
    }

    final targetMatrix = Matrix4.identity()..translate(targetX, targetY);
    if (animate) {
      _animateToMatrix(targetMatrix);
    } else {
      _transformController.value = targetMatrix;
    }
  }

  void _panToNodeId(String nodeId, {bool animate = true}) {
    if (!mounted) return;
    final viewportSize = _viewportSize;
    if (viewportSize == Size.zero) return;

    final node = _nodeById[nodeId];
    if (node == null) return;

    final center = node.rect.center;
    final double scale = 1.0;
    final double tx = viewportSize.width / 2 - scale * center.dx;
    final double ty = viewportSize.height / 2 - scale * center.dy;

    final targetMatrix = Matrix4.identity()
      ..translate(tx, ty)
      ..scale(scale);

    if (animate) {
      _animateToMatrix(targetMatrix);
    } else {
      _transformController.value = targetMatrix;
    }
  }

  void _animateToMatrix(Matrix4 endMatrix) {
    _animController.stop();
    final beginMatrix = _transformController.value.clone();
    _animController.reset();
    _panAnimation = Matrix4Tween(begin: beginMatrix, end: endMatrix).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _animController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeMatchId =
        _matchedIds.isNotEmpty ? _matchedIds[_activeMatchIndex] : null;

    return Stack(
      key: _viewportKey,
      children: [
        InteractiveViewer(
          transformationController: _transformController,
          constrained: false,
          boundaryMargin: const EdgeInsets.all(600),
          minScale: 0.08,
          maxScale: 3.0,
          child: SizedBox(
            width: _canvasWidth,
            height: _canvasHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Edges layer behind cards
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TreeEdgesPainter(
                      edges: _edges,
                      isHorizontal: widget.layoutType == 1,
                      lineColor: widget.primaryColor.withOpacity(0.35),
                      highlightedPathIds: _highlightedPathIds,
                      highlightColor: Colors.green,
                    ),
                  ),
                ),
                // Nodes layer
                for (final node in _flatNodes)
                  Positioned(
                    left: node.rect.left,
                    top: node.rect.top,
                    width: _cardWidth,
                    height: _cardHeight,
                    child: Center(
                      child: widget.nodeBuilder(
                        context,
                        node.data,
                        _matchedIds.contains(node.id),
                        activeMatchId == node.id,
                        _highlightedPathIds.contains(node.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Search Match Cycling Pill in Tree View
        if (widget.searchQuery.isNotEmpty)
          Positioned(
            top: 8,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _matchedIds.isEmpty
                      ? Colors.redAccent.withOpacity(0.5)
                      : widget.primaryColor.withOpacity(0.3),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: _matchedIds.isEmpty
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.search_off,
                          size: 16,
                          color: Colors.redAccent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'No member found',
                          style: GoogleFonts.montserrat(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_search,
                          size: 16,
                          color: widget.primaryColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_activeMatchIndex + 1} / ${_matchedIds.length}',
                          style: GoogleFonts.montserrat(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        if (_matchedIds.length > 1) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => _cycleMatch(-1),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                Icons.keyboard_arrow_up,
                                size: 18,
                                color: widget.primaryColor,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => _cycleMatch(1),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                Icons.keyboard_arrow_down,
                                size: 18,
                                color: widget.primaryColor,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

class _TreeEdgesPainter extends CustomPainter {
  final List<_TreeEdge> edges;
  final bool isHorizontal;
  final Color lineColor;
  final Set<String> highlightedPathIds;
  final Color highlightColor;

  _TreeEdgesPainter({
    required this.edges,
    required this.isHorizontal,
    required this.lineColor,
    required this.highlightedPathIds,
    required this.highlightColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final defaultPaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final highlightPaint = Paint()
      ..color = highlightColor
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final isHighlightPass in [false, true]) {
      for (final edge in edges) {
        final isPathEdge = highlightedPathIds.contains(edge.parentId) &&
            highlightedPathIds.contains(edge.childId);
        if (isPathEdge != isHighlightPass) continue;

        final path = Path()..moveTo(edge.start.dx, edge.start.dy);
        if (isHorizontal) {
          final midX = (edge.start.dx + edge.end.dx) / 2;
          path.cubicTo(
            midX,
            edge.start.dy,
            midX,
            edge.end.dy,
            edge.end.dx,
            edge.end.dy,
          );
        } else {
          final midY = (edge.start.dy + edge.end.dy) / 2;
          path.cubicTo(
            edge.start.dx,
            midY,
            edge.end.dx,
            midY,
            edge.end.dx,
            edge.end.dy,
          );
        }

        canvas.drawPath(path, isHighlightPass ? highlightPaint : defaultPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TreeEdgesPainter oldDelegate) {
    return oldDelegate.edges != edges ||
        oldDelegate.isHorizontal != isHorizontal ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.highlightedPathIds != highlightedPathIds ||
        oldDelegate.highlightColor != highlightColor;
  }
}
