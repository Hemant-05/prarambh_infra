import 'package:flutter/material.dart';

typedef TeamNodeChildren<T> = List<T> Function(T node);
typedef TeamNodeId<T> = String Function(T node);
typedef TeamNodeMatches<T> = bool Function(T node, String query);
typedef TeamNodeBuilder<T> =
    Widget Function(BuildContext context, T node, TeamHierarchyRow<T> row);

/// The presentation state provided to a row in [NestedTeamList].
class TeamHierarchyRow<T> {
  const TeamHierarchyRow({
    required this.node,
    required this.depth,
    required this.hasChildren,
    required this.isExpanded,
    required this.isFiltering,
    required this.highlightQuery,
    required this.toggle,
  });

  final T node;
  final int depth;
  final bool hasChildren;
  final bool isExpanded;
  final bool isFiltering;
  final String highlightQuery;
  final VoidCallback toggle;
}

/// A single, flattened scroll view of a nested team structure.
///
/// Manual expansion is kept separate from search/filter expansion. This lets
/// search reveal every matching ancestor path without changing the branch
/// state that is restored when the query is cleared.
class NestedTeamList<T> extends StatefulWidget {
  const NestedTeamList({
    super.key,
    required this.roots,
    required this.childrenOf,
    required this.idOf,
    required this.matches,
    required this.itemBuilder,
    required this.emptyMessage,
    this.query = '',
    this.highlightQuery,
    this.filter,
    this.comparator,
    this.onRefresh,
    this.padding = const EdgeInsets.all(20),
  });

  final List<T> roots;
  final TeamNodeChildren<T> childrenOf;
  final TeamNodeId<T> idOf;
  final TeamNodeMatches<T> matches;
  final TeamNodeBuilder<T> itemBuilder;
  final String emptyMessage;
  final String query;
  final String? highlightQuery;
  final bool Function(T node)? filter;
  final Comparator<T>? comparator;
  final Future<void> Function()? onRefresh;
  final EdgeInsetsGeometry padding;

  @override
  State<NestedTeamList<T>> createState() => _NestedTeamListState<T>();
}

class _NestedTeamListState<T> extends State<NestedTeamList<T>> {
  final Set<String> _expandedNodeIds = <String>{};

  bool get _isFiltering =>
      widget.query.trim().isNotEmpty || widget.filter != null;

  List<T> _sorted(Iterable<T> nodes) {
    final values = List<T>.from(nodes);
    final comparator = widget.comparator;
    if (comparator != null) values.sort(comparator);
    return values;
  }

  String _idFor(T node) {
    final id = widget.idOf(node);
    // A stable fallback keeps malformed API rows independently expandable.
    return id.isEmpty ? identityHashCode(node).toString() : id;
  }

  _VisibleTeamRows<T> _visibleRows() {
    final relevantIds = <String>{};
    final ancestorIds = <String>{};

    bool findRelevant(T node) {
      final id = _idFor(node);
      final selfMatches =
          (widget.query.trim().isEmpty || widget.matches(node, widget.query)) &&
          (widget.filter == null || widget.filter!(node));
      var descendantMatches = false;

      for (final child in widget.childrenOf(node)) {
        if (findRelevant(child)) descendantMatches = true;
      }

      if (selfMatches || descendantMatches) relevantIds.add(id);
      if (descendantMatches) ancestorIds.add(id);
      return selfMatches || descendantMatches;
    }

    if (_isFiltering) {
      for (final root in widget.roots) {
        findRelevant(root);
      }
    }

    final rows = <TeamHierarchyRow<T>>[];

    void addRows(T node, int depth) {
      final id = _idFor(node);
      if (_isFiltering && !relevantIds.contains(id)) return;

      final children = _sorted(widget.childrenOf(node));
      final hasChildren = children.isNotEmpty;
      final isExpanded = _isFiltering
          ? ancestorIds.contains(id)
          : _expandedNodeIds.contains(id);

      rows.add(
        TeamHierarchyRow<T>(
          node: node,
          depth: depth,
          hasChildren: hasChildren,
          isExpanded: isExpanded,
          isFiltering: _isFiltering,
          highlightQuery: widget.highlightQuery ?? widget.query,
          toggle: () {
            if (_isFiltering || !hasChildren) return;
            setState(() {
              if (_expandedNodeIds.contains(id)) {
                _expandedNodeIds.remove(id);
              } else {
                _expandedNodeIds.add(id);
              }
            });
          },
        ),
      );

      if (isExpanded) {
        for (final child in children) {
          addRows(child, depth + 1);
        }
      }
    }

    for (final root in _sorted(widget.roots)) {
      addRows(root, 0);
    }

    return _VisibleTeamRows<T>(rows: rows, hasResults: rows.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final visibleRows = _visibleRows();
    if (!visibleRows.hasResults) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            widget.emptyMessage,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).hintColor,
            ),
          ),
        ),
      );
    }

    final list = ListView.builder(
      padding: widget.padding,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      itemCount: visibleRows.rows.length,
      itemBuilder: (context, index) {
        final row = visibleRows.rows[index];
        return KeyedSubtree(
          key: ValueKey('team-node-${_idFor(row.node)}'),
          child: widget.itemBuilder(context, row.node, row),
        );
      },
    );

    final onRefresh = widget.onRefresh;
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh, child: list);
  }
}

class _VisibleTeamRows<T> {
  const _VisibleTeamRows({required this.rows, required this.hasResults});

  final List<TeamHierarchyRow<T>> rows;
  final bool hasResults;
}

/// Highlights only matching parts of member text while retaining its style.
class TeamSearchText extends StatelessWidget {
  const TeamSearchText({
    super.key,
    required this.text,
    required this.query,
    this.style,
    this.highlightStyle,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final String query;
  final TextStyle? style;
  final TextStyle? highlightStyle;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final term = query.trim();
    if (term.isEmpty || text.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }

    final matches = RegExp(
      RegExp.escape(term),
      caseSensitive: false,
    ).allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(text, style: style, maxLines: maxLines, overflow: overflow);
    }

    final spans = <TextSpan>[];
    var start = 0;
    for (final match in matches) {
      if (match.start > start) {
        spans.add(TextSpan(text: text.substring(start, match.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(match.start, match.end),
          style:
              highlightStyle ??
              const TextStyle(
                color: Colors.black,
                backgroundColor: Color(0xFFFFEB3B),
                fontWeight: FontWeight.bold,
              ),
        ),
      );
      start = match.end;
    }
    if (start < text.length) spans.add(TextSpan(text: text.substring(start)));

    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
