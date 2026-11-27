import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarambh_infra/core/widgets/nested_team_list.dart';

class _TestNode {
  const _TestNode(this.id, this.name, [this.children = const <_TestNode>[]]);

  final String id;
  final String name;
  final List<_TestNode> children;
}

void main() {
  const tree = <_TestNode>[
    _TestNode('parent', 'Parent', <_TestNode>[_TestNode('child', 'Child')]),
  ];

  Widget buildTree(String query) {
    return MaterialApp(
      home: Scaffold(
        body: NestedTeamList<_TestNode>(
          roots: tree,
          query: query,
          childrenOf: (node) => node.children,
          idOf: (node) => node.id,
          matches: (node, value) =>
              node.name.toLowerCase().contains(value.toLowerCase()),
          emptyMessage: 'No matches',
          itemBuilder: (context, node, row) => Row(
            children: [
              if (row.hasChildren)
                IconButton(
                  tooltip: row.isExpanded
                      ? 'Collapse ${node.name}'
                      : 'Expand ${node.name}',
                  onPressed: row.isFiltering ? null : row.toggle,
                  icon: Icon(
                    row.isExpanded
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_arrow_right,
                  ),
                ),
              Text(node.name),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('keeps manual expansion while search paths are revealed', (
    tester,
  ) async {
    await tester.pumpWidget(buildTree(''));
    expect(find.text('Parent'), findsOneWidget);
    expect(find.text('Child'), findsNothing);

    await tester.tap(find.byTooltip('Expand Parent'));
    await tester.pump();
    expect(find.text('Child'), findsOneWidget);

    await tester.pumpWidget(buildTree('child'));
    await tester.pump();
    expect(find.text('Parent'), findsOneWidget);
    expect(find.text('Child'), findsOneWidget);

    await tester.pumpWidget(buildTree(''));
    await tester.pump();
    expect(find.text('Child'), findsOneWidget);

    await tester.tap(find.byTooltip('Collapse Parent'));
    await tester.pump();
    expect(find.text('Child'), findsNothing);

    await tester.pumpWidget(buildTree('child'));
    await tester.pump();
    expect(find.text('Child'), findsOneWidget);

    await tester.pumpWidget(buildTree(''));
    await tester.pump();
    expect(find.text('Child'), findsNothing);
  });
}
